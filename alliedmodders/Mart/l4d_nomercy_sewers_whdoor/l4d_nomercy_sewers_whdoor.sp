/**
// ====================================================================================================
Change Log:

1.0.0 (19-November-2026)
    - Initial release.

// ====================================================================================================
*/

// ====================================================================================================
// Includes
// ====================================================================================================
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

// ====================================================================================================
// Pragmas
// ====================================================================================================
#pragma semicolon 1
#pragma newdecls required

// ====================================================================================================
// Plugin Info - define
// ====================================================================================================
#define PLUGIN_NAME                   "[L4D1 & L4D2] No Mercy Sewers No Ghost Collision Warehouse Door"
#define PLUGIN_AUTHOR                 "Mart"
#define PLUGIN_DESCRIPTION            "Allows ghost Infected to pass through the warehouse door on No Mercy 3rd chapter (Sewers)"
#define PLUGIN_VERSION                "1.0.0"
#define PLUGIN_URL                    "https://forums.alliedmods.net/showthread.php?t=353435"

// ====================================================================================================
// Plugin Info
// ====================================================================================================
public Plugin myinfo =
{
    name        = PLUGIN_NAME,
    author      = PLUGIN_AUTHOR,
    description = PLUGIN_DESCRIPTION,
    version     = PLUGIN_VERSION,
    url         = PLUGIN_URL
};

// ====================================================================================================
// Cvar Flags
// ====================================================================================================
#define CVAR_FLAGS                    FCVAR_NOTIFY
#define CVAR_FLAGS_PLUGIN_VERSION     FCVAR_NOTIFY|FCVAR_DONTRECORD|FCVAR_SPONLY

// ====================================================================================================
// Filenames
// ====================================================================================================
#define CONFIG_FILENAME               "l4d_nomercy_sewers_whdoor"

// ====================================================================================================
// Defines
// ====================================================================================================
#define NOT_CHANGED                   -1

#define WAREHOUSE_DOOR_HAMMERID       5065608

// ====================================================================================================
// enum structs
// ====================================================================================================
enum struct PluginCvars
{
    ConVar l4d_nomercy_sewers_whdoor_version;
    ConVar l4d_nomercy_sewers_whdoor_enable;

    void Init()
    {
        this.l4d_nomercy_sewers_whdoor_version = CreateConVar("l4d_nomercy_sewers_whdoor_version", PLUGIN_VERSION, PLUGIN_DESCRIPTION, CVAR_FLAGS_PLUGIN_VERSION);
        this.l4d_nomercy_sewers_whdoor_enable  = CreateConVar("l4d_nomercy_sewers_whdoor_enable", "1", "Enable/Disable the plugin.\nAll changes are automatically rolled back when the plugin is disabled or unloaded.\n0 = Disable, 1 = Enable.", CVAR_FLAGS, true, 0.0, true, 1.0);

        this.l4d_nomercy_sewers_whdoor_enable.AddChangeHook(Event_ConVarChanged);

        AutoExecConfig(true, CONFIG_FILENAME);
    }
}

/****************************************************************************************************/

enum struct PluginData
{
    EngineVersion engine;
    bool isL4D1;
    bool isL4D2;

    PluginCvars cvars;
    bool enable;

    char currentMap[PLATFORM_MAX_PATH];
    bool mapAllowed;
    bool eventsHooked;

    int door;
    int noGhostCollisionOriginal;

    void GetEngine()
    {
        this.engine = GetEngineVersion();
        this.isL4D1 = (this.engine == Engine_Left4Dead);
        this.isL4D2 = (this.engine == Engine_Left4Dead2);
    }

    void Init()
    {
        this.ResetDoor();
        this.cvars.Init();
        this.RegisterCmds();
    }

    void GetCvarValues()
    {
        this.enable = this.cvars.l4d_nomercy_sewers_whdoor_enable.BoolValue;
        this.ApplyOrRestore();
    }

    void OnMapStart()
    {
        GetCurrentMap(this.currentMap, sizeof(PluginData::currentMap));
        this.mapAllowed = this.IsMapAllowed();
    }

    void OnMapEnd()
    {
        this.mapAllowed = false;
        this.UnhookEvents();
        this.ResetDoor();
    }

    bool IsMapAllowed()
    {
        if (StrEqual(this.currentMap, "c8m3_sewers", false))
            return true;

        if (StrEqual(this.currentMap, "l4d_hospital03_sewers", false))
            return true;

        if (StrEqual(this.currentMap, "l4d_vs_hospital03_sewers", false))
            return true;

        return false;
    }

    void HookEvents()
    {
        if (this.eventsHooked)
            return;

        HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);

