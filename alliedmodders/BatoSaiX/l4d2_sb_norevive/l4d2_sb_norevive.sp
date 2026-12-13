/**
 * l4d2_sb_norevive.sp
 *
 * Survivor Bots will not try to revive / pull up a downed or ledge-hanging
 * survivor while a threat is near:
 *   - Tank
 *   - Special Infected (Smoker, Boomer, Hunter, Spitter, Jockey, Charger)
 *   - Common Infected
 *   - Witch
 *
 * "Near" = the threat is within its configured range of the downed survivor
 * OR of the bot that wants to help. A Tank also counts when it is within
 * tank_range of ANY living survivor (cvar tank_team), so a Tank that is busy
 * chasing someone else still stops the other bots from heading back to the
 * victim. Human players are never affected, and a human can still revive
 * normally.
 *
 * How it works (six layers, all only active while a survivor is downed):
 *   1. OnPlayerRunCmd: if a bot is close to a downed survivor and the area is
 *      unsafe, IN_USE is stripped from its buttons, so the revive never starts.
 *   2. OnGameFrame: if a bot is already reviving (victim's m_reviveOwner is a
 *      bot) and the area is unsafe, Left4DHooks' L4D_StopBeingRevived() aborts
 *      it. This also catches revives that were not started through IN_USE.
 *   3. OnPlayerRunCmd (approach): inside approach_range of an unsafe downed
 *      survivor, the part of the bot's movement that points at that survivor
 *      is removed from `vel`, so the bot cannot walk in. Movement away from
 *      the victim and sideways is left alone, and ladders are skipped.
 *   4. OnPlayerRunCmd (teleport guard): a bot that is held still looks "stuck"
 *      to the game, whose own unstick (sb_unstick) then teleports it, usually
 *      toward its goal, i.e. right next to the victim and the threat. If a
 *      recently held bot moves further than TELEPORT_JUMP_DIST in one tick and
 *      lands inside the guarded zone, it is put back. (cvar undo_teleport)
 *   5. Tank retreat for held bots. Holding a bot still leaves its AI locked on
 *      "go revive", so it would stand next to an engaged Tank and never switch to
 *      anything else. A held bot (pushed back by layer 3, or standing next to the
 *      victim it may not revive) with a Tank within retreat_range gets the game's
 *      own BOT_CMD_RETREAT in short bursts (retreat_time), with a gap between them
 *      (retreat_cooldown) so it can shoot, because a commanded bot cannot.
 *      With hazard avoidance loaded this only fills the gaps: hazard avoidance
 *      retreats only from a Tank within about 520 units, only in short bursts and
 *      only if `l4d2_sbavoid_si_flags` includes Tank retreat (8), and a bot it is
 *      not steering would stand frozen otherwise. Hazard avoidance always wins:
 *      this layer never touches a bot it is steering, and drops its own order the
 *      moment hazard avoidance takes the bot over (without sending a reset, which
 *      would cancel the other plugin's order).
 *      Shooter: while the Tank is running at somebody, one held bot is left out
 *      of the retreat so it stands and shoots (cvar shooter). It is the safest
 *      one: the farthest from the Tank that has a clear line to it, is healthy
 *      enough and is not the one being chased. It goes back to retreating as
 *      soon as the Tank turns on it, gets too close, or stops chasing. The game
 *      does not expose the Tank's target, so "running at somebody" is judged
 *      from its velocity: fast, and heading within about 32 degrees of a
 *      survivor who can move.
 *   6. Flank mode. While every Tank near the team is running at somebody else (not
 *      at this bot) and is farther from the bot than the hold distance, a bot that
 *      wants to go to the downed survivor is no longer held back. Layer 3 lets its
 *      movement through and bends it around each such Tank instead, so the bot
 *      never walks closer than flank_distance to it, which is meant to keep the Tank
 *      from switching to the bot. The bot ends up next to the downed survivor and
 *      covers him; the revive itself stays blocked (layers 1 and 2) while the Tank is
 *      around. The moment the Tank stands still, turns toward the bot or comes within
 *      the hold distance (the lower of retreat_range and flank_distance), the bot goes
 *      back to being held / retreating / shooting as above. Flank mode only applies
 *      while no SI, CI or Witch is near the victim or the bot. (cvars flank,
 *      flank_distance)
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>

#define PLUGIN_VERSION	"1.7.2"

#define TEAM_SURVIVOR	2
#define TEAM_INFECTED	3

// Snapshot caps. A horde never needs more than this to decide "is it unsafe".
#define MAX_CI			256
#define MAX_WITCH		16

// Teleport guard. A bot only covers a few units per tick, so anything this far
// in one tick is a teleport, not walking (same threshold hazard avoidance uses).
#define TELEPORT_JUMP_DIST	150.0
#define RETREAT_REISSUE		0.8		// how often a retreat order is re-sent during a burst (same as hazard avoidance)
#define SHOOTER_MIN_TANK_SPEED	100.0	// the Tank counts as "running at somebody" above this speed (units/s)...
#define SHOOTER_CHASE_DOT		0.85	// ...and only if its heading is this aligned with that survivor (about 32 degrees)
#define SHOOTER_CLAIM_TIME		0.5		// the shooter must renew its claim this often; also the delay between picks
#define HOLD_GUARD_TIME		2.0		// a bot counts as "held" this long after its movement was last edited (its AI can pause its input for a moment while stuck)
#define PARK_RANGE_FACTOR_SQ	4.0		// a bot within twice use_range of an unsafe victim counts as "parked" there (squared, for use with squared distances)
#define FLANK_BAND			150.0	// flank steering fades out over this many units outside flank_distance
#define FLANK_TOWARD_DOT	0.5		// a Tank heading within 60 degrees of a bot counts as coming for it (flank mode ends)
#define FLANK_SIDE_HOLD		1.0		// a bot keeps going around the same side of a Tank for this long before the side is re-chosen
#define FLANK_GRACE			0.75	// flank mode survives this long after the "Tank is running at somebody" guess flickers off

// Provided by l4d2_sb_hazard_avoidance v2.2+. Optional: marked in AskPluginLoad2
// and only ever called after IsAvoidBusy() has checked that it is available.
native int SBAvoid_IsBotBusy(int client);

public Plugin myinfo =
{
	name		= "[L4D2] Survivor Bots - No Revive Under Threat",
	author		= "BatoSaiX",
	description	= "Survivor Bots do not approach or revive downed survivors while a Tank, SI, CI or Witch is near.",
	version		= PLUGIN_VERSION,
	url			= ""
};

// ---------------------------------------------------------------------------
// ConVars (raw handles + cached values; ranges are cached squared)
// ---------------------------------------------------------------------------
ConVar g_cvEnable;
ConVar g_cvLedge;
ConVar g_cvUseRange;
ConVar g_cvApproachRange;
ConVar g_cvTankRange;
ConVar g_cvSIRange;
ConVar g_cvCIRange;
ConVar g_cvMinCI;
ConVar g_cvWitchRange;
ConVar g_cvWitchEnraged;
ConVar g_cvTankTeam;
ConVar g_cvDebug;
ConVar g_cvUndoTele;
ConVar g_cvRetreat;
ConVar g_cvRetreatRange;
ConVar g_cvRetreatTime;
ConVar g_cvRetreatCooldown;
ConVar g_cvShooter;
ConVar g_cvShooterMinRange;
ConVar g_cvShooterMinHealth;
ConVar g_cvFlank;
ConVar g_cvFlankDist;

bool  g_bFlank;
float g_fFlankDist;
float g_fFlankHoldSq;		// closer than this to a busy Tank a bot is not flanking any more (the lower of retreat_range and flank_distance)
bool  g_bAvoidLib;		// l4d2_sb_hazard_avoidance is loaded
bool  g_bTankTeam;
bool  g_bDebug;
bool  g_bUndoTele;
bool  g_bRetreat;
float g_fRetreatRangeSq;
float g_fRetreatTime;
float g_fRetreatCooldownTime;
bool  g_bShooter;
float g_fShooterMinRangeSq;
int   g_iShooterMinHealth;
bool  g_bEnable;
bool  g_bLedge;
bool  g_bWitchEnraged;
int   g_iMinCI;
float g_fUseRangeSq;
float g_fApproachRangeSq;
float g_fTankRangeSq;
float g_fSIRangeSq;
float g_fCIRangeSq;
float g_fWitchRangeSq;

// ---------------------------------------------------------------------------
// Per-tick snapshots. Built at most once per game tick, shared by all bots.
// Tick numbers restart at map load, so they are reset in OnMapStart.
// ---------------------------------------------------------------------------
int   g_iDownedTick = -1;
int   g_iDownedNum;
int   g_iDowned[MAXPLAYERS + 1];
float g_vDowned[MAXPLAYERS + 1][3];

float g_fNextDebug[MAXPLAYERS + 1];		// per-bot debug print throttle (game time)

float g_fHeldAt[MAXPLAYERS + 1];		// game time layer 3 last edited this bot's movement
float g_vLastPos[MAXPLAYERS + 1][3];	// its position on the previous tick (kept only while recently held)
bool  g_bHaveLastPos[MAXPLAYERS + 1];

// Fallback retreat state (layer 5), per bot.
bool  g_bRetreatCmd[MAXPLAYERS + 1];		// we have an active BOT_CMD_RETREAT order on this bot
int   g_iRetreatTank[MAXPLAYERS + 1];		// the Tank it was told to retreat from
float g_fRetreatUntil[MAXPLAYERS + 1];		// the burst ends at this game time
float g_fRetreatNext[MAXPLAYERS + 1];		// the order is re-sent at this game time
float g_fRetreatCooldown[MAXPLAYERS + 1];	// no new burst before this game time

// Flank mode (layer 6), per bot.
int   g_iFlankSide[MAXPLAYERS + 1];			// which way it goes around a Tank: 1 or -1 (0 = not chosen yet)
float g_fFlankSideUntil[MAXPLAYERS + 1];	// the side is kept until this game time
float g_fFlankGraceUntil[MAXPLAYERS + 1];	// flank mode survives a flickering "Tank is chasing" guess until this game time
int   g_iFlankWhy[MAXPLAYERS + 1];			// debug only, last flank decision: 0 not asked, 1 allowed, 2 flank off, 3 SI/CI/Witch near, 4 Tank too close, 5 Tank running at this bot, 6 Tank not seen running at anybody, 7 Tank heading toward this bot, 8 no Tank in range

// The one bot that stands and shoots while the others retreat.
int   g_iShooter;				// client index, 0 = nobody
float g_fShooterSeen;			// the last time the shooter renewed its claim
float g_fShooterNextPick;		// no new pick before this game time

int   g_iThreatTick = -1;
bool  g_bTankEngaged;		// a Tank is within tank_range of some living survivor (only set when tank_team is on)
int   g_iTankNum;
int   g_iTank[MAXPLAYERS + 1];
float g_vTank[MAXPLAYERS + 1][3];
bool  g_bTankInRange[MAXPLAYERS + 1];	// per Tank slot: within tank_range of some living survivor (busy with the team)
int   g_iSINum;
float g_vSI[MAXPLAYERS + 1][3];
int   g_iWitchNum;
float g_vWitch[MAX_WITCH][3];
int   g_iCINum;
float g_vCI[MAX_CI][3];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "This plugin only works with Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}

	MarkNativeAsOptional("SBAvoid_IsBotBusy");
	return APLRes_Success;
}

// Hazard avoidance can be loaded, unloaded or reloaded after this plugin, and
// calling a native whose provider is gone is a script error, so the library is
// tracked rather than assumed.
public void OnAllPluginsLoaded()
{
	g_bAvoidLib = LibraryExists("l4d2_sb_hazard_avoidance");
}

public void OnLibraryAdded(const char[] name)
{
	if (StrEqual(name, "l4d2_sb_hazard_avoidance"))
		g_bAvoidLib = true;
}

public void OnLibraryRemoved(const char[] name)
{
	if (StrEqual(name, "l4d2_sb_hazard_avoidance"))
		g_bAvoidLib = false;
}

public void OnPluginStart()
{
	CreateConVar("l4d2_sbnorevive_version", PLUGIN_VERSION, "Plugin version.", FCVAR_NOTIFY | FCVAR_DONTRECORD);

	g_cvEnable       = CreateConVar("l4d2_sbnorevive_enable", "1", "Enable the plugin. 0 = off, 1 = on.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvLedge        = CreateConVar("l4d2_sbnorevive_ledge", "1", "Also stop bots from pulling up ledge-hanging survivors while unsafe. 0 = no, 1 = yes.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvUseRange     = CreateConVar("l4d2_sbnorevive_use_range", "150.0", "A bot closer than this to a downed survivor counts as trying to help them (must be above the game's real use range, about 100).", FCVAR_NOTIFY, true, 50.0, true, 500.0);
	g_cvApproachRange = CreateConVar("l4d2_sbnorevive_approach_range", "1200.0", "Bots will not walk closer than this to a downed survivor while the area is unsafe (0 = bots may still approach, only the revive itself is blocked). Keep it above the largest threat range (Tank 1000 by default), or bots can still walk into the threat before being stopped.", FCVAR_NOTIFY, true, 0.0);
	g_cvTankRange    = CreateConVar("l4d2_sbnorevive_tank_range", "1000.0", "A living Tank within this distance of the victim or the bot blocks reviving. 0 = ignore Tanks.", FCVAR_NOTIFY, true, 0.0);
	g_cvSIRange      = CreateConVar("l4d2_sbnorevive_si_range", "600.0", "A living Special Infected within this distance of the victim or the bot blocks reviving. 0 = ignore SI.", FCVAR_NOTIFY, true, 0.0);
	g_cvCIRange      = CreateConVar("l4d2_sbnorevive_ci_range", "350.0", "Common Infected within this distance of the victim or the bot block reviving. 0 = ignore CI.", FCVAR_NOTIFY, true, 0.0);
	g_cvMinCI        = CreateConVar("l4d2_sbnorevive_ci_count", "1", "How many Common Infected must be inside ci_range before reviving is blocked.", FCVAR_NOTIFY, true, 1.0, true, 100.0);
	g_cvWitchRange   = CreateConVar("l4d2_sbnorevive_witch_range", "400.0", "A living Witch within this distance of the victim or the bot blocks reviving. 0 = ignore Witches.", FCVAR_NOTIFY, true, 0.0);
	g_cvWitchEnraged = CreateConVar("l4d2_sbnorevive_witch_enraged_only", "0", "0 = any Witch in range blocks reviving (even a sleeping one). 1 = only an enraged Witch.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvTankTeam     = CreateConVar("l4d2_sbnorevive_tank_team", "1", "1 = a Tank within tank_range of ANY living survivor blocks reviving/approaching for every bot, so a Tank busy with someone else still counts. 0 = only a Tank near the downed survivor or near that bot counts.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvDebug        = CreateConVar("l4d2_sbnorevive_debug", "0", "Print each bot's decision about a downed survivor to the server console, once a second per bot.", 0, true, 0.0, true, 1.0);
	g_cvUndoTele     = CreateConVar("l4d2_sbnorevive_undo_teleport", "1", "Put a held-back bot back if the game teleports it toward the downed survivor (its unstick does this to bots that stand still). 0 = off.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRetreat      = CreateConVar("l4d2_sbnorevive_retreat", "1", "A bot held back from a downed survivor retreats from a nearby Tank in short bursts instead of standing frozen. 0 = off. With l4d2_sb_hazard_avoidance loaded it only acts on bots that hazard avoidance is not steering at that moment (it fills the gaps in its own Tank retreat).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvRetreatRange = CreateConVar("l4d2_sbnorevive_retreat_range", "600.0", "A held-back bot starts retreating when a Tank is this close to it.", FCVAR_NOTIFY, true, 0.0);
	g_cvRetreatTime  = CreateConVar("l4d2_sbnorevive_retreat_time", "1.5", "How long one retreat burst lasts. Keep it short: a bot cannot shoot while it is being commanded.", FCVAR_NOTIFY, true, 0.2, true, 15.0);
	g_cvRetreatCooldown = CreateConVar("l4d2_sbnorevive_retreat_cooldown", "2.5", "Gap between two retreat bursts, so the bot gets time to shoot the Tank.", FCVAR_NOTIFY, true, 0.0, true, 15.0);
	g_cvShooter      = CreateConVar("l4d2_sbnorevive_shooter", "1", "Part of the fallback retreat: while the Tank is running at somebody, one held-back bot (the safest one with a clear line to the Tank) stays and shoots instead of retreating. 0 = everyone retreats.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvShooterMinRange = CreateConVar("l4d2_sbnorevive_shooter_min_range", "350.0", "The shooter must be at least this far from the Tank. Closer than that it retreats like the others. Keep it below retreat_range, or nobody can ever qualify.", FCVAR_NOTIFY, true, 0.0);
	g_cvShooterMinHealth = CreateConVar("l4d2_sbnorevive_shooter_min_health", "40", "A bot below this health is never picked as the shooter.", FCVAR_NOTIFY, true, 1.0, true, 100.0);
	g_cvFlank        = CreateConVar("l4d2_sbnorevive_flank", "1", "While every Tank near the team is running at somebody else, bots that want to go to the downed survivor are not held back: they walk on, bent around the Tank so they stay at least flank_distance away from it, and wait next to the victim as cover. They still do not revive while the Tank is around. 0 = they are held back as before.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvFlankDist    = CreateConVar("l4d2_sbnorevive_flank_distance", "650.0", "Keep-out distance around a busy Tank for flanking bots. Keep it at or above retreat_range (600), and above hazard avoidance's own Tank retreat distance (520 by default), so the two do not overlap.", FCVAR_NOTIFY, true, 100.0);

	AutoExecConfig(true, "l4d2_sb_norevive");

	g_cvEnable.AddChangeHook(OnConVarChanged);
	g_cvLedge.AddChangeHook(OnConVarChanged);
	g_cvUseRange.AddChangeHook(OnConVarChanged);
	g_cvApproachRange.AddChangeHook(OnConVarChanged);
	g_cvTankRange.AddChangeHook(OnConVarChanged);
	g_cvSIRange.AddChangeHook(OnConVarChanged);
	g_cvCIRange.AddChangeHook(OnConVarChanged);
	g_cvMinCI.AddChangeHook(OnConVarChanged);
	g_cvWitchRange.AddChangeHook(OnConVarChanged);
	g_cvWitchEnraged.AddChangeHook(OnConVarChanged);
	g_cvTankTeam.AddChangeHook(OnConVarChanged);
	g_cvDebug.AddChangeHook(OnConVarChanged);
	g_cvUndoTele.AddChangeHook(OnConVarChanged);
	g_cvRetreat.AddChangeHook(OnConVarChanged);
	g_cvRetreatRange.AddChangeHook(OnConVarChanged);
	g_cvRetreatTime.AddChangeHook(OnConVarChanged);
	g_cvRetreatCooldown.AddChangeHook(OnConVarChanged);
	g_cvShooter.AddChangeHook(OnConVarChanged);
	g_cvShooterMinRange.AddChangeHook(OnConVarChanged);
	g_cvShooterMinHealth.AddChangeHook(OnConVarChanged);
	g_cvFlank.AddChangeHook(OnConVarChanged);
	g_cvFlankDist.AddChangeHook(OnConVarChanged);

	CacheConVars();
}

public void OnConfigsExecuted()
{
	CacheConVars();
}

public void OnMapStart()
{
	// GetGameTickCount() restarts at map load; a stale tick number would make
	// a snapshot look "already built" for the new map.
	g_iDownedTick = -1;
	g_iThreatTick = -1;
	g_iDownedNum  = 0;

	// Game time restarts at map load too; a stale throttle stamp would mute the
	// debug output until the new map caught up with it.
	for (int i = 0; i <= MAXPLAYERS; i++)
	{
		g_fNextDebug[i]   = 0.0;
		g_fHeldAt[i]      = -100.0;	// long ago, so a stale stamp cannot look "recently held"
		g_bHaveLastPos[i] = false;

		// Game time restarts too, so retreat stamps from the old map are stale.
		g_bRetreatCmd[i]      = false;
		g_iRetreatTank[i]     = 0;
		g_fRetreatUntil[i]    = 0.0;
		g_fRetreatNext[i]     = 0.0;
		g_fRetreatCooldown[i] = 0.0;

		// Same for the flank stamps.
		g_iFlankSide[i]        = 0;
		g_fFlankSideUntil[i]   = 0.0;
		g_fFlankGraceUntil[i]  = 0.0;
	}

	g_iShooter         = 0;
	g_fShooterSeen     = 0.0;
	g_fShooterNextPick = 0.0;
}

// A new client in a recycled slot must not inherit the old one's guard state.
public void OnClientPutInServer(int client)
{
	g_fHeldAt[client]      = -100.0;
	g_bHaveLastPos[client] = false;

	g_bRetreatCmd[client]      = false;
	g_iRetreatTank[client]     = 0;
	g_fRetreatUntil[client]    = 0.0;
	g_fRetreatNext[client]     = 0.0;
	g_fRetreatCooldown[client] = 0.0;

	g_iFlankSide[client]       = 0;
	g_fFlankSideUntil[client]  = 0.0;
	g_fFlankGraceUntil[client] = 0.0;

	if (g_iShooter == client)
		g_iShooter = 0;
}

// Never leave a bot stuck on a retreat order when this plugin is unloaded.
public void OnPluginEnd()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (g_bRetreatCmd[i])
			CommandBot(i, 0, BOT_CMD_RESET);
	}
}

public void OnConVarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	CacheConVars();
}

void CopyPos(const float src[3], float dst[3])
{
	dst[0] = src[0];
	dst[1] = src[1];
	dst[2] = src[2];
}

float SqF(float value)
{
	return value * value;
}

void CacheConVars()
{
	g_bEnable       = g_cvEnable.BoolValue;
	g_bLedge        = g_cvLedge.BoolValue;
	g_bWitchEnraged = g_cvWitchEnraged.BoolValue;
	g_iMinCI        = g_cvMinCI.IntValue;
	g_bTankTeam     = g_cvTankTeam.BoolValue;
	g_bDebug        = g_cvDebug.BoolValue;
	g_bUndoTele     = g_cvUndoTele.BoolValue;
	g_bRetreat      = g_cvRetreat.BoolValue;
	g_fRetreatRangeSq = SqF(g_cvRetreatRange.FloatValue);
	g_fRetreatTime  = g_cvRetreatTime.FloatValue;
	g_fRetreatCooldownTime = g_cvRetreatCooldown.FloatValue;
	g_bShooter      = g_cvShooter.BoolValue;
	g_fShooterMinRangeSq = SqF(g_cvShooterMinRange.FloatValue);
	g_iShooterMinHealth  = g_cvShooterMinHealth.IntValue;
	g_bFlank        = g_cvFlank.BoolValue;
	g_fFlankDist    = g_cvFlankDist.FloatValue;

	// Closer than this to a busy Tank a bot is no longer flanking: it is held
	// back, retreats or shoots as before. Never above the keep-out distance, or a
	// bot could be pushed out to the ring and still count as "too close".
	float hold = g_cvRetreatRange.FloatValue;
	if (g_fFlankDist < hold)
		hold = g_fFlankDist;
	g_fFlankHoldSq  = SqF(hold);

	// 0 (or less) disables a threat type; keep it at exactly 0.0 so the
	// "> 0.0" guards below can test it.
	g_fUseRangeSq   = SqF(g_cvUseRange.FloatValue);
	g_fApproachRangeSq = (g_cvApproachRange.FloatValue > 0.0) ? SqF(g_cvApproachRange.FloatValue) : 0.0;
	g_fTankRangeSq  = (g_cvTankRange.FloatValue  > 0.0) ? SqF(g_cvTankRange.FloatValue)  : 0.0;
	g_fSIRangeSq    = (g_cvSIRange.FloatValue    > 0.0) ? SqF(g_cvSIRange.FloatValue)    : 0.0;
	g_fCIRangeSq    = (g_cvCIRange.FloatValue    > 0.0) ? SqF(g_cvCIRange.FloatValue)    : 0.0;
	g_fWitchRangeSq = (g_cvWitchRange.FloatValue > 0.0) ? SqF(g_cvWitchRange.FloatValue) : 0.0;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

// A living survivor bot (the only kind of client this plugin restricts).
bool IsLivingSurvivorBot(int client)
{
	return client > 0
		&& client <= MaxClients
		&& IsClientInGame(client)
		&& IsFakeClient(client)
		&& GetClientTeam(client) == TEAM_SURVIVOR
		&& IsPlayerAlive(client);
}

// A survivor that is waiting to be helped. Ledge hangers only count when the
// ledge cvar is on (a hanging survivor can also have m_isIncapacitated set, so
// the ledge check must come first).
bool IsDownedSurvivor(int client)
{
	if (L4D_IsPlayerHangingFromLedge(client))
		return g_bLedge;

	return L4D_IsPlayerIncapacitated(client);
}

// True while hazard avoidance is steering this bot (Tank retreat, acid/fire
// flee, dodge, cover, hold...). Its moves win: editing the movement of a bot
// that is running away would pin it in place or bend its path.
bool IsAvoidBusy(int client)
{
	return g_bAvoidLib
		&& GetFeatureStatus(FeatureType_Native, "SBAvoid_IsBotBusy") == FeatureStatus_Available
		&& SBAvoid_IsBotBusy(client) != 0;
}

// Witch rage netprop runs 0.0 -> 1.0, and she is attacking at 1.0.
bool IsWitchEnraged(int witch)
{
	if (!HasEntProp(witch, Prop_Send, "m_rage"))
		return false;

	return GetEntPropFloat(witch, Prop_Send, "m_rage") >= 1.0;
}

// ---------------------------------------------------------------------------
// Snapshots
// ---------------------------------------------------------------------------

// Who is currently downed/hanging. Cheap (one pass over the client list).
void UpdateDownedSnapshot()
{
	int tick = GetGameTickCount();
	if (tick == g_iDownedTick)
		return;

	g_iDownedTick = tick;
	g_iDownedNum  = 0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != TEAM_SURVIVOR || !IsPlayerAlive(i))
			continue;

		if (!IsDownedSurvivor(i))
			continue;

		g_iDowned[g_iDownedNum] = i;
		GetClientAbsOrigin(i, g_vDowned[g_iDownedNum]);
		g_iDownedNum++;
	}
}

// Where the threats are. Only built when something actually asks, and then
// only once per tick, so a tick with no downed survivor costs nothing here.
void UpdateThreatSnapshot()
{
	int tick = GetGameTickCount();
	if (tick == g_iThreatTick)
		return;

	g_iThreatTick = tick;
	g_iTankNum    = 0;
	g_iSINum      = 0;
	g_iWitchNum   = 0;
	g_iCINum      = 0;
	g_bTankEngaged = false;

	// Tank + Special Infected (player-controlled or AI-controlled).
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != TEAM_INFECTED || !IsPlayerAlive(i))
			continue;

		// Versus ghosts cannot hurt anyone yet.
		if (L4D_IsPlayerGhost(i))
			continue;

		// Compared as plain ints so there is no enum-tag mismatch.
		int zc = view_as<int>(L4D2_GetPlayerZombieClass(i));

		if (zc == view_as<int>(L4D2ZombieClass_Tank))
		{
			if (g_fTankRangeSq > 0.0)
			{
				g_iTank[g_iTankNum] = i;
				GetClientAbsOrigin(i, g_vTank[g_iTankNum]);
				g_iTankNum++;
			}
		}
		else if (zc >= view_as<int>(L4D2ZombieClass_Smoker) && zc <= view_as<int>(L4D2ZombieClass_Charger))
		{
			if (g_fSIRangeSq > 0.0)
			{
				GetClientAbsOrigin(i, g_vSI[g_iSINum]);
				g_iSINum++;
			}
		}
	}

	// Is a Tank busy with anybody on the team? Checked against every living
	// survivor (the victim and the bots included), so a Tank chasing one bot
	// still counts for a bot that is nowhere near it. Tanks x survivors is tiny.
	// Kept per Tank (flank mode needs to know which ones), and as the single
	// g_bTankEngaged flag when tank_team is on.
	for (int t = 0; t < g_iTankNum; t++)
	{
		g_bTankInRange[t] = false;

		for (int s = 1; s <= MaxClients; s++)
		{
			if (!IsClientInGame(s) || GetClientTeam(s) != TEAM_SURVIVOR || !IsPlayerAlive(s))
				continue;

			float sPos[3];
			GetClientAbsOrigin(s, sPos);

			if (GetVectorDistance(sPos, g_vTank[t], true) <= g_fTankRangeSq)
			{
				g_bTankInRange[t] = true;
				break;
			}
		}

		if (g_bTankInRange[t] && g_bTankTeam)
			g_bTankEngaged = true;
	}

	// Common Infected. NPC entities need Prop_Data for health (m_lifeState is
	// not valid on them).
	if (g_fCIRangeSq > 0.0)
	{
		int ci = -1;
		while (g_iCINum < MAX_CI && (ci = FindEntityByClassname(ci, "infected")) != -1)
		{
			if (GetEntProp(ci, Prop_Data, "m_iHealth") <= 0)
				continue;

			GetEntPropVector(ci, Prop_Data, "m_vecAbsOrigin", g_vCI[g_iCINum]);
			g_iCINum++;
		}
	}

	// Witch.
	if (g_fWitchRangeSq > 0.0)
	{
		int witch = -1;
		while (g_iWitchNum < MAX_WITCH && (witch = FindEntityByClassname(witch, "witch")) != -1)
		{
			if (GetEntProp(witch, Prop_Data, "m_iHealth") <= 0)
				continue;

			if (g_bWitchEnraged && !IsWitchEnraged(witch))
				continue;

			GetEntPropVector(witch, Prop_Data, "m_vecAbsOrigin", g_vWitch[g_iWitchNum]);
			g_iWitchNum++;
		}
	}
}

// ---------------------------------------------------------------------------
// Threat test
// ---------------------------------------------------------------------------

// Is any enabled threat type close enough to this position?
bool IsThreatNear(const float pos[3], bool withTank = true)
{
	UpdateThreatSnapshot();

	// withTank = false asks "is anything OTHER than a Tank near?" (flank mode).
	for (int i = 0; withTank && i < g_iTankNum; i++)
	{
		if (GetVectorDistance(pos, g_vTank[i], true) <= g_fTankRangeSq)
			return true;
	}

	for (int i = 0; i < g_iSINum; i++)
	{
		if (GetVectorDistance(pos, g_vSI[i], true) <= g_fSIRangeSq)
			return true;
	}

	for (int i = 0; i < g_iWitchNum; i++)
	{
		if (GetVectorDistance(pos, g_vWitch[i], true) <= g_fWitchRangeSq)
			return true;
	}

	// Common Infected only block once enough of them are in range.
	int numNear = 0;
	for (int i = 0; i < g_iCINum; i++)
	{
		if (GetVectorDistance(pos, g_vCI[i], true) <= g_fCIRangeSq)
		{
			numNear++;
			if (numNear >= g_iMinCI)
				return true;
		}
	}

	return false;
}

// Reviving is unsafe if there is a threat at the victim OR at the bot, or (with
// tank_team on) a Tank is engaged with anybody on the team.
bool IsRevivalUnsafe(const float botPos[3], const float victimPos[3])
{
	if (IsThreatNear(victimPos) || IsThreatNear(botPos))
		return true;

	// IsThreatNear() has just made sure the snapshot, and so this flag, is
	// current for this tick.
	return g_bTankEngaged;
}

// Is this position inside the zone layer 3 guards: within approach_range of a
// downed survivor whose revival is currently unsafe?
bool IsInGuardedZone(const float pos[3])
{
	for (int n = 0; n < g_iDownedNum; n++)
	{
		if (GetVectorDistance(pos, g_vDowned[n], true) <= g_fApproachRangeSq && IsRevivalUnsafe(pos, g_vDowned[n]))
			return true;
	}

	return false;
}

// ---------------------------------------------------------------------------
// Layer 5: fallback Tank retreat (only used while hazard avoidance is not loaded)
// ---------------------------------------------------------------------------

// A living Tank that is not a Versus ghost.
bool IsLiveTank(int client)
{
	return client > 0
		&& client <= MaxClients
		&& IsClientInGame(client)
		&& GetClientTeam(client) == TEAM_INFECTED
		&& IsPlayerAlive(client)
		&& !L4D_IsPlayerGhost(client)
		&& view_as<int>(L4D2_GetPlayerZombieClass(client)) == view_as<int>(L4D2ZombieClass_Tank);
}

// The closest living Tank to pos that is within rangeSq (squared), or 0.
int NearestTank(const float pos[3], float rangeSq)
{
	UpdateThreatSnapshot();

	int   best   = 0;
	float bestSq = rangeSq;

	for (int i = 0; i < g_iTankNum; i++)
	{
		float distSq = GetVectorDistance(pos, g_vTank[i], true);
		if (distSq <= bestSq)
		{
			bestSq = distSq;
			best   = g_iTank[i];
		}
	}

	return best;
}

// L4D2_CommandABot is an optional native of Left 4 DHooks; calling it when it
// is missing is a script error, so check first.
bool CommandBot(int bot, int target, BOT_CMD cmd)
{
	if (GetFeatureStatus(FeatureType_Native, "L4D2_CommandABot") != FeatureStatus_Available)
		return false;

	return L4D2_CommandABot(bot, target, cmd);
}

void StartRetreat(int client, int tank, float now)
{
	g_bRetreatCmd[client]   = true;
	g_iRetreatTank[client]  = tank;
	g_fRetreatUntil[client] = now + g_fRetreatTime;
	g_fRetreatNext[client]  = now + RETREAT_REISSUE;

	CommandBot(client, tank, BOT_CMD_RETREAT);

	if (g_bDebug)
		PrintToServer("[SBNoRevive] %N retreats from Tank %N (held back near it).", client, tank);
}

// Hand the bot back to the game's own AI. Only ever called for a bot we gave an
// order to (g_bRetreatCmd), so it cannot cancel somebody else's command.
void ReleaseRetreat(int client, float now)
{
	g_bRetreatCmd[client]      = false;
	g_fRetreatUntil[client]    = 0.0;
	g_fRetreatCooldown[client] = now + g_fRetreatCooldownTime;

	CommandBot(client, 0, BOT_CMD_RESET);
}

// Called every tick for a bot that has an order from us: keep it alive while it
// is still wanted, re-send it now and then (the game drops it otherwise), and
// release the bot the moment it is not.
void MaintainRetreat(int client, float now)
{
	// Hazard avoidance has taken the bot over: its own order has replaced ours.
	// Forget ours without sending a reset, which would cancel its order.
	if (IsAvoidBusy(client))
	{
		g_bRetreatCmd[client]      = false;
		g_fRetreatUntil[client]    = 0.0;
		g_fRetreatCooldown[client] = now + g_fRetreatCooldownTime;
		return;
	}

	bool keep = g_bRetreat
		&& now < g_fRetreatUntil[client]
		&& IsLiveTank(g_iRetreatTank[client])
		&& !L4D_IsPlayerIncapacitated(client)
		&& !L4D_IsPlayerHangingFromLedge(client);

	if (!keep)
	{
		ReleaseRetreat(client, now);
		return;
	}

	if (now >= g_fRetreatNext[client])
	{
		g_fRetreatNext[client] = now + RETREAT_REISSUE;
		CommandBot(client, g_iRetreatTank[client], BOT_CMD_RETREAT);
	}
}

// ---------------------------------------------------------------------------
// Layer 5, shooter: one bot stays and shoots while the Tank runs at somebody else
// ---------------------------------------------------------------------------

// Who the Tank is running at, or 0. The game does not expose its target, so this
// is a heuristic: the survivor (one who can still move) that the Tank's velocity
// points at most directly, provided it is moving fast and heading roughly at
// that survivor. A Tank that is standing, punching, or running somewhere else
// gives 0.
int TankChaseTarget(int tank)
{
	float vel[3];
	GetEntPropVector(tank, Prop_Data, "m_vecVelocity", vel);

	float speed = SquareRoot(vel[0] * vel[0] + vel[1] * vel[1]);
	if (speed < SHOOTER_MIN_TANK_SPEED)
		return 0;

	float tankPos[3];
	GetClientAbsOrigin(tank, tankPos);

	int   best    = 0;
	float bestDot = SHOOTER_CHASE_DOT;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != TEAM_SURVIVOR || !IsPlayerAlive(i))
			continue;

		// A survivor who is down is not being chased, the Tank just finishes him.
		if (L4D_IsPlayerIncapacitated(i) || L4D_IsPlayerHangingFromLedge(i))
			continue;

		float pos[3];
		GetClientAbsOrigin(i, pos);

		float dx  = pos[0] - tankPos[0];
		float dy  = pos[1] - tankPos[1];
		float len = SquareRoot(dx * dx + dy * dy);
		if (len < 1.0)
			continue;

		// Cosine of the angle between the Tank's heading and the direction to i.
		float dot = (vel[0] * dx + vel[1] * dy) / (speed * len);
		if (dot > bestDot)
		{
			bestDot = dot;
			best    = i;
		}
	}

	return best;
}

// Clear line from the bot's eyes to the Tank's? World geometry only: props and
// other players do not block it, which errs on the side of "can shoot".
bool HasLineToTank(int client, int tank)
{
	float eye[3], goal[3];
	GetClientEyePosition(client, eye);
	GetClientEyePosition(tank, goal);

	TR_TraceRay(eye, goal, MASK_SOLID_BRUSHONLY, RayType_EndPoint);
	return !TR_DidHit();
}

// Can this bot stand and shoot at this Tank? Healthy enough, not down or pinned,
// not too close to the Tank, and with a clear line to it.
bool IsGoodShooter(int client, int tank, const float botPos[3])
{
	if (L4D_IsPlayerIncapacitated(client) || L4D_IsPlayerHangingFromLedge(client) || L4D_IsPlayerPinned(client))
		return false;

	if (GetClientHealth(client) < g_iShooterMinHealth)
		return false;

	float tankPos[3];
	GetClientAbsOrigin(tank, tankPos);

	if (GetVectorDistance(botPos, tankPos, true) < g_fShooterMinRangeSq)
		return false;

	return HasLineToTank(client, tank);
}

// The safest bot to leave shooting: among the held bots the Tank is close to
// (the ones that would be retreating), the one farthest from the Tank that is a
// good shooter and is not the one being chased. 0 if nobody qualifies.
int ChooseShooter(int tank, int chased, float now)
{
	float tankPos[3];
	GetClientAbsOrigin(tank, tankPos);

	int   best   = 0;
	float bestSq = 0.0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == chased || !IsLivingSurvivorBot(i) || g_bRetreatCmd[i] || now - g_fHeldAt[i] > HOLD_GUARD_TIME)
			continue;

		float pos[3];
		GetClientAbsOrigin(i, pos);

		float distSq = GetVectorDistance(pos, tankPos, true);
		if (distSq > g_fRetreatRangeSq || distSq <= bestSq)
			continue;

		if (!IsGoodShooter(i, tank, pos))
			continue;

		bestSq = distSq;
		best   = i;
	}

	return best;
}

// Called every tick for a held bot that has a Tank within retreat_range. Returns
// true if this bot is the shooter and should stay put instead of retreating.
bool StandAndShoot(int client, int tank, const float botPos[3], float now)
{
	if (!g_bShooter)
		return false;

	int chased = TankChaseTarget(tank);

	// A claim that has not been renewed lately is dead: the shooter died, moved
	// out of range, or is no longer being held.
	if (g_iShooter != 0 && now - g_fShooterSeen > SHOOTER_CLAIM_TIME)
		g_iShooter = 0;

	if (g_iShooter == client)
	{
		// Keep shooting while the Tank still runs at somebody else and this bot is
		// still a good shooter.
		if (chased > 0 && chased != client && IsGoodShooter(client, tank, botPos))
		{
			g_fShooterSeen = now;
			return true;
		}

		// The Tank turned on this bot, got too close, or stopped chasing: the bot
		// retreats like the others, and a new pick may follow.
		g_iShooter         = 0;
		g_fShooterNextPick = now + SHOOTER_CLAIM_TIME;
		return false;
	}

	// Somebody else is already shooting.
	if (g_iShooter != 0)
		return false;

	if (chased > 0 && now >= g_fShooterNextPick)
	{
		g_fShooterNextPick = now + SHOOTER_CLAIM_TIME;

		int best = ChooseShooter(tank, chased, now);
		if (best > 0)
		{
			g_iShooter     = best;
			g_fShooterSeen = now;

			if (g_bDebug)
				PrintToServer("[SBNoRevive] %N stays and shoots at Tank %N, which is running at %N.", best, tank, chased);

			return best == client;
		}
	}

	return false;
}

// Debug only (l4d2_sbnorevive_debug 1). One line per bot per downed survivor,
// at most once a second per bot, so a report from a real match shows exactly why
// a bot was or was not held back.
//   dist          distance from the bot to the downed survivor
//   victim-threat / bot-threat   a threat is within range of that position
//   tank-engaged  a Tank is within tank_range of any living survivor
//   busy          hazard avoidance is steering this bot (approach block skipped)
//   held          this tick's movement was actually edited
//   retreat       the fallback retreat order (layer 5) is active on this bot
//   shooter       this bot is the one left standing to shoot the Tank
//   flank         flank mode let this bot through (the Tank is running at somebody else)
//   steered       this tick's movement was bent around a Tank
//   tank-dist     distance from the bot to the nearest Tank (-1 = no Tank)
//   why           the last flank decision for this bot: 0 not asked (no unsafe victim in
//                 range, or the bot is busy / retreating), 1 allowed, 2 flank off,
//                 3 SI/CI/Witch near, 4 Tank too close, 5 Tank running at this bot,
//                 6 Tank not seen running at anybody, 7 Tank heading toward this bot,
//                 8 no Tank in range
void DebugBot(int client, const float botPos[3], bool busy, bool held, bool flank, bool steered)
{
	float now = GetGameTime();
	if (now < g_fNextDebug[client])
		return;

	g_fNextDebug[client] = now + 1.0;

	for (int n = 0; n < g_iDownedNum; n++)
	{
		int victimThreat = IsThreatNear(g_vDowned[n]) ? 1 : 0;
		int botThreat    = IsThreatNear(botPos) ? 1 : 0;

		// Distance to the nearest Tank (-1 = none), to see which ring a bot is in.
		float tankDist = -1.0;
		for (int t = 0; t < g_iTankNum; t++)
		{
			float d = GetVectorDistance(botPos, g_vTank[t]);
			if (tankDist < 0.0 || d < tankDist)
				tankDist = d;
		}

		PrintToServer("[SBNoRevive] %N -> %N: dist %.0f, tank-dist %.0f, victim-threat %d, bot-threat %d, tank-engaged %d, busy %d, held %d, retreat %d, shooter %d, flank %d, steered %d, why %d",
			client, g_iDowned[n], GetVectorDistance(botPos, g_vDowned[n]), tankDist,
			victimThreat, botThreat, g_bTankEngaged ? 1 : 0, busy ? 1 : 0, held ? 1 : 0, g_bRetreatCmd[client] ? 1 : 0, g_iShooter == client ? 1 : 0,
			flank ? 1 : 0, steered ? 1 : 0, g_iFlankWhy[client]);
	}
}

// ---------------------------------------------------------------------------
// Layer 6: flank mode
// ---------------------------------------------------------------------------

// Is this Tank moving fast and heading within acos(minDot) of pos? (Ground plane
// only, same velocity heuristic as TankChaseTarget.)
bool TankHeadsAt(int tank, const float pos[3], float minDot)
{
	float vel[3];
	GetEntPropVector(tank, Prop_Data, "m_vecVelocity", vel);

	float speed = SquareRoot(vel[0] * vel[0] + vel[1] * vel[1]);
	if (speed < SHOOTER_MIN_TANK_SPEED)
		return false;

	float tankPos[3];
	GetClientAbsOrigin(tank, tankPos);

	float dx  = pos[0] - tankPos[0];
	float dy  = pos[1] - tankPos[1];
	float len = SquareRoot(dx * dx + dy * dy);

	// Standing on top of it counts as being in its way.
	if (len < 1.0)
		return true;

	return (vel[0] * dx + vel[1] * dy) / (speed * len) >= minDot;
}

// May this bot keep walking toward the downed survivor although a Tank is about?
// Only when the Tank is the whole reason the revival is unsafe (no SI, CI or
// Witch near the victim or the bot), and every Tank that is busy with the team
//   - is farther from the bot than the hold distance,
//   - is running at somebody else (not at this bot),
//   - is not heading in this bot's direction.
// A Tank that stands still, punches, or turns on the bot gives false, so the bot
// is held back, retreats or shoots as before. The "running at somebody" guess can
// flicker off for a moment while the Tank turns a corner, so a bot that passed
// the full test keeps its permission for FLANK_GRACE seconds.
bool FlankAllowed(int client, float now, const float botPos[3], const float victimPos[3])
{
	if (!g_bFlank)
	{
		g_iFlankWhy[client] = 2;
		return false;
	}

	// These also make sure the threat snapshot is current for this tick.
	if (IsThreatNear(victimPos, false) || IsThreatNear(botPos, false))
	{
		g_iFlankWhy[client] = 3;
		return false;
	}

	int  engaged = 0;
	bool sure    = true;

	for (int t = 0; t < g_iTankNum; t++)
	{
		if (!g_bTankInRange[t])
			continue;

		engaged++;

		if (GetVectorDistance(botPos, g_vTank[t], true) <= g_fFlankHoldSq)
		{
			g_iFlankWhy[client] = 4;
			return false;
		}

		int chased = TankChaseTarget(g_iTank[t]);
		if (chased == client)
		{
			g_iFlankWhy[client] = 5;
			return false;
		}

		if (chased == 0)
		{
			// Not (or no longer) seen running at anybody: only the grace period
			// of an earlier full pass lets this through.
			if (now >= g_fFlankGraceUntil[client])
			{
				g_iFlankWhy[client] = 6;
				return false;
			}

			sure = false;
		}

		if (TankHeadsAt(g_iTank[t], botPos, FLANK_TOWARD_DOT))
		{
			g_iFlankWhy[client] = 7;
			return false;
		}
	}

	if (engaged == 0)
	{
		g_iFlankWhy[client] = 8;
		return false;
	}

	if (sure)
		g_fFlankGraceUntil[client] = now + FLANK_GRACE;

	g_iFlankWhy[client] = 1;
	return true;
}

// Bend the bot's intended movement around every busy Tank it is walking into, so
// it never gets closer than flank_distance. Inside that distance all movement
// toward the Tank is turned sideways; in the band just outside it the push fades
// out. Movement away from the Tank, or sideways, is left alone. The side is the
// one the bot is already drifting to, or else the one that leads toward the
// victim, and is kept for FLANK_SIDE_HOLD seconds so the bot does not wobble.
// Returns true if vel was changed.
bool SteerAroundTanks(int client, float now, const float botPos[3], const float victimPos[3], float vel[3], const float angles[3])
{
	float yaw = DegToRad(angles[1]);
	float c   = Cosine(yaw);
	float s   = Sine(yaw);

	// Intended movement in world space (2D), same conversion as BlockApproach.
	float mx = c * vel[0] + s * vel[1];
	float my = s * vel[0] - c * vel[1];

	float origSq = mx * mx + my * my;
	if (origSq < 1.0)
		return false;

	bool changed = false;

	for (int t = 0; t < g_iTankNum; t++)
	{
		if (!g_bTankInRange[t])
			continue;

		float dist = GetVectorDistance(botPos, g_vTank[t]);
		if (dist >= g_fFlankDist + FLANK_BAND)
			continue;

		// Unit vector from the Tank to the bot on the ground plane.
		float rx   = botPos[0] - g_vTank[t][0];
		float ry   = botPos[1] - g_vTank[t][1];
		float rlen = SquareRoot(rx * rx + ry * ry);
		if (rlen < 1.0)
			continue;

		rx /= rlen;
		ry /= rlen;

		// Negative = the bot is walking toward the Tank.
		float along = mx * rx + my * ry;
		if (along >= 0.0)
			continue;

		// Full push inside the keep-out distance, fading out across the band.
		float f = 1.0;
		if (dist > g_fFlankDist)
			f = (g_fFlankDist + FLANK_BAND - dist) / FLANK_BAND;

		// Tangent (-ry, rx) is side 1, its opposite side -1.
		if (g_iFlankSide[client] == 0 || now >= g_fFlankSideUntil[client])
		{
			float tang = -mx * ry + my * rx;

			if (tang * tang > 0.04 * origSq)
			{
				// The bot already drifts to one side: go along with it.
				g_iFlankSide[client] = (tang > 0.0) ? 1 : -1;
			}
			else
			{
				// Heading straight at the Tank: pick the side that leads to the victim.
				float vx = victimPos[0] - botPos[0];
				float vy = victimPos[1] - botPos[1];
				g_iFlankSide[client] = (-ry * vx + rx * vy >= 0.0) ? 1 : -1;
			}

			g_fFlankSideUntil[client] = now + FLANK_SIDE_HOLD;
		}

		float tx = -ry * float(g_iFlankSide[client]);
		float ty =  rx * float(g_iFlankSide[client]);

		// Cancel the inward part (scaled by f) and send the same amount sideways.
		float push = -along * f;
		mx += push * (rx + tx);
		my += push * (ry + ty);
		changed = true;
	}

	if (!changed)
		return false;

	// Never faster than the bot meant to go.
	float newSq = mx * mx + my * my;
	if (newSq > origSq)
	{
		float k = SquareRoot(origSq / newSq);
		mx *= k;
		my *= k;
	}

	vel[0] = c * mx + s * my;
	vel[1] = s * mx - c * my;

	return true;
}

// Layer 3: remove the part of the bot's intended movement that points at an
// unsafe downed survivor it is already close to. Movement away from the victim
// and sideways is left alone, so the bot is held at the edge of approach_range.
// A victim that flank mode lets this bot approach is skipped and reported in
// flankVictim (index into g_vDowned, -1 if none), so the caller can steer the bot
// around the Tank instead. parked is set when the bot is already close to the
// victim (within twice use_range: the game parks a reviving bot well inside use_range,
// but one waiting for a path or a clear spot stands a bit further out) and the victim is
// unsafe and flank mode does NOT let it stay with him (it arrived while the Tank was
// busy elsewhere, or before the Tank showed up): it has no walking input toward the
// victim to strip, but it is just as held as a bot being pushed back. Returns true
// if vel was changed.
bool BlockApproach(int client, float now, const float botPos[3], float vel[3], const float angles[3], int &flankVictim, bool &parked)
{
	flankVictim = -1;
	parked      = false;

	float yaw = DegToRad(angles[1]);
	float c   = Cosine(yaw);
	float s   = Sine(yaw);

	// Intended movement in world space (2D). vel[0] is forward and vel[1] is
	// right; in Source the forward vector is (cos, sin) and the right vector
	// is (sin, -cos).
	float mx = c * vel[0] + s * vel[1];
	float my = s * vel[0] - c * vel[1];

	bool changed = false;

	for (int n = 0; n < g_iDownedNum; n++)
	{
		// Cheapest test first: only victims inside approach_range matter.
		float distSq = GetVectorDistance(botPos, g_vDowned[n], true);
		if (distSq > g_fApproachRangeSq)
			continue;

		float dx   = g_vDowned[n][0] - botPos[0];
		float dy   = g_vDowned[n][1] - botPos[1];
		float flat = SquareRoot(dx * dx + dy * dy);

		// Directly above/below: there is no horizontal direction to block.
		if (flat < 1.0)
			continue;

		dx /= flat;
		dy /= flat;

		// How much of the intended movement points at the victim? With flank mode
		// off a bot that is not heading there needs no further checks.
		float toward = mx * dx + my * dy;
		bool  nearVictim = distSq <= g_fUseRangeSq * PARK_RANGE_FACTOR_SQ;
		if (toward <= 0.0 && !g_bFlank && !nearVictim)
			continue;

		if (!IsRevivalUnsafe(botPos, g_vDowned[n]))
			continue;

		// Flank mode: the Tank is busy with somebody else and far enough away, so
		// this bot may go on. It is steered around the Tank by the caller.
		if (FlankAllowed(client, now, botPos, g_vDowned[n]))
		{
			if (flankVictim == -1)
				flankVictim = n;

			continue;
		}

		if (nearVictim)
			parked = true;

		if (toward <= 0.0)
			continue;

		mx -= toward * dx;
		my -= toward * dy;
		changed = true;
	}

	// Convert the edited world-space movement back into forward/right input.
	if (changed)
	{
		vel[0] = c * mx + s * my;
		vel[1] = s * mx - c * my;
	}

	return changed;
}

// ---------------------------------------------------------------------------
// Layer 2: abort a revive that is already in progress
// ---------------------------------------------------------------------------
public void OnGameFrame()
{
	if (!g_bEnable)
		return;

	UpdateDownedSnapshot();
	if (g_iDownedNum == 0)
		return;

	for (int n = 0; n < g_iDownedNum; n++)
	{
		int victim  = g_iDowned[n];
		int reviver = L4D_GetPlayerReviveOwner(victim);

		// Only ever interrupt bots; a human reviver is left alone.
		if (!IsLivingSurvivorBot(reviver))
			continue;

		float botPos[3];
		GetClientAbsOrigin(reviver, botPos);

		if (!IsRevivalUnsafe(botPos, g_vDowned[n]))
			continue;

		if (GetFeatureStatus(FeatureType_Native, "L4D_StopBeingRevived") == FeatureStatus_Available)
			L4D_StopBeingRevived(victim);
	}
}

// ---------------------------------------------------------------------------
// Layer 1: never let the revive start
// ---------------------------------------------------------------------------
public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon, int &subtype, int &cmdnum, int &tickcount, int &seed, int mouse[2])
{
	// Cheapest rejections first: this runs for every client every tick.
	if (!g_bEnable)
	{
		// Switched off in the middle of a burst: give the bot back to the game.
		if (g_bRetreatCmd[client])
			ReleaseRetreat(client, GetGameTime());

		return Plugin_Continue;
	}

	if (!IsLivingSurvivorBot(client))
		return Plugin_Continue;

	float now = GetGameTime();

	// Retreat upkeep comes before every other early return below, so a bot is
	// always handed back when its burst ends, even if nobody is downed any more
	// or the bot itself has just been knocked down.
	if (g_bRetreatCmd[client])
		MaintainRetreat(client, now);

	// A downed or hanging bot cannot revive anybody anyway.
	if (L4D_IsPlayerIncapacitated(client) || L4D_IsPlayerHangingFromLedge(client))
		return Plugin_Continue;

	UpdateDownedSnapshot();
	if (g_iDownedNum == 0)
		return Plugin_Continue;

	float botPos[3];
	GetClientAbsOrigin(client, botPos);

	// Layer 4: a recently held bot that jumped a long way in one tick was
	// teleported by the game (see the header). Put it back. With debug on the
	// jump is reported even if undo_teleport is 0, so the cause can be checked.
	if (g_bUndoTele || g_bDebug)
	{
		if (now - g_fHeldAt[client] <= HOLD_GUARD_TIME)
		{
			float jump = g_bHaveLastPos[client] ? GetVectorDistance(botPos, g_vLastPos[client]) : 0.0;

			if (jump > TELEPORT_JUMP_DIST && IsInGuardedZone(botPos))
			{
				if (g_bDebug)
					PrintToServer("[SBNoRevive] %N was moved %.0f units in one tick while held back (game unstick?). undo_teleport %d.", client, jump, g_bUndoTele ? 1 : 0);

				if (g_bUndoTele)
				{
					float stop[3] = {0.0, 0.0, 0.0};
					TeleportEntity(client, g_vLastPos[client], NULL_VECTOR, stop);
					CopyPos(g_vLastPos[client], botPos);
				}
				else
				{
					// Not undoing it: the new position is the reference from now on.
					CopyPos(botPos, g_vLastPos[client]);
				}
			}
			else
			{
				CopyPos(botPos, g_vLastPos[client]);
				g_bHaveLastPos[client] = true;
			}
		}
		else
		{
			g_bHaveLastPos[client] = false;
		}
	}

	// Layer 3: stop the bot walking in toward an unsafe downed survivor. This is
	// independent of IN_USE, so it runs first and the use check below only adds
	// to it.
	bool changed     = false;
	bool parked      = false;
	bool steered     = false;
	int  flankVictim = -1;
	bool busy        = IsAvoidBusy(client);
	g_iFlankWhy[client] = 0;
	// A bot we are retreating is being driven by the game's retreat order; editing
	// its movement as well would pin it in place again.
	if (g_fApproachRangeSq > 0.0 && !busy && !g_bRetreatCmd[client] && GetEntityMoveType(client) != MOVETYPE_LADDER)
	{
		changed = BlockApproach(client, now, botPos, vel, angles, flankVictim, parked);

		// Layer 6: a bot that flank mode let through is bent around the Tank.
		if (flankVictim != -1)
			steered = SteerAroundTanks(client, now, botPos, g_vDowned[flankVictim], vel, angles);
	}

	// A bot is "held" when its approach was blocked, or it stands next to an unsafe
	// victim it may not stay with. Steering counts as an edit for the teleport guard.
	bool held   = changed || parked;
	bool edited = changed || steered;

	if (held || steered)
		g_fHeldAt[client] = now;

	// Layer 5: a held bot with a Tank close by is frozen in front of it. Nothing
	// else would move it (hazard avoidance, if loaded, only retreats from a Tank
	// within about 520 units and only in short bursts; this block is not reached
	// while it is steering the bot), so order a short retreat. (Pinned bots are
	// left alone.)
	if (held && g_bRetreat && !g_bRetreatCmd[client] && !L4D_IsPlayerPinned(client))
	{
		int tank = NearestTank(botPos, g_fRetreatRangeSq);

		// The shooter check runs every tick (it renews the shooter's claim), before
		// the cooldown test, so a shooter that happens to be in cooldown is not
		// dropped.
		if (tank > 0 && !StandAndShoot(client, tank, botPos, now) && now >= g_fRetreatCooldown[client])
			StartRetreat(client, tank, now);
	}

	if (g_bDebug)
		DebugBot(client, botPos, busy, held, flankVictim != -1, steered);

	// Layer 1: the rest only matters when the bot is pressing use.
	if (!(buttons & IN_USE))
		return edited ? Plugin_Changed : Plugin_Continue;

	// Which downed survivor is this bot going for? Prefer its explicit revive
	// target; otherwise the nearest one inside use_range.
	int   target    = L4D_GetPlayerReviveTarget(client);
	int   victimIdx = -1;
	float bestSq    = g_fUseRangeSq;

	for (int n = 0; n < g_iDownedNum; n++)
	{
		if (g_iDowned[n] == target)
		{
			victimIdx = n;
			break;
		}

		float distSq = GetVectorDistance(botPos, g_vDowned[n], true);
		if (distSq <= bestSq)
		{
			bestSq    = distSq;
			victimIdx = n;
		}
	}

	// Not near anybody who needs help: this IN_USE is for something else
	// (door, item, ammo pile...), leave it alone.
	if (victimIdx == -1)
		return edited ? Plugin_Changed : Plugin_Continue;

	if (!IsRevivalUnsafe(botPos, g_vDowned[victimIdx]))
		return edited ? Plugin_Changed : Plugin_Continue;

	buttons &= ~IN_USE;
	return Plugin_Changed;
}
