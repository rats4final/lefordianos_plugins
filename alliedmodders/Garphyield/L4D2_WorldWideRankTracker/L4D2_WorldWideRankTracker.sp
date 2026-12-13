#include <sourcemod>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "1.0"
#define TOTAL_SERVERS 25000
#define PLAYERS_PER_RANK 6
#define MAX_SAFE_PLAYERS 2147483000 // safe cap just in case someone did integer overflow for giggles (2,147,483,647)

Database g_hDatabase = null;
StringMap g_hSessionSteamIDs = null;

int g_iDbPlayersServed = 0;

public Plugin myinfo =
{
    name = "L4D2 Server World Wide Rank & Tracker",
    author = "Garphyield",
    description = "Accurately tracks players served via SQLite and dynamically calculates server rank",
    version = PLUGIN_VERSION,
    url = "https://steamcommunity.com/id/TheFub4r"
};

public void OnPluginStart()
{
    g_hSessionSteamIDs = new StringMap();

    // admin command to zero the counter (requires flag ROOT 'z')
    RegAdminCmd("sm_flush_players", Command_FlushPlayers, ADMFLAG_ROOT, "Resets the SQLite tracked players count back to 0");

    HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);

    char error[256];
    g_hDatabase = SQLite_UseDatabase("WorldWideRankTrackerDB", error, sizeof(error));
    if (g_hDatabase == null)
    {
        LogError("Database connection failed: %s", error);
        return;
    }

    g_hDatabase.Query(SQL_OnTableCreated, "CREATE TABLE IF NOT EXISTS players_served (id INTEGER PRIMARY KEY, extra_players INTEGER DEFAULT 0);");
}

public Action Command_FlushPlayers(int client, int args)
{
    g_iDbPlayersServed = 0;
    g_hSessionSteamIDs.Clear();

    if (g_hDatabase != null)
    {
        g_hDatabase.Query(SQL_OnErrorCheck, "UPDATE players_served SET extra_players = 0 WHERE id = 1;");
    }

    RankUpdate();
    ReplyToCommand(client, "[World Wide Rank Tracker] Player Counter in SQLite flushed - set to 0");
    return Plugin_Handled;
}

public void SQL_OnTableCreated(Database db, DBResultSet results, const char[] error, any data)
{
    if (results == null)
    {
        LogError("Failed to create table: %s", error);
        return;
    }

    g_hDatabase.Query(SQL_OnRowInit, "INSERT OR IGNORE INTO players_served (id, extra_players) VALUES (1, 0);");
}

public void SQL_OnRowInit(Database db, DBResultSet results, const char[] error, any data)
{
    if (results == null)
    {
        LogError("Failed to initialize row: %s", error);
        return;
    }

    g_hDatabase.Query(SQL_OnLoadCount, "SELECT extra_players FROM players_served WHERE id = 1;");
}

public void SQL_OnLoadCount(Database db, DBResultSet results, const char[] error, any data)
{
    if (results != null && results.FetchRow())
    {
        int loadedCount = results.FetchInt(0);

        // prevent integer overflow
        if (loadedCount < 0 || loadedCount > MAX_SAFE_PLAYERS)
        {
            LogMessage("[World Wide Rank Tracker] Out-of-bounds value found in database (%d). Nice try :).", loadedCount);
            loadedCount = MAX_SAFE_PLAYERS;

            if (g_hDatabase != null)
            {
                char query[128];
                Format(query, sizeof(query), "UPDATE players_served SET extra_players = %d WHERE id = 1;", loadedCount);
                g_hDatabase.Query(SQL_OnErrorCheck, query);
            }
        }

        g_iDbPlayersServed = loadedCount;
        RankUpdate();
    }
}

public void SQL_OnErrorCheck(Database db, DBResultSet results, const char[] error, any data)
{
    if (results == null)
    {
        LogError("Failed to update player count: %s", error);
    }
}

public void OnMapStart()
{
    CreateTimer(2.0, Timer_DelayedRankUpdate, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    CreateTimer(1.0, Timer_DelayedRankUpdate, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void OnClientPutInServer(int client)
{
    if (IsFakeClient(client))
        return;

    CreateTimer(1.0, Timer_DelayedRankUpdate, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_DelayedRankUpdate(Handle timer)
{
    RankUpdate();
    return Plugin_Stop;
}

public void OnClientPostAdminCheck(int client)
{
    if (IsFakeClient(client))
        return;

    char authId[32];
    if (!GetClientAuthId(client, AuthId_Steam2, authId, sizeof(authId)))
        return;

    // prevent duplicates on map transitions from one player during current server session
    bool dummy;
    if (!g_hSessionSteamIDs.GetValue(authId, dummy))
    {
        g_hSessionSteamIDs.SetValue(authId, true);

        // stop incrementing if we hit the safe 32-bit integer ceiling
        if (g_iDbPlayersServed < MAX_SAFE_PLAYERS)
        {
            g_iDbPlayersServed++;

            if (g_hDatabase != null)
            {
                g_hDatabase.Query(SQL_OnErrorCheck, "UPDATE players_served SET extra_players = extra_players + 1 WHERE id = 1;");
            }
        }
    }

    RankUpdate();
}

void RankUpdate()
{
    int safeServed = g_iDbPlayersServed;
    if (safeServed < 0)
    {
        safeServed = 0;
    }

    int step = PLAYERS_PER_RANK;
    if (step < 1)
    {
        step = 1;
    }

    /* formula: 25000 - (players_served / 6)
    my reasoning being - 162,399 unique concurrent players in 2013
    https://gamemonitoring.net says 25 081 servers so dividing numbers gives ~6,47, so I rounded it down to 6
    */
    int rankGain = safeServed / step;
    int calculatedRank = TOTAL_SERVERS - rankGain;
    
    // protect first place so we never flip the counter
    if (calculatedRank < 1)
    {
        calculatedRank = 1;
    }

    GameRules_SetProp("m_iServerRank", calculatedRank, 4, 0, true);
    GameRules_SetProp("m_iServerPlayerCount", safeServed, 4, 0, true);
}