/**
 * Lefordianos Match
 *
 * Admin tools for a versus match:
 *
 *  - Keeps the campaign scores when the map is changed by force inside the same campaign:
 *    restarting the chapter, or jumping to another chapter of it (SourceMod's "Change map", the
 *    mission manager, !votes, changelevel...). The game treats any forced map change as a new
 *    match and puts both teams back at 0.
 *  - sm_restartchapter: restarts the chapter being played. Scores are kept (see above).
 *  - sm_returntolobby: sends everyone back to the lobby, like the game's own "Return to lobby"
 *    vote does when it passes (a DisconnectToLobby message to every player, read from server.dll).
 *  - Both are in !admin > Server Commands, with an "are you sure?".
 *
 * How the scores are kept: at the start of every chapter (first half) it notes both teams'
 * campaign scores and which side each team starts on, and keeps noting which players are on
 * which campaign team. When a new map starts with both scores at 0, the previous chapter was in
 * the same campaign, it isn't the campaign's first map, and there were points to lose, the map
 * was changed by force: it puts the teams back in the chapter's order (sm_flipteams from
 * lef_teams_panel, if they came back swapped) and gives each team its points back.
 * A new campaign, a first map, or an empty server (people went back to the lobby) start from 0.
 *
 *  - Comes back from a crash: the same notes are also written to a file (data/lef_match_state.txt)
 *    about once a minute. When the server starts and finds a fresh file (it crashed or was restarted
 *    mid-match), it waits for the first player, goes back to the map and game mode that were being
 *    played, gives each team its points back the same way, and puts every returning player on the
 *    team they were on. The chapter itself starts over: what happened inside it is lost.
 *    The file is deleted when the server empties in the normal way, and ignored when it is older
 *    than lef_match_recover_minutes.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <colors>
#undef REQUIRE_PLUGIN
#include <adminmenu>
#include <l4d2_mission_manager>

#define PLUGIN_VERSION "1.1.0"

#define TEAM_SURVIVOR  2
#define TEAM_INFECTED  3

#define RESTORE_TRIES  30     // seconds to wait for players to finish loading before restoring
#define FORGET_DELAY   60.0   // map changes also disconnect everyone for a moment

#define STATE_FILE     "data/lef_match_state.txt"
#define SAVE_EVERY     6      // in 10-second team checks: write the file about once a minute
#define RECOVER_WARN   5.0    // seconds between the first player arriving and the notice
#define RECOVER_GO     6.0    // seconds between the notice and going back to the map
#define PLACE_DELAY    3.0    // seconds after a player is in before putting them on their team
#define PLACE_WINDOW   300    // seconds after the match is back during which returning players are placed

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Match",
	author      = "rats4final",
	description = "Keeps versus scores on forced map changes and after a crash, restart chapter, return to lobby",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

ConVar g_cvKeepScores;
ConVar g_cvDelay;
ConVar g_cvRecoverMinutes;
ConVar g_cvGameMode;

// Scores and sides at the start of the chapter being played (campaign teams: 0 = A, 1 = B).
bool g_bHaveChapter;
int  g_iChapterScore[2];
bool g_bChapterFlipped;          // true = team B started this chapter as survivors
char g_sChapterMap[64];

// Steam ID -> campaign team (0/1), kept up to date while playing.
StringMap g_smCampaignTeam;

bool   g_bChapterHandled;        // this map's first half was looked at
bool   g_bRestorePending;
int    g_iRestoreTries;
Handle g_hForgetTimer;

// Coming back from a crash or restart.
char g_sStateFile[PLATFORM_MAX_PATH];
bool g_bRecovering;              // the notes above came from the file and the match isn't back yet
bool g_bRecoverMapChange;        // we are on the wrong map or game mode and still have to go back
bool g_bRecoverMapStarted;       // the countdown to go back is running
int  g_iSavedTime;               // when the file was last written (GetTime)
char g_sSavedMode[64];           // mp_gamemode being played
int  g_iPlaceUntil;              // returning players are put on their team until this time
bool g_bPlacePending[MAXPLAYERS + 1];
int  g_iTrackCount;

TopMenu g_hTopMenu;

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}

	return APLRes_Success;
}

public void OnPluginStart()
{
	LoadTranslations("common.phrases");
	LoadTranslations("lef_match.phrases");

	CreateConVar("lef_match_version", PLUGIN_VERSION, "Lefordianos Match version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvKeepScores = CreateConVar("lef_match_keep_scores", "1", "Keep the campaign scores when the map is changed by force inside the same campaign (1 = yes).", _, true, 0.0, true, 1.0);
	g_cvDelay      = CreateConVar("lef_match_delay", "3", "Seconds of warning before restarting the chapter or returning to the lobby.", _, true, 0.0, true, 15.0);
	g_cvRecoverMinutes = CreateConVar("lef_match_recover_minutes", "20", "After a crash or restart, bring the match back (map, scores, teams) if players return within this many minutes. 0 = never.", _, true, 0.0, true, 240.0);
	AutoExecConfig(true, "lef_match");

	g_cvGameMode = FindConVar("mp_gamemode");
	BuildPath(Path_SM, g_sStateFile, sizeof(g_sStateFile), STATE_FILE);

	RegAdminCmd("sm_restartchapter", Cmd_RestartChapter, ADMFLAG_CHANGEMAP, "Restart the chapter being played (versus scores are kept)");
	RegAdminCmd("sm_returntolobby", Cmd_ReturnToLobby, ADMFLAG_CHANGEMAP, "Send everyone back to the lobby");
	RegAdminCmd("sm_lobby", Cmd_ReturnToLobby, ADMFLAG_CHANGEMAP, "Send everyone back to the lobby");

	g_smCampaignTeam = new StringMap();

	// A server that just started has nobody in it. If the plugin is reloaded mid-game instead,
	// what's in the file is no better than what the game still knows: leave it alone.
	if (HumansExcept(0) == 0)
	{
		LoadState();
	}

	HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);

	TopMenu topmenu;
	if (LibraryExists("adminmenu") && (topmenu = GetAdminTopMenu()) != null)
	{
		OnAdminMenuReady(topmenu);
	}
}

public void OnLibraryRemoved(const char[] name)
{
	if (StrEqual(name, "adminmenu"))
	{
		g_hTopMenu = null;
	}
}

// ---------------------------------------------------------------------------
// Following the chapter
// ---------------------------------------------------------------------------

public void OnMapStart()
{
	g_bChapterHandled = false;
	g_bRestorePending = false;
	g_bRecoverMapStarted = false;
	CreateTimer(10.0, Timer_Track, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

	if (g_bRecovering)
	{
		char map[64], mode[64];
		GetCurrentMap(map, sizeof(map));
		g_cvGameMode.GetString(mode, sizeof(mode));
		g_bRecoverMapChange = !StrEqual(map, g_sChapterMap, false) || !StrEqual(mode, g_sSavedMode, false);
	}
}

void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	if (g_bChapterHandled || L4D_GetGameModeType() != GAMEMODE_VERSUS || GameRules_GetProp("m_bInSecondHalfOfRound") != 0)
	{
		return;
	}

	g_bChapterHandled = true;
	CreateTimer(1.0, Timer_ChapterStart, _, TIMER_FLAG_NO_MAPCHANGE);
}

Action Timer_ChapterStart(Handle timer)
{
	// Back from a crash but still on the map the server boots on: this isn't the match's chapter.
	// Touch nothing; the map is about to change (see RecoverOnJoin).
	if (g_bRecovering && g_bRecoverMapChange)
	{
		return Plugin_Stop;
	}

	char map[64];
	GetCurrentMap(map, sizeof(map));

	if (ScoresWereLost(map))
	{
		g_bRestorePending = true;
		g_iRestoreTries = 0;
		CreateTimer(1.0, Timer_Restore, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
	}
	else
	{
		if (g_bRecovering)
		{
			// Nothing to give back (0-0, or the campaign's first map), but the teams are still known.
			RenumberTeams(g_bChapterFlipped ? 1 : 0);
			RecoveryDone();
			CPrintToChatAll("%t %t", "Tag", "Teams Recovered");
		}

		NoteChapter(map);
	}

	return Plugin_Stop;
}

bool ScoresWereLost(const char[] map)
{
	if (!g_cvKeepScores.BoolValue || !g_bHaveChapter)
	{
		return false;
	}

	// There were points to lose, and now both teams are at 0: a forced map change.
	if (g_iChapterScore[0] == 0 && g_iChapterScore[1] == 0)
	{
		return false;
	}
	if (L4D2Direct_GetVSCampaignScore(0) != 0 || L4D2Direct_GetVSCampaignScore(1) != 0)
	{
		return false;
	}

	// Going back to the first map is a new campaign (the game's "Restart campaign" too).
	if (L4D_IsFirstMapInScenario())
	{
		return false;
	}

	return SameCampaign(g_sChapterMap, map);
}

bool SameCampaign(const char[] mapA, const char[] mapB)
{
	if (StrEqual(mapA, mapB, false))
	{
		return true;
	}

	if (GetFeatureStatus(FeatureType_Native, "LMM_FindMapIndexByName") != FeatureStatus_Available)
	{
		return false;
	}

	int missionA = -1, missionB = -1;
	if (LMM_FindMapIndexByName(LMM_GAMEMODE_VERSUS, missionA, mapA) == -1
		|| LMM_FindMapIndexByName(LMM_GAMEMODE_VERSUS, missionB, mapB) == -1)
	{
		return false;
	}

	return missionA != -1 && missionA == missionB;
}

void NoteChapter(const char[] map)
{
	g_bHaveChapter = true;
	g_iChapterScore[0] = L4D2Direct_GetVSCampaignScore(0);
	g_iChapterScore[1] = L4D2Direct_GetVSCampaignScore(1);
	g_bChapterFlipped = GameRules_GetProp("m_bAreTeamsFlipped") != 0;
	strcopy(g_sChapterMap, sizeof(g_sChapterMap), map);
	SaveState();
}

// Which players are on which campaign team, so we know who's who after a forced map change.
Action Timer_Track(Handle timer)
{
	if (!g_bRestorePending && !g_bRecovering && L4D_GetGameModeType() == GAMEMODE_VERSUS)
	{
		TrackTeams();

		// Keep the file fresh, so after a crash we know how long ago the match was alive.
		if (++g_iTrackCount % SAVE_EVERY == 0 && HumansExcept(0) > 0)
		{
			SaveState();
		}
	}

	return Plugin_Continue;
}

void TrackTeams()
{
	int survivorTeam = GameRules_GetProp("m_bAreTeamsFlipped") != 0 ? 1 : 0;
	char auth[32];

	for (int i = 1; i <= MaxClients; i++)
	{
		// g_bPlacePending: just back after a crash and about to be moved to their team; where the
		// game dropped them for now says nothing.
		if (!IsClientInGame(i) || IsFakeClient(i) || g_bPlacePending[i] || !GetClientAuthId(i, AuthId_Steam2, auth, sizeof(auth)))
		{
			continue;
		}

		switch (GetClientTeam(i))
		{
			case TEAM_SURVIVOR: g_smCampaignTeam.SetValue(auth, survivorTeam);
			case TEAM_INFECTED: g_smCampaignTeam.SetValue(auth, 1 - survivorTeam);
		}
	}
}

// ---------------------------------------------------------------------------
// Giving the points back
// ---------------------------------------------------------------------------

Action Timer_Restore(Handle timer)
{
	// Wait until nobody is still loading (or give up waiting), or survivors left the saferoom.
	if (++g_iRestoreTries < RESTORE_TRIES && AnyoneLoading() && !L4D_HasAnySurvivorLeftSafeArea())
	{
		return Plugin_Continue;
	}

	Restore();
	return Plugin_Stop;
}

bool AnyoneLoading()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientConnected(i) && !IsClientInGame(i) && !IsFakeClient(i))
		{
			return true;
		}
	}

	return false;
}

void Restore()
{
	// The team that started this chapter as survivors, and the other one.
	int firstSurvivors = g_bChapterFlipped ? 1 : 0;

	// Who came back on the wrong side? Count the people we know on each side.
	int right, wrong, team;
	char auth[32];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i) || !GetClientAuthId(i, AuthId_Steam2, auth, sizeof(auth))
			|| !g_smCampaignTeam.GetValue(auth, team))
		{
			continue;
		}

		int side = GetClientTeam(i);
		if (side != TEAM_SURVIVOR && side != TEAM_INFECTED)
		{
			continue;
		}
		if ((side == TEAM_SURVIVOR) == (team == firstSurvivors))
		{
			right++;
		}
		else
		{
			wrong++;
		}
	}

	bool swapped = wrong > right;
	if (swapped && CommandExists("sm_flipteams"))
	{
		ServerCommand("sm_flipteams");
		ServerExecute();
		swapped = false;
		CPrintToChatAll("%t %t", "Tag", "Teams Put Back");
	}

	// Points follow the people: the survivors now are the chapter's first survivors, unless
	// they came back swapped and couldn't be moved.
	int survivorScore = g_iChapterScore[swapped ? 1 - firstSurvivors : firstSurvivors];
	int infectedScore = g_iChapterScore[swapped ? firstSurvivors : 1 - firstSurvivors];
	SetScores(survivorScore, infectedScore);

	g_bRestorePending = false;

	// People who aren't back yet keep their team: the group now playing survivors is the game's
	// survivor team from here on.
	RenumberTeams(swapped ? 1 - firstSurvivors : firstSurvivors);
	bool recovered = g_bRecovering;
	if (recovered)
	{
		RecoveryDone();
	}

	char map[64];
	GetCurrentMap(map, sizeof(map));
	NoteChapter(map);
	TrackTeams();

	if (recovered)
	{
		LogMessage("Server restarted mid-match: match recovered on %s (survivors %d, infected %d)", map, survivorScore, infectedScore);
		CPrintToChatAll("%t %t", "Tag", "Scores Recovered", survivorScore, infectedScore);
	}
	else
	{
		LogMessage("Map changed by force inside the campaign: scores kept (survivors %d, infected %d)", survivorScore, infectedScore);
		CPrintToChatAll("%t %t", "Tag", "Scores Kept", survivorScore, infectedScore);
	}
}

/**
 * The notes say "campaign team 0 / 1" as the game numbered them before the map was changed by force
 * or the server restarted. The game numbers them again from scratch, so rewrite the notes in today's
 * numbers: the group that is on the survivor side right now is whatever the game calls the survivor
 * team right now.
 *
 * @param onSurvivorSide  Old number of the group that is playing survivors now.
 */
