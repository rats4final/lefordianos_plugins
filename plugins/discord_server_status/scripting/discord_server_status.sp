#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <ripext>
#include <left4dhooks>
#include <lef_mapnames>

/*
 * Discord Server Status by Haze_of_dream (1.0), patched for the Lefordianos server (1.0-lef1).
 * The original is in alliedmodders/Haze_of_dream/discord_server_status/. Our changes:
 *   - the webhook and the address are never written to the plugin's autoexec cfg (FCVAR_DONTRECORD):
 *     they go in the server's ignored cfg/secrets_server.cfg, because cfg/sourcemod/ is kept in git;
 *   - the ID of the status message is kept in data/discord_server_status.txt (also out of git), not in
 *     the cfg;
 *   - Spanish text, official map names, the versus campaign score instead of frags (meaningless in L4D2);
 *   - "updated <relative time>" (Discord's <t:unix:R>) so a stale message (server off) shows it. It
 *     replaces the embed timestamp, which was built with FormatTime("%z"): on Windows that gives the
 *     time zone's name, not its offset, so the time came out hours off;
 *   - also updated when a player joins or leaves (a few seconds later, one edit for a burst), and right
 *     away when the last one leaves: an empty server stops ticking, so a delayed edit would never run;
 *   - no address line unless sm_discordstatus_address is set (on a home server hostip is a LAN address).
 */

public Plugin myinfo =
{
    name        = "Discord Server Status",
    author      = "Haze_of_dream (lef1: Lefordianos)",
    description = "Keeps one Discord message with the server's map, players and score up to date.",
    version     = "1.0-lef1",
    url         = "https://github.com/rats4final/lefordianos_plugins"
};

#define TEAM_SPECTATOR      1
#define TEAM_SURVIVOR       2
#define TEAM_INFECTED       3

// Discord limits: embed description 4096 characters.
#define MAX_DESCRIPTION     4000

// Seconds to wait after a player joins or leaves, so a burst of joins is one edit.
#define PLAYER_CHANGE_DELAY 10.0

#define MESSAGE_ID_FILE     "data/discord_server_status.txt"

ConVar g_hWebhook;
ConVar g_hAddress;
ConVar g_hInterval;
ConVar g_hOnMapStart;
ConVar g_hIncludeBots;
ConVar g_hColor;

ConVar g_hHostname;
ConVar g_hMaxPlayers;   // l4dtoolz's sv_maxplayers, when it exists

Handle g_hTimer = null;
Handle g_hChangeTimer = null;

char g_sMessageId[32];
char g_sIdPath[PLATFORM_MAX_PATH];

bool g_bPosting;		// A new message is being created; don't create a second one before its ID is known.

