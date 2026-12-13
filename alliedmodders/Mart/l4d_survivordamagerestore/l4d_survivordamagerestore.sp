/**
// ====================================================================================================
Change Log:

1.0.1 (29-October-2026)
    - Public release.

1.0.0 (07-July-2026)
    - Private release.

// ====================================================================================================
*/

// ====================================================================================================
// Includes
// ====================================================================================================
#include <sourcemod>

// ====================================================================================================
// Pragmas
// ====================================================================================================
#pragma semicolon 1
#pragma newdecls required

// ====================================================================================================
// Plugin Info - define
// ====================================================================================================
#define PLUGIN_NAME                   "[L4D1 & L4D2] Restore Mission Survivor Damage on Reconnect"
#define PLUGIN_AUTHOR                 "Mart"
#define PLUGIN_DESCRIPTION            "Stores damage dealt to Survivors on disconnect and restores on reconnect"
#define PLUGIN_VERSION                "1.0.1"
#define PLUGIN_URL                    "https://forums.alliedmods.net/showthread.php?t=353361"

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
#define CONFIG_FILENAME               "l4d_survivordamagerestore"

// ====================================================================================================
// Defines
// ====================================================================================================
#define NO_CLIENT                     -1

#define STEAMID_SIZE                  32

// ====================================================================================================
// enum structs
// ====================================================================================================
enum struct PluginCvars
{
    ConVar l4d_survivordamagerestore_version;
    ConVar l4d_survivordamagerestore_enable;

