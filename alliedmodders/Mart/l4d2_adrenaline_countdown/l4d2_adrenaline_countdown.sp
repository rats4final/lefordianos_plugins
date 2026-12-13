/**
// ====================================================================================================
Change Log:

1.0.0 (18-November-2026)
    - Initial release.

// ====================================================================================================
*/

// ====================================================================================================
// References
// ====================================================================================================
// Left4DHooks "Terror_GetAdrenalineTime" stock by Lux (https://github.com/SilvDev/Left4DHooks/blob/main/sourcemod/scripting/include/left4dhooks_lux_library.inc)

// ====================================================================================================
// Includes
// ====================================================================================================
#include <sourcemod>
#undef REQUIRE_PLUGIN
#tryinclude <left4dhooks_lux_library> // Optional: if found, its "Terror_GetAdrenalineTime" stock is used (doesn't require the Left4DHooks plugin running). Otherwise the fallback at the bottom is compiled
#define REQUIRE_PLUGIN
#tryinclude <colors> // Optional: if found, colors.inc is used. Otherwise the fallback at the bottom is compiled

// ====================================================================================================
// Pragmas
// ====================================================================================================
#pragma semicolon 1
#pragma newdecls required

// ====================================================================================================
// Plugin Info - define
// ====================================================================================================
#define PLUGIN_NAME                   "[L4D2] Adrenaline Countdown"
#define PLUGIN_AUTHOR                 "Mart"
#define PLUGIN_DESCRIPTION            "Displays the remaining adrenaline effect time to the Survivor under its effect"
#define PLUGIN_VERSION                "1.0.0"
#define PLUGIN_URL                    "https://forums.alliedmods.net/showthread.php?t=353439"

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
#define CONFIG_FILENAME               "l4d2_adrenaline_countdown"
#define TRANSLATION_FILENAME          "l4d2_adrenaline_countdown.phrases"

// ====================================================================================================
// Defines
// ====================================================================================================
#define FLAG_TYPE_CHAT                (1 << 0) // 1
#define FLAG_TYPE_HINT                (1 << 1) // 2
#define FLAG_TYPE_CENTER              (1 << 2) // 4

#define CHECK_INTERVAL                1.0 // How often (in seconds) clients without a running countdown are checked for an adrenaline effect

#define MESSAGE_BUFFER_SIZE           256 // Chat, hint and center messages are capped around 254 bytes by the engine

// ====================================================================================================
// enum structs
// ====================================================================================================
enum struct PluginCvars
{
    ConVar l4d2_adrenaline_countdown_version;
    ConVar l4d2_adrenaline_countdown_enable;
    ConVar l4d2_adrenaline_countdown_type;

    void Init()
    {
        this.l4d2_adrenaline_countdown_version = CreateConVar("l4d2_adrenaline_countdown_version", PLUGIN_VERSION, PLUGIN_DESCRIPTION, CVAR_FLAGS_PLUGIN_VERSION);
        this.l4d2_adrenaline_countdown_enable  = CreateConVar("l4d2_adrenaline_countdown_enable", "1", "Enable/Disable the plugin.\n0 = Disable, 1 = Enable.", CVAR_FLAGS, true, 0.0, true, 1.0);
        this.l4d2_adrenaline_countdown_type    = CreateConVar("l4d2_adrenaline_countdown_type", "2", "Which type of display should be used.\n0 = None, 1 = Chat, 2 = Hint, 4 = Center.\nAdd numbers greater than 0 for multiple options.\nExample: \"6\" displays in hint and center.", CVAR_FLAGS, true, 0.0, true, 7.0);

        this.l4d2_adrenaline_countdown_enable.AddChangeHook(Event_ConVarChanged);
        this.l4d2_adrenaline_countdown_type.AddChangeHook(Event_ConVarChanged);

        AutoExecConfig(true, CONFIG_FILENAME);
    }
}

/****************************************************************************************************/

