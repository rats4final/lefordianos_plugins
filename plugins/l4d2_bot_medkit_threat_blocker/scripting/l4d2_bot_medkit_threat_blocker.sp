#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

// Lefordianos patched copy (1.4.0-lef1) of BatoSaiX's "Prevent Survivor Bots from switching to their
// Medkits" (https://forums.alliedmods.net/showthread.php?p=2846697); original in alliedmodders/BatoSaiX/.
// lef1: infected players still in ghost mode (not spawned yet) are not a threat. In versus they float
// around the survivors all the time, so bots would almost never heal.
#define PLUGIN_VERSION "1.4.0-lef1"
#define TEAM_SURVIVOR 2
#define TEAM_INFECTED 3
#define ZOMBIECLASS_TANK 8

ConVar g_cvEnable;
ConVar g_cvCommonRadius;
ConVar g_cvSpecialRadius;
ConVar g_cvTankRadius;
ConVar g_cvCacheTime;
ConVar g_cvCancelSelfHeal;
ConVar g_cvCancelTeammateHeal;

float g_fNextThreatScan[MAXPLAYERS + 1];
bool g_bCachedThreat[MAXPLAYERS + 1];

public Plugin myinfo =
{
    name = "L4D2 Bot Medkit Threat Blocker",
    author = "BatoSaiX",
    description = "Prevents Survivor Bots from switching to a first aid kit while visible infected threats are nearby.",
    version = PLUGIN_VERSION,
    url = ""
};

public void OnPluginStart()
{
    if (GetEngineVersion() != Engine_Left4Dead2)
    {
        SetFailState("This plugin only supports Left 4 Dead 2.");
    }

    CreateConVar("l4d2_bot_medkit_threat_blocker_version", PLUGIN_VERSION, "Plugin version.", FCVAR_NOTIFY | FCVAR_DONTRECORD);
    g_cvEnable = CreateConVar("l4d2_bot_medkit_block_enable", "1", "Enable the plugin. 0 = Off, 1 = On.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvCommonRadius = CreateConVar("l4d2_bot_medkit_block_common_radius", "500.0", "Block medkit switching when a visible Common Infected is within this radius. 0 = Ignore Common Infected.", FCVAR_NOTIFY, true, 0.0);
    g_cvSpecialRadius = CreateConVar("l4d2_bot_medkit_block_special_radius", "900.0", "Block medkit switching when a visible living Special Infected is within this radius. 0 = Ignore Special Infected.", FCVAR_NOTIFY, true, 0.0);
    g_cvTankRadius = CreateConVar("l4d2_bot_medkit_block_tank_radius", "1500.0", "Block medkit switching when a visible living Tank is within this radius. 0 = Ignore Tanks.", FCVAR_NOTIFY, true, 0.0);
    g_cvCacheTime = CreateConVar("l4d2_bot_medkit_block_cache_time", "0.20", "Seconds to cache each Survivor Bot threat scan. 0 = Disable caching.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvCancelSelfHeal = CreateConVar("l4d2_bot_medkit_cancel_self_heal", "1", "Cancel a Survivor Bot self-heal when a visible threat enters range. 0 = Off, 1 = On.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvCancelTeammateHeal = CreateConVar("l4d2_bot_medkit_cancel_teammate_heal", "1", "Cancel a Survivor Bot healing a teammate when a visible threat enters range. 0 = Off, 1 = On.", FCVAR_NOTIFY, true, 0.0, true, 1.0);

    g_cvEnable.AddChangeHook(OnSettingsChanged);
    g_cvCommonRadius.AddChangeHook(OnSettingsChanged);
    g_cvSpecialRadius.AddChangeHook(OnSettingsChanged);
    g_cvTankRadius.AddChangeHook(OnSettingsChanged);
    g_cvCacheTime.AddChangeHook(OnSettingsChanged);
    g_cvCancelSelfHeal.AddChangeHook(OnSettingsChanged);
    g_cvCancelTeammateHeal.AddChangeHook(OnSettingsChanged);

    AutoExecConfig(true, "l4d2_bot_medkit_threat_blocker");

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client)) HookClient(client);
    }
}

public void OnMapStart()
{
    InvalidateThreatCache();
}

public void OnClientPutInServer(int client)
{
    g_fNextThreatScan[client] = 0.0;
    g_bCachedThreat[client] = false;
    HookClient(client);
}

public void OnClientDisconnect(int client)
{
    g_fNextThreatScan[client] = 0.0;
    g_bCachedThreat[client] = false;
    SDKUnhook(client, SDKHook_WeaponCanSwitchTo, OnWeaponCanSwitchTo);
    SDKUnhook(client, SDKHook_WeaponSwitch, OnWeaponSwitch);
}

void HookClient(int client)
{
    SDKHook(client, SDKHook_WeaponCanSwitchTo, OnWeaponCanSwitchTo);
    SDKHook(client, SDKHook_WeaponSwitch, OnWeaponSwitch);
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon)
{
    if (!g_cvEnable.BoolValue || !(buttons & IN_ATTACK))
    {
        return Plugin_Continue;
    }

    if (!IsSurvivorBot(client) || !IsPlayerAlive(client))
    {
        return Plugin_Continue;
    }

    int healingTarget = GetBotHealingTarget(client);
    if (healingTarget <= 0)
    {
        return Plugin_Continue;
    }

    bool selfHeal = healingTarget == client;
    if ((selfHeal && !g_cvCancelSelfHeal.BoolValue)
        || (!selfHeal && !g_cvCancelTeammateHeal.BoolValue))
    {
        return Plugin_Continue;
    }

    if (!GetCachedThreatState(client))
    {
        return Plugin_Continue;
    }

    // Medkit healing requires ATTACK to remain held. Releasing it interrupts
    // either self-healing or teammate healing without consuming the kit.
    buttons &= ~IN_ATTACK;
    return Plugin_Changed;
}

