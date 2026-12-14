/**
 * Lefordianos Crash Slots
 *
 * When a regular's game crashes (or Steam drops them: "No Steam logon"), their spot on the server is
 * kept for a few minutes. Regulars are the players in configs/lef_roster.cfg and the admins. If someone else joins meanwhile and would take the last free spot, they
 * are turned away with a message, so the player who crashed can always come back. Someone who
 * leaves on purpose ("Disconnect by user.") or is kicked keeps nothing.
 *
 * Idea and the list of crash reasons from steeg's Crash Reserved Slots (crash_slots). Ours counts
 * the slots without l4dtoolz's sv_maxplayers (it stays -1 on a server started with -maxplayers),
 * is in Spanish and English, and never shows a SteamID to players.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <colors>
#include <lef_roster>

#define PLUGIN_VERSION "1.1.0"
#define AUTH_LENGTH 64

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Crash Slots",
	author      = "rats4final (idea: steeg's Crash Reserved Slots)",
	description = "Keeps a crashed regular's spot for a few minutes",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

enum struct Hold
{
	int expires;                 // GetTime() when the spot is let go
	char name[MAX_NAME_LENGTH];
}

ConVar g_cvMinutes, g_cvSlots, g_cvRegularsOnly, g_cvMaxPlayers;

// Our regulars' SteamIDs (normalized) from configs/lef_roster.cfg, read again on every map start.
StringMap g_smRoster;

// SteamID -> Hold. Expired holds are removed when they are looked at: an empty server doesn't
// tick, so a timer could never be trusted to let a spot go.
StringMap g_smHolds;

// SteamIDs saved when each player is authorized: after "No Steam logon" the game no longer
// gives the real one at disconnect.
char g_sAuth[MAXPLAYERS + 1][AUTH_LENGTH];
bool g_bReturned[MAXPLAYERS + 1];
// Decided when they're authorized: at disconnect their SteamID may be gone.
bool g_bRegular[MAXPLAYERS + 1];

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
	CreateConVar("lef_crash_slots_version", PLUGIN_VERSION, "Lefordianos Crash Slots version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvMinutes = CreateConVar("lef_crashslots_minutes", "5", "Minutes a crashed player's spot is kept. 0 = off.", _, true, 0.0, true, 30.0);
	g_cvRegularsOnly = CreateConVar("lef_crashslots_regulars_only", "1", "1 = only our regulars get a kept spot (configs/lef_roster.cfg and admins.cfg). 0 = everyone.", _, true, 0.0, true, 1.0);
	g_cvSlots   = CreateConVar("lef_crashslots_slots", "0", "Player spots on the server. 0 = ask the game (sv_maxplayers if l4dtoolz sets it, else the game's own limit).", _, true, 0.0, true, 32.0);
	AutoExecConfig(true, "lef_crash_slots");
	LoadTranslations("lef_crash_slots.phrases");

	g_smHolds = new StringMap();
	g_smRoster = new StringMap();
	LoadRoster();
	HookEvent("player_disconnect", Event_PlayerDisconnect, EventHookMode_Pre);
	RegAdminCmd("sm_crashslots", Cmd_Slots, ADMFLAG_GENERIC, "List the spots kept for players who crashed. sm_crashslots clear: let them all go.");
	RegAdminCmd("sm_lugares", Cmd_Slots, ADMFLAG_GENERIC, "Lista los lugares guardados. sm_lugares clear: los libera.");

	// Loaded mid-game: save the SteamIDs of the players already here.
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientConnected(i) && !IsFakeClient(i) && IsClientAuthorized(i))
		{
			GetClientAuthId(i, AuthId_Steam2, g_sAuth[i], sizeof(g_sAuth[]), false);
			g_bRegular[i] = IsRegular(i, g_sAuth[i]);
		}
	}
}

public void OnAllPluginsLoaded()
{
	// l4dtoolz's limit, when it has one. Looked up here so the load order doesn't matter.
	g_cvMaxPlayers = FindConVar("sv_maxplayers");
}

public void OnMapStart()
{
	LoadRoster(); // Edits to the roster count from the next map, no command needed.

	// Once per server start: how many spots it counts, so a wrong guess shows in the log.
	static bool logged;
	if (!logged)
	{
		logged = true;
		LogMessage("Server spots: %d (lef_crashslots_slots %d, sv_maxplayers %d, game limit %d). Regulars in the roster: %d.",
			TotalSlots(), g_cvSlots.IntValue, g_cvMaxPlayers != null ? g_cvMaxPlayers.IntValue : -1, GetMaxHumanPlayers(),
			g_smRoster.Size);
	}
}

public void OnClientConnected(int client)
{
	g_sAuth[client][0] = '\0';
	g_bReturned[client] = false;
	g_bRegular[client] = false;
}

public void OnClientAuthorized(int client, const char[] auth)
{
	if (IsFakeClient(client) || g_cvMinutes.IntValue <= 0)
	{
		return;
	}
	strcopy(g_sAuth[client], sizeof(g_sAuth[]), auth);
	g_bRegular[client] = IsRegular(client, auth);

	int holds = ActiveHolds();
	if (holds == 0)
	{
		return;
	}

	// The player who crashed is back: their spot was waiting for them.
	if (g_smHolds.Remove(auth))
	{
		g_bReturned[client] = true;
		return;
	}

	// Anyone else gets in only if a spot is left after the kept ones.
	if (CountHumans() > TotalSlots() - holds)
	{
		LogMessage("Turned away %L: %d spot(s) kept for players who crashed.", client, holds);
		KickClient(client, "%T", "Kick Full", LANG_SERVER, holds);
	}
}

public void OnClientPostAdminCheck(int client)
{
	if (g_bReturned[client])
	{
		g_bReturned[client] = false;
		CPrintToChatAll("%t", "Returned", client);
	}
}

void Event_PlayerDisconnect(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client < 1 || client > MaxClients || event.GetInt("bot") || IsFakeClient(client))
	{
		return;
	}

	char auth[AUTH_LENGTH];
	strcopy(auth, sizeof(auth), g_sAuth[client]);
	g_sAuth[client][0] = '\0';
	bool regular = g_bRegular[client];
	g_bRegular[client] = false;

	int minutes = g_cvMinutes.IntValue;
	char reason[128];
	event.GetString("reason", reason, sizeof(reason));
	if (minutes <= 0 || !IsCrash(reason) || (g_cvRegularsOnly.BoolValue && !regular))
	{
		return;
	}

	if (auth[0] == '\0' || !IsRealAuth(auth))
	{
		event.GetString("networkid", auth, sizeof(auth));
		if (!IsRealAuth(auth))
		{
			return; // Crashed before Steam said who they are: nothing to keep a spot for.
		}
	}

	Hold hold;
	hold.expires = GetTime() + minutes * 60;
	event.GetString("name", hold.name, sizeof(hold.name));
	g_smHolds.SetArray(auth, hold, sizeof(hold));

	CPrintToChatAll("%t", "Held", hold.name, minutes);
}

// The game's reasons when a player didn't choose to leave: their game crashed or froze (the
// server stops hearing from it: "timed out"), Steam dropped them, or the game closed and Steam
// cancelled their ticket. "Kicked by Console : CBaseEntity::InputKill()" is a map script removing
// a player by mistake. These are the engine's own words, in English on every server.
bool IsCrash(const char[] reason)
{
	return StrEqual(reason, "No Steam logon")
		|| StrContains(reason, "timed out") != -1
		|| StrContains(reason, "auth ticket has been canceled") != -1
		|| StrContains(reason, "InputKill") != -1;
}

// A regular: listed in the roster (by any SteamID format) or an admin in admins.cfg. Admin rights
// aren't given yet at authorization, so admins.cfg is asked directly.
bool IsRegular(int client, const char[] auth)
{
	return LefRoster_HasClient(g_smRoster, client) || FindAdminByIdentity(AUTHMETHOD_STEAM, auth) != INVALID_ADMIN_ID;
}

void LoadRoster()
{
	g_smRoster.Clear();

	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), LEF_ROSTER_FILE);
	KeyValues kv = new KeyValues("Roster");
	if (FileExists(path) && kv.ImportFromFile(path) && kv.GotoFirstSubKey())
	{
		char id[64];
		do
		{
			kv.GetSectionName(id, sizeof(id));
			LefRoster_Normalize(id);
			g_smRoster.SetValue(id, true);
		}
		while (kv.GotoNextKey());
	}
	delete kv;
}

bool IsRealAuth(const char[] auth)
{
	return strncmp(auth, "STEAM_", 6) == 0 && StrContains(auth, "STEAM_ID_") != 0;
}

int CountHumans()
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientConnected(i) && !IsFakeClient(i))
		{
			count++; // Players still loading count too: they already have their spot.
		}
	}
	return count;
}

int TotalSlots()
{
	int slots = g_cvSlots.IntValue;
	if (slots <= 0 && g_cvMaxPlayers != null)
	{
		slots = g_cvMaxPlayers.IntValue; // -1 when l4dtoolz doesn't set a limit
	}
	if (slots <= 0)
	{
		slots = GetMaxHumanPlayers();
	}
	return slots;
}

// Drops the holds whose time ran out and returns how many are left.
int ActiveHolds()
{
	if (g_smHolds.Size == 0)
	{
		return 0;
	}

	StringMapSnapshot snap = g_smHolds.Snapshot();
	int now = GetTime();
	char auth[AUTH_LENGTH];
	Hold hold;
	for (int i = 0; i < snap.Length; i++)
	{
		snap.GetKey(i, auth, sizeof(auth));
		if (g_smHolds.GetArray(auth, hold, sizeof(hold)) && hold.expires <= now)
		{
			g_smHolds.Remove(auth);
		}
	}
	delete snap;
	return g_smHolds.Size;
}

Action Cmd_Slots(int client, int args)
{
	char arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (StrEqual(arg, "clear", false))
	{
		g_smHolds.Clear();
		CReplyToCommand(client, "%t", "Cleared");
		return Plugin_Handled;
	}

	int holds = ActiveHolds();
	CReplyToCommand(client, "%t", "List Header", holds, TotalSlots(), CountHumans());

	StringMapSnapshot snap = g_smHolds.Snapshot();
	int now = GetTime();
	char auth[AUTH_LENGTH];
	Hold hold;
	for (int i = 0; i < snap.Length; i++)
	{
		snap.GetKey(i, auth, sizeof(auth));
		if (g_smHolds.GetArray(auth, hold, sizeof(hold)))
		{
			CReplyToCommand(client, "%t", "List Item", hold.name, (hold.expires - now + 59) / 60);
		}
	}
	delete snap;
	return Plugin_Handled;
}