public void OnPluginStart()
{
    g_hWebhook = CreateConVar("sm_discordstatus_webhook", "",
        "Discord webhook URL the status embed is posted to. A password: set it in cfg/secrets_server.cfg.",
        FCVAR_PROTECTED | FCVAR_DONTRECORD);
    g_hAddress = CreateConVar("sm_discordstatus_address", "",
        "Address shown in the embed (e.g. 1.2.3.4:27015). Empty = no address line.",
        FCVAR_PROTECTED | FCVAR_DONTRECORD);
    g_hInterval = CreateConVar("sm_discordstatus_interval", "5",
        "Minutes between automatic status updates while players are on. 0 = off",
        FCVAR_NOTIFY, true, 0.0);
    g_hOnMapStart = CreateConVar("sm_discordstatus_mapstart", "1",
        "Update the status once shortly after each map starts", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_hIncludeBots = CreateConVar("sm_discordstatus_bots", "0",
        "List bots in the player list", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_hColor = CreateConVar("sm_discordstatus_color", "12597547",
        "Embed color as a decimal RGB value (12597547 = the server's red)", FCVAR_NOTIFY, true, 0.0, true, 16777215.0);

    AutoExecConfig(true, "discord_server_status");

    g_hHostname = FindConVar("hostname");

    g_hInterval.AddChangeHook(OnIntervalChanged);

    HookEvent("player_disconnect", Event_PlayerDisconnect, EventHookMode_Pre);

    RegAdminCmd("sm_discordstatus", Cmd_DiscordStatus, ADMFLAG_GENERIC, "Updates the server status message on Discord.");

    BuildPath(Path_SM, g_sIdPath, sizeof(g_sIdPath), MESSAGE_ID_FILE);
    LoadMessageId();
}

public void OnAllPluginsLoaded()
{
    g_hMaxPlayers = FindConVar("sv_maxplayers");
}

public void OnConfigsExecuted()
{
    RestartTimer();
    // Short delay so the map and hostname have settled and players have started joining.
    if (g_hOnMapStart.BoolValue)
        CreateTimer(30.0, Timer_MapStart, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void OnMapEnd()
{
    // Both timers are created with TIMER_FLAG_NO_MAPCHANGE and die on map change.
    g_hTimer = null;
    g_hChangeTimer = null;
}

public void OnIntervalChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
    RestartTimer();
}

void RestartTimer()
{
    delete g_hTimer;

    float minutes = g_hInterval.FloatValue;
    if (minutes > 0.0)
        g_hTimer = CreateTimer(minutes * 60.0, Timer_Interval, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_MapStart(Handle timer)
{
    SendStatus();
    return Plugin_Stop;
}

public Action Timer_Interval(Handle timer)
{
    SendStatus();
    return Plugin_Continue;
}

public void OnClientPostAdminCheck(int client)
{
    if (!IsFakeClient(client))
        QueueUpdate();
}

// player_disconnect is only fired for real disconnects, not for the brief one at every map change.
public void Event_PlayerDisconnect(Event event, const char[] name, bool dontBroadcast)
{
    if (event.GetBool("bot"))
        return;

    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client <= 0 || !IsClientInGame(client) || IsFakeClient(client))
        return;

    // The last human leaving: the server stops ticking right after, so a delayed update would never run.
    if (CountHumans(client) == 0)
    {
        delete g_hChangeTimer;
        SendStatus(client);
        return;
    }

    QueueUpdate();
}

void QueueUpdate()
{
    if (g_hChangeTimer == null)
        g_hChangeTimer = CreateTimer(PLAYER_CHANGE_DELAY, Timer_PlayerChange, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_PlayerChange(Handle timer)
{
    g_hChangeTimer = null;
    SendStatus();
    return Plugin_Stop;
}

public Action Cmd_DiscordStatus(int client, int args)
{
    if (SendStatus())
        ReplyToCommand(client, "[Discord Status] Status sent.");
    else
        ReplyToCommand(client, "[Discord Status] sm_discordstatus_webhook is not set.");

    return Plugin_Handled;
}

// =====================
// Sending
// =====================

// Edits the saved status message, or posts a new one when there is none yet.
// leaving = a client that is disconnecting and must not be listed (0 = none).
bool SendStatus(int leaving = 0)
{
    char webhook[512];
    g_hWebhook.GetString(webhook, sizeof(webhook));
    TrimString(webhook);

    if (webhook[0] == '\0')
        return false;

    if (g_sMessageId[0] == '\0')
    {
        PostNewMessage(webhook, leaving);
        return true;
    }

    // {webhook}/messages/{id}, keeping any query string (e.g. thread_id) at the end.
    char base[512], query[256], url[640];
    SplitWebhook(webhook, base, sizeof(base), query, sizeof(query));
    FormatEx(url, sizeof(url), "%s/messages/%s%s%s", base, g_sMessageId, query[0] ? "?" : "", query);

    JSONObject payload = BuildPayload(leaving);
    HTTPRequest request = new HTTPRequest(url);
    request.Patch(payload, OnEditResponse);
    delete payload;

    return true;
}

void PostNewMessage(const char[] webhook, int leaving = 0)
{
    if (g_bPosting)
        return;

    g_bPosting = true;

    // wait=true makes Discord return the created message, which holds its ID.
    char base[512], query[256], url[800];
    SplitWebhook(webhook, base, sizeof(base), query, sizeof(query));
    FormatEx(url, sizeof(url), "%s?wait=true%s%s", base, query[0] ? "&" : "", query);

    JSONObject payload = BuildPayload(leaving);
    HTTPRequest request = new HTTPRequest(url);
    request.Post(payload, OnPostResponse);
    delete payload;
}

public void OnPostResponse(HTTPResponse response, any value, const char[] error)
{
    g_bPosting = false;

    if (error[0] != '\0')
    {
        LogError("[Discord Status] Webhook request failed: %s", error);
        return;
    }

    if (response.Status != HTTPStatus_OK || response.Data == null)
    {
        LogError("[Discord Status] Webhook returned HTTP %d", response.Status);
        return;
    }

    JSONObject message = view_as<JSONObject>(response.Data);
    if (!message.GetString("id", g_sMessageId, sizeof(g_sMessageId)))
        return;

    SaveMessageId();
}

public void OnEditResponse(HTTPResponse response, any value, const char[] error)
{
    if (error[0] != '\0')
    {
        LogError("[Discord Status] Webhook request failed: %s", error);
        return;
    }

    // The message was deleted (or the webhook changed): forget it and post a fresh one.
    if (response.Status == HTTPStatus_NotFound)
    {
        g_sMessageId[0] = '\0';
        SaveMessageId();

        char webhook[512];
        g_hWebhook.GetString(webhook, sizeof(webhook));
        TrimString(webhook);
        if (webhook[0] != '\0')
            PostNewMessage(webhook);
        return;
    }

    if (response.Status != HTTPStatus_OK)
        LogError("[Discord Status] Editing the status message returned HTTP %d", response.Status);
}

// "https://.../webhooks/id/token?thread_id=1" -> base "https://.../webhooks/id/token", query "thread_id=1".
void SplitWebhook(const char[] webhook, char[] base, int baseLen, char[] query, int queryLen)
{
    strcopy(base, baseLen, webhook);
    query[0] = '\0';

    int pos = FindCharInString(base, '?');
    if (pos != -1)
    {
        strcopy(query, queryLen, base[pos + 1]);
        base[pos] = '\0';
    }

    // No trailing slash, so "/messages/..." can be appended.
    int len = strlen(base);
    if (len > 0 && base[len - 1] == '/')
        base[len - 1] = '\0';
}

// The status message's ID lives in its own file (not in git), so the same message keeps being edited
// after a restart or an update.
void LoadMessageId()
{
    g_sMessageId[0] = '\0';

    File file = OpenFile(g_sIdPath, "r");
    if (file == null)
        return;

    file.ReadLine(g_sMessageId, sizeof(g_sMessageId));
    delete file;
    TrimString(g_sMessageId);
}

void SaveMessageId()
{
    File file = OpenFile(g_sIdPath, "w");
    if (file == null)
    {
        LogError("[Discord Status] Could not write the message ID to %s", g_sIdPath);
        return;
    }

    file.WriteLine("%s", g_sMessageId);
    delete file;
}

// =====================
// Embed
// =====================

JSONObject BuildPayload(int leaving)
{
    char hostname[128], address[64], map[PLATFORM_MAX_PATH], mapName[96], players[MAX_DESCRIPTION];
    g_hHostname.GetString(hostname, sizeof(hostname));
    g_hAddress.GetString(address, sizeof(address));
    TrimString(address);
    GetCurrentMap(map, sizeof(map));

    int count = BuildPlayerList(players, sizeof(players), leaving);

    char line[96];
    FormatEx(line, sizeof(line), "\n\nActualizado <t:%d:R>", GetTime());
    StrCat(players, sizeof(players), line);

    JSONArray fields = new JSONArray();

    char text[PLATFORM_MAX_PATH + 128];
    if (LefMapName(map, mapName, sizeof(mapName)))
        FormatEx(text, sizeof(text), "%s\n`%s`", mapName, map);
    else
        FormatEx(text, sizeof(text), "`%s`", map);
    AddField(fields, "Mapa", text, true);

    FormatEx(text, sizeof(text), "%d/%d", count, GetMaxHumans());
    AddField(fields, "Jugadores", text, true);

    if (IsVersus())
    {
        // Campaign score so far (it only changes at the end of each round), for the team now on each side.
        bool flipped = GameRules_GetProp("m_bAreTeamsFlipped") != 0;
        int survivors = L4D2Direct_GetVSCampaignScore(flipped ? 1 : 0);
        int infected = L4D2Direct_GetVSCampaignScore(flipped ? 0 : 1);
        FormatEx(text, sizeof(text), "Supervivientes %d\nInfectados %d", survivors, infected);
        AddField(fields, "Puntaje de la campaña", text, true);
    }

    if (address[0] != '\0')
    {
        FormatEx(text, sizeof(text), "`connect %s`", address);
        AddField(fields, "Entrar (consola del juego)", text, false);
    }

    JSONObject embed = new JSONObject();
    embed.SetString("title", hostname);
    embed.SetString("description", players);
    embed.SetInt("color", g_hColor.IntValue);
    embed.Set("fields", fields);
    delete fields;

    JSONObject footer = new JSONObject();
    footer.SetString("text", "Solo funciona mientras el servidor está prendido");
    embed.Set("footer", footer);
    delete footer;

    JSONArray embeds = new JSONArray();
    embeds.Push(embed);
    delete embed;

    JSONObject payload = new JSONObject();
    payload.Set("embeds", embeds);
    delete embeds;

    return payload;
}

void AddField(JSONArray fields, const char[] name, const char[] value, bool inline)
{
    JSONObject field = new JSONObject();
    field.SetString("name", name);
    field.SetString("value", value);
    field.SetBool("inline", inline);
    fields.Push(field);
    delete field;
}

// Human players in game, not counting `leaving`.
int CountHumans(int leaving = 0)
{
    int humans = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (i != leaving && IsClientInGame(i) && !IsFakeClient(i))
            humans++;
    }
    return humans;
}

// The most human players the server takes: l4dtoolz's sv_maxplayers when set, else the game's maximum.
int GetMaxHumans()
{
    if (g_hMaxPlayers != null && g_hMaxPlayers.IntValue > 0)
        return g_hMaxPlayers.IntValue;
    return GetMaxHumanPlayers();
}

// One line per player, grouped by team and sorted by name. Returns how many humans are listed.
int BuildPlayerList(char[] buffer, int maxlen, int leaving)
{
    int clients[MAXPLAYERS];
    int total = 0;
    int humans = 0;
    bool bots = g_hIncludeBots.BoolValue;
    bool infected = IsVersus();

    for (int i = 1; i <= MaxClients; i++)
    {
        if (i == leaving || !IsClientInGame(i) || IsClientSourceTV(i))
            continue;

        // Outside versus the infected team is only the AI director's special infected.
        if (!infected && GetClientTeam(i) == TEAM_INFECTED)
            continue;

        bool fake = IsFakeClient(i);
        if (!fake)
            humans++;

        if (fake && !bots)
            continue;

        clients[total++] = i;
    }

    SortCustom1D(clients, total, SortPlayers);

    buffer[0] = '\0';

    if (total == 0)
    {
        strcopy(buffer, maxlen, "*Nadie jugando ahora.*");
        return humans;
    }

    char name[MAX_NAME_LENGTH * 2], line[160];
    int lastTeam = -1;

    for (int i = 0; i < total; i++)
    {
        int client = clients[i];
        int team = GetClientTeam(client);

        if (team != lastTeam)
        {
            lastTeam = team;
            FormatEx(line, sizeof(line), "%s__%s__\n", (i == 0) ? "" : "\n", GetTeamLabel(team));
            if (!AppendLine(buffer, maxlen, line, total - i))
                break;
        }

        GetClientName(client, name, sizeof(name));
        EscapeMarkdown(name, sizeof(name));

        FormatEx(line, sizeof(line), "%s%s\n", name, IsFakeClient(client) ? " (bot)" : "");
        if (!AppendLine(buffer, maxlen, line, total - i))
            break;
    }

    return humans;
}

// Appends a line, or a "...and N more" note when the line would not fit.
bool AppendLine(char[] buffer, int maxlen, const char[] line, int remaining)
{
    if (strlen(buffer) + strlen(line) < maxlen - 64)
    {
        StrCat(buffer, maxlen, line);
        return true;
    }

    char more[32];
    FormatEx(more, sizeof(more), "*...y %d más*", remaining);
    StrCat(buffer, maxlen, more);
    return false;
}

public int SortPlayers(int a, int b, const int[] array, Handle hndl)
{
    int teamA = GetTeamOrder(GetClientTeam(a));
    int teamB = GetTeamOrder(GetClientTeam(b));

    if (teamA != teamB)
        return teamA - teamB;

    char nameA[MAX_NAME_LENGTH], nameB[MAX_NAME_LENGTH];
    GetClientName(a, nameA, sizeof(nameA));
    GetClientName(b, nameB, sizeof(nameB));
    return strcmp(nameA, nameB, false);
}

int GetTeamOrder(int team)
{
    switch (team)
    {
        case TEAM_SURVIVOR: return 0;
        case TEAM_INFECTED: return 1;
        case TEAM_SPECTATOR: return 2;
    }
    return 3;
}

char[] GetTeamLabel(int team)
{
    char label[24];
    switch (team)
    {
        case TEAM_SURVIVOR:  strcopy(label, sizeof(label), "Supervivientes");
        case TEAM_INFECTED:  strcopy(label, sizeof(label), "Infectados");
        case TEAM_SPECTATOR: strcopy(label, sizeof(label), "Espectadores");
        default:             strcopy(label, sizeof(label), "Entrando");
    }
    return label;
}

// =====================
// Utilities
// =====================

// Versus-style game mode (versus, teamversus, and mutations based on versus such as Taaannnk!!).
bool IsVersus()
{
    return L4D_GetGameModeType() == GAMEMODE_VERSUS;
}

// Stops player names from breaking the embed's Markdown.
void EscapeMarkdown(char[] text, int maxlen)
{
    static const char chars[][] = { "\\", "*", "_", "~", "`", "|", ">" };
    static const char escaped[][] = { "\\\\", "\\*", "\\_", "\\~", "\\`", "\\|", "\\>" };

    for (int i = 0; i < sizeof(chars); i++)
        ReplaceString(text, maxlen, chars[i], escaped[i]);
}