void RenumberTeams(int onSurvivorSide)
{
	int survivorTeam = GameRules_GetProp("m_bAreTeamsFlipped") != 0 ? 1 : 0;
	StringMapSnapshot keys = g_smCampaignTeam.Snapshot();
	char auth[32];
	int team;

	for (int i = 0; i < keys.Length; i++)
	{
		keys.GetKey(i, auth, sizeof(auth));
		if (g_smCampaignTeam.GetValue(auth, team))
		{
			g_smCampaignTeam.SetValue(auth, team == onSurvivorSide ? survivorTeam : 1 - survivorTeam);
		}
	}

	delete keys;
}

// Same places SetScores (competitive repo) writes, plus the Versus Director's own copy.
void SetScores(int survivorScore, int infectedScore)
{
	int survivorTeam = GameRules_GetProp("m_bAreTeamsFlipped") != 0 ? 1 : 0;
	int scores[2];
	scores[survivorTeam] = survivorScore;
	scores[1 - survivorTeam] = infectedScore;

	for (int t = 0; t < 2; t++)
	{
		L4D2Direct_SetVSCampaignScore(t, scores[t]);
		GameRules_SetProp("m_iCampaignScore", scores[t], _, t);
	}

	if (GetFeatureStatus(FeatureType_Native, "L4D2_SetVersusCampaignScores") == FeatureStatus_Available)
	{
		L4D2_SetVersusCampaignScores(scores);
	}
}

