/**
 * Lefordianos Bot T3
 *
 * Survivor bots pick up the M60 (and, if turned on, the grenade launcher). Bots only pick up guns of tier 1 and 2, and
 * the game marks those two as something else, so they walk past them. This marks them as tier 2, the
 * same trick as Silvers' Weapons Info Editor ("Tier" "2"), without changing anything else about the
 * guns: clip, damage and reload stay vanilla for everyone. Bots that prefer shotguns or snipers
 * (Ellis, Zoey, Francis, Coach) may still drop it for their favourite gun.
 *
 * The tier lives in the game's weapon database, which stays loaded across maps, so the original
 * value is put back when a gun is turned off in the cvar or when the plugin unloads.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>

#define PLUGIN_VERSION "1.0.0"
// Default 1 (M60 only): the owner doesn't want bots firing grenades next to the team (2026-12-15).
#define BOT_TIER       2

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Bot T3",
	author      = "rats4final",
	description = "Survivor bots pick up the M60 (and optionally the grenade launcher)",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

static const char g_sWeapons[][] = { "weapon_rifle_m60", "weapon_grenade_launcher" };

ConVar g_cvWeapons;
int    g_iOriginalTier[sizeof(g_sWeapons)] = { -1, ... };   // -1 = not read yet
bool   g_bChanged[sizeof(g_sWeapons)];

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
	CreateConVar("lef_bot_t3_version", PLUGIN_VERSION, "Lefordianos Bot T3 version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvWeapons = CreateConVar("lef_bot_t3_weapons", "1",
		"Big guns survivor bots pick up: 1 = M60, 2 = grenade launcher, 3 = both, 0 = none (vanilla).",
		FCVAR_NOTIFY, true, 0.0, true, 3.0);
	g_cvWeapons.AddChangeHook(OnWeaponsChanged);
	AutoExecConfig(true, "lef_bot_t3");
}

// The weapon database is loaded once a map is running (not yet at server start).
public void OnMapStart()
{
	Apply();
}

public void OnConfigsExecuted()
{
	Apply();
}

void OnWeaponsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	Apply();
}

public void OnPluginEnd()
{
	for (int i = 0; i < sizeof(g_sWeapons); i++)
	{
		if (g_bChanged[i] && L4D2_IsValidWeapon(g_sWeapons[i]))
			L4D2_SetIntWeaponAttribute(g_sWeapons[i], L4D2IWA_Tier, g_iOriginalTier[i]);
	}
}

void Apply()
{
	int mask = g_cvWeapons.IntValue;
	for (int i = 0; i < sizeof(g_sWeapons); i++)
	{
		if (!L4D2_IsValidWeapon(g_sWeapons[i]))
			continue;

		int current = L4D2_GetIntWeaponAttribute(g_sWeapons[i], L4D2IWA_Tier);
		if (g_iOriginalTier[i] == -1)
			g_iOriginalTier[i] = current;

		bool on = (mask & (1 << i)) != 0;
		int want = on ? BOT_TIER : g_iOriginalTier[i];
		if (current != want)
			L4D2_SetIntWeaponAttribute(g_sWeapons[i], L4D2IWA_Tier, want);
		g_bChanged[i] = on;
	}
}
