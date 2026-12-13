#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <colors>

#define PLUGIN_VERSION   "1.0"
#define CVAR_FLAGS FCVAR_NOTIFY

public Plugin myinfo =
{
	name        = "[L4D & L4D2] Who Vomit Me",
	author      = "JustMadMan",
	description = "Show to victim Survivor who vomit him with Boomer explosion",
	version     = PLUGIN_VERSION,
	url         = ""
};

ConVar g_hEnabled;
bool g_bCvarAllow;

public void OnPluginStart()
{
	CreateConVar("sm_whovomitme_version", PLUGIN_VERSION, "[L4D & L4D2] Who Vomit Me plugin version.", CVAR_FLAGS|FCVAR_DONTRECORD);
	g_hEnabled = CreateConVar("sm_whovomitme_enabled", "1", "show vomit notification (1 - Enable, 0 - Disable)", CVAR_FLAGS);

	AutoExecConfig(true, "l4d2_who_vomit_me");

	g_hEnabled.AddChangeHook(OnCvarEnableChanged);

	LoadTranslations("l4d2_who_vomit_me.phrases");
}

public void OnConfigsExecuted()
{
	IsAllowed();
}

stock void OnCvarEnableChanged(ConVar c, const char[] oldValue, const char[] newValue)
{
	IsAllowed();
}

stock void IsAllowed()
{
	bool g_bCvarEnable = g_hEnabled.BoolValue;
	if(!g_bCvarAllow && g_bCvarEnable)
	{
		g_bCvarAllow = true;
		HookEvent("player_now_it", Event_BoomerExploded);
	}
	else if(g_bCvarAllow && !g_bCvarEnable)
	{
		g_bCvarAllow = false;
		UnhookEvent("player_now_it", Event_BoomerExploded);
	}
}

stock void Event_BoomerExploded(Event event, const char[] name, bool dontBroadcast)
{
	int attacker = GetClientOfUserId(event.GetInt("attacker"));
	int victim   = GetClientOfUserId(event.GetInt("victim"));

	if (event.GetBool("by_boomer") || !IsValidSurvivor(attacker) || !IsValidSurvivor(victim) || attacker == victim)
	{
		return;
	}

	if(event.GetBool("exploded"))
	{
		CPrintToChat(victim, "%t", "WhoVomitExplode_Notice", attacker);
	}
	else
	{
		CPrintToChat(victim, "%t", "WhoVomit_Notice", attacker);
	}
}

stock bool IsValidSurvivor(int client)
{
	return client > 0 && client <= MaxClients && IsClientInGame(client) && IsPlayerAlive(client) && GetClientTeam(client) == 2;
}