// ---------------------------------------------------------------------------
// Forgetting the match when everyone leaves (back to the lobby, end of the night)
// ---------------------------------------------------------------------------

public void OnClientPutInServer(int client)
{
	g_bPlacePending[client] = false;

	if (!IsFakeClient(client))
	{
		delete g_hForgetTimer;
		RecoverOnJoin(client);
	}
}

public void OnClientDisconnect(int client)
{
	g_bPlacePending[client] = false;

	if (IsFakeClient(client) || HumansExcept(client) > 0 || g_hForgetTimer != null)
	{
		return;
	}

	g_hForgetTimer = CreateTimer(FORGET_DELAY, Timer_Forget);
}

Action Timer_Forget(Handle timer)
{
	g_hForgetTimer = null;
	if (HumansExcept(0) == 0)
	{
		Forget();
	}

	return Plugin_Stop;
}

int HumansExcept(int skip)
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i != skip && IsClientConnected(i) && !IsFakeClient(i))
		{
			count++;
		}
	}

	return count;
}

void Forget()
{
	g_bHaveChapter = false;
	g_smCampaignTeam.Clear();

	g_bRecovering = false;
	g_bRecoverMapChange = false;
	g_iPlaceUntil = 0;
	if (FileExists(g_sStateFile))
	{
		DeleteFile(g_sStateFile);
	}
}