enum struct PluginData
{
    EngineVersion engine;
    bool isL4D2;

    PluginCvars cvars;
    bool enable;
    int type;

    bool sendChat;
    bool sendHint;
    bool sendCenter;
    bool sendPlain;

    bool eventsHooked;

    Handle checkTimer;
    Handle countdownTimer[MAXPLAYERS + 1]; // Per client, fires when the remaining time reaches the next whole second. Not null = countdown running

    void GetEngine()
    {
        this.engine = GetEngineVersion();
        this.isL4D2 = (this.engine == Engine_Left4Dead2);
    }

    void Init()
    {
        this.LoadPluginTranslations();
        this.cvars.Init();
        this.RegisterCmds();
    }

    void LoadPluginTranslations()
    {
        char path[PLATFORM_MAX_PATH];
        BuildPath(Path_SM, path, sizeof(path), "translations/%s.txt", TRANSLATION_FILENAME);

        if (!FileExists(path))
            SetFailState("Missing required translation file on \"translations/%s.txt\", please re-download.", TRANSLATION_FILENAME);

        LoadTranslations(TRANSLATION_FILENAME);
    }

    void GetCvarValues()
    {
        this.enable = this.cvars.l4d2_adrenaline_countdown_enable.BoolValue;
        this.type = this.cvars.l4d2_adrenaline_countdown_type.IntValue;

        this.sendChat = (this.type & FLAG_TYPE_CHAT) != 0;
        this.sendHint = (this.type & FLAG_TYPE_HINT) != 0;
        this.sendCenter = (this.type & FLAG_TYPE_CENTER) != 0;
        this.sendPlain = (this.sendHint || this.sendCenter); // Hint and center text do not support colors

        if (this.enable && this.type != 0)
            this.Start();
        else
            this.Stop();
    }

    void Start()
    {
        this.HookEvents();

        if (this.checkTimer != null)
            return;

        // Not flagged with TIMER_FLAG_NO_MAPCHANGE, keeps running between maps
        this.checkTimer = CreateTimer(CHECK_INTERVAL, Timer_CheckAdrenaline, _, TIMER_REPEAT);
    }

    void Stop()
    {
        this.UnhookEvents();

        delete this.checkTimer;

        for (int client = 1; client <= MaxClients; client++)
            delete this.countdownTimer[client];
    }

    void HookEvents()
    {
        if (this.eventsHooked)
            return;

        HookEvent("adrenaline_used", Event_AdrenalineUsed);

        this.eventsHooked = true;
    }

    void UnhookEvents()
    {
        if (!this.eventsHooked)
            return;

        UnhookEvent("adrenaline_used", Event_AdrenalineUsed);

        this.eventsHooked = false;
    }

    void ResetClient(int client)
    {
        delete this.countdownTimer[client];
    }

    void OnAdrenalineUsed(int client)
    {
        if (client == 0)
            return;

        if (IsFakeClient(client))
            return;

        this.StartCountdown(client);
    }

    // Starts the countdown of effects not started by the "adrenaline_used" event (e.g. late load or idle takeover)
    void CheckAdrenaline()
    {
        for (int client = 1; client <= MaxClients; client++)
        {
            if (!IsClientInGame(client))
                continue;

            if (IsFakeClient(client))
                continue;

            // Countdown already running
            if (this.countdownTimer[client] != null)
                continue;

            this.StartCountdown(client);
        }
    }

    void StartCountdown(int client)
    {
        float remaining = Terror_GetAdrenalineTime(client);

        if (remaining <= 0.0)
            return;

        // Restarts a running countdown, the effect may have been renewed (e.g. adrenaline used again)
        delete this.countdownTimer[client];

        this.UpdateCountdown(client, remaining);
    }

