/**
 * Lefordianos Tank Help
 *
 * Makes passing the tank something every player notices, randoms included:
 *
 *  - !pedirtank (also !quierotank, !wanttank): an infected player asks for the tank. Whoever has it
 *    gets a menu "who do you give it to?" with a big message in the middle of the screen and a sound.
 *    If nobody has the tank yet, they're asked as soon as they get it. The fair order in which
 *    l4d_tank_control_eq hands out tanks doesn't change: the tank player decides.
 *  - When the tank is passed (Harry Potter's l4d_tank_pass), the new tank gets "YOU ARE THE TANK NOW"
 *    in big letters, a sound, and how many control bars they have.
 *  - Control bars: l4d_tank_control_eq refills a human tank's control meter once; when it runs out
 *    again the tank goes to the AI. Randoms don't know, so the tank gets a big warning when the bar is
 *    almost empty, and "LAST bar" when it was refilled.
 *
 * The pass itself is done by l4d_tank_pass (sm_forcepass); this plugin only asks and tells.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <colors>

#define PLUGIN_VERSION "1.1.0"

#define TEAM_INFECTED 3
#define ZC_TANK       8

#define SOUND_NOTICE "ui/littlereward.wav"
#define SOUND_WARN   "ui/beep_error01.wav"

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Tank Help",
	author      = "rats4final",
	description = "!pedirtank, big notices when the tank is passed, warnings when the control bar runs out",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

ConVar
	g_cvRequest,
	g_cvAskTime,
	g_cvWarn,
	g_cvNotify,
	g_cvNextWarn,
	g_cvBossBuffer;

bool g_bNextWarned;                // "you'll be the tank soon" shown this round

// l4d_tank_control_eq: who gets the next tank.
native int GetTankSelection();

bool g_bWants[MAXPLAYERS + 1];     // asked for the tank (until a tank dies, is passed or the round ends)

// Per human tank, followed every half second.
bool g_bTracked[MAXPLAYERS + 1];
bool g_bRefilled[MAXPLAYERS + 1];  // already on the last control bar
bool g_bWarned[MAXPLAYERS + 1];    // low-bar warning shown for this drop
int  g_iLastPassed[MAXPLAYERS + 1];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}
	MarkNativeAsOptional("GetTankSelection");   // l4d_tank_control_eq, for the next-tank heads-up
	return APLRes_Success;
}

public void OnPluginStart()
{
	LoadTranslations("lef_tank_help.phrases");

	CreateConVar("lef_tank_help_version", PLUGIN_VERSION, "Lefordianos Tank Help version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvRequest = CreateConVar("lef_tankhelp_request", "1", "Allow !pedirtank: infected players ask the tank player for the tank. 0 = off.", _, true, 0.0, true, 1.0);
	g_cvAskTime = CreateConVar("lef_tankhelp_ask_time", "20", "Seconds the tank player has to answer a !pedirtank menu.", _, true, 5.0, true, 60.0);
	g_cvWarn    = CreateConVar("lef_tankhelp_warn", "25", "Warn the tank in big letters when the control bar drops to this percent. 0 = off.", _, true, 0.0, true, 90.0);
	g_cvNextWarn = CreateConVar("lef_tankhelp_next_warn", "5", "Tell the infected player who gets the next tank, in big letters, when the survivors are this many percent from the tank's spot. 0 = off.", _, true, 0.0, true, 50.0);
	g_cvNotify  = CreateConVar("lef_tankhelp_notify", "1", "Big notice and sound for the new tank when the tank is passed, and when the bar is refilled. 0 = off.", _, true, 0.0, true, 1.0);
	AutoExecConfig(true, "lef_tank_help");

	RegConsoleCmd("sm_pedirtank", Cmd_Request, "Ask the tank player for the tank (infected only)");
	RegConsoleCmd("sm_quierotank", Cmd_Request, "Ask the tank player for the tank (infected only)");
	RegConsoleCmd("sm_wanttank", Cmd_Request, "Ask the tank player for the tank (infected only)");

	HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
	HookEvent("player_team", Event_PlayerTeam);
	HookEvent("player_death", Event_PlayerDeath);
}

public void OnMapStart()
{
	PrecacheSound(SOUND_NOTICE);
	PrecacheSound(SOUND_WARN);
	CreateTimer(0.5, Timer_Check, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public void OnClientDisconnect(int client)
{
	g_bWants[client] = false;
	ForgetTank(client);
}

public void OnAllPluginsLoaded()
{
	g_cvBossBuffer = FindConVar("versus_boss_buffer");
}

void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	g_bNextWarned = false;
	for (int i = 1; i <= MaxClients; i++)
	{
		g_bWants[i] = false;
		ForgetTank(i);
	}
}

void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client > 0)
	{
		g_bWants[client] = false;
	}
}

// A dead tank ends every request: the next tank starts fresh.
void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client > 0 && IsClientInGame(client) && GetClientTeam(client) == TEAM_INFECTED && GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK)
	{
		ClearWants();
	}
}

// ---------------------------------------------------------------------------
// !pedirtank
// ---------------------------------------------------------------------------

Action Cmd_Request(int client, int args)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[Tank] In-game only.");
		return Plugin_Handled;
	}
	if (!g_cvRequest.BoolValue)
	{
		CPrintToChat(client, "%T", "Request Off", client);
		return Plugin_Handled;
	}
	if (GetClientTeam(client) != TEAM_INFECTED)
	{
		CPrintToChat(client, "%T", "Only Infected", client);
		return Plugin_Handled;
	}
	if (IsHumanTank(client))
	{
		CPrintToChat(client, "%T", "Already Tank", client);
		return Plugin_Handled;
	}

	int holder = FindHumanTank();
	if (holder == 0 && AnyTankAlive())
	{
		CPrintToChat(client, "%T", "Tank Is Bot", client);
		return Plugin_Handled;
	}
	if (g_bWants[client])
	{
		CPrintToChat(client, "%T", "Already Asked", client);
		return Plugin_Handled;
	}

	g_bWants[client] = true;

	char name[MAX_NAME_LENGTH];
	GetClientName(client, name, sizeof(name));
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) == TEAM_INFECTED)
		{
			CPrintToChat(i, "%T", "Asked Team", i, name);
		}
	}

	if (holder != 0)
	{
		AskHolder(holder);
	}
	else
	{
		CPrintToChat(client, "%T", "Asked Wait", client);
	}

	return Plugin_Handled;
}

// The tank player picks who gets it, or keeps it.
void AskHolder(int holder)
{
	Menu menu = new Menu(AskMenu_Handler);
	char text[128], info[16], name[MAX_NAME_LENGTH], first[MAX_NAME_LENGTH];
	int count;

	FormatEx(text, sizeof(text), "%T", "Menu Title", holder);
	menu.SetTitle(text);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!g_bWants[i] || i == holder || !IsClientInGame(i) || IsFakeClient(i) || GetClientTeam(i) != TEAM_INFECTED)
		{
			continue;
		}
		GetClientName(i, name, sizeof(name));
		IntToString(GetClientUserId(i), info, sizeof(info));
		menu.AddItem(info, name);
		if (count++ == 0)
		{
			strcopy(first, sizeof(first), name);
		}
	}

	if (count == 0)
	{
		delete menu;
		return;
	}

	FormatEx(text, sizeof(text), "%T", "Menu Keep", holder);
	menu.AddItem("keep", text);
	menu.ExitButton = false;
	menu.Display(holder, g_cvAskTime.IntValue);

	if (count == 1)
	{
		PrintCenterText(holder, "%T", "Center Asked One", holder, first);
	}
	else
	{
		PrintCenterText(holder, "%T", "Center Asked Many", holder, count);
	}
	EmitSoundToClient(holder, SOUND_NOTICE);
}

int AskMenu_Handler(Menu menu, MenuAction action, int holder, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Select)
	{
		char info[16], holderName[MAX_NAME_LENGTH];
		menu.GetItem(param2, info, sizeof(info));
		GetClientName(holder, holderName, sizeof(holderName));

		if (StrEqual(info, "keep"))
		{
			TellWanters("Kept", holderName);
			ClearWants();
			return 0;
		}

		int target = GetClientOfUserId(StringToInt(info));
		if (target == 0 || !IsClientInGame(target) || GetClientTeam(target) != TEAM_INFECTED || !IsHumanTank(holder))
		{
			CPrintToChat(holder, "%T", "Player Gone", holder);
			return 0;
		}

		ClearWants();
		ServerCommand("sm_forcepass #%d", GetClientUserId(target));   // l4d_tank_pass does the pass

		DataPack pack;
		CreateDataTimer(0.5, Timer_CheckPass, pack, TIMER_FLAG_NO_MAPCHANGE);
		pack.WriteCell(GetClientUserId(target));
	}
	else if (action == MenuAction_Cancel && param2 != MenuCancel_Disconnected)
	{
		// Timed out, or another menu took its place.
		char holderName[MAX_NAME_LENGTH];
		GetClientName(holder, holderName, sizeof(holderName));
		TellWanters("No Answer", holderName);
		ClearWants();
	}

	return 0;
}

Action Timer_CheckPass(Handle timer, DataPack pack)
{
	pack.Reset();
	int target = GetClientOfUserId(pack.ReadCell());
	if (target != 0 && IsClientInGame(target) && !IsHumanTank(target))
	{
		CPrintToChat(target, "%T", "Pass Failed", target);
	}
	return Plugin_Stop;
}

void TellWanters(const char[] phrase, const char[] holderName)
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (g_bWants[i] && IsClientInGame(i) && !IsFakeClient(i))
		{
			CPrintToChat(i, "%T", phrase, i, holderName);
		}
	}
}

void ClearWants()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		g_bWants[i] = false;
	}
}

bool AnyWants()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (g_bWants[i])
		{
			return true;
		}
	}
	return false;
}

// ---------------------------------------------------------------------------
// The tank was passed (forward from Harry Potter's l4d_tank_pass)
// ---------------------------------------------------------------------------

public void TP_OnTankPass(int tank, int target)
{
	ClearWants();

	if (target <= 0 || target > MaxClients)
	{
		return;
	}

	// The new tank keeps the bars the old one had left (our l4d_tank_pass copy keeps the game's count).
	bool refilled = tank > 0 && tank <= MaxClients && g_bRefilled[tank];
	ForgetTank(tank);
	g_bTracked[target]    = true;
	g_bRefilled[target]   = refilled;
	g_bWarned[target]     = false;
	g_iLastPassed[target] = L4D2Direct_GetTankPassedCount();

	DataPack pack = new DataPack();
	pack.WriteCell(GetClientUserId(target));
	pack.WriteCell(tank > 0 && tank <= MaxClients && IsClientInGame(tank) ? GetClientUserId(tank) : 0);
	RequestFrame(Frame_PassNotice, pack);
}

void Frame_PassNotice(DataPack pack)
{
	pack.Reset();
	int target = GetClientOfUserId(pack.ReadCell());
	int tank   = GetClientOfUserId(pack.ReadCell());
	delete pack;

	if (target == 0 || !IsClientInGame(target) || IsFakeClient(target) || !g_cvNotify.BoolValue)
	{
		return;
	}

	char from[MAX_NAME_LENGTH];
	if (tank != 0)
	{
		GetClientName(tank, from, sizeof(from));
	}
	else
	{
		strcopy(from, sizeof(from), "?");
	}

	PrintCenterText(target, "%T", "Center You Are Tank", target);
	PrintHintText(target, "%T", "Hint You Are Tank", target);
	CPrintToChat(target, "%T", g_bRefilled[target] ? "Pass Last Bar" : "Pass Two Bars", target, from);
	EmitSoundToClient(target, SOUND_NOTICE);
}

// ---------------------------------------------------------------------------
// Control bar: low warning and "last bar" after the refill
// ---------------------------------------------------------------------------

Action Timer_Check(Handle timer)
{
	CheckNextTank();
	int passed = L4D2Direct_GetTankPassedCount();
	int warnAt = g_cvWarn.IntValue;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsHumanTank(i))
		{
			ForgetTank(i);
			continue;
		}

		if (!g_bTracked[i])
		{
			// A new human tank (spawned, or took it from the AI). Ask for anyone who wants it.
			g_bTracked[i]    = true;
			g_bRefilled[i]   = false;
			g_bWarned[i]     = false;
			g_iLastPassed[i] = passed;
			if (AnyWants())
			{
				// After l4d_tank_pass's own spawn menu, so ours stays on screen.
				CreateTimer(1.0, Timer_AskHolder, GetClientUserId(i), TIMER_FLAG_NO_MAPCHANGE);
			}
			continue;
		}

		// l4d_tank_control_eq refills the meter and adds one to the game's pass count.
		if (passed > g_iLastPassed[i])
		{
			g_bRefilled[i] = true;
			g_bWarned[i]   = false;
			if (g_cvNotify.BoolValue)
			{
				PrintCenterText(i, "%T", "Center Refilled", i);
				CPrintToChat(i, "%T", "Chat Refilled", i);
				EmitSoundToClient(i, SOUND_WARN);
			}
		}
		g_iLastPassed[i] = passed;

		if (warnAt <= 0)
		{
			continue;
		}

		int meter = 100 - GetEntProp(i, Prop_Send, "m_frustration");
		if (meter <= warnAt && !g_bWarned[i])
		{
			g_bWarned[i] = true;
			PrintCenterText(i, "%T", g_bRefilled[i] ? "Center Low Last" : "Center Low", i);
			EmitSoundToClient(i, SOUND_WARN);
		}
		else if (meter >= warnAt + 25)
		{
			g_bWarned[i] = false;   // hit a survivor: warn again on the next drop
		}
	}

	return Plugin_Continue;
}

Action Timer_AskHolder(Handle timer, int userid)
{
	int holder = GetClientOfUserId(userid);
	if (holder != 0 && IsHumanTank(holder) && AnyWants())
	{
		AskHolder(holder);
	}
	return Plugin_Stop;
}

void ForgetTank(int client)
{
	if (client <= 0 || client > MaxClients)
	{
		return;
	}
	g_bTracked[client]    = false;
	g_bRefilled[client]   = false;
	g_bWarned[client]     = false;
	g_iLastPassed[client] = 0;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

bool IsHumanTank(int client)
{
	return client > 0 && client <= MaxClients && IsClientInGame(client) && !IsFakeClient(client)
		&& GetClientTeam(client) == TEAM_INFECTED && IsPlayerAlive(client)
		&& GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK && !L4D_IsPlayerGhost(client);
}

int FindHumanTank()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsHumanTank(i))
		{
			return i;
		}
	}
	return 0;
}

bool AnyTankAlive()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_INFECTED && IsPlayerAlive(i) && GetEntProp(i, Prop_Send, "m_zombieClass") == ZC_TANK)
		{
			return true;
		}
	}
	return false;
}

// "You'll be the tank soon": the queued player hears it when the survivors near the tank's spot,
// measured like lef_boss_spawns' own warning (furthest survivor + versus_boss_buffer).
void CheckNextTank()
{
	float warn = g_cvNextWarn.FloatValue / 100.0;
	if (g_bNextWarned || warn <= 0.0 || !L4D_IsVersusMode() || !L4D_HasAnySurvivorLeftSafeArea() || AnyTankAlive()
		|| GetFeatureStatus(FeatureType_Native, "GetTankSelection") != FeatureStatus_Available)
	{
		return;
	}
	int half = GameRules_GetProp("m_bInSecondHalfOfRound") != 0 ? 1 : 0;
	float maxFlow = L4D2Direct_GetMapMaxFlowDistance();
	if (!L4D2Direct_GetVSTankToSpawnThisRound(half) || maxFlow <= 0.0)
	{
		return;
	}
	float tank     = L4D2Direct_GetVSTankFlowPercent(half);
	float progress = (L4D2_GetFurthestSurvivorFlow() + (g_cvBossBuffer != null ? g_cvBossBuffer.FloatValue : 0.0)) / maxFlow;
	if (tank - progress > warn)
	{
		return;
	}
	g_bNextWarned = true;

	int next = GetTankSelection();
	if (next <= 0 || next > MaxClients || !IsClientInGame(next) || IsFakeClient(next) || GetClientTeam(next) != TEAM_INFECTED)
	{
		return;
	}
	PrintCenterText(next, "%T", "Center Next Tank", next);
	CPrintToChat(next, "%T", "Chat Next Tank", next);
	EmitSoundToClient(next, SOUND_NOTICE);
}