// ---------------------------------------------------------------------------
// Coming back from a crash or a restart
// ---------------------------------------------------------------------------

void SaveState()
{
	// While the match isn't back yet, the file is the only good copy: don't write over it.
	if (!g_bHaveChapter || g_bRecovering)
	{
		return;
	}

	KeyValues kv = new KeyValues("lef_match");
	char mode[64];
	g_cvGameMode.GetString(mode, sizeof(mode));

	kv.SetNum("time", GetTime());
	kv.SetString("map", g_sChapterMap);
	kv.SetString("mode", mode);
	kv.SetNum("score0", g_iChapterScore[0]);
	kv.SetNum("score1", g_iChapterScore[1]);
	kv.SetNum("flipped", g_bChapterFlipped ? 1 : 0);

	kv.JumpToKey("players", true);
	StringMapSnapshot keys = g_smCampaignTeam.Snapshot();
	char auth[32];
	int team;
	for (int i = 0; i < keys.Length; i++)
	{
		keys.GetKey(i, auth, sizeof(auth));
		if (g_smCampaignTeam.GetValue(auth, team))
		{
			kv.SetNum(auth, team);
		}
	}
	delete keys;

	kv.Rewind();
	kv.ExportToFile(g_sStateFile);
	delete kv;
}

void LoadState()
{
	if (!FileExists(g_sStateFile))
	{
		return;
	}

	KeyValues kv = new KeyValues("lef_match");
	if (!kv.ImportFromFile(g_sStateFile))
	{
		delete kv;
		DeleteFile(g_sStateFile);
		return;
	}

	g_iSavedTime = kv.GetNum("time");
	kv.GetString("map", g_sChapterMap, sizeof(g_sChapterMap));
	kv.GetString("mode", g_sSavedMode, sizeof(g_sSavedMode), "versus");
	g_iChapterScore[0] = kv.GetNum("score0");
	g_iChapterScore[1] = kv.GetNum("score1");
	g_bChapterFlipped = kv.GetNum("flipped") != 0;

	g_smCampaignTeam.Clear();
	if (kv.JumpToKey("players") && kv.GotoFirstSubKey(false))
	{
		char auth[32];
		do
		{
			kv.GetSectionName(auth, sizeof(auth));
			g_smCampaignTeam.SetValue(auth, kv.GetNum(NULL_STRING) != 0 ? 1 : 0);
		}
		while (kv.GotoNextKey(false));
	}
	delete kv;

	if (g_sChapterMap[0] == '\0' || !IsMapValid(g_sChapterMap))
	{
		Forget();
		return;
	}

	g_bHaveChapter = true;
	g_bRecovering = true;
	LogMessage("Found a match in progress from before the restart (%s, %s, %d-%d): waiting for players", g_sChapterMap, g_sSavedMode, g_iChapterScore[0], g_iChapterScore[1]);
}