    /**
     * Called by the countdown timer, when the remaining time reaches the next whole second (or the effect ends).
     */
    void OnCountdownTimer(int client)
    {
        this.countdownTimer[client] = null; // One-shot timer, already finished

        float remaining = Terror_GetAdrenalineTime(client);

        // Effect ended, or stopped before the end
        if (remaining <= 0.0)
        {
            this.DisplayEnded(client);
            return;
        }

        this.UpdateCountdown(client, remaining);
    }

    // Displays the remaining time and schedules the next update to when it reaches the next whole second (the last one fires when the effect ends)
    void UpdateCountdown(int client, float remaining)
    {
        int seconds = RoundToCeil(remaining);

        this.DisplayRemainingTime(client, seconds);

        this.countdownTimer[client] = CreateTimer(remaining - float(seconds - 1), Timer_Countdown, GetClientUserId(client));
    }

    void DisplayRemainingTime(int client, int seconds)
    {
        char message[MESSAGE_BUFFER_SIZE];
        FormatEx(message, sizeof(message), "%T", "Adrenaline Remaining Time", client, seconds);

        this.PrintMessage(client, message, sizeof(message));
    }

    void DisplayEnded(int client)
    {
        char message[MESSAGE_BUFFER_SIZE];
        FormatEx(message, sizeof(message), "%T", "Adrenaline Ended", client);

        this.PrintMessage(client, message, sizeof(message));
    }

    void PrintMessage(int client, char[] message, int maxlength)
    {
        if (this.sendChat)
            CPrintToChat(client, "%s", message);

        // Hint and center text do not support colors
        if (this.sendPlain)
        {
            CRemoveTags(message, maxlength);

            if (this.sendHint)
                PrintHintText(client, "%s", message);

            if (this.sendCenter)
                PrintCenterText(client, "%s", message);
        }
    }

    void RegisterCmds()
    {
        RegAdminCmd("sm_print_cvars_l4d2_adrenaline_countdown", Cmd_PrintCvars, ADMFLAG_ROOT, "Print the plugin related cvars and their respective values to the console.");
    }