    void Init()
    {
        this.l4d_survivordamagerestore_version = CreateConVar("l4d_survivordamagerestore_version", PLUGIN_VERSION, PLUGIN_DESCRIPTION, CVAR_FLAGS_PLUGIN_VERSION);
        this.l4d_survivordamagerestore_enable  = CreateConVar("l4d_survivordamagerestore_enable", "1", "Enable/Disable the plugin.\n0 = Disable, 1 = Enable.", CVAR_FLAGS, true, 0.0, true, 1.0);

        this.l4d_survivordamagerestore_enable.AddChangeHook(Event_ConVarChanged);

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

    StringMap storedDamage;
    bool eventsHooked;

    void GetEngine()
    {
        this.engine = GetEngineVersion();
        this.isL4D1 = (this.engine == Engine_Left4Dead);
        this.isL4D2 = (this.engine == Engine_Left4Dead2);
    }

    void Init()
    {
        this.storedDamage = new StringMap();
        this.cvars.Init();
        this.RegisterCmds();
    }

    void GetCvarValues()
    {
        this.enable = this.cvars.l4d_survivordamagerestore_enable.BoolValue;

        if (this.enable)
        {
            this.HookEvents();
        }
        else
        {
            this.UnhookEvents();
            this.ResetStoredDamage();
        }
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

    void ResetStoredDamage()
    {
        this.storedDamage.Clear();
    }

    void StoreDamage(int client)
    {
        if (!this.enable)
            return;

        char steamid[STEAMID_SIZE];
        if (!GetHumanSteamId(client, steamid, sizeof(steamid)))
            return;

        int damage = GetEntProp(client, Prop_Send, "m_missionSurvivorDamage");
        if (damage <= 0)
            return;

        int previous;
        this.storedDamage.GetValue(steamid, previous);

        this.storedDamage.SetValue(steamid, previous + damage);
    }

    void RestoreDamage(int client)
    {
        if (!this.enable)
            return;

        char steamid[STEAMID_SIZE];
        if (!GetHumanSteamId(client, steamid, sizeof(steamid)))
            return;

        int damage;
        if (!this.storedDamage.GetValue(steamid, damage))
            return;

        this.storedDamage.Remove(steamid);

        if (damage <= 0)
            return;

        int currentDamage = GetEntProp(client, Prop_Send, "m_missionSurvivorDamage");
        SetEntProp(client, Prop_Send, "m_missionSurvivorDamage", currentDamage + damage);
    }

    void RegisterCmds()
    {
        RegAdminCmd("sm_print_cvars_l4d_survivordamagerestore", Cmd_PrintCvars, ADMFLAG_ROOT, "Print the plugin related cvars and their respective values to the console.");
    }

    void PrintCvars(int client)
    {
        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
        PrintToConsole(client, "-------------- Plugin Cvars (l4d_survivordamagerestore) --------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "l4d_survivordamagerestore_version : %s", PLUGIN_VERSION);
        PrintToConsole(client, "l4d_survivordamagerestore_enable : %d (%s)", this.enable, this.enable ? "true" : "false");
        PrintToConsole(client, "");
        PrintToConsole(client, "---------------------------- Other Infos -----------------------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "Game : %s", this.isL4D1 ? "Left 4 Dead 1" : this.isL4D2 ? "Left 4 Dead 2" : "");
        PrintToConsole(client, "Events Hooked : %d (%s)", this.eventsHooked, this.eventsHooked ? "true" : "false");
        PrintToConsole(client, "");
        this.PrintStoredDamage(client);
        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
    }

    void PrintStoredDamage(int client)
    {
        PrintToConsole(client, "storedDamage:");
        PrintToConsole(client, "");
        PrintToConsole(client, "Size %d", this.storedDamage.Size);

        if (this.storedDamage.Size == 0)
            return;

        PrintToConsole(client, "");

        StringMapSnapshot snapshot = this.storedDamage.Snapshot();

        char steamid[STEAMID_SIZE];
        int damage;
        int target;

        for (int i = 0; i < snapshot.Length; i++)
        {
            snapshot.GetKey(i, steamid, sizeof(steamid));

            if (!this.storedDamage.GetValue(steamid, damage))
                continue;

            target = GetClientBySteamId(steamid);

            if (target != NO_CLIENT)
                PrintToConsole(client, "%s - Damage %d - %d - %N", steamid, damage, target, target);
            else
                PrintToConsole(client, "%s - Damage %d", steamid, damage);
        }

        delete snapshot;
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
    plugin.ResetStoredDamage();
}

/****************************************************************************************************/

public void OnMapEnd()
{
    plugin.ResetStoredDamage();
}

// ====================================================================================================
// Events
// ====================================================================================================
void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    plugin.ResetStoredDamage();
}

// ====================================================================================================
// Clients
// ====================================================================================================
public void OnClientPostAdminCheck(int client)
{
    plugin.RestoreDamage(client);
}

/****************************************************************************************************/

public void OnClientDisconnect(int client)
{
    plugin.StoreDamage(client);
}

// ====================================================================================================
// Admin Commands
// ====================================================================================================
Action Cmd_PrintCvars(int client, int args)
{
    plugin.PrintCvars(client);

    return Plugin_Handled;
}

// ====================================================================================================
// Helpers
// ====================================================================================================
/**
 * Validates if is a valid client.
 *
 * @param client          Client index.
 * @return                True if client index is valid and client is in game, false otherwise.
 */
bool IsValidClient(int client)
{
    return (client >= 1 && client <= MaxClients && IsClientInGame(client));
}

/****************************************************************************************************/

/**
 * Gets the SteamID (Steam2 format) of a valid human client.
 *
 * @param client          Client index.
 * @param steamid         Output buffer.
 * @param maxlength       Maximum size of the buffer.
 * @return                True if the client is a valid human with a validated SteamID, false otherwise.
 */
bool GetHumanSteamId(int client, char[] steamid, int maxlength)
{
    if (!IsValidClient(client))
        return false;

    if (IsFakeClient(client))
        return false;

    return GetClientAuthId(client, AuthId_Steam2, steamid, maxlength);
}

/****************************************************************************************************/

/**
 * Finds a connected human client by SteamID (Steam2 format).
 *
 * @param steamid         SteamID to search for.
 * @return                Client index if found, NO_CLIENT (-1) otherwise.
 */
int GetClientBySteamId(const char[] steamid)
{
    char authId[STEAMID_SIZE];

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client))
            continue;

        if (IsFakeClient(client))
            continue;

        if (!GetClientAuthId(client, AuthId_Steam2, authId, sizeof(authId)))
            continue;

        if (StrEqual(authId, steamid))
            return client;
    }

    return NO_CLIENT;
}