// An empty server doesn't run timers, so everything waits for the first player to arrive.
void RecoverOnJoin(int client)
{
	if (g_bRecovering)
	{
		int minutes = g_cvRecoverMinutes.IntValue;
		if (minutes <= 0 || GetTime() - g_iSavedTime > minutes * 60)
		{
			LogMessage("The match from before the restart is too old (or lef_match_recover_minutes is 0): starting fresh");
			Forget();
			return;
		}

		if (g_bRecoverMapChange)
		{
			if (!g_bRecoverMapStarted)
			{
				g_bRecoverMapStarted = true;
				CreateTimer(RECOVER_WARN, Timer_RecoverWarn, _, TIMER_FLAG_NO_MAPCHANGE);
			}
			return;
		}
	}
	else if (GetTime() > g_iPlaceUntil)
	{
		return;
	}

	g_bPlacePending[client] = true;
	CreateTimer(PLACE_DELAY, Timer_Place, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

Action Timer_RecoverWarn(Handle timer)
{
	CPrintToChatAll("%t %t", "Tag", "Recover Map", g_sChapterMap, RoundToNearest(RECOVER_GO));
	CreateTimer(RECOVER_GO, Timer_RecoverMap, _, TIMER_FLAG_NO_MAPCHANGE);
	return Plugin_Stop;
}

Action Timer_RecoverMap(Handle timer)
{
	if (!g_bRecovering || !g_bRecoverMapChange)
	{
		return Plugin_Stop;
	}

	g_cvGameMode.SetString(g_sSavedMode);
	LogMessage("Server restarted mid-match: going back to %s (%s)", g_sChapterMap, g_sSavedMode);
	ForceChangeLevel(g_sChapterMap, "lef_match: back to the match after a restart");
	return Plugin_Stop;
}

void RecoveryDone()
{
	g_bRecovering = false;
	g_bRecoverMapChange = false;
	g_iPlaceUntil = GetTime() + PLACE_WINDOW;
}

// The side a campaign team is playing right now.
int SideOfTeam(int team)
{
	// Until the match is back, the notes still use the old numbers: the chapter's first survivors.
	int survivorTeam = (g_bRecovering || g_bRestorePending)
		? (g_bChapterFlipped ? 1 : 0)
		: (GameRules_GetProp("m_bAreTeamsFlipped") != 0 ? 1 : 0);

	return team == survivorTeam ? TEAM_SURVIVOR : TEAM_INFECTED;
}

Action Timer_Place(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (client == 0)
	{
		return Plugin_Stop;
	}

	g_bPlacePending[client] = false;

	char auth[32];
	int team;
	if (!IsClientInGame(client) || L4D_GetGameModeType() != GAMEMODE_VERSUS
		|| !GetClientAuthId(client, AuthId_Steam2, auth, sizeof(auth)) || !g_smCampaignTeam.GetValue(auth, team))
	{
		return Plugin_Stop;
	}

	int side = SideOfTeam(team);
	if (GetClientTeam(client) == side || !CommandExists("sm_moveplayer"))
	{
		return Plugin_Stop;
	}

	// lef_teams_panel does the moving (free seat, survivor bot to take over...). If the team is
	// full it leaves the player where they are.
	ServerCommand("sm_moveplayer #%d %s", userid, side == TEAM_SURVIVOR ? "surv" : "inf");
	return Plugin_Stop;
}

// ---------------------------------------------------------------------------
// Restart chapter / return to lobby
// ---------------------------------------------------------------------------

Action Cmd_RestartChapter(int client, int args)
{
	RestartChapter(client);
	return Plugin_Handled;
}

Action Cmd_ReturnToLobby(int client, int args)
{
	ReturnToLobby(client);
	return Plugin_Handled;
}

void RestartChapter(int admin)
{
	TrackTeams();
	LogAction(admin, -1, "\"%L\" restarted the chapter", admin);
	CPrintToChatAll("%t %t", "Tag", "Restart Soon", AdminName(admin), g_cvDelay.IntValue);
	CreateTimer(g_cvDelay.FloatValue, Timer_RestartChapter, _, TIMER_FLAG_NO_MAPCHANGE);
}

Action Timer_RestartChapter(Handle timer)
{
	char map[64];
	GetCurrentMap(map, sizeof(map));
	L4D_RestartScenarioFromVote(map);
	return Plugin_Stop;
}

void ReturnToLobby(int admin)
{
	if (GetUserMessageId("DisconnectToLobby") == INVALID_MESSAGE_ID)
	{
		CReplyToCommand(admin, "%t %t", "Tag", "No Lobby Message");
		return;
	}

	LogAction(admin, -1, "\"%L\" sent everyone back to the lobby", admin);
	CPrintToChatAll("%t %t", "Tag", "Lobby Soon", AdminName(admin), g_cvDelay.IntValue);
	CreateTimer(g_cvDelay.FloatValue, Timer_ReturnToLobby, _, TIMER_FLAG_NO_MAPCHANGE);
}

Action Timer_ReturnToLobby(Handle timer)
{
	Forget();

	// lef_campaigns turns the end-of-campaign lobby into the next campaign; tell it this one is wanted.
	if (CommandExists("lef_campaigns_allow_lobby"))
	{
		ServerCommand("lef_campaigns_allow_lobby");
		ServerExecute();
	}

	// What the game does when its "Return to lobby" vote passes (Director::FinishScenarioExit).
	Handle msg = StartMessageAll("DisconnectToLobby", USERMSG_RELIABLE);
	if (msg != null)
	{
		EndMessage();
	}

	return Plugin_Stop;
}

char[] AdminName(int admin)
{
	char name[MAX_NAME_LENGTH] = "Console";
	if (admin > 0 && IsClientInGame(admin))
	{
		GetClientName(admin, name, sizeof(name));
	}
	return name;
}

// ---------------------------------------------------------------------------
// Admin menu: Server Commands
// ---------------------------------------------------------------------------

public void OnAdminMenuReady(Handle aTopMenu)
{
	TopMenu topmenu = TopMenu.FromHandle(aTopMenu);
	if (topmenu == g_hTopMenu)
	{
		return;
	}

	g_hTopMenu = topmenu;

	TopMenuObject category = g_hTopMenu.FindCategory(ADMINMENU_SERVERCOMMANDS);
	if (category == INVALID_TOPMENUOBJECT)
	{
		return;
	}

	g_hTopMenu.AddItem("lef_match_restart", AdminItem_Handler, category, "sm_restartchapter", ADMFLAG_CHANGEMAP, "restart");
	g_hTopMenu.AddItem("lef_match_lobby", AdminItem_Handler, category, "sm_returntolobby", ADMFLAG_CHANGEMAP, "lobby");
}

void AdminItem_Handler(TopMenu topmenu, TopMenuAction action, TopMenuObject object_id, int param, char[] buffer, int maxlength)
{
	char info[16];
	topmenu.GetInfoString(object_id, info, sizeof(info));

	if (action == TopMenuAction_DisplayOption)
	{
		FormatEx(buffer, maxlength, "%T", StrEqual(info, "restart") ? "Menu Restart" : "Menu Lobby", param);
	}
	else if (action == TopMenuAction_SelectOption)
	{
		ShowConfirm(param, info);
	}
}

void ShowConfirm(int client, const char[] what)
{
	Menu menu = new Menu(Confirm_Handler);
	menu.SetTitle("%T", StrEqual(what, "restart") ? "Confirm Restart" : "Confirm Lobby", client);

	char text[64];
	FormatEx(text, sizeof(text), "%T", "Yes", client);
	menu.AddItem(what, text);
	FormatEx(text, sizeof(text), "%T", "No", client);
	menu.AddItem("", text);

	menu.ExitBackButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

int Confirm_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_Select)
	{
		char info[16];
		menu.GetItem(param2, info, sizeof(info));

		if (StrEqual(info, "restart"))
		{
			RestartChapter(param1);
		}
		else if (StrEqual(info, "lobby"))
		{
			ReturnToLobby(param1);
		}
		else if (g_hTopMenu != null)
		{
			g_hTopMenu.Display(param1, TopMenuPosition_LastCategory);
		}
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack && g_hTopMenu != null)
	{
		g_hTopMenu.Display(param1, TopMenuPosition_LastCategory);
	}
	else if (action == MenuAction_End)
	{
		delete menu;
	}

	return 0;
}