int GetBotHealingTarget(int client)
{
    int activeWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (activeWeapon <= MaxClients || !IsValidEntity(activeWeapon))
    {
        return -1;
    }

    char classname[64];
    GetEntityClassname(activeWeapon, classname, sizeof(classname));
    if (!StrEqual(classname, "weapon_first_aid_kit")
        || !HasEntProp(activeWeapon, Prop_Send, "m_hHealingTarget"))
    {
        return -1;
    }

    int target = GetEntPropEnt(activeWeapon, Prop_Send, "m_hHealingTarget");
    if (target <= 0 || target > MaxClients || !IsClientInGame(target))
    {
        return -1;
    }

    return target;
}

public Action OnWeaponCanSwitchTo(int client, int weapon)
{
    return ShouldBlockMedkitSwitch(client, weapon) ? Plugin_Stop : Plugin_Continue;
}

public Action OnWeaponSwitch(int client, int weapon)
{
    return ShouldBlockMedkitSwitch(client, weapon) ? Plugin_Stop : Plugin_Continue;
}

bool ShouldBlockMedkitSwitch(int client, int weapon)
{
    if (!g_cvEnable.BoolValue || !IsSurvivorBot(client) || !IsPlayerAlive(client) || weapon <= MaxClients || !IsValidEntity(weapon))
    {
        return false;
    }

    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "weapon_first_aid_kit") && GetCachedThreatState(client);
}

bool IsSurvivorBot(int client)
{
    return client > 0 && client <= MaxClients && IsClientInGame(client) && IsFakeClient(client) && GetClientTeam(client) == TEAM_SURVIVOR;
}

bool GetCachedThreatState(int client)
{
    float now = GetGameTime();
    float cacheTime = g_cvCacheTime.FloatValue;

    if (cacheTime > 0.0 && now < g_fNextThreatScan[client])
    {
        return g_bCachedThreat[client];
    }

    g_bCachedThreat[client] = HasNearbyVisibleThreat(client);
    g_fNextThreatScan[client] = now + cacheTime;
    return g_bCachedThreat[client];
}

public void OnSettingsChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    InvalidateThreatCache();
}

void InvalidateThreatCache()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        g_fNextThreatScan[client] = 0.0;
        g_bCachedThreat[client] = false;
    }
}

bool HasNearbyVisibleThreat(int client)
{
    float botOrigin[3];
    GetClientAbsOrigin(client, botOrigin);

    float commonRadius = g_cvCommonRadius.FloatValue;
    if (commonRadius > 0.0 && HasNearbyVisibleCommon(client, botOrigin, commonRadius)) return true;

    float specialRadius = g_cvSpecialRadius.FloatValue;
    float tankRadius = g_cvTankRadius.FloatValue;

    for (int infected = 1; infected <= MaxClients; infected++)
    {
        if (!IsClientInGame(infected) || GetClientTeam(infected) != TEAM_INFECTED || !IsPlayerAlive(infected)) continue;
        if (GetEntProp(infected, Prop_Send, "m_isGhost")) continue;  // lef1: ghosts can't hurt anyone

        int zombieClass = GetEntProp(infected, Prop_Send, "m_zombieClass");
        float radius = (zombieClass == ZOMBIECLASS_TANK) ? tankRadius : specialRadius;
        if (radius <= 0.0) continue;

        float infectedOrigin[3];
        GetClientAbsOrigin(infected, infectedOrigin);
        if (GetVectorDistance(botOrigin, infectedOrigin, true) <= radius * radius && HasLineOfSight(client, infected))
        {
            return true;
        }
    }

    return false;
}

bool HasNearbyVisibleCommon(int client, const float botOrigin[3], float radius)
{
    float radiusSquared = radius * radius;
    int entity = -1;

    while ((entity = FindEntityByClassname(entity, "infected")) != -1)
    {
        if (!IsValidEntity(entity)) continue;

        float infectedOrigin[3];
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", infectedOrigin);
        if (GetVectorDistance(botOrigin, infectedOrigin, true) <= radiusSquared && HasLineOfSight(client, entity))
        {
            return true;
        }
    }

    return false;
}

bool HasLineOfSight(int viewer, int target)
{
    float start[3], end[3];
    GetClientEyePosition(viewer, start);
    GetEntityCenter(target, end);

    Handle trace = TR_TraceRayFilterEx(start, end, MASK_VISIBLE, RayType_EndPoint, TraceFilter_LOS, target);
    bool visible = !TR_DidHit(trace) || TR_GetFraction(trace) >= 0.97;
    delete trace;
    return visible;
}

void GetEntityCenter(int entity, float center[3])
{
    float origin[3], mins[3], maxs[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", origin);
    GetEntPropVector(entity, Prop_Send, "m_vecMins", mins);
    GetEntPropVector(entity, Prop_Send, "m_vecMaxs", maxs);

    center[0] = origin[0] + (mins[0] + maxs[0]) * 0.5;
    center[1] = origin[1] + (mins[1] + maxs[1]) * 0.5;
    center[2] = origin[2] + (mins[2] + maxs[2]) * 0.5;
}

public bool TraceFilter_LOS(int entity, int contentsMask, any target)
{
    // Players and the intended target do not obstruct the world-visibility trace.
    if (entity == target || (entity >= 1 && entity <= MaxClients)) return false;
    return true;
}