        this.eventsHooked = true;
    }

    void UnhookEvents()
    {
        if (!this.eventsHooked)
            return;

        UnhookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);

        this.eventsHooked = false;
    }

    void ResetDoor()
    {
        this.door = -1;
        this.noGhostCollisionOriginal = NOT_CHANGED;
    }

    void ApplyOrRestore()
    {
        if (this.mapAllowed && this.enable)
        {
            this.HookEvents();
            this.ApplyDoor();
        }
        else
        {
            this.UnhookEvents();
            this.RestoreDoor();
        }
    }

    int FindDoor()
    {
        int entity = -1;
        while ((entity = FindEntityByClassname(entity, "prop_dynamic")) != -1)
        {
            // Same hammerid in both L4D1 and L4D2
            if (GetEntProp(entity, Prop_Data, "m_iHammerID") == WAREHOUSE_DOOR_HAMMERID)
                return entity;
        }

        return -1;
    }

    void ApplyDoor()
    {
        int entity = this.FindDoor();
        if (entity == -1)
            return;

        // Only store the original value once per door, so re-applying never overwrites it
        if (this.door != entity)
        {
            this.door = entity;
            this.noGhostCollisionOriginal = GetEntProp(entity, Prop_Send, "m_noGhostCollision");
        }

        SetEntProp(entity, Prop_Send, "m_noGhostCollision", 1);
    }

    void RestoreDoor()
    {
        if (this.door == -1)
            return;

        if (IsValidEntity(this.door))
            SetEntProp(this.door, Prop_Send, "m_noGhostCollision", this.noGhostCollisionOriginal);

        this.ResetDoor();
    }

    void OnEntityDestroyed(int entity)
    {
        if (entity < 0)
            return;

        if (entity == this.door)
            this.ResetDoor();
    }

    void RegisterCmds()
    {
        RegAdminCmd("sm_print_cvars_l4d_nomercy_sewers_whdoor", Cmd_PrintCvars, ADMFLAG_ROOT, "Print the plugin related cvars and their respective values to the console.");
    }

    void PrintCvars(int client)
    {
        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
        PrintToConsole(client, "-------------- Plugin Cvars (l4d_nomercy_sewers_whdoor) --------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "l4d_nomercy_sewers_whdoor_version : %s", PLUGIN_VERSION);
        PrintToConsole(client, "l4d_nomercy_sewers_whdoor_enable : %d (%s)", this.enable, this.enable ? "true" : "false");
        PrintToConsole(client, "");
        PrintToConsole(client, "---------------------------- Other Infos -----------------------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "Game : %s", this.isL4D1 ? "Left 4 Dead 1" : this.isL4D2 ? "Left 4 Dead 2" : "");
        PrintToConsole(client, "Current Map : %s", this.currentMap);
        PrintToConsole(client, "Map Allowed : %d (%s)", this.mapAllowed, this.mapAllowed ? "true" : "false");
        PrintToConsole(client, "Events Hooked : %d (%s)", this.eventsHooked, this.eventsHooked ? "true" : "false");

        int entity = this.FindDoor();
        if (entity != -1)
            PrintToConsole(client, "Door Entity #%d : m_noGhostCollision = %d | Original = %d", entity, GetEntProp(entity, Prop_Send, "m_noGhostCollision"), this.door == entity ? this.noGhostCollisionOriginal : NOT_CHANGED);
        else
            PrintToConsole(client, "Door Entity : not found (hammerid %d)", WAREHOUSE_DOOR_HAMMERID);

        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
    }
}

// ====================================================================================================
// Plugin Start
// ====================================================================================================
PluginData plugin;

/****************************************************************************************************/

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    plugin.GetEngine();

    if (!plugin.isL4D1 && !plugin.isL4D2)
    {
        strcopy(error, err_max, "This plugin only runs in \"Left 4 Dead\" and \"Left 4 Dead 2\" game");
        return APLRes_Failure;
    }

    return APLRes_Success;
}

/****************************************************************************************************/

public void OnPluginStart()
{
    plugin.Init();
}

/****************************************************************************************************/

public void OnPluginEnd()
{
    plugin.RestoreDoor();
}

/****************************************************************************************************/

public void OnConfigsExecuted()
{
    plugin.GetCvarValues();
}

/****************************************************************************************************/

void Event_ConVarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    plugin.GetCvarValues();
}

// ====================================================================================================
// Map Events
// ====================================================================================================
public void OnMapStart()
{
    plugin.OnMapStart();
}

/****************************************************************************************************/

public void OnMapEnd()
{
    plugin.OnMapEnd();
}

// ====================================================================================================
// Events
// ====================================================================================================
void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    plugin.ApplyDoor();
}

// ====================================================================================================
// Entities
// ====================================================================================================
public void OnEntityDestroyed(int entity)
{
    plugin.OnEntityDestroyed(entity);
}

// ====================================================================================================
// Admin Commands
// ====================================================================================================
Action Cmd_PrintCvars(int client, int args)
{
    plugin.PrintCvars(client);

    return Plugin_Handled;
}