    void PrintCvars(int client)
    {
        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
        PrintToConsole(client, "-------------- Plugin Cvars (l4d2_adrenaline_countdown) --------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "l4d2_adrenaline_countdown_version : %s", PLUGIN_VERSION);
        PrintToConsole(client, "l4d2_adrenaline_countdown_enable : %d (%s)", this.enable, this.enable ? "true" : "false");
        PrintToConsole(client, "l4d2_adrenaline_countdown_type : %d (CHAT = %s | HINT = %s | CENTER = %s)", this.type,
            this.sendChat ? "true" : "false",
            this.sendHint ? "true" : "false",
            this.sendCenter ? "true" : "false");
        PrintToConsole(client, "");
        PrintToConsole(client, "---------------------------- Other Infos -----------------------------");
        PrintToConsole(client, "");
        PrintToConsole(client, "Game : Left 4 Dead 2");
        PrintToConsole(client, "Events Hooked : %d (%s)", this.eventsHooked, this.eventsHooked ? "true" : "false");
        PrintToConsole(client, "Check Timer Running : %d (%s)", this.checkTimer != null, this.checkTimer != null ? "true" : "false");
        PrintToConsole(client, "");
        this.PrintAdrenalineActive(client);
        PrintToConsole(client, "");
        PrintToConsole(client, "======================================================================");
        PrintToConsole(client, "");
    }

    void PrintAdrenalineActive(int client)
    {
        PrintToConsole(client, "Adrenalines active :");

        for (int target = 1; target <= MaxClients; target++)
        {
            if (!IsClientInGame(target))
                continue;

            float remaining = Terror_GetAdrenalineTime(target);

            if (remaining <= 0.0)
                continue;

            PrintToConsole(client, "%d %N - Remaining time: %d - Countdown running: %s", GetClientUserId(target), target, RoundToCeil(remaining), this.countdownTimer[target] != null ? "true" : "false");
        }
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

    if (!plugin.isL4D2)
    {
        strcopy(error, err_max, "This plugin only runs in \"Left 4 Dead 2\" game");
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
// Events
// ====================================================================================================
void Event_AdrenalineUsed(Event event, const char[] name, bool dontBroadcast)
{
    plugin.OnAdrenalineUsed(GetClientOfUserId(event.GetInt("userid")));
}

// ====================================================================================================
// Clients
// ====================================================================================================
public void OnClientDisconnect(int client)
{
    plugin.ResetClient(client);
}

// ====================================================================================================
// Timers
// ====================================================================================================
Action Timer_CheckAdrenaline(Handle timer)
{
    plugin.CheckAdrenaline();

    return Plugin_Continue;
}

/****************************************************************************************************/

Action Timer_Countdown(Handle timer, int userid)
{
    int client = GetClientOfUserId(userid);

    if (client == 0)
        return Plugin_Stop;

    plugin.OnCountdownTimer(client);

    return Plugin_Stop;
}

// ====================================================================================================
// Admin Commands
// ====================================================================================================
Action Cmd_PrintCvars(int client, int args)
{
    plugin.PrintCvars(client);

    return Plugin_Handled;
}

#if !defined _lux_library_included
// ====================================================================================================
// left4dhooks_lux_library.inc fallback (only compiled when left4dhooks_lux_library.inc is not available).
// Thanks to Lux and Silvers.
// ====================================================================================================
/**
 * Returns the remaining duration of a Survivor's adrenaline effect.
 * Based on the "Terror_GetAdrenalineTime" stock from the Left4DHooks "left4dhooks_lux_library.inc". Thanks to Lux and Silvers.
 *
 * @param client          Client index.
 * @return                Remaining duration or -1.0 if there's no effect.
 */
float Terror_GetAdrenalineTime(int client)
{
    // countdownTimer address of the adrenaline effect, stored right before "m_bAdrenalineActive"
    static int timerAddress = -1;
    if (timerAddress == -1)
        timerAddress = FindSendPropInfo("CTerrorPlayer", "m_bAdrenalineActive") - 12;

    if (GetEntProp(client, Prop_Send, "m_bAdrenalineActive", 1) < 1)
        return -1.0;

    // timerAddress + 8 = Timestamp (game time when the effect ends)
    float gameTime = GetGameTime();
    float endTime = GetEntDataFloat(client, timerAddress + 8);

    if (endTime <= gameTime)
        return -1.0;

    return endTime - gameTime;
}

#endif // !_lux_library_included

#if !defined _colors_included
// ====================================================================================================
// colors.inc fallback (only compiled when colors.inc is not available).
// ====================================================================================================
#define MAX_MESSAGE_LENGTH            250

/* { tag, code } */
char CTag[][][] =
{
    { "{default}",    "\x01" },
    { "{lightgreen}", "\x03" },
    { "{orange}",     "\x04" },
    { "{olive}",      "\x05" }
};

/****************************************************************************************************/

/**
 * Removes the color tags from a string.
 *
 * @param message       String to strip.
 * @param maxlength     Maximum size of the string buffer.
 */
void CRemoveTags(char[] message, int maxlength)
{
    for (int i = 0; i < sizeof(CTag); i++)
        ReplaceString(message, maxlength, CTag[i][0], "");
}

/****************************************************************************************************/

/**
 * Prints a message to a specific client in the chat area.
 * Supports color tags.
 *
 * @param client        Client index.
 * @param message       Message (formatting rules).
 */
void CPrintToChat(int client, const char[] message, any ...)
{
    char buffer[MAX_MESSAGE_LENGTH];
    VFormat(buffer, sizeof(buffer), message, 3);

    for (int i = 0; i < sizeof(CTag); i++)
        ReplaceString(buffer, sizeof(buffer), CTag[i][0], CTag[i][1]);

    // Message must start with a color code, otherwise colors may not render
    PrintToChat(client, "\x01%s", buffer);
}

#endif // !defined _colors_included