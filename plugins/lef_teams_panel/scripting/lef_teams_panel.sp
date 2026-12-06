/**
 * Lefordianos Teams Panel
 *
 * A rewrite of "Jesters Players Panel and Switch Menu" by -=BwA=- Jester
 * (which itself built on TeamSWITCH by SkyDavid, l4d_teamspanel by OtterNas3
 * and SpecStaysSpec by DieTeetasse). The original lives in
 * alliedmodders/BwA-Jester/ for reference.
 *
 * What it does:
 *  - !teams       shows who is on each team, and lets players join one.
 *  - !lastteams   shows the teams saved at the end of the last round.
 *  - !swapwith    asks a player on another team to trade places with you.
 *  - A "Team Management" category in the SourceMod !admin menu to move,
 *    swap, flip, shuffle, balance and restore teams.
 *  - Balance hints: a player who joins the team that already has 2+ more humans is told
 *    how to switch, and spectators are told when there's a free spot (a bot) to take.
 *  - Balanced shuffle: splits the players so both teams are as even as possible.
 *    A player's strength is their lef_ranks points once they have enough ranked maps;
 *    otherwise their level from configs/lef_roster.cfg (our regulars) or the default
 *    level, turned into points (level 3 = 1000, each level = lef_teams_level_points).
 *
 * What it deliberately leaves to other plugins (see README.md):
 *  - Join/spectate commands  -> l4d_afk_commands or playermanagement.
 *    When one of those is loaded, joining from the panel goes through it,
 *    so its anti-abuse rules still apply.
 *  - Pausing                 -> pause.smx
 *  - Keeping spectators spec -> l4d2_spec_stays_spec
 *  - Automatic team repair   -> l4d2_fix_team_shuffle
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <colors>
#undef REQUIRE_PLUGIN
#include <adminmenu>

#define PLUGIN_VERSION "2.2.0"

#define TEAM_NONE      0
#define TEAM_SPECTATOR 1
#define TEAM_SURVIVOR  2
#define TEAM_INFECTED  3

#define ZC_TANK 8

// Which campaign team a saved player belonged to. In versus the two teams trade
// sides every round, so we remember "team A / team B" instead of "survivor /
// infected", and work out the side again when restoring.
#define SLOT_SPECTATOR -1
#define SLOT_TEAM_A    0
#define SLOT_TEAM_B    1

#define ROSTER_FILE    "configs/lef_roster.cfg"
#define MAX_BALANCE    16   // 2^16 splits to try at most

#define PANEL_TIME     20
#define PANEL_NAME_LEN 20

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Teams Panel",
	author      = "rats4final; original by -=BwA=- Jester",
	description = "Teams panel, player swap requests and admin team management",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

stock const char g_sClassNames[][] = { "", "Smoker", "Boomer", "Hunter", "Spitter", "Jockey", "Charger", "Witch", "Tank" };

enum struct SavedPlayer
{
	char auth[32];
	char name[MAX_NAME_LENGTH];
	int  slot;
}

enum struct RosterEntry
{
	char name[MAX_NAME_LENGTH];
	int  level;
}

ArrayList g_aLastTeams;
StringMap g_smRoster;
char      g_sLastTeamsMap[64];

ConVar
	g_cvJoinFromPanel,
	g_cvSwapRequests,
	g_cvRequestTimeout,
	g_cvRequestCooldown,
	g_cvBalanceHints,
	g_cvSpecHintInterval,
	g_cvRosterLevel,
	g_cvLevelPoints,
	g_cvRankedGames,
	g_cvRandomLevel,
	g_cvSurvivorLimit,
	g_cvMaxInfected;

TopMenu       g_hTopMenu;
TopMenuObject g_tmoCategory = INVALID_TOPMENUOBJECT;

// Admin menu flow, kept per admin so two admins don't step on each other.
int g_iMenuFirstTarget[MAXPLAYERS + 1];

// Swap requests, indexed by the player who was asked.
int   g_iRequestFrom[MAXPLAYERS + 1];
int   g_iRequestFromTeam[MAXPLAYERS + 1];
int   g_iRequestToTeam[MAXPLAYERS + 1];
float g_fRequestExpire[MAXPLAYERS + 1];
float g_fNextRequest[MAXPLAYERS + 1];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}

	MarkNativeAsOptional("LefRanks_GetRating");
	return APLRes_Success;
}

// From lef_ranks (optional): points and ranked maps played.
native int LefRanks_GetRating(int client, int &games);

public void OnPluginStart()
{
	LoadTranslations("common.phrases");
	LoadTranslations("lef_teams_panel.phrases");

	CreateConVar("lef_teams_panel_version", PLUGIN_VERSION, "Lefordianos Teams Panel version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvJoinFromPanel   = CreateConVar("lef_teams_panel_join", "1", "Let players join a team by pressing its number in the !teams panel. 0 = view only.", _, true, 0.0, true, 1.0);
	g_cvSwapRequests    = CreateConVar("lef_teams_panel_swap_requests", "1", "Let players ask each other to swap teams with !swapwith.", _, true, 0.0, true, 1.0);
	g_cvRequestTimeout  = CreateConVar("lef_teams_panel_request_timeout", "20", "Seconds a swap request stays open.", _, true, 5.0, true, 60.0);
	g_cvRequestCooldown = CreateConVar("lef_teams_panel_request_cooldown", "15", "Seconds a player must wait between swap requests.", _, true, 0.0);
	g_cvRosterLevel     = CreateConVar("lef_teams_roster_level", "3", "Balanced shuffle: level of a roster player whose entry has no \"level\".", _, true, 0.0, true, 10.0);
	g_cvRandomLevel     = CreateConVar("lef_teams_random_level", "2", "Balanced shuffle: level of a player who isn't in the roster.", _, true, 0.0, true, 10.0);
	g_cvBalanceHints     = CreateConVar("lef_teams_balance_hints", "1", "Versus: tell a player who joins the team with 2+ more humans how to switch, and tell spectators about free spots.", _, true, 0.0, true, 1.0);
	g_cvSpecHintInterval = CreateConVar("lef_teams_spec_hint_interval", "60", "Seconds between free-spot reminders to spectators. 0 = off.", _, true, 0.0);
	g_cvLevelPoints     = CreateConVar("lef_teams_level_points", "100", "Balanced shuffle: points per roster level (level 3 = 1000, the lef_ranks starting points).", _, true, 1.0);
	g_cvRankedGames     = CreateConVar("lef_teams_ranked_games", "5", "Balanced shuffle: use a player's lef_ranks points once they have this many ranked maps.", _, true, 0.0);
	AutoExecConfig(true, "lef_teams_panel");

	g_cvSurvivorLimit = FindConVar("survivor_limit");
	g_cvMaxInfected   = FindConVar("z_max_player_zombies");

	RegConsoleCmd("sm_teams", Cmd_Teams, "Show who is on each team");
	RegConsoleCmd("sm_lastteams", Cmd_LastTeams, "Show the teams saved at the end of the last round");
	RegConsoleCmd("sm_swapwith", Cmd_SwapWith, "sm_swapwith [player] - ask a player on another team to trade places with you");

	RegAdminCmd("sm_moveplayer", Cmd_MovePlayer, ADMFLAG_KICK, "sm_moveplayer <player> <spec|surv|inf> - move a player to a team");
	RegAdminCmd("sm_swapplayers", Cmd_SwapPlayers, ADMFLAG_KICK, "sm_swapplayers <player1> <player2> - swap two players on different teams");
	RegAdminCmd("sm_flipteams", Cmd_FlipTeams, ADMFLAG_KICK, "Swap everyone on survivors with everyone on infected");
	RegAdminCmd("sm_shuffleteams", Cmd_ShuffleTeams, ADMFLAG_KICK, "Randomly split the playing players into two new teams");
	RegAdminCmd("sm_restoreteams", Cmd_RestoreTeams, ADMFLAG_KICK, "Put everyone back on the teams saved at the end of the last round");
	RegAdminCmd("sm_balanceteams", Cmd_BalanceTeams, ADMFLAG_KICK, "Split the playing players into the two most even teams (levels from the roster)");
	RegAdminCmd("sm_roster", Cmd_Roster, ADMFLAG_KICK, "Show each player's level for the balanced shuffle");
	RegAdminCmd("sm_roster_reload", Cmd_RosterReload, ADMFLAG_CONFIG, "Reload configs/lef_roster.cfg");

	HookEvent("round_end", Event_RoundEnd, EventHookMode_PostNoCopy);
	HookEvent("player_team", Event_PlayerTeam);
	CreateTimer(15.0, Timer_SpecHint, _, TIMER_REPEAT);

	g_aLastTeams = new ArrayList(sizeof(SavedPlayer));
	g_smRoster   = new StringMap();
	LoadRoster();

	TopMenu topmenu;
	if (LibraryExists("adminmenu") && (topmenu = GetAdminTopMenu()) != null)
	{
		OnAdminMenuReady(topmenu);
	}
}

public void OnLibraryRemoved(const char[] name)
{
	if (StrEqual(name, "adminmenu"))
	{
		g_hTopMenu    = null;
		g_tmoCategory = INVALID_TOPMENUOBJECT;
	}
}

public void OnClientDisconnect(int client)
{
	g_iRequestFrom[client]     = 0;
	g_iMenuFirstTarget[client] = 0;
	g_fNextRequest[client]     = 0.0;
}

// ---------------------------------------------------------------------------
// The rest of the plugin, one file per job (in lef_teams_panel/). They are plain
// pieces of this file, not separate plugins: they share the globals above.
// ---------------------------------------------------------------------------
#include "lef_teams_panel/saved_teams.sp"  // Saving teams at the end of each round
#include "lef_teams_panel/panel.sp"  // !teams and !lastteams
#include "lef_teams_panel/join.sp"  // Joining a team from the panel
#include "lef_teams_panel/swapwith.sp"  // !swapwith — ask someone on another team to trade places
#include "lef_teams_panel/admin_commands.sp"  // Admin commands
#include "lef_teams_panel/balance_hints.sp"  // Balance hints
#include "lef_teams_panel/balance.sp"  // Roster and balanced shuffle
#include "lef_teams_panel/admin_menu.sp"  // Admin menu ("Team Management" category in !admin)
#include "lef_teams_panel/move.sp"  // Moving players
#include "lef_teams_panel/helpers.sp"  // Helpers
