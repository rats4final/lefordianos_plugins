/**
 * Lefordianos Weapon Spawns
 *
 * Two things about the guns lying around the maps:
 *
 * 1. The same guns for both teams. A spot that picks a gun at random ("any rifle", "any tier 2"...)
 *    rolls again in the second half of the round, so one team could find an AK where the other
 *    found a hunting rifle. Here the second half gets exactly what the first half had.
 *
 * 2. Gentler odds between guns of the same kind. Our logs (403 games) showed the AK, SPAS, auto
 *    shotgun and military sniper everywhere, and the MP5, SG552, Scout and AWP almost never. In the
 *    first half each random spot is re-rolled with our weights (cvars below), keeping the kind of gun
 *    the game chose: a rifle spot stays a rifle, only which rifle changes. On a "tier 2 anything"
 *    spot, some of the tier 2 shotguns become a rifle (lef_weapons_shotgun_to_rifle), since the SPAS
 *    and the auto shotgun are the only shotguns of their tier.
 *
 * Fixed Uzi / silenced SMG spots can become "any SMG" and fixed pump / chrome spots "any tier 1
 * shotgun" (lef_weapons_t1_pools), so the MP5 can show up there too. Fixed tier 2 guns and guns
 * placed by Stripper are never touched.
 *
 * Based on Sir's "T1 Weapon Spawn Variety" (l4d2_weapon_spawn_variety, competitive repo): the way
 * it keeps both halves the same and turns fixed spots into pools is his.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#define L4D2UTIL_STOCKS_ONLY 1
#include <l4d2util>

#define PLUGIN_VERSION "1.0.0"
#define MAX_SEL_LEN 32

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Weapon Spawns",
	author      = "rats4final (based on Sir's T1 Weapon Spawn Variety)",
	description = "Same random guns in both halves, and gentler odds between guns of the same kind",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

enum
{
	Kind_None = -1,
	Kind_Smg,
	Kind_Shotgun1,
	Kind_Rifle,
	Kind_Shotgun2,
	Kind_Sniper,
	Kind_Count
}

// The guns of each kind, in the order of the weights cvars.
static const int g_iKindWeapons[Kind_Count][4] =
{
	{ WEPID_SMG, WEPID_SMG_SILENCED, WEPID_SMG_MP5, 0 },
	{ WEPID_PUMPSHOTGUN, WEPID_SHOTGUN_CHROME, 0, 0 },
	{ WEPID_RIFLE, WEPID_RIFLE_AK47, WEPID_RIFLE_DESERT, WEPID_RIFLE_SG552 },
	{ WEPID_AUTOSHOTGUN, WEPID_SHOTGUN_SPAS, 0, 0 },
	{ WEPID_HUNTING_RIFLE, WEPID_SNIPER_MILITARY, WEPID_SNIPER_SCOUT, WEPID_SNIPER_AWP }
};
static const int g_iKindSize[Kind_Count] = { 3, 2, 4, 2, 4 };

// Counter-Strike guns: their models aren't loaded on every map, so they're loaded on map start
// before a spot can be turned into one (a model used without that can crash the server).
static const int g_iCsWeapons[] = { WEPID_SMG_MP5, WEPID_RIFLE_SG552, WEPID_SNIPER_AWP, WEPID_SNIPER_SCOUT };

ConVar g_cvMirror, g_cvWeights, g_cvT1Pools, g_cvKind[Kind_Count], g_cvShotgunToRifle;
int g_iWeights[Kind_Count][4];

bool g_bManaged[2049];
char g_sSelection[2049][MAX_SEL_LEN];
StringMap g_smResults; // spot position -> weapon id chosen in the first half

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
	CreateConVar("lef_weapon_spawns_version", PLUGIN_VERSION, "Lefordianos Weapon Spawns version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvMirror  = CreateConVar("lef_weapons_mirror", "1", "Second half of the round gets the same random guns as the first half.", _, true, 0.0, true, 1.0);
	g_cvWeights = CreateConVar("lef_weapons_weights", "1", "Re-roll random gun spots with the weights below. 0 = the game's own odds.", _, true, 0.0, true, 1.0);
	g_cvT1Pools = CreateConVar("lef_weapons_t1_pools", "1", "Fixed Uzi / silenced SMG spots become 'any SMG' and fixed pump / chrome spots 'any tier 1 shotgun'.", _, true, 0.0, true, 1.0);
	g_cvKind[Kind_Smg]      = CreateConVar("lef_weapons_smgs", "100 100 30", "Weights: Uzi, silenced SMG, MP5.");
	g_cvKind[Kind_Shotgun1] = CreateConVar("lef_weapons_shotguns_t1", "100 100", "Weights: pump shotgun, chrome shotgun.");
	g_cvKind[Kind_Rifle]    = CreateConVar("lef_weapons_rifles", "100 75 100 40", "Weights: M16, AK-47, combat rifle (SCAR), SG552.");
	g_cvKind[Kind_Shotgun2] = CreateConVar("lef_weapons_shotguns_t2", "100 100", "Weights: auto shotgun, SPAS.");
	g_cvKind[Kind_Sniper]   = CreateConVar("lef_weapons_snipers", "100 75 40 25", "Weights: hunting rifle, military sniper, Scout, AWP.");
	g_cvShotgunToRifle = CreateConVar("lef_weapons_shotgun_to_rifle", "25", "Percent of tier 2 shotguns on 'any tier 2' spots that become a rifle.", _, true, 0.0, true, 100.0);
	AutoExecConfig(true, "lef_weapon_spawns");

	for (int k = 0; k < Kind_Count; k++)
	{
		g_cvKind[k].AddChangeHook(OnWeightsChanged);
	}
	ReadWeights();

	g_smResults = new StringMap();
}

void OnWeightsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	ReadWeights();
}

void ReadWeights()
{
	for (int k = 0; k < Kind_Count; k++)
	{
		ParseWeights(g_cvKind[k], g_iWeights[k], g_iKindSize[k]);
	}
}

// "100 75 100" -> {100, 75, 100}. Missing numbers count as 100, negatives as 0.
void ParseWeights(ConVar cvar, int[] out, int count)
{
	char value[64], parts[4][12];
	cvar.GetString(value, sizeof(value));
	int found = ExplodeString(value, " ", parts, sizeof(parts), sizeof(parts[]));
	for (int i = 0; i < count; i++)
	{
		out[i] = i < found && parts[i][0] != '\0' ? StringToInt(parts[i]) : 100;
		if (out[i] < 0)
		{
			out[i] = 0;
		}
	}
}

public void OnMapStart()
{
	g_smResults.Clear();

	char name[64], model[PLATFORM_MAX_PATH];
	for (int i = 0; i < sizeof(g_iCsWeapons); i++)
	{
		GetWeaponModel(g_iCsWeapons[i], name, sizeof(name));
		FormatEx(model, sizeof(model), "models%s", name);
		PrecacheModel(model, true);

		// Spawning the weapon once loads its first-person model and sounds too.
		GetWeaponName(g_iCsWeapons[i], name, sizeof(name));
		int weapon = CreateEntityByName(name);
		if (weapon != -1)
		{
			DispatchSpawn(weapon);
			RemoveEntity(weapon);
		}
	}
}

public void OnEntityCreated(int entity, const char[] classname)
{
	if (entity > 0 && entity < sizeof(g_bManaged) && IsWeaponSpawnerClass(classname))
	{
		g_bManaged[entity] = false;
		SDKHook(entity, SDKHook_Spawn, OnSpawnerSpawn);
		SDKHook(entity, SDKHook_SpawnPost, OnSpawnerSpawnPost);
	}
}

// Read the spot's random selection before the game resolves it and clears it.
Action OnSpawnerSpawn(int entity)
{
	g_bManaged[entity] = false;
	g_sSelection[entity][0] = '\0';
	if (HasEntProp(entity, Prop_Data, "m_iszWeaponToSpawn"))
	{
		GetEntPropString(entity, Prop_Data, "m_iszWeaponToSpawn", g_sSelection[entity], sizeof(g_sSelection[]));
		g_bManaged[entity] = strncmp(g_sSelection[entity], "any", 3) == 0 || strncmp(g_sSelection[entity], "tier", 4) == 0;
	}
	return Plugin_Continue;
}

void OnSpawnerSpawnPost(int entity)
{
	// Game rules aren't ready yet at this point (first or second half): wait a frame.
	RequestFrame(OnSpawnerSpawnPostFrame, EntIndexToEntRef(entity));
}

void OnSpawnerSpawnPostFrame(int ref)
{
	int entity = EntRefToEntIndex(ref);
	if (entity == INVALID_ENT_REFERENCE)
	{
		return;
	}

	// A fixed tier 1 spot becomes its pool; the new spot comes back through here as a random one.
	char classname[64], pool[MAX_SEL_LEN];
	GetEntityClassname(entity, classname, sizeof(classname));
	if (g_cvT1Pools.BoolValue && GetNativePool(classname, pool, sizeof(pool)))
	{
		ConvertToSelection(entity, pool);
		return;
	}

	if (!g_bManaged[entity])
	{
		return;
	}
	g_bManaged[entity] = false;

	float origin[3];
	GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);
	char key[48];
	FormatEx(key, sizeof(key), "%.0f_%.0f_%.0f", origin[0], origin[1], origin[2]);

	int resolved = GetEntProp(entity, Prop_Send, "m_weaponID");
	int stored;
	if (g_cvMirror.BoolValue && InSecondHalfOfRound() && g_smResults.GetValue(key, stored))
	{
		if (stored != resolved)
		{
			Convert(entity, stored);
		}
		return;
	}

	int chosen = resolved;
	if (g_cvWeights.BoolValue)
	{
		chosen = Reroll(g_sSelection[entity], resolved);
		if (chosen != resolved)
		{
			Convert(entity, chosen);
		}
	}
	g_smResults.SetValue(key, chosen, true);
}

// Keeps the kind of gun the game rolled and picks which one with our weights. On "tier2_any" spots
// a share of the tier 2 shotguns becomes a rifle.
int Reroll(const char[] selection, int resolved)
{
	int kind = GetKind(resolved);
	if (kind == Kind_None)
	{
		return resolved; // melee, pistol, special guns: not ours to change
	}

	if (kind == Kind_Shotgun2 && StrEqual(selection, "tier2_any", false) && GetRandomInt(1, 100) <= g_cvShotgunToRifle.IntValue)
	{
		kind = Kind_Rifle;
	}

	int pick = WeightedPick(g_iWeights[kind], g_iKindSize[kind]);
	return pick == -1 ? resolved : g_iKindWeapons[kind][pick];
}

int WeightedPick(const int[] weights, int count)
{
	int total;
	for (int i = 0; i < count; i++)
	{
		total += weights[i];
	}
	if (total <= 0)
	{
		return -1;
	}
	int roll = GetRandomInt(1, total);
	for (int i = 0; i < count; i++)
	{
		roll -= weights[i];
		if (roll <= 0)
		{
			return i;
		}
	}
	return count - 1;
}

int GetKind(int wepid)
{
	for (int k = 0; k < Kind_Count; k++)
	{
		for (int i = 0; i < g_iKindSize[k]; i++)
		{
			if (g_iKindWeapons[k][i] == wepid)
			{
				return k;
			}
		}
	}
	return Kind_None;
}

// Swaps the spot for one holding `wepid`, with the same number of guns it had.
void Convert(int entity, int wepid)
{
	int count = 5;
	if (HasEntProp(entity, Prop_Data, "m_itemCount"))
	{
		count = GetEntProp(entity, Prop_Data, "m_itemCount");
	}
	ConvertWeaponSpawn(entity, wepid, count);
}

bool GetNativePool(const char[] classname, char[] pool, int maxlen)
{
	if (StrEqual(classname, "weapon_smg_spawn") || StrEqual(classname, "weapon_smg_silenced_spawn"))
	{
		strcopy(pool, maxlen, "any_smg");
		return true;
	}
	if (StrEqual(classname, "weapon_pumpshotgun_spawn") || StrEqual(classname, "weapon_shotgun_chrome_spawn"))
	{
		strcopy(pool, maxlen, "tier1_shotgun");
		return true;
	}
	return false;
}

// Replaces a fixed spot with a random one the game rolls right away (spawn_without_director).
void ConvertToSelection(int entity, const char[] selection)
{
	float origin[3], angles[3];
	GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);
	GetEntPropVector(entity, Prop_Send, "m_angRotation", angles);
	char count[8] = "5";
	if (HasEntProp(entity, Prop_Data, "m_itemCount"))
	{
		IntToString(GetEntProp(entity, Prop_Data, "m_itemCount"), count, sizeof(count));
	}

	int spot = CreateEntityByName("weapon_spawn");
	if (spot == -1)
	{
		return;
	}
	AcceptEntityInput(entity, "Kill");
	DispatchKeyValue(spot, "weapon_selection", selection);
	DispatchKeyValue(spot, "spawn_without_director", "1");
	DispatchKeyValue(spot, "count", count);
	TeleportEntity(spot, origin, angles, NULL_VECTOR);
	DispatchSpawn(spot);
}

bool IsWeaponSpawnerClass(const char[] classname)
{
	if (strncmp(classname, "weapon_", 7) != 0)
	{
		return false;
	}
	int len = strlen(classname);
	return len >= 12 && StrEqual(classname[len - 6], "_spawn");
}
