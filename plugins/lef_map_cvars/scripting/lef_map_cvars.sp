/**
 * Lefordianos Map Cvars
 *
 * Game settings (cvars) for single maps, read from configs/lef_map_cvars.cfg. On every other map they
 * go back to the value they had before this plugin first changed them.
 *
 * First use: The Parish 2 (c5m2_park). In versus the game turns half of the pills it places into
 * first aid kits (director_vs_convert_pills 0.5), and that park has more pill spots than any other map,
 * so it was full of kits. There the conversion is 0.
 *
 * Values are set as soon as the map starts loading (OnMapInit, before items are placed) and again
 * after the server's configs run (OnConfigsExecuted), so a cfg can't undo them. Hidden cvars that
 * cfg files can't set (like director_vs_convert_pills) work too.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

#define PLUGIN_VERSION "1.0.0"
#define CONFIG_FILE    "configs/lef_map_cvars.cfg"

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Map Cvars",
	author      = "rats4final",
	description = "Cvar values for single maps, put back on every other map",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

KeyValues g_kv;
StringMap g_smOriginal;   // cvar name -> value before we first changed it
char      g_sMap[PLATFORM_MAX_PATH];

public void OnPluginStart()
{
	CreateConVar("lef_map_cvars_version", PLUGIN_VERSION, "Lefordianos Map Cvars version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	RegAdminCmd("sm_mapcvars", Cmd_Show, ADMFLAG_ROOT, "Show the per-map cvars and what is applied on this map");
	RegAdminCmd("sm_mapcvars_reload", Cmd_Reload, ADMFLAG_ROOT, "Reload configs/lef_map_cvars.cfg and apply it");

	g_smOriginal = new StringMap();
	LoadConfig();
	GetCurrentMap(g_sMap, sizeof(g_sMap));
}

public void OnPluginEnd()
{
	RestoreAll("");
}

public void OnMapInit(const char[] mapName)
{
	strcopy(g_sMap, sizeof(g_sMap), mapName);
	Apply();
}

public void OnConfigsExecuted()
{
	GetCurrentMap(g_sMap, sizeof(g_sMap));
	Apply();
}

void LoadConfig()
{
	delete g_kv;
	g_kv = new KeyValues("MapCvars");

	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), CONFIG_FILE);
	if (!g_kv.ImportFromFile(path))
	{
		LogError("Could not read %s: no per-map cvars.", path);
	}
}

// Puts back every cvar this map doesn't set, then sets this map's.
void Apply()
{
	RestoreAll(g_sMap);

	g_kv.Rewind();
	if (!g_kv.JumpToKey(g_sMap, false) || !g_kv.GotoFirstSubKey(false))
	{
		return;
	}

	char name[128], value[256], original[256];
	do
	{
		g_kv.GetSectionName(name, sizeof(name));
		g_kv.GetString(NULL_STRING, value, sizeof(value));

		ConVar cvar = FindConVar(name);
		if (cvar == null)
		{
			LogError("%s: cvar \"%s\" doesn't exist.", g_sMap, name);
			continue;
		}

		if (!g_smOriginal.ContainsKey(name))
		{
			cvar.GetString(original, sizeof(original));
			g_smOriginal.SetString(name, original);
		}
		cvar.SetString(value, true);
	}
	while (g_kv.GotoNextKey(false));
}

// Back to the saved value for every cvar the given map doesn't set ("" = all of them).
void RestoreAll(const char[] keepMap)
{
	StringMapSnapshot snap = g_smOriginal.Snapshot();
	char name[128], original[256];

	for (int i = 0; i < snap.Length; i++)
	{
		snap.GetKey(i, name, sizeof(name));
		if (keepMap[0] != '\0' && MapSets(keepMap, name))
		{
			continue;
		}

		g_smOriginal.GetString(name, original, sizeof(original));
		ConVar cvar = FindConVar(name);
		if (cvar != null)
		{
			cvar.SetString(original, true);
		}
		g_smOriginal.Remove(name);
	}

	delete snap;
}

bool MapSets(const char[] map, const char[] cvarName)
{
	g_kv.Rewind();
	if (!g_kv.JumpToKey(map, false))
	{
		return false;
	}
	char value[8];
	g_kv.GetString(cvarName, value, sizeof(value), "\x01");
	return value[0] != '\x01';
}

Action Cmd_Reload(int client, int args)
{
	LoadConfig();
	Apply();
	ReplyToCommand(client, "[MapCvars] Reloaded and applied for %s.", g_sMap);
	return Plugin_Handled;
}

Action Cmd_Show(int client, int args)
{
	ReplyToCommand(client, "[MapCvars] Map: %s", g_sMap);

	g_kv.Rewind();
	if (!g_kv.GotoFirstSubKey())
	{
		ReplyToCommand(client, "[MapCvars] The config is empty.");
		return Plugin_Handled;
	}

	char map[PLATFORM_MAX_PATH], name[128], value[256], current[256];
	do
	{
		g_kv.GetSectionName(map, sizeof(map));
		if (!g_kv.GotoFirstSubKey(false))
		{
			continue;
		}
		do
		{
			g_kv.GetSectionName(name, sizeof(name));
			g_kv.GetString(NULL_STRING, value, sizeof(value));
			ConVar cvar = FindConVar(name);
			if (cvar != null)
			{
				cvar.GetString(current, sizeof(current));
			}
			else
			{
				strcopy(current, sizeof(current), "(no such cvar)");
			}
			ReplyToCommand(client, "  %s%s: %s \"%s\" (now \"%s\")", map, StrEqual(map, g_sMap, false) ? " [this map]" : "", name, value, current);
		}
		while (g_kv.GotoNextKey(false));
		g_kv.GoBack();
	}
	while (g_kv.GotoNextKey());

	return Plugin_Handled;
}
