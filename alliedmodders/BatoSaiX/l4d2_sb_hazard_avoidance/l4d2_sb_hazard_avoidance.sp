#pragma newdecls required
#pragma semicolon 1

/*
 * Needs Left4DHooks (Left 4 DHooks Direct) plus SDKTools/SDKHooks.
 *
 * Natives:  L4D2_CommandABot, L4D2_GetVScriptOutput, L4D2_GetPlayerZombieClass, L4D2_NavAreaBuildPath,
 *           L4D_GetNearestNavArea, L4D_GetLastKnownArea, L4D_GetDoorState, L4D_GetPinnedSurvivor,
 *           L4D_IsPlayerIncapacitated, L4D_IsPlayerPinned, L4D_IsPlayerGhost, L4D_IsPlayerHangingFromLedge
 * Optional: L4D2_NavAreaTravelDistance (feature-checked at runtime, the path check has a fallback without it)
 * Forwards: L4D_OnCThrowActivate_Post, L4D_TankRock_OnRelease_Post  -> tank throw cover
 *           L4D2_OnChooseVictim                                    -> who the tank is winding up at
 *
 * Left4DHooks only detours a forward when a loaded plugin implements it, and a build that doesn't know a
 * forward simply never calls it: nothing errors, that feature just does nothing. So use a build that has all of
 * the above. The installed version is written to the server log once at startup (cvar left4dhooks_version) so a
 * silent feature can be matched against the Left4DHooks changelog.
 */
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <left4dhooks>

public Plugin myinfo =
{
	name 		= "[L4D2] Survivor Bot Hazard Avoidance",
	author 		= "BatoSaiX",
	description = "Makes survivor bots flee from spitter acid, fire, witches and nearby special infected, and keeps them from regrouping into a Tank or a thrown rock.",
	version 	= "2.13.1",
	url 		= ""
}

/*============ DEFINES ===============================================================================*/
#define MAX_DANGER_ZONES			512		// per-flame zones need more room than one-per-entity did (a finale fire has hundreds)
#define DANGER_RESERVED_ZONES		48		// slots kept free for the small, time-critical zones (hurt spots, predicted spit, death pools)
#define ENTITY_ZONE_LIMIT			(MAX_DANGER_ZONES - DANGER_RESERVED_ZONES)	// acid/fire entities stop filling the list here
#define FLAME_RADIUS				72.0	// hurt radius of a single inferno/acid flame
#define MAX_INFERNO_FLAMES			64
#define MAX_DEATH_POOLS				8
#define APPROACH_PROBE_DIST			64.0	// how far ahead a bot's steering is checked for walking into a hazard
#define APPROACH_EDGE_MARGIN		24.0	// keep the bot this far outside a zone's edge
#define CROSSING_PENALTY			1.0e8	// score penalty for escape routes that cut through a hazard
#define REVIVE_CHECK_RANGE			128.0	// incapped survivors this close count as the bot's potential revive target
#define REVIVE_COVER_SAMPLES		12		// directions tried when looking for a parking spot with line of sight
#define REVIVE_COVER_RECHECK		1.5		// how often a parked bot without line of sight looks for a better spot
#define REVIVE_TELEPORT_DIST		150.0	// a parked bot moving further than this in one tick got teleported
#define REVIVE_HOLD_TRIGGER			0.5		// the hold-back steering must have fired within this many seconds to park the bot
#define REVIVE_HOLD_REFRESH			0.8		// how often the "stay here" move command is re-issued
#define REVIVE_HURT_MEMORY			1.0		// a downed survivor hurt by acid/fire within this many seconds counts as "in a hazard"
#define REVIVE_ANTICIPATE_COS		0.7		// "heading straight at them" = within about 45 degrees of the direction to the downed survivor
#define REVIVE_BRAKE_MIN_SPEED		40.0	// slower than this there is nothing to brake

#define RETREAT_CHECK_INTERVAL		0.4		// a tank retreat is checked this often for "is the bot actually getting away from it"
#define RETREAT_MIN_MOVE			40.0	// the bot has to have moved at least this far since the last check (a bot pushing against a wall hasn't gone anywhere)
#define RETREAT_WRONG_WAY_COS		0.5		// moved within about 60 degrees of the direction to the tank = running at it
#define RETREAT_WRONG_WAY_BLOCK		5.0		// after a retreat that ran at the tank, this bot gets no new tank retreat for this long

#define TANK_SPOT_MIN_GAIN			150.0	// own-spot tank retreat: the spot has to be at least this much farther from the tank than the bot is now
#define TANK_SPOT_PASS_FRACTION		0.7		// ... and the way there must not come closer to the tank than this share of the current distance
#define TANK_SPOT_RETRY				1.5		// no spot found (cornered): look again after this long
#define SPOT_SI_CLEARANCE			300.0	// a retreat spot should be at least this far from every OTHER special infected (a preference: dropped if no spot meets it)

#define REGROUP_MAX_TANKS			30		// tanks tracked per tick by the regroup guard (one bit each in a 32-bit mask)
#define REGROUP_SIGHT_INTERVAL		0.2		// a bot's line of sight to a tank is traced this often, the result holds until the next trace
#define ROCK_HOLD_MAX_TIME			8.0		// a bot is kept from regrouping after dodging a rock until the rock hits something, but never longer than this

#define BOT_CMD_MOVE_INTERVAL		0.8		// how often the move command is re-issued (same value as the AI improver)
#define BOT_ARRIVE_TOLERANCE		48.0	// considered "arrived" at the escape spot
#define BOT_SEARCH_COOLDOWN			0.5		// min delay between two escape-position searches per bot
#define FLEE_VSCRIPT_SAMPLES		10		// max VScript spot requests per escape search (each one is a full script run)
#define THINK_TIMER_SLACK			0.02	// the main think rides a 0.1s timer: a tick landing a hair early must not push the next think a whole tick later
#define DANGER_HEIGHT_TOLERANCE		110.0	// acid/fire on another floor shouldn't scare anyone

#define ZONE_TYPE_ACID				0
#define ZONE_TYPE_FIRE				1
#define ZONE_TYPE_INCOMING			2		// predicted spitter projectile impact

#define STATE_NONE					0
#define STATE_FLEE					1		// running out of acid/fire
#define STATE_AVOID					2		// backing off from a special infected
#define STATE_DODGE					3		// sidestepping a charger
#define STATE_RETREAT				4		// BOT_CMD_RETREAT from a tank
#define STATE_WITCH_RETREAT			5		// BOT_CMD_RETREAT from a witch the bot just startled
#define STATE_REVIVE_HOLD			6		// parked at the edge of a hazard a downed survivor is lying in
#define STATE_BLOCK_HOLD			7		// parked because the approach block kept stopping it at a hazard edge
#define STATE_PROJ_DODGE			8		// sidestepping a tank rock / flying hittable
#define STATE_DETOUR				9		// walking a planned route round a hazard that blocks the way

// Hazard detour (see PlanHazardDetour): a small grid search round whatever acid/fire is in the bot's way.
#define DETOUR_GRID_STEP			96.0	// distance between grid cells
#define DETOUR_GRID_HALF			7		// cells each side of the bot: a 15x15 grid, about 670 units out
#define DETOUR_DIM					(DETOUR_GRID_HALF * 2 + 1)
#define DETOUR_CELLS				(DETOUR_DIM * DETOUR_DIM)
#define DETOUR_MAX_WAYPOINTS		10
#define DETOUR_MAX_EXPAND			140		// cells the search may expand before it gives up
#define DETOUR_EDGE_MARGIN			32.0	// every cell and every stretch of the route keeps this far outside a hazard
#define DETOUR_MAX_STEP_Z			64.0	// biggest height change between two neighbouring cells (stairs, ramps)
#define DETOUR_MAX_RISE				150.0	// a cell further above/below the bot than this is another floor
#define DETOUR_LATERAL_LIMIT		384.0	// the search stays this close to the line the bot wanted to walk
#define DETOUR_PAST_MARGIN			128.0	// the goal lies this far beyond the far edge of the hazard
#define DETOUR_PULL_CELLS			4		// route smoothing joins cells at most this many steps apart
#define DETOUR_ARRIVE				56.0	// a waypoint counts as reached within this distance
#define DETOUR_SAMPLE_GAP			24.0	// spacing of the hazard checks along a stretch of route
#define DETOUR_RETRY_FAIL			3.0		// after a failed plan this bot doesn't plan again for this long
#define DETOUR_RETRY_DONE			1.0		// ...and after finishing a detour
#define DETOUR_GATE					0.15	// at most one plan per bot per this many seconds server-wide (planning is the costly part)

#define BLOCK_STREAK_GAP			0.35	// a pause in the approach block longer than this ends a "being stopped" streak
#define BLOCK_PROGRESS_DIST			60.0	// moved further than this during a streak = sliding round the hazard, not stuck
#define BLOCK_HOLD_MAX				8.0		// a parked bot looks again at what it wants to do at least this often
#define BLOCK_GUARD_TIME			1.0		// after being stopped, teleports are watched for this long even before it's parked

#define PROJ_FLAG_ROCK				(1 << 0)
#define PROJ_FLAG_HITTABLE			(1 << 1)
#define MAX_TRACKED_ENTITIES		2048
#define PROJ_ROCK_MIN_SPEED			450.0	// slower than this a rock is still carried, or just rolling around
#define PROJ_HITTABLE_MIN_SPEED		450.0
#define PROJ_MAX_SPEED				4000.0	// faster than this it's a teleport, not a throw
#define PROJ_MIN_HSPEED				150.0	// mostly falling/bouncing in place isn't coming at anyone
#define PROJ_ROCK_DEFAULT_RADIUS	100.0	// z_tank_rock_radius's stock value, used if the cvar can't be found
#define PROJ_ROCK_MAX_RADIUS		300.0	// a bigger radius than this can't be sidestepped anyway; keeps the dodge spot reachable
#define PROJ_HITTABLE_MIN_SIZE		48.0	// ignore small props even when something flings them
#define PROJ_HITTABLE_MAX_HALF		130.0
#define PROJ_HITTABLE_DEFAULT_HALF	60.0	// when the prop's bounds can't be read
#define PROJ_BOT_RADIUS				20.0
#define PROJ_HEIGHT_SLACK			30.0
#define PROJ_MAX_RANGE				1600.0
#define PROJ_MIN_ETA				0.12	// too late to do anything about it
#define PROJ_MAX_ETA				1.6
#define PROJ_MIN_SIDESTEP			60.0
#define PROJ_MIN_SAMPLE_DT			0.04
#define PROJ_MAX_SAMPLE_DT			0.6		// older samples are stale (entity was skipped for a while)
#define PROJ_HITTABLE_INTERVAL		0.2
#define PROJ_BOT_SPEED				215.0	// what a bot covers per second on its way to cover (it runs 220, but has to turn)
#define PROJ_COVER_GRACE			0.15	// it may still be running when the thing arrives
#define PROJ_COVER_MIN_DIST			80.0	// not worth running for less than this
#define PROJ_COVER_TOWARD_SLACK		48.0	// cover may not be this much closer to the incoming object than the bot is now
#define PROJ_COVER_RINGS			4
#define PROJ_COVER_DIRECTIONS		16
#define PROJ_COVER_SAMPLES			4		// points along the projectile's path checked for a line of sight to a cover spot

// ScanForCover (shared by the rock/hittable cover and the tank throw cover)
#define COVER_SCAN_PROJECTILE		0		// get out of the way of something that is flying
#define COVER_SCAN_THROW			1		// get out of sight of a tank that is winding up a throw
#define COVER_STAT_CHECKED			0		// counters for the "found no cover" debug line
#define COVER_STAT_ONNAV			1
#define COVER_STAT_TOWARD			2
#define COVER_STAT_HAZARD			3
#define COVER_STAT_EXPOSED			4
#define COVER_STAT_TOOFAR			5
#define COVER_STAT_COUNT			6
#define PROJ_HUG_MIN_STEP			16.0	// the smallest sideways step still worth taking when the full one is blocked
#define THROW_RANGE					1500.0	// farthest a tank's throw is treated as aimed from
#define THROW_MAX_TIME				3.0		// a throw that hasn't released its rock by then was interrupted
#define THROW_LANE_SLACK			120.0	// extra width of the tank's line of fire when its victim isn't known
#define THROW_WINDUP				0.6		// starting guess for how long a throw takes, until one has been measured
#define THROW_ROCK_SPEED			800.0	// starting guess for how fast the rock leaves, until one has been measured
#define THROW_VICTIM_RADIUS			256.0	// bots this close to the tank's victim are in the splash too
#define THROW_MIN_REMAINING			0.15	// never plan with less throw animation left than this
#define THROW_RELEASE_SLACK			60.0	// at release, a hiding bot this far outside the rock's real lane is sent back to what it was doing
#define THROW_STEP_EXTRA			40.0	// a sidestep taken during the wind-up ends this far past the edge of the lane (the tank is still turning, so the lane isn't final)
#define PROJ_COVER_RETRY			0.25	// a cover search that found nothing is not repeated for the same projectile for this long
#define PROJ_ALWAYS_STEP			100.0	// a bot the rock would miss anyway (l4d2_sbavoid_rock_always) steps at least this far further away from its path

#define CHARGE_HEIGHT_TOLERANCE		120.0	// a charge on another floor isn't our problem
#define CHARGE_MIN_SIDESTEP			100.0	// never bother with a sidestep shorter than this
#define CHARGE_DODGE_SPEED			450.0	// steering input while dodging (the game clamps it to the real max speed)

#define MAX_WITCHES					8
#define WITCH_CALM_RAGE				0.2		// m_rage at/below this is considered "not disturbed"
#define WITCH_CALM_WANDERRAGE		0.66	// m_wanderrage likewise (both values verified in-game via the AI improver)
#define WITCH_WALK_FIGHT_MEMORY		3.0		// no quiet walk for this long after a bot was hit by infected
#define WITCH_WALK_THREAT_RANGE		600.0	// ...nor while a special infected is this close
#define WITCH_KEEP_INNER_FRACTION	0.7		// witch keep-away: no effect at the edge of the keep range, the approach is cut off completely at this share of it
#define WITCH_KEEP_SLIDE			0.6		// ...a bot heading straight at her is pushed sideways by up to this share of its speed, so it goes round her
#define WITCH_KEEP_SIDE_LEAN		0.15	// ...which way round: the side the bot already leans to (at least this share of its speed), else the side it used last
#define WITCH_KEEP_SIDE_MEMORY		1.5		// ...that side is forgotten after this long without being held back
#define WITCH_KEEP_DRIFT			0.5		// ...inside the inner radius a bot is also eased outward, by at most this share of its speed
#define WITCH_KEEP_HEIGHT			120.0	// ...a witch further above/below the bot than this (another floor) doesn't count
#define WITCH_KEEP_RAGE_MAX			0.95	// ...she counts as "not enraged yet" while m_rage and m_wanderrage are below this
#define WITCH_KEEP_STREAK_GAP		0.35	// ...a pause longer than this ends a "held back" streak
#define WITCH_KEEP_MAX_HOLD			2.5		// ...held back this long and moved less than WITCH_KEEP_PROGRESS: stuck behind geometry, let the bot through
#define WITCH_KEEP_PROGRESS			80.0
#define WITCH_KEEP_BYPASS			12.0	// ...and no keep-away for this long afterwards
#define WITCH_FLEE_MAX_TIME			8.0		// witch flee (she is about to be enraged): a bot runs from her for at most this long
#define WITCH_FLEE_EXTRA			150.0	// ...and stops once it is this much farther away from her than the flee range
#define WITCH_FLEE_RAGE_HYST		0.15	// ...or once her rage has dropped this far below the flee rage
#define WITCH_FLEE_COOLDOWN			5.0		// ...after one flee ends, this bot doesn't start another for this long (no running back and forth)

#define SI_FLAG_BOOMER				(1 << 0)
#define SI_FLAG_CHARGER				(1 << 1)
#define SI_FLAG_SPITTER				(1 << 2)
#define SI_FLAG_TANK				(1 << 3)
#define SI_FLAG_WITCH				(1 << 4)

/*============ CONVARS ===============================================================================*/
static ConVar g_hCvar_Enabled;
static ConVar g_hCvar_Interval;
static ConVar g_hCvar_UseVScript;
static ConVar g_hCvar_Debug;

static ConVar g_hCvar_Flee_Acid;
static ConVar g_hCvar_Flee_Fire;
static ConVar g_hCvar_Flee_Predict;
static ConVar g_hCvar_Flee_Incapped;
static ConVar g_hCvar_Flee_AcidRadius;
static ConVar g_hCvar_Flee_FireRadius;
static ConVar g_hCvar_Flee_SafeMargin;
static ConVar g_hCvar_Flee_SearchRange;
static ConVar g_hCvar_Flee_Timeout;
static ConVar g_hCvar_Flee_DeathPool;
static ConVar g_hCvar_Flee_DeathPoolTime;
static ConVar g_hCvar_Flee_BlockApproach;
static ConVar g_hCvar_NoRegroup;
static ConVar g_hCvar_NoRegroup_TankRange;
static ConVar g_hCvar_NoRegroup_PlayerRange;
static ConVar g_hCvar_NoRegroup_Memory;
static ConVar g_hCvar_NoRegroup_Rock;
static ConVar g_hCvar_NoRegroup_Bots;
static ConVar g_hCvar_Flee_BlockRevive;
static ConVar g_hCvar_Revive_Range;
static ConVar g_hCvar_Revive_Margin;
static ConVar g_hCvar_Revive_Probe;
static ConVar g_hCvar_Revive_CoverRadius;
static ConVar g_hCvar_Revive_Unstick;
static ConVar g_hCvar_Revive_Brake;
static ConVar g_hCvar_Revive_Anticipate;
static ConVar g_hCvar_Block_Hold;
static ConVar g_hCvar_Block_HoldTime;
static ConVar g_hCvar_Detour;
static ConVar g_hCvar_Detour_Time;
static ConVar g_hCvar_Proj_Flags;
static ConVar g_hCvar_Proj_Clearance;
static ConVar g_hCvar_Proj_Cover;
static ConVar g_hCvar_DebugProj;
static ConVar g_hCvar_Throw_Cover;
static ConVar g_hCvar_Throw_Step;
static ConVar g_hCvar_Rock_Margin;
static ConVar g_hCvar_Rock_Always;
static ConVar g_hCvar_Rock_AlwaysRange;
static ConVar g_hCvar_RockRadius;		// the game's z_tank_rock_radius

static ConVar g_hCvar_SI_Enabled;
static ConVar g_hCvar_SI_Flags;
static ConVar g_hCvar_SI_Range;
static ConVar g_hCvar_SI_Duration;
static ConVar g_hCvar_SI_Cooldown;
static ConVar g_hCvar_Tank_Spot;
static ConVar g_hCvar_Tank_Watchdog;
static ConVar g_hCvar_SI_ChargeRange;
static ConVar g_hCvar_SI_ChargeClearance;
static ConVar g_hCvar_SI_WitchWalkRange;
static ConVar g_hCvar_SI_WitchRetreatRange;
static ConVar g_hCvar_SI_WitchKeepRange;
static ConVar g_hCvar_SI_WitchFleeRange;
static ConVar g_hCvar_SI_WitchFleeRage;

static ConVar g_hCvar_ServerGravity;
static ConVar g_hCvar_AllowCrawling;

static bool g_bCvar_Enabled;
static float g_fCvar_Interval;
static bool g_bCvar_UseVScript;
static bool g_bCvar_Debug;

static bool g_bCvar_Flee_Acid;
static bool g_bCvar_Flee_Fire;
static bool g_bCvar_Flee_Predict;
static bool g_bCvar_Flee_DeathPool;
static float g_fCvar_Flee_DeathPoolTime;
static bool g_bCvar_Flee_BlockApproach;
static bool g_bCvar_NoRegroup;
static float g_fCvar_NoRegroup_TankRangeSqr;
static float g_fCvar_NoRegroup_PlayerRangeSqr;
static float g_fCvar_NoRegroup_Memory;
static bool g_bCvar_NoRegroup_Rock;
static bool g_bCvar_NoRegroup_Bots;
static bool g_bCvar_Flee_BlockRevive;
static float g_fCvar_Revive_Range;
static float g_fCvar_Revive_Margin;
static float g_fCvar_Revive_Probe;
static float g_fCvar_Revive_CoverRadius;
static int g_iCvar_Revive_Unstick;
static bool g_bCvar_Revive_Brake;
static float g_fCvar_Revive_Anticipate;
static bool g_bCvar_Block_Hold;
static float g_fCvar_Block_HoldTime;
static bool g_bCvar_Detour;
static float g_fCvar_Detour_Time;
static int g_iCvar_Proj_Flags;
static float g_fCvar_Proj_Clearance;
static float g_fCvar_Proj_Cover;
static bool g_bCvar_DebugProj;
static bool g_bCvar_Throw_Cover;
static bool g_bCvar_Throw_Step;
static float g_fCvar_Rock_Margin;
static bool g_bCvar_Rock_Always;
static float g_fCvar_Rock_AlwaysRange;
static float g_fCvar_RockRadius;
static bool g_bCvar_Flee_Incapped;
static float g_fCvar_Flee_AcidRadius;
static float g_fCvar_Flee_FireRadius;
static float g_fCvar_Flee_SafeMargin;
static float g_fCvar_Flee_SearchRange;
static float g_fCvar_Flee_Timeout;

static bool g_bCvar_SI_Enabled;
static int g_iCvar_SI_Flags;
static float g_fCvar_SI_Range;
static float g_fCvar_SI_Duration;
static float g_fCvar_SI_Cooldown;
static bool g_bCvar_Tank_Spot;
static bool g_bCvar_Tank_Watchdog;
static float g_fCvar_SI_ChargeRange;
static float g_fCvar_SI_ChargeClearance;
static float g_fCvar_SI_WitchWalkRange;
static float g_fCvar_SI_WitchRetreatRange;
static float g_fCvar_SI_WitchKeepRange;
static float g_fCvar_SI_WitchFleeRange;
static float g_fCvar_SI_WitchFleeRage;

static float g_fCvar_ServerGravity;
static bool g_bCvar_AllowCrawling;

/*============ GLOBALS ===============================================================================*/
static float g_fDanger_Pos[MAX_DANGER_ZONES][3];
static float g_fDanger_Radius[MAX_DANGER_ZONES];
static int g_iDanger_Type[MAX_DANGER_ZONES];
static int g_iDangerCount;

static float g_fBot_Origin[MAXPLAYERS+1][3];
static float g_fBot_MovePos[MAXPLAYERS+1][3];
static float g_fBot_StateExpire[MAXPLAYERS+1];
static float g_fBot_NextCommandTime[MAXPLAYERS+1];
static float g_fBot_NextSearchTime[MAXPLAYERS+1];
static float g_fBot_ForceFleeTime[MAXPLAYERS+1];
static float g_fBot_HurtPos[MAXPLAYERS+1][3];		// where the bot last took acid/fire damage
static int g_iBot_HurtType[MAXPLAYERS+1];
static float g_fBot_AvoidCooldown[MAXPLAYERS+1];
static float g_fBot_RetreatRefPos[MAXPLAYERS+1][3];	// where the bot was at the last tank-retreat check
static float g_fBot_RetreatRefTime[MAXPLAYERS+1];
static float g_fBot_RetreatBlockUntil[MAXPLAYERS+1];	// no tank retreat before this time (the last one ran at the tank)
static int g_iBot_State[MAXPLAYERS+1];
static int g_iBot_RetreatTarget[MAXPLAYERS+1];
static bool g_bBot_Commanded[MAXPLAYERS+1];
static bool g_bBot_QuietWalk[MAXPLAYERS+1];		// forces the "walk" button near a calm, untouched witch
static float g_fBot_WitchKeepPos[MAXPLAYERS+1][3];	// a calm witch inside the keep range (all zero = none), refreshed every think tick by ProcessWitchAvoidance
static float g_fBot_WitchKeepStart[MAXPLAYERS+1];	// start of the current "held back from the witch and going nowhere" streak
static float g_fBot_WitchKeepLast[MAXPLAYERS+1];
static float g_fBot_WitchKeepBypass[MAXPLAYERS+1];	// no keep-away before this time (the route runs right past her)
static float g_fBot_WitchKeepStartPos[MAXPLAYERS+1][3];	// where the bot was when the current held-back streak started
static float g_fBot_WitchKeepSide[MAXPLAYERS+1];	// +1 / -1: which way round her the bot is being pushed, 0 = not chosen yet
static float g_fBot_WitchKeepDbg[MAXPLAYERS+1];		// debug only: rate limit for the "keeping away" message
static float g_fBot_WitchKeepDbgWhy[MAXPLAYERS+1];	// debug only: rate limit for the "near a witch but not keeping away" message
static bool g_bBot_WitchFleeEarly[MAXPLAYERS+1];	// the bot's STATE_WITCH_RETREAT is a run from a witch about to be enraged (not a harasser retreat)
static float g_fBot_WitchFleeNext[MAXPLAYERS+1];	// no new run from a witch before this time
static float g_fBot_AttackedTime[MAXPLAYERS+1];	// last time infected hurt this survivor (witch quiet-walk gate)
static float g_fBot_DodgeSide[MAXPLAYERS+1];		// +1 right / -1 left of the lane, locked for the whole charge
static float g_fClient_HazardHurtTime[MAXPLAYERS+1];	// any survivor (humans too): until when they count as "standing in acid/fire"
static bool g_bBot_ReviveBlocked[MAXPLAYERS+1];	// only used so the debug message prints once per block, not every tick
static bool g_bBot_ApproachHeld[MAXPLAYERS+1];		// debug only, same idea as above
static bool g_bBot_RegroupHeld[MAXPLAYERS+1];		// debug only: this bot is being kept from regrouping with a player in a tank's reach

// Tank regroup guard snapshot, built once per server tick on first use (see UpdateRegroupSnapshot).
static int g_iRegroupTick = -1;
static int g_iRegroupTankNum;
static int g_iRegroupTankClient[REGROUP_MAX_TANKS];
static float g_fRegroupTank[REGROUP_MAX_TANKS][3];
static int g_iRegroupHumanTick = -1;				// the player list below is built separately, and only when something needs it
static int g_iRegroupHumanNum;						// standing survivors a bot might walk back to: humans, plus bots with l4d2_sbavoid_noregroup_bots (not downed, not hanging)
static int g_iRegroupHuman[MAXPLAYERS+1];
static int g_iRegroupHumanTanks[MAXPLAYERS+1];		// bit t set = this player is within reach of snapshot tank t (0 = no tank near him)
static float g_fRegroupHumanPos[MAXPLAYERS+1][3];

// After a bot sidesteps or hides from a tank rock it keeps away from the players until that rock has hit something.
static int g_iBot_RockHoldRef[MAXPLAYERS+1];		// entity reference of the rock it dodged, 0 = none
static int g_iBot_RockHoldTank[MAXPLAYERS+1];		// it hid from this tank's throw and the rock isn't out yet, 0 = none
static float g_fBot_RockHoldUntil[MAXPLAYERS+1];	// safety net: the hold is over by this time whatever the rock does

// Extra limits for one escape-spot search. Set by FindRetreatSpot around a single FindSafePosition call and cleared
// right after, so every other caller of FindSafePosition (acid/fire escapes) sees them switched off.
static bool g_bSpotPassCheck;						// the straight line from the bot to a spot must not come near g_fSpotPassPos
static float g_fSpotPassPos[3];
static float g_fSpotPassMin;
static int g_iSpotSINum;							// other special infected a spot should keep clear of, 0 = no such limit
static float g_fSpotSIPos[MAXPLAYERS+1][3];

// Line of sight bot -> tank, indexed [bot][tank client]: when it was last traced and when the tank was last seen.
static float g_fBot_RegroupTraced[MAXPLAYERS+1][MAXPLAYERS+1];
static float g_fBot_RegroupSeen[MAXPLAYERS+1][MAXPLAYERS+1];
static float g_fBot_HoldBackTime[MAXPLAYERS+1];		// last time the hold-back steering actually stopped this bot
static int g_iBot_HoldTarget[MAXPLAYERS+1];			// the downed survivor a parked bot is waiting on
static float g_fBot_HoldRecheck[MAXPLAYERS+1];		// next time a parked bot without line of sight may look for a better spot
static float g_fBot_HoldLastPos[MAXPLAYERS+1][3];	// parked bot's position last tick, to catch unstick teleports

// sb_unstick teleports a bot that wants to move but doesn't get anywhere, i.e. exactly what the hold-back
// steering looks like to the game. Only touched in l4d2_sbavoid_revive_unstick mode 2.
static ConVar g_hCvar_Unstick;
static int g_iUnstick_Saved = -1;		// -1 = we haven't touched it

// Approach-block bookkeeping (see ProcessBlockHold).
static float g_fBot_BlockStart[MAXPLAYERS+1];       // when the current streak of being stopped by the approach block began (0 = none)
static float g_fBot_BlockStartPos[MAXPLAYERS+1][3]; // where the bot stood then
static float g_fBot_BlockLast[MAXPLAYERS+1];        // last time the approach block actually changed this bot's movement
static float g_fBot_BlockDir[MAXPLAYERS+1][3];      // the direction it was trying to go
static float g_fBot_BlockHoldUntil[MAXPLAYERS+1];   // when a parked bot next re-checks what it wants to do

// Hazard detour (see PlanHazardDetour).
static int g_iBot_RouteLen[MAXPLAYERS+1];			// waypoints in the bot's current detour (valid while STATE_DETOUR)
static int g_iBot_RouteIdx[MAXPLAYERS+1];			// the waypoint it is walking to
static float g_fBot_Route[MAXPLAYERS+1][DETOUR_MAX_WAYPOINTS][3];
static float g_fBot_DetourNext[MAXPLAYERS+1];		// earliest time this bot may plan a detour again
static float g_fDetourGate;							// server-wide: earliest time anybody may plan one
static int g_iDetour_Cell[DETOUR_CELLS];			// scratch grid: 0 = not looked at yet, 1 = usable, 2 = not usable
static float g_fDetour_Z[DETOUR_CELLS];
static float g_fDetour_G[DETOUR_CELLS];
static int g_iDetour_Parent[DETOUR_CELLS];
static int g_iDetour_List[DETOUR_CELLS];			// 0 = untouched, 1 = open, 2 = closed

// Flying-object tracking, indexed by entity: the previous position/time, so a velocity can be derived.
static float g_fTrack_Pos[MAX_TRACKED_ENTITIES][3];
static float g_fTrack_Time[MAX_TRACKED_ENTITIES];
static int g_iTrack_Ref[MAX_TRACKED_ENTITIES];
static float g_fNextHittableScan;
static bool g_bBot_ProjCover[MAXPLAYERS+1];		// the current projectile dodge is a run to cover (the bot's own pathing), not a steered sidestep
static float g_fBot_ProjLogTime[MAXPLAYERS+1][4];   // per-bot cooldowns for the debug_projectiles messages, one per kind
static int g_iTrack_LogRef[MAX_TRACKED_ENTITIES];   // last projectile (as an entity ref) that got its "in flight" line
static float g_fTrack_VelZ[MAX_TRACKED_ENTITIES];   // vertical velocity at the previous sample, to measure how fast it's really falling
static float g_fTrack_VelTime[MAX_TRACKED_ENTITIES];

// Tank throws: who is winding up, who they're after, and which throw each bot has already planned its cover for.
static bool g_bTank_Throwing[MAXPLAYERS+1];
static float g_fTank_ThrowTime[MAXPLAYERS+1];
static int g_iInfected_Victim[MAXPLAYERS+1];
static float g_fBot_ThrowPlanFor[MAXPLAYERS+1];     // the g_fTank_ThrowTime of the throw this bot already planned for
static int g_iBot_ThrowReason[MAXPLAYERS+1];        // what was last said (debug) about this bot for the current throw
static float g_fBot_ThrowLogFor[MAXPLAYERS+1];      // ...and for which throw
static float g_fThrowWindup = THROW_WINDUP;         // measured: seconds from the start of a throw to the rock leaving
static float g_fThrowRockSpeed = THROW_ROCK_SPEED;  // measured: how fast it leaves, along the ground
static int g_iThrowWindupSamples;
static int g_iThrowSpeedSamples;

// A cover search for a projectile that found nothing: not repeated for PROJ_COVER_RETRY, per bot and projectile.
static float g_fBot_CoverFailUntil[MAXPLAYERS+1];
static int g_iBot_CoverFailRef[MAXPLAYERS+1];		// the projectile (as an entity ref) that search was for

// Other special infected a cover spot should keep clear of: filled by ScanForCover for the length of one search.
static int g_iCoverSINum;							// 0 = no such limit
static float g_fCoverSIPos[MAXPLAYERS+1][3];
static int g_iCoverSIRejected;						// spots that were only ruled out because of them




static bool g_bBot_DodgeHold[MAXPLAYERS+1];		// out of the lane: stand still until the charge is over

// Tracks every live witch and, once the game tells us via witch_harasser_set, who provoked her.
// A harasser userid of 0 means nobody has disturbed that witch yet.
static int g_iWitch_Entity[MAX_WITCHES];
static int g_iWitch_HarasserUserId[MAX_WITCHES];
static int g_iWitchCount;

// Spots where a spitter just died: her puddle spawns small and spreads, so the flame-accurate zones
// underestimate it for the first few seconds. Bots used to walk right up to it (loot, the kill spot).
static float g_fDeathPool_Pos[MAX_DEATH_POOLS][3];
static float g_fDeathPool_Expire[MAX_DEATH_POOLS];

static bool g_bMapStarted;
static float g_fNextThinkTime;

/*============ SETUP =================================================================================*/
public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "This plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}

	// Lets other plugins (l4d2_sb_norevive) ask whether this plugin is steering a bot right now.
	CreateNative("SBAvoid_IsBotBusy", Native_IsBotBusy);
	RegPluginLibrary("l4d2_sb_hazard_avoidance");
	return APLRes_Success;
}

// native bool SBAvoid_IsBotBusy(int client);
// True while this plugin is steering the bot: fleeing acid/fire, backing off, dodging, retreating from a tank or
// witch, running for cover, or parked at a hazard edge. Always false while the plugin is disabled. Read-only,
// changes nothing about how this plugin behaves.
public int Native_IsBotBusy(Handle hPlugin, int iNumParams)
{
	int iClient = GetNativeCell(1);

	if (!g_bCvar_Enabled || iClient < 1 || iClient > MaxClients)
		return 0;

	return (g_iBot_State[iClient] != STATE_NONE) ? 1 : 0;
}

public void OnPluginStart()
{
	CreateAndHookConVars();

	HookEvent("round_start", Event_OnRoundChange, EventHookMode_PostNoCopy);
	HookEvent("round_end", Event_OnRoundChange, EventHookMode_PostNoCopy);
	HookEvent("charger_charge_start", Event_OnChargeStart);
	HookEvent("charger_charge_end", Event_OnChargeEnd);
	HookEvent("player_bot_replace", Event_OnBotSwap);
	HookEvent("bot_player_replace", Event_OnBotSwap);
	HookEvent("witch_harasser_set", Event_OnWitchHarasserSet);
	HookEvent("player_death", Event_OnPlayerDeath);
	HookEvent("player_incapacitated", Event_OnPlayerIncapacitated);
	HookEvent("player_spawn", Event_OnPlayerSpawn);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i))OnClientPutInServer(i);
	}

	CreateTimer(0.1, Timer_Think, _, TIMER_REPEAT);
}

void CreateAndHookConVars()
{
	g_hCvar_Enabled				= CreateConVar("l4d2_sbavoid_enable", "1", "Enable the survivor bot hazard avoidance plugin.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_hCvar_Interval			= CreateConVar("l4d2_sbavoid_interval", "0.2", "How often (seconds) bots are checked for nearby hazards. Lower = faster reaction, more CPU.", 0, true, 0.1, true, 1.0);
	g_hCvar_UseVScript			= CreateConVar("l4d2_sbavoid_vscript", "1", "Use the game's own TryGetPathableLocationWithin (VScript) to pick escape spots. 0 = trace/nav sampling only.", 0, true, 0.0, true, 1.0);
	g_hCvar_Debug				= CreateConVar("l4d2_sbavoid_debug", "0", "Print avoidance decisions to the server console.", 0, true, 0.0, true, 1.0);

	g_hCvar_Flee_Acid			= CreateConVar("l4d2_sbavoid_acid", "1", "Bots flee from spitter acid pools (insect_swarm).", 0, true, 0.0, true, 1.0);
	g_hCvar_Flee_Fire			= CreateConVar("l4d2_sbavoid_fire", "1", "Bots also flee from fire (inferno).", 0, true, 0.0, true, 1.0);
	g_hCvar_Flee_Predict		= CreateConVar("l4d2_sbavoid_predict", "1", "Predict where a spitter projectile will land and vacate the spot before the acid appears.", 0, true, 0.0, true, 1.0);
	g_hCvar_Flee_Incapped		= CreateConVar("l4d2_sbavoid_incapped", "1", "Incapacitated bots crawl out of acid/fire too (only does anything with survivor_allow_crawling 1).", 0, true, 0.0, true, 1.0);
	g_hCvar_Flee_AcidRadius		= CreateConVar("l4d2_sbavoid_acid_radius", "165.0", "Fallback radius around an acid pool's centre, only used if its individual flames can't be read.", 0, true, 32.0, true, 512.0);
	g_hCvar_Flee_FireRadius		= CreateConVar("l4d2_sbavoid_fire_radius", "200.0", "Same as above, for fire sources.", 0, true, 32.0, true, 512.0);
	g_hCvar_Flee_SafeMargin		= CreateConVar("l4d2_sbavoid_safe_margin", "80.0", "Extra distance an escape spot must clear a hazard by before it's considered safe.", 0, true, 0.0, true, 512.0);
	g_hCvar_Flee_SearchRange	= CreateConVar("l4d2_sbavoid_search_range", "700.0", "Maximum distance a bot is allowed to run when escaping a hazard. Escape spots are searched from 200 units out, so values below 256 are not allowed.", 0, true, 256.0, true, 2048.0);
	g_hCvar_Flee_DeathPool		= CreateConVar("l4d2_sbavoid_death_pool", "1", "Treat the spot where a spitter dies as acid right away, before her death puddle has spread.", 0, true, 0.0, true, 1.0);
	g_hCvar_Flee_DeathPoolTime	= CreateConVar("l4d2_sbavoid_death_pool_time", "4.0", "How long (seconds) that pre-emptive death puddle zone lasts. The real puddle takes over once its flames exist.", 0, true, 0.5, true, 10.0);
	g_hCvar_Flee_BlockApproach	= CreateConVar("l4d2_sbavoid_block_approach", "1", "Stop bots from walking INTO acid/fire in the first place (they slide along the edge instead).", 0, true, 0.0, true, 1.0);
	g_hCvar_NoRegroup			= CreateConVar("l4d2_sbavoid_noregroup", "1", "While a Tank is near a bot, it does not walk back to a survivor who is in the Tank's reach (the vanilla AI regroups into the Tank otherwise, e.g. as soon as a flee burst is over). Only the bot's walking input is edited, so it can still shoot. 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_NoRegroup_TankRange	= CreateConVar("l4d2_sbavoid_noregroup_tank_range", "1000.0", "A bot is held back from regrouping while a Tank it has line of sight to is within this distance of it.", 0, true, 100.0);
	g_hCvar_NoRegroup_PlayerRange = CreateConVar("l4d2_sbavoid_noregroup_player_range", "700.0", "A player within this distance of a Tank is in its reach: bots do not walk back to player while they are wary of the Tank. Downed or hanging players are not counted.", 0, true, 100.0);
	g_hCvar_NoRegroup_Rock		= CreateConVar("l4d2_sbavoid_noregroup_rock", "1", "After a bot sidesteps or hides from a Tank rock, it does not walk back to any player until the rock has hit something (ground, wall, ceiling or a survivor), so it doesn't run into the rock's path. Needs l4d2_sbavoid_noregroup 1. 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_NoRegroup_Bots		= CreateConVar("l4d2_sbavoid_noregroup_bots", "1", "The regroup guard also covers bot teammates: a bot does not walk back to another bot that is in the Tank's reach (or, after a rock dodge, to any bot) either. 0 = only human players count (then a team of bots, with no human around, is never held back).", 0, true, 0.0, true, 1.0);
	g_hCvar_NoRegroup_Memory	= CreateConVar("l4d2_sbavoid_noregroup_memory", "0.5", "A bot is only wary of a Tank it has line of sight to (a Tank behind a wall, or above/below the bot, doesn't count). This is how many extra seconds it stays wary after losing sight, so a corner or a pillar doesn't flicker the guard. 0 = strictly while visible.", 0, true, 0.0, true, 10.0);
	g_hCvar_Flee_BlockRevive	= CreateConVar("l4d2_sbavoid_block_revive", "1", "Stop bots from reviving (or keep reviving) a downed survivor who is lying in acid/fire. They wait at the edge until it's gone.", 0, true, 0.0, true, 1.0);
	g_hCvar_Revive_Range		= CreateConVar("l4d2_sbavoid_revive_range", "900.0", "Bots within this range of a downed survivor lying in acid/fire hold back instead of walking in.", 0, true, 128.0, true, 3000.0);
	g_hCvar_Revive_Margin		= CreateConVar("l4d2_sbavoid_revive_margin", "48.0", "How far outside the hazard's edge a holding-back bot stops.", 0, true, 0.0, true, 256.0);
	g_hCvar_Revive_Probe		= CreateConVar("l4d2_sbavoid_revive_probe", "80.0", "Look-ahead distance used to decide that a bot is about to walk into the hazard.", 0, true, 16.0, true, 256.0);
	g_hCvar_Revive_CoverRadius	= CreateConVar("l4d2_sbavoid_revive_cover_radius", "300.0", "How far a bot may move to find a safe parking spot that can see the downed survivor. 0 = just stop where it is.", 0, true, 0.0, true, 1000.0);
	g_hCvar_Revive_Unstick		= CreateConVar("l4d2_sbavoid_revive_unstick", "1", "Stop the game teleporting parked bots into the hazard. 0 = off, 1 = undo only those teleports (sb_unstick keeps working for everyone else), 2 = pause sb_unstick server-wide while a bot is parked.", 0, true, 0.0, true, 2.0);
	g_hCvar_Revive_Brake		= CreateConVar("l4d2_sbavoid_revive_brake", "1", "A bot that is held back from a downed survivor in acid/fire also has its momentum cancelled, so it stops dead instead of coasting a few more steps. 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_Revive_Anticipate	= CreateConVar("l4d2_sbavoid_revive_anticipate", "400.0", "A bot this close to a downed survivor lying in acid/fire and heading straight at them is stopped immediately, instead of being allowed to walk up to the hazard's edge first. 0 = off (only the edge look-ahead is used).", 0, true, 0.0, true, 1500.0);
	g_hCvar_Block_Hold			= CreateConVar("l4d2_sbavoid_block_hold", "1", "A bot that keeps getting stopped at the edge of acid/fire without getting anywhere is parked there, so the game doesn't call it stuck and teleport it (see l4d2_sbavoid_revive_unstick). 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_Block_HoldTime		= CreateConVar("l4d2_sbavoid_block_hold_time", "1.0", "How long (seconds) a bot has to be stopped at a hazard edge, going nowhere, before it gets parked.", 0, true, 0.3, true, 5.0);
	g_hCvar_Detour				= CreateConVar("l4d2_sbavoid_detour", "1", "A bot stopped by acid/fire on its way somewhere looks for a route round the hazard and walks it, instead of waiting at the edge (it still parks if there is no way round). Needs l4d2_sbavoid_block_approach 1. 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_Detour_Time			= CreateConVar("l4d2_sbavoid_detour_time", "0.5", "How long (seconds) a bot has to be stopped at a hazard edge, going nowhere, before it looks for a way round.", 0, true, 0.2, true, 5.0);
	g_hCvar_Proj_Flags			= CreateConVar("l4d2_sbavoid_projectiles", "3", "Flying objects bots sidestep. 1 = tank rocks, 2 = hittables a tank sends flying (cars, dumpsters...). Add them up, 0 = off.", 0, true, 0.0, true, 3.0);
	g_hCvar_Proj_Clearance		= CreateConVar("l4d2_sbavoid_projectile_clearance", "60.0", "How far past the edge of a flying hittable's path a dodging bot has to end up. (Rocks use l4d2_sbavoid_rock_margin.)", 0, true, 16.0, true, 200.0);
	g_hCvar_Proj_Cover			= CreateConVar("l4d2_sbavoid_projectile_cover", "400.0", "When there is no room to sidestep a flying rock/hittable (tight corridor), a bot may run up to this far to a spot that is out of its way: well off its path, or behind a wall or corner. 0 = off.", 0, true, 0.0, true, 1000.0);
	g_hCvar_DebugProj			= CreateConVar("l4d2_sbavoid_debug_projectiles", "0", "Verbose tracing of the rock/hittable dodge: when one is in flight, why a bot was or wasn't counted as in its way, and why no sidestep or cover was found. Prints to the server console.", 0, true, 0.0, true, 1.0);
	g_hCvar_Throw_Cover			= CreateConVar("l4d2_sbavoid_throw_cover", "1", "As soon as a tank starts a throw, bots in its line of fire that it can see go somewhere it can't (so the rock hits a wall), instead of waiting for the rock to exist. Uses l4d2_sbavoid_projectile_cover as the farthest they'll run. If the AI Improver is also running, set l4d2_improvedbots_takecoverfromtankrocks 0 there.", 0, true, 0.0, true, 1.0);
	g_hCvar_Throw_Step			= CreateConVar("l4d2_sbavoid_throw_step", "1", "When there is nowhere to hide from a tank's throw, a bot that is standing in its line of fire (but is not who it is throwing at) steps out of that line right away instead of waiting for the rock to exist. Needs l4d2_sbavoid_throw_cover 1. 0 = off.", 0, true, 0.0, true, 1.0);
	g_hCvar_Rock_Margin			= CreateConVar("l4d2_sbavoid_rock_margin", "0.0", "How far past a tank rock's blast radius (the game's z_tank_rock_radius, read live) a dodging bot has to end up.", 0, true, 0.0, true, 200.0);
	g_hCvar_Rock_Always			= CreateConVar("l4d2_sbavoid_rock_always", "1", "A bot beside a thrown tank rock's path sidesteps it anyway, even when the rock is going to miss it (it steps further away from the path). Bots that are busy with something else (fleeing a hazard, retreating, reviving) and bots with a wall between them and the rock are left alone. 0 = only bots the rock would really hit dodge.", 0, true, 0.0, true, 1.0);
	g_hCvar_Rock_AlwaysRange	= CreateConVar("l4d2_sbavoid_rock_always_range", "400.0", "With l4d2_sbavoid_rock_always: how far beside a rock's path (counted from the edge of its blast radius) a bot still sidesteps it.", 0, true, 0.0, true, 1000.0);
	g_hCvar_Flee_Timeout		= CreateConVar("l4d2_sbavoid_flee_timeout", "5.0", "Give up on an escape spot after this many seconds and let the normal AI take over again.", 0, true, 1.0, true, 15.0);

	g_hCvar_SI_Enabled			= CreateConVar("l4d2_sbavoid_si", "1", "Enable special infected avoidance.", 0, true, 0.0, true, 1.0);
	g_hCvar_SI_Flags			= CreateConVar("l4d2_sbavoid_si_flags", "19", "Which special infected to avoid. 1 = Boomer, 2 = Charger dodge, 4 = Spitter, 8 = Tank retreat, 16 = Witch caution. Add them up.", 0, true, 0.0, true, 31.0);
	g_hCvar_SI_Range			= CreateConVar("l4d2_sbavoid_si_range", "260.0", "How close a special infected has to be before bots back off.", 0, true, 64.0, true, 1024.0);
	g_hCvar_SI_Duration			= CreateConVar("l4d2_sbavoid_si_duration", "1.0", "How long one back-off burst lasts, in seconds. No upper limit. Bots can't shoot while being commanded, so keep this short.", 0, true, 0.2);
	g_hCvar_SI_Cooldown			= CreateConVar("l4d2_sbavoid_si_cooldown", "2.5", "Delay between two back-off bursts, so bots get time to shoot back.", 0, true, 0.0, true, 15.0);
	g_hCvar_Tank_Spot			= CreateConVar("l4d2_sbavoid_tank_spot", "0", "How bots get away from a Tank (needs 8 in l4d2_sbavoid_si_flags). 0 = the game's own retreat order (BOT_CMD_RETREAT). 1 = hazard avoidance picks the spot itself: one the bot can path to, clearly farther from the Tank.", 0, true, 0.0, true, 1.0);
	g_hCvar_Tank_Watchdog		= CreateConVar("l4d2_sbavoid_tank_watchdog", "0", "Only with l4d2_sbavoid_tank_spot 0. If it was changed to 1, then watch where a bot retreating from a Tank by the game's order really goes, and drop the order if it runs at the Tank (no new Tank retreat for a few seconds after). 0 = leave the game's order alone.", 0, true, 0.0, true, 1.0);
	g_hCvar_SI_ChargeRange		= CreateConVar("l4d2_sbavoid_charge_range", "1000.0", "Bots within this range of a starting charge will try to sidestep.", 0, true, 128.0, true, 2048.0);
	g_hCvar_SI_ChargeClearance	= CreateConVar("l4d2_sbavoid_charge_clearance", "140.0", "How far to the side of the charge line a bot has to end up to count as dodged.", 0, true, 64.0, true, 512.0);
	g_hCvar_SI_WitchWalkRange	= CreateConVar("l4d2_sbavoid_witch_walk_range", "500.0", "Bots hold the walk key (no running) within this range of a witch that's still calm, so they don't startle her.", 0, true, 0.0, true, 1500.0);
	g_hCvar_SI_WitchRetreatRange	= CreateConVar("l4d2_sbavoid_witch_retreat_range", "1000.0", "A bot that startles a witch will retreat from her if she's within this range. 0 = never (she outruns bots, better to let them shoot).", 0, true, 0.0, true, 2048.0);
	g_hCvar_SI_WitchKeepRange	= CreateConVar("l4d2_sbavoid_witch_keep_range", "250.0", "Bots keep this far away from a witch that is not enraged yet (nobody has startled her): they slow down on the way in, are stopped at about 70% of this distance and go round her instead of walking up to her. A bot whose way round is blocked and gets nowhere for a couple of seconds is let through, so nobody gets stuck. 0 = off. Needs 16 in l4d2_sbavoid_si_flags.", 0, true, 0.0, true, 1500.0);
	g_hCvar_SI_WitchFleeRange	= CreateConVar("l4d2_sbavoid_witch_flee_range", "350.0", "A bot this close to a witch who is about to be enraged (her rage has reached l4d2_sbavoid_witch_flee_rage and nobody has startled her yet) runs away from her with the game's own retreat order, until it is clear of her or her rage has settled. 0 = off. Needs 16 in l4d2_sbavoid_si_flags.", 0, true, 0.0, true, 1500.0);
	g_hCvar_SI_WitchFleeRage	= CreateConVar("l4d2_sbavoid_witch_flee_rage", "0.5", "How far a witch's rage (0 = calm, 1 = enraged) has to have climbed before bots run from her (see l4d2_sbavoid_witch_flee_range). Lower = they run sooner.", 0, true, 0.05, true, 0.95);

	g_hCvar_Enabled.AddChangeHook(OnConVarChanged);
	g_hCvar_Enabled.AddChangeHook(OnEnabledChanged);
	g_hCvar_Interval.AddChangeHook(OnConVarChanged);
	g_hCvar_UseVScript.AddChangeHook(OnConVarChanged);
	g_hCvar_Debug.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_Acid.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_Fire.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_Predict.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_Incapped.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_AcidRadius.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_FireRadius.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_SafeMargin.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_SearchRange.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_Timeout.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_DeathPool.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_DeathPoolTime.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_BlockApproach.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup_TankRange.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup_PlayerRange.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup_Memory.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup_Rock.AddChangeHook(OnConVarChanged);
	g_hCvar_NoRegroup_Bots.AddChangeHook(OnConVarChanged);
	g_hCvar_Flee_BlockRevive.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Range.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Margin.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Probe.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_CoverRadius.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Unstick.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Brake.AddChangeHook(OnConVarChanged);
	g_hCvar_Revive_Anticipate.AddChangeHook(OnConVarChanged);
	g_hCvar_Block_Hold.AddChangeHook(OnConVarChanged);
	g_hCvar_Block_HoldTime.AddChangeHook(OnConVarChanged);
	g_hCvar_Detour.AddChangeHook(OnConVarChanged);
	g_hCvar_Detour_Time.AddChangeHook(OnConVarChanged);
	g_hCvar_Proj_Flags.AddChangeHook(OnConVarChanged);
	g_hCvar_Proj_Clearance.AddChangeHook(OnConVarChanged);
	g_hCvar_Proj_Cover.AddChangeHook(OnConVarChanged);
	g_hCvar_DebugProj.AddChangeHook(OnConVarChanged);
	g_hCvar_Throw_Cover.AddChangeHook(OnConVarChanged);
	g_hCvar_Throw_Step.AddChangeHook(OnConVarChanged);
	g_hCvar_Rock_Margin.AddChangeHook(OnConVarChanged);
	g_hCvar_Rock_Always.AddChangeHook(OnConVarChanged);
	g_hCvar_Rock_AlwaysRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_Enabled.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_Flags.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_Range.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_Duration.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_Cooldown.AddChangeHook(OnConVarChanged);
	g_hCvar_Tank_Spot.AddChangeHook(OnConVarChanged);
	g_hCvar_Tank_Watchdog.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_ChargeRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_ChargeClearance.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_WitchWalkRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_WitchRetreatRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_WitchKeepRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_WitchFleeRange.AddChangeHook(OnConVarChanged);
	g_hCvar_SI_WitchFleeRage.AddChangeHook(OnConVarChanged);

	g_hCvar_ServerGravity = FindConVar("sv_gravity");
	if (g_hCvar_ServerGravity != null)g_hCvar_ServerGravity.AddChangeHook(OnConVarChanged);

	// A rock goes off when it gets within z_tank_rock_radius of someone, so that radius (not the size of its
	// model) is the width of the lane a bot has to stay out of. Servers and mods change it, so follow it.
	g_hCvar_RockRadius = FindConVar("z_tank_rock_radius");
	if (g_hCvar_RockRadius != null)g_hCvar_RockRadius.AddChangeHook(OnConVarChanged);

	g_hCvar_Unstick = FindConVar("sb_unstick");

	g_hCvar_AllowCrawling = FindConVar("survivor_allow_crawling");
	if (g_hCvar_AllowCrawling != null)g_hCvar_AllowCrawling.AddChangeHook(OnConVarChanged);

	AutoExecConfig(true, "l4d2_sb_hazard_avoidance");

	UpdateConVarValues();
}

public void OnConfigsExecuted()
{
	g_bMapStarted = true;	// also runs when the plugin is loaded mid-map, where OnMapStart never will
	UpdateConVarValues();
	WarnAboutOverlap("l4d2_improvedbots_evadespitteracids", "acid/fire escape");
	WarnAboutOverlap("l4d2_improvedbots_chargerevasion", "charger dodging");
	WarnAboutOverlap("l4d2_improvedbots_witchbehavior_walkwhennearby", "witch walking");
	WarnAboutOverlap("l4d2_improvedbots_takecoverfromtankrocks", "tank rock cover");

	// Once per server run: which Left4DHooks is this? A forward missing from an old build fails silently.
	static bool s_bVersionLogged = false;
	if (!s_bVersionLogged)
	{
		s_bVersionLogged = true;

		ConVar hVersion = FindConVar("left4dhooks_version");
		if (hVersion != null)
		{
			char sVersion[32];
			hVersion.GetString(sVersion, sizeof(sVersion));
			LogMessage("Running with Left4DHooks %s.", sVersion);
		}
	}
}

// Both plugins issue BOT_CMD_MOVE / BOT_CMD_RESET to the same bots; with both features on they
// cancel each other's commands every 0.8s and the bot just jitters in place.
void WarnAboutOverlap(const char[] sCvar, const char[] sFeature)
{
	ConVar hCvar = FindConVar(sCvar);
	if (hCvar != null && hCvar.FloatValue != 0.0)
		LogMessage("AI Improver's %s is also enabled (%s). Set it to 0 or the two plugins will fight over the bots.", sFeature, sCvar);
}

void OnConVarChanged(ConVar hConVar, const char[] sOldValue, const char[] sNewValue)
{
	UpdateConVarValues();
}

void UpdateConVarValues()
{
	g_bCvar_Enabled				= g_hCvar_Enabled.BoolValue;
	g_fCvar_Interval			= g_hCvar_Interval.FloatValue;
	g_bCvar_UseVScript			= g_hCvar_UseVScript.BoolValue;
	g_bCvar_Debug				= g_hCvar_Debug.BoolValue;

	g_bCvar_Flee_Acid			= g_hCvar_Flee_Acid.BoolValue;
	g_bCvar_Flee_Fire			= g_hCvar_Flee_Fire.BoolValue;
	g_bCvar_Flee_Predict		= g_hCvar_Flee_Predict.BoolValue;
	g_bCvar_Flee_DeathPool		= g_hCvar_Flee_DeathPool.BoolValue;
	g_fCvar_Flee_DeathPoolTime	= g_hCvar_Flee_DeathPoolTime.FloatValue;
	g_bCvar_Flee_BlockApproach	= g_hCvar_Flee_BlockApproach.BoolValue;
	g_bCvar_NoRegroup			= g_hCvar_NoRegroup.BoolValue;
	g_fCvar_NoRegroup_TankRangeSqr	= g_hCvar_NoRegroup_TankRange.FloatValue * g_hCvar_NoRegroup_TankRange.FloatValue;
	g_fCvar_NoRegroup_PlayerRangeSqr = g_hCvar_NoRegroup_PlayerRange.FloatValue * g_hCvar_NoRegroup_PlayerRange.FloatValue;
	g_fCvar_NoRegroup_Memory	= g_hCvar_NoRegroup_Memory.FloatValue;
	g_bCvar_NoRegroup_Rock		= g_hCvar_NoRegroup_Rock.BoolValue;
	g_bCvar_NoRegroup_Bots		= g_hCvar_NoRegroup_Bots.BoolValue;
	g_iRegroupHumanTick			= -1;
	g_iRegroupTick				= -1;	// a changed range must show up on the very next tick
	g_bCvar_Flee_BlockRevive	= g_hCvar_Flee_BlockRevive.BoolValue;
	g_fCvar_Revive_Range		= g_hCvar_Revive_Range.FloatValue;
	g_fCvar_Revive_Margin		= g_hCvar_Revive_Margin.FloatValue;
	g_fCvar_Revive_Probe		= g_hCvar_Revive_Probe.FloatValue;
	g_fCvar_Revive_CoverRadius	= g_hCvar_Revive_CoverRadius.FloatValue;
	g_iCvar_Revive_Unstick		= g_hCvar_Revive_Unstick.IntValue;
	g_bCvar_Revive_Brake		= g_hCvar_Revive_Brake.BoolValue;
	g_fCvar_Revive_Anticipate	= g_hCvar_Revive_Anticipate.FloatValue;
	g_bCvar_Block_Hold			= g_hCvar_Block_Hold.BoolValue;
	g_fCvar_Block_HoldTime		= g_hCvar_Block_HoldTime.FloatValue;
	g_bCvar_Detour				= g_hCvar_Detour.BoolValue;
	g_fCvar_Detour_Time			= g_hCvar_Detour_Time.FloatValue;
	g_iCvar_Proj_Flags			= g_hCvar_Proj_Flags.IntValue;
	g_fCvar_Proj_Clearance		= g_hCvar_Proj_Clearance.FloatValue;
	g_fCvar_Proj_Cover			= g_hCvar_Proj_Cover.FloatValue;
	g_bCvar_DebugProj			= g_hCvar_DebugProj.BoolValue;
	g_bCvar_Throw_Cover			= g_hCvar_Throw_Cover.BoolValue;
	g_bCvar_Throw_Step			= g_hCvar_Throw_Step.BoolValue;
	g_fCvar_Rock_Margin			= g_hCvar_Rock_Margin.FloatValue;
	g_bCvar_Rock_Always			= g_hCvar_Rock_Always.BoolValue;
	g_fCvar_Rock_AlwaysRange	= g_hCvar_Rock_AlwaysRange.FloatValue;
	g_bCvar_Flee_Incapped		= g_hCvar_Flee_Incapped.BoolValue;
	g_fCvar_Flee_AcidRadius		= g_hCvar_Flee_AcidRadius.FloatValue;
	g_fCvar_Flee_FireRadius		= g_hCvar_Flee_FireRadius.FloatValue;
	g_fCvar_Flee_SafeMargin		= g_hCvar_Flee_SafeMargin.FloatValue;
	g_fCvar_Flee_SearchRange	= g_hCvar_Flee_SearchRange.FloatValue;
	g_fCvar_Flee_Timeout		= g_hCvar_Flee_Timeout.FloatValue;

	g_bCvar_SI_Enabled			= g_hCvar_SI_Enabled.BoolValue;
	g_iCvar_SI_Flags			= g_hCvar_SI_Flags.IntValue;
	g_fCvar_SI_Range			= g_hCvar_SI_Range.FloatValue;
	g_fCvar_SI_Duration			= g_hCvar_SI_Duration.FloatValue;
	g_fCvar_SI_Cooldown			= g_hCvar_SI_Cooldown.FloatValue;
	g_bCvar_Tank_Spot			= g_hCvar_Tank_Spot.BoolValue;
	g_bCvar_Tank_Watchdog		= g_hCvar_Tank_Watchdog.BoolValue;
	g_fCvar_SI_ChargeRange		= g_hCvar_SI_ChargeRange.FloatValue;
	g_fCvar_SI_ChargeClearance	= g_hCvar_SI_ChargeClearance.FloatValue;
	g_fCvar_SI_WitchWalkRange	= g_hCvar_SI_WitchWalkRange.FloatValue;
	g_fCvar_SI_WitchRetreatRange	= g_hCvar_SI_WitchRetreatRange.FloatValue;
	g_fCvar_SI_WitchKeepRange	= g_hCvar_SI_WitchKeepRange.FloatValue;
	g_fCvar_SI_WitchFleeRange	= g_hCvar_SI_WitchFleeRange.FloatValue;
	g_fCvar_SI_WitchFleeRage	= g_hCvar_SI_WitchFleeRage.FloatValue;

	g_fCvar_ServerGravity		= (g_hCvar_ServerGravity != null ? g_hCvar_ServerGravity.FloatValue : 800.0);

	g_fCvar_RockRadius			= (g_hCvar_RockRadius != null ? g_hCvar_RockRadius.FloatValue : PROJ_ROCK_DEFAULT_RADIUS);
	if (g_fCvar_RockRadius < 0.0)g_fCvar_RockRadius = 0.0;
	else if (g_fCvar_RockRadius > PROJ_ROCK_MAX_RADIUS)g_fCvar_RockRadius = PROJ_ROCK_MAX_RADIUS;
	g_bCvar_AllowCrawling		= (g_hCvar_AllowCrawling != null && g_hCvar_AllowCrawling.BoolValue);
}

public void OnPluginEnd()
{
	ReleaseAllBotCommands();
	SetUnstickSuppressed(false);
}

// Hands every bot this plugin is commanding back to the game's own AI. Without it, a bot that is parked or
// running for cover when the plugin is reloaded or disabled keeps its "go there" order and just stands.
void ReleaseAllBotCommands()
{
	for (int i = 1; i <= MaxClients; i++)ReleaseBotCommand(i);
}

void OnEnabledChanged(ConVar hConVar, const char[] sOldValue, const char[] sNewValue)
{
	if (StringToInt(sNewValue) != 0)
		return;

	ReleaseAllBotCommands();
	SetUnstickSuppressed(false);
}

public void OnMapStart()
{
	g_bMapStarted = true;
	g_fNextThinkTime = 0.0;	// game time starts over on a new map: a stamp from the old one would keep the main think idle
	g_iRegroupTick = -1;	// same for the tick count
	g_iRegroupHumanTick = -1;
}

public void OnMapEnd()
{
	g_bMapStarted = false;
	g_fNextThinkTime = 0.0;
	SetUnstickSuppressed(false);
	g_iDangerCount = 0;
	g_iWitchCount = 0;
	ClearDeathPools();
	ResetProjectileTracking();
	ResetAllBotData();
}

void ClearDeathPools()
{
	for (int i = 0; i < MAX_DEATH_POOLS; i++)g_fDeathPool_Expire[i] = 0.0;
}

public void OnClientPutInServer(int iClient)
{
	ResetBotData(iClient);
	SDKHook(iClient, SDKHook_OnTakeDamageAlive, OnSurvivorTakeDamage);
}

// Plain forward, not a per-entity SDKHook: the SDKHooks extension calls this for every client on
// every tick as long as it's loaded, same as the AI improver relies on.
public Action OnPlayerRunCmd(int iClient, int &iButtons, int &iImpulse, float fVel[3], float fAngles[3])
{
	if (!g_bCvar_Enabled)
		return Plugin_Continue;

	// Revive guard: the vanilla AI walks right up to a downed teammate and holds USE even while
	// they're lying in spit or fire, eating damage the whole time. Releasing USE cancels/prevents it.
	bool bReviveBlocked = false;
	if (g_bCvar_Flee_BlockRevive && (iButtons & IN_USE) && ShouldBlockRevive(iClient))
	{
		iButtons &= ~IN_USE;
		bReviveBlocked = true;
	}

	// Parked by a hold, or just stopped at a hazard edge: the game's unstick may teleport the bot straight
	// into the hazard. Undo that.
	bool bGuard = false;
	int iGuardTarget = -1;
	if (g_iCvar_Revive_Unstick == 1)
	{
		if (g_iBot_State[iClient] == STATE_REVIVE_HOLD)
		{
			bGuard = true;
			iGuardTarget = g_iBot_HoldTarget[iClient];
		}
		else if (g_iBot_State[iClient] == STATE_BLOCK_HOLD ||
			(g_iBot_State[iClient] == STATE_NONE && g_fBot_BlockLast[iClient] > 0.0 && GetGameTime() - g_fBot_BlockLast[iClient] <= BLOCK_GUARD_TIME))
		{
			bGuard = true;
		}
	}

	if (bGuard)UndoHoldTeleport(iClient, iGuardTarget);
	else if (IsValidVector(g_fBot_HoldLastPos[iClient]))SetVectorToZero(g_fBot_HoldLastPos[iClient]);

	// Charger dodge: steer the bot ourselves, every frame. BOT_CMD_MOVE goes through the nav pathfinder,
	// which takes a moment to kick in and happily routes a "sideways" goal through the charge lane
	// (e.g. via the centre of a big nav area), which is exactly how bots ended up running INTO the charger.
	if ((g_iBot_State[iClient] == STATE_DODGE || (g_iBot_State[iClient] == STATE_PROJ_DODGE && !g_bBot_ProjCover[iClient])) && SteerBotToDodgePos(iClient, iButtons, fVel, fAngles))
		return Plugin_Changed;

	bool bChanged = bReviveBlocked;

	// Don't even walk up to a downed survivor who's lying in acid/fire: stop at the edge and wait.
	if (g_bCvar_Flee_BlockRevive && (g_iBot_State[iClient] == STATE_NONE || g_iBot_State[iClient] == STATE_REVIVE_HOLD) && HoldBackFromHazardRevive(iClient, fVel, fAngles))
		bChanged = true;

	if (g_bBot_QuietWalk[iClient])
	{
		iButtons |= IN_SPEED;
		bChanged = true;
	}

	// Witch that isn't enraged yet: steer away from her (before the hazard block below, which keeps the last word on acid/fire).
	if (g_iBot_State[iClient] == STATE_NONE && KeepAwayFromWitch(iClient, fVel, fAngles))
		bChanged = true;

	if (g_bCvar_Flee_BlockApproach && g_iDangerCount > 0 && (g_iBot_State[iClient] == STATE_NONE || g_iBot_State[iClient] == STATE_BLOCK_HOLD || g_iBot_State[iClient] == STATE_DETOUR) && BlockHazardApproach(iClient, fVel, fAngles))
		bChanged = true;

	// Tank regroup guard. Only while no flee/hold/dodge is running: those own the bot's movement, and the
	// guard exists for the gaps between them (the vanilla AI regroups the moment a flee burst is over).
	if (g_bCvar_NoRegroup && g_iBot_State[iClient] == STATE_NONE && HoldBackFromTankRegroup(iClient, fVel, fAngles))
		bChanged = true;

	return (bChanged ? Plugin_Changed : Plugin_Continue);
}

// Live Tanks. Built once per server tick, the first time a bot asks, so the cost doesn't grow with the
// number of bots.
void UpdateRegroupSnapshot()
{
	int iTick = GetGameTickCount();
	if (iTick == g_iRegroupTick)
		return;

	g_iRegroupTick = iTick;
	g_iRegroupTankNum = 0;

	for (int i = 1; i <= MaxClients && g_iRegroupTankNum < REGROUP_MAX_TANKS; i++)
	{
		if (!IsSpecialInfectedAlive(i) || L4D2_GetPlayerZombieClass(i) != L4D2ZombieClass_Tank)
			continue;

		g_iRegroupTankClient[g_iRegroupTankNum] = i;
		GetClientAbsOrigin(i, g_fRegroupTank[g_iRegroupTankNum]);
		g_iRegroupTankNum++;
	}
}

// The survivors a bot might walk back to (human players, and bot teammates with l4d2_sbavoid_noregroup_bots), and
// which of the snapshot's tanks each one is within reach of. Also once per tick, and only when a bot actually has a
// reason to look (a tank around, or a rock to keep away from). Needs UpdateRegroupSnapshot to have run this tick.
void UpdateRegroupHumans()
{
	int iTick = GetGameTickCount();
	if (iTick == g_iRegroupHumanTick)
		return;

	g_iRegroupHumanTick = iTick;
	g_iRegroupHumanNum = 0;

	float fPos[3];
	int iMask;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || GetClientTeam(i) != 2 || !IsPlayerAlive(i))
			continue;

		if (!g_bCvar_NoRegroup_Bots && IsFakeClient(i))
			continue;

		// A downed or hanging player is somebody to revive, not somebody to avoid: that's the revive logic's call.
		if (L4D_IsPlayerIncapacitated(i) || L4D_IsPlayerHangingFromLedge(i))
			continue;

		GetClientAbsOrigin(i, fPos);

		// Every tank this player is within reach of, not just the first: a bot only cares about the ones it can see.
		iMask = 0;
		for (int t = 0; t < g_iRegroupTankNum; t++)
		{
			if (GetVectorDistance(fPos, g_fRegroupTank[t], true) <= g_fCvar_NoRegroup_PlayerRangeSqr)
				iMask |= (1 << t);
		}

		g_iRegroupHuman[g_iRegroupHumanNum] = i;
		g_iRegroupHumanTanks[g_iRegroupHumanNum] = iMask;
		CopyVector(fPos, g_fRegroupHumanPos[g_iRegroupHumanNum]);
		g_iRegroupHumanNum++;
	}
}

/*---- rock hold ----*/
// A bot that sidestepped or hid from a tank rock goes back to the AI as soon as the dodge is over, and the AI walks
// it straight back to the player: across the rock's path, or into the spot where it is about to land. So the bot
// keeps away from the players until the rock has actually hit something. A rock is removed when it does, so "the
// entity is gone" is the signal. A bot that hid from a throw has no rock to watch yet: it waits for the tank to
// release it (L4D_TankRock_OnRelease_Post hands the rock over).

void StartRockRegroupHold(int iBot, int iRock, int iTank)
{
	if (!g_bCvar_NoRegroup || !g_bCvar_NoRegroup_Rock)
		return;

	g_iBot_RockHoldRef[iBot] = (iRock > 0 ? EntIndexToEntRef(iRock) : 0);
	g_iBot_RockHoldTank[iBot] = (iRock > 0 ? 0 : iTank);
	g_fBot_RockHoldUntil[iBot] = GetGameTime() + ROCK_HOLD_MAX_TIME;
}

void ClearRockRegroupHold(int iBot)
{
	g_iBot_RockHoldRef[iBot] = 0;
	g_iBot_RockHoldTank[iBot] = 0;
	g_fBot_RockHoldUntil[iBot] = 0.0;
}

bool IsRockRegroupHold(int iBot, float fNow)
{
	if (g_fBot_RockHoldUntil[iBot] <= 0.0)
		return false;

	if (fNow >= g_fBot_RockHoldUntil[iBot])
	{
		ClearRockRegroupHold(iBot);
		return false;
	}

	// The rock is in the air until it hits something and gets removed.
	if (g_iBot_RockHoldRef[iBot] != 0)
	{
		if (EntRefToEntIndex(g_iBot_RockHoldRef[iBot]) != INVALID_ENT_REFERENCE)
			return true;

		ClearRockRegroupHold(iBot);
		return false;
	}

	// Hid from a throw whose rock isn't out yet: hold until the tank lets go of it. A throw that gets
	// interrupted (the tank died, or the release never came) clears g_bTank_Throwing, which ends the hold.
	int iTank = g_iBot_RockHoldTank[iBot];
	if (iTank > 0 && g_bTank_Throwing[iTank] && IsSpecialInfectedAlive(iTank))
		return true;

	ClearRockRegroupHold(iBot);
	return false;
}

// Does this bot have line of sight to that tank? Traced a few times a second per bot/tank pair rather than
// every tick; a sighting counts for the trace interval plus the extra "memory" time, so the guard doesn't
// flicker when the tank passes behind a corner or a pillar for a moment.
bool CanSeeTankForRegroup(int iClient, int iTank, float fNow)
{
	if (fNow - g_fBot_RegroupTraced[iClient][iTank] >= REGROUP_SIGHT_INTERVAL)
	{
		g_fBot_RegroupTraced[iClient][iTank] = fNow;
		if (IsVisibleBetweenClients(iClient, iTank))
			g_fBot_RegroupSeen[iClient][iTank] = fNow;
	}

	return (fNow - g_fBot_RegroupSeen[iClient][iTank] <= REGROUP_SIGHT_INTERVAL + g_fCvar_NoRegroup_Memory);
}

// With a Tank around, the vanilla AI keeps walking bots back to the nearest player, which is exactly where
// the Tank is. While a bot is wary of a Tank (one within the tank range that it has line of sight to, a Tank
// behind a wall or on another floor doesn't count), every bit of its movement that
// points at a player who's in a Tank's reach is removed, same trick as the revive guard: only the walking
// input is edited, so the bot can still shoot, turn and slide sideways. Fleeing and holding states are left
// alone (the caller only comes here in STATE_NONE).
bool HoldBackFromTankRegroup(int iClient, float fVel[3], const float fAngles[3])
{
	// Not asking to move: nothing to take away (and no debug flip-flop while the bot idles between inputs).
	if (fVel[0] == 0.0 && fVel[1] == 0.0)
		return false;

	// This runs for every client on every tick and nearly always finds no Tank, so the cheap checks come first:
	// the once-per-tick snapshot and the rock hold are plain array lookups, the bot's state below costs several
	// entity property reads.
	UpdateRegroupSnapshot();

	// Keeping clear of a rock this bot just dodged: no tank, sight or range needed, the rock is the reason.
	float fNow = GetGameTime();
	bool bRock = (g_bCvar_NoRegroup_Rock && IsRockRegroupHold(iClient, fNow));

	if (g_iRegroupTankNum == 0 && !bRock)
	{
		SetRegroupHeld(iClient, false, -1, 0.0);
		return false;
	}

	if (!IsSurvivorBot(iClient) || L4D_IsPlayerIncapacitated(iClient) || L4D_IsPlayerHangingFromLedge(iClient) ||
		L4D_IsPlayerPinned(iClient) || GetEntityMoveType(iClient) != MOVETYPE_WALK)
	{
		SetRegroupHeld(iClient, false, -1, 0.0);
		return false;
	}

	UpdateRegroupHumans();
	if (g_iRegroupHumanNum == 0)
	{
		SetRegroupHeld(iClient, false, -1, 0.0);
		return false;
	}

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);

	// Wary of the tanks that are close to this bot AND in its line of sight. One behind a wall, or above or
	// below the bot, is no reason to stay away from anybody.
	int iWary = 0;
	float fNearestSqr = -1.0, fDistSqr;
	for (int t = 0; t < g_iRegroupTankNum; t++)
	{
		fDistSqr = GetVectorDistance(fOrigin, g_fRegroupTank[t], true);
		if (fDistSqr > g_fCvar_NoRegroup_TankRangeSqr || !CanSeeTankForRegroup(iClient, g_iRegroupTankClient[t], fNow))
			continue;

		iWary |= (1 << t);
		if (fNearestSqr < 0.0 || fDistSqr < fNearestSqr)
			fNearestSqr = fDistSqr;
	}

	if (iWary == 0 && !bRock)
	{
		SetRegroupHeld(iClient, false, -1, 0.0);
		return false;
	}

	// Intended movement in world space (2D): forward is (cos, sin), right is (sin, -cos).
	float fYaw = DegToRad(fAngles[1]);
	float fCos = Cosine(fYaw), fSin = Sine(fYaw);
	float fMX = (fVel[0] * fCos) + (fVel[1] * fSin);
	float fMY = (fVel[0] * fSin) - (fVel[1] * fCos);

	bool bHeld = false;
	int iHeldPlayer = -1;
	float fDX, fDY, fFlat, fToward;

	for (int n = 0; n < g_iRegroupHumanNum; n++)
	{
		// Not toward itself (the list holds every standing survivor, this bot included when bots are counted).
		if (g_iRegroupHuman[n] == iClient)continue;

		// Tank: only players who are in reach of a tank this bot is actually wary of. Rock: every standing player.
		if (!bRock && (g_iRegroupHumanTanks[n] & iWary) == 0)continue;

		fDX = g_fRegroupHumanPos[n][0] - fOrigin[0];
		fDY = g_fRegroupHumanPos[n][1] - fOrigin[1];
		fFlat = SquareRoot((fDX * fDX) + (fDY * fDY));
		if (fFlat < 1.0)continue;	// right above/below: no horizontal direction to block

		fDX /= fFlat;
		fDY /= fFlat;

		fToward = (fMX * fDX) + (fMY * fDY);
		if (fToward <= 0.0)continue;	// not heading at him, fine

		fMX -= fToward * fDX;
		fMY -= fToward * fDY;

		bHeld = true;
		iHeldPlayer = g_iRegroupHuman[n];
	}

	if (!bHeld)
	{
		SetRegroupHeld(iClient, false, -1, 0.0);
		return false;
	}

	fVel[0] = (fMX * fCos) + (fMY * fSin);
	fVel[1] = (fMX * fSin) - (fMY * fCos);

	SetRegroupHeld(iClient, true, iHeldPlayer, (fNearestSqr < 0.0 ? 0.0 : SquareRoot(fNearestSqr)), (iWary == 0));
	return true;
}

// Debug output on state changes only, like the other guards.
void SetRegroupHeld(int iClient, bool bHeld, int iPlayer, float fTankDist, bool bRockOnly = false)
{
	if (bHeld == g_bBot_RegroupHeld[iClient])
		return;

	g_bBot_RegroupHeld[iClient] = bHeld;

	if (!g_bCvar_Debug)
		return;

	if (bHeld && bRockOnly)
		PrintToServer("[SBAvoid] %N: not regrouping with %N until the tank rock it dodged has landed", iClient, iPlayer);
	else if (bHeld)
		PrintToServer("[SBAvoid] %N: not regrouping with %N (Tank in sight, %.0f units from the bot)", iClient, iPlayer, fTankDist);
	else
		PrintToServer("[SBAvoid] %N: regroup guard released", iClient);
}

// The vanilla AI walks straight at a downed teammate to revive them, hazard or not. Any part of the bot's
// movement that points at a downed survivor who's lying in acid/fire gets removed once the bot is near
// (or already in) a hazard. A bot heading straight for them simply stops at the edge; whatever's left
// (sideways steering) still goes through, so it can keep shooting and repositioning.
bool HoldBackFromHazardRevive(int iClient, float fVel[3], const float fAngles[3])
{
	if (fVel[0] == 0.0 && fVel[1] == 0.0)
		return false;

	if (!IsFakeClient(iClient) || GetClientTeam(iClient) != 2 || !IsPlayerAlive(iClient) ||
		L4D_IsPlayerIncapacitated(iClient) || GetEntityMoveType(iClient) != MOVETYPE_WALK)
		return false;

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);

	float fYaw = DegToRad(fAngles[1]);
	float fCos = Cosine(fYaw), fSin = Sine(fYaw);

	float fWorld[3];
	fWorld[0] = (fVel[0] * fCos) + (fVel[1] * fSin);
	fWorld[1] = (fVel[0] * fSin) - (fVel[1] * fCos);
	fWorld[2] = 0.0;
	if (GetVectorLength(fWorld) <= 1.0)return false;

	bool bHeld = false;
	float fPos[3], fToTarget[3], fDir[3], fProbe[3], fDot, fToLen;
	bool bEarly;
	float fRangeSqr = g_fCvar_Revive_Range * g_fCvar_Revive_Range;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iClient || !IsClientInGame(i) || GetClientTeam(i) != 2 || !IsPlayerAlive(i) || !L4D_IsPlayerIncapacitated(i))
			continue;

		GetClientAbsOrigin(i, fPos);
		if (GetVectorDistance(fOrigin, fPos, true) > fRangeSqr || !IsSurvivorInHazard(i))
			continue;

		fToTarget[0] = fPos[0] - fOrigin[0];
		fToTarget[1] = fPos[1] - fOrigin[1];
		fToTarget[2] = 0.0;
		fToLen = GetVectorLength(fToTarget);
		if (fToLen <= 1.0)continue;
		NormalizeVector(fToTarget, fToTarget);

		fDot = GetVectorDotProduct(fWorld, fToTarget);
		if (fDot <= 0.0)continue;	// walking away from them, fine

		NormalizeVector(fWorld, fDir);

		// Already close and heading straight at them? Then there's no point letting the bot walk up to the
		// hazard's edge first, it only gets stopped there anyway. Freeze it right away.
		bEarly = (g_fCvar_Revive_Anticipate > 0.0 && fToLen <= g_fCvar_Revive_Anticipate &&
			GetVectorDotProduct(fDir, fToTarget) >= REVIVE_ANTICIPATE_COS);

		// Otherwise only stop it once its next step would get close to the hazard (or it's already in one).
		if (!bEarly)
		{
			fProbe[0] = fOrigin[0] + (fDir[0] * g_fCvar_Revive_Probe);
			fProbe[1] = fOrigin[1] + (fDir[1] * g_fCvar_Revive_Probe);
			fProbe[2] = fOrigin[2];

			if (!IsPositionDangerous(fProbe, g_fCvar_Revive_Margin) && !IsPositionDangerous(fOrigin, g_fCvar_Revive_Margin))
				continue;
		}

		fWorld[0] -= fToTarget[0] * fDot;
		fWorld[1] -= fToTarget[1] * fDot;
		bHeld = true;

		if (GetVectorLength(fWorld) <= 1.0)break;
	}

	if (g_bCvar_Debug && bHeld != g_bBot_ApproachHeld[iClient])
	{
		if (bHeld)PrintToServer("[SBAvoid] %N is holding back from a downed survivor in acid/fire.", iClient);
		else PrintToServer("[SBAvoid] %N stopped holding back.", iClient);
	}
	g_bBot_ApproachHeld[iClient] = bHeld;
	if (bHeld)g_fBot_HoldBackTime[iClient] = GetGameTime();

	if (!bHeld)return false;

	// Leftover sideways drift is tiny when the bot was heading straight at them: just stand still.
	if (GetVectorLength(fWorld) <= 20.0)
	{
		fVel[0] = 0.0; fVel[1] = 0.0;

		if (g_bCvar_Revive_Brake)CancelBotMomentum(iClient);
		return true;
	}

	fVel[0] = (fWorld[0] * fCos) + (fWorld[1] * fSin);
	fVel[1] = (fWorld[0] * fSin) - (fWorld[1] * fCos);
	return true;
}

// Zeroing the bot's input isn't enough to stop it: Source keeps its velocity and only friction takes it away, so
// it coasts a few more steps and looks like it walked into an invisible wall. Kill the sideways momentum too.
void CancelBotMomentum(int iClient)
{
	// Mid-jump or falling: stopping it dead in the air would just drop it straight down where it is.
	if (!(GetEntityFlags(iClient) & FL_ONGROUND))
		return;

	float fVelocity[3];
	GetEntPropVector(iClient, Prop_Data, "m_vecAbsVelocity", fVelocity);

	if (SquareRoot((fVelocity[0] * fVelocity[0]) + (fVelocity[1] * fVelocity[1])) <= REVIVE_BRAKE_MIN_SPEED)
		return;

	fVelocity[0] = 0.0;
	fVelocity[1] = 0.0;
	TeleportEntity(iClient, NULL_VECTOR, NULL_VECTOR, fVelocity);
}

// True when this bot is (or is about to start) reviving someone who's lying in acid/fire.
bool ShouldBlockRevive(int iClient)
{
	if (!IsFakeClient(iClient) || GetClientTeam(iClient) != 2 || !IsPlayerAlive(iClient) || L4D_IsPlayerIncapacitated(iClient))
		return false;

	int iTarget = -1;

	// Already mid-revive: the game tells us exactly who.
	if (HasEntProp(iClient, Prop_Send, "m_reviveTarget"))
		iTarget = GetEntPropEnt(iClient, Prop_Send, "m_reviveTarget");

	// Not started yet: USE would grab the closest downed teammate in reach, so judge by that one.
	// (Only the closest one, so a bot can still pick up a SAFE teammate lying next to a hazard.)
	if (!IsValidClient(iTarget))
	{
		iTarget = -1;
		float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);
		float fPos[3], fDist, fBest = REVIVE_CHECK_RANGE * REVIVE_CHECK_RANGE;

		for (int i = 1; i <= MaxClients; i++)
		{
			if (i == iClient || !IsClientInGame(i) || GetClientTeam(i) != 2 || !IsPlayerAlive(i) || !L4D_IsPlayerIncapacitated(i))
				continue;

			GetClientAbsOrigin(i, fPos);
			fDist = GetVectorDistance(fOrigin, fPos, true);
			if (fDist <= fBest){ fBest = fDist; iTarget = i; }
		}
	}

	bool bBlock = (iTarget != -1 && IsSurvivorInHazard(iTarget));

	if (g_bCvar_Debug && bBlock != g_bBot_ReviveBlocked[iClient])
	{
		if (bBlock)PrintToServer("[SBAvoid] %N won't revive %N, they're lying in acid/fire.", iClient, iTarget);
		else PrintToServer("[SBAvoid] %N is allowed to revive again.", iClient);
	}
	g_bBot_ReviveBlocked[iClient] = bBlock;

	return bBlock;
}

bool IsSurvivorInHazard(int iClient)
{
	// Hard proof first: they took acid/fire damage a moment ago.
	if (GetGameTime() <= g_fClient_HazardHurtTime[iClient])
		return true;

	if (g_iDangerCount <= 0)
		return false;

	float fPos[3]; GetClientAbsOrigin(iClient, fPos);
	return IsPositionDangerous(fPos, 0.0);
}

// The vanilla AI happily walks into acid (to grab loot, to reach the spot where it shot the spitter,
// to follow a teammate...) and only then does the flee kick in. Instead, look where the bot is about to
// step and strip the part of its movement that points into a hazard, so it slides along the edge.
// Bots already inside a zone are left alone so they can walk out.
bool BlockHazardApproach(int iClient, float fVel[3], const float fAngles[3])
{
	if (fVel[0] == 0.0 && fVel[1] == 0.0)
		return false;

	if (!IsFakeClient(iClient) || GetClientTeam(iClient) != 2 || !IsPlayerAlive(iClient) ||
		L4D_IsPlayerIncapacitated(iClient) || GetEntityMoveType(iClient) != MOVETYPE_WALK)
		return false;

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);

	float fYaw = DegToRad(fAngles[1]);
	float fCos = Cosine(fYaw), fSin = Sine(fYaw);

	// Local forwardmove/sidemove -> world. Forward = (cos, sin), right = (sin, -cos).
	float fWorld[3];
	fWorld[0] = (fVel[0] * fCos) + (fVel[1] * fSin);
	fWorld[1] = (fVel[0] * fSin) - (fVel[1] * fCos);
	fWorld[2] = 0.0;

	float fSpeed = GetVectorLength(fWorld);
	if (fSpeed <= 1.0)return false;

	float fWant[3]; NormalizeVector(fWorld, fWant);		// where it wanted to go, before anything gets stripped

	bool bBlocked = false;
	float fProbe[3], fToZone[3], fDot;

	// Two passes: after sliding off one zone the new direction might point into a neighbouring flame.
	for (int iPass = 0; iPass < 2; iPass++)
	{
		float fDir[3]; NormalizeVector(fWorld, fDir);
		fProbe[0] = fOrigin[0] + (fDir[0] * APPROACH_PROBE_DIST);
		fProbe[1] = fOrigin[1] + (fDir[1] * APPROACH_PROBE_DIST);
		fProbe[2] = fOrigin[2];

		bool bHit = false;
		for (int i = 0; i < g_iDangerCount; i++)
		{
			if (IsInsideZone(i, fOrigin, 0.0) || !IsInsideZone(i, fProbe, APPROACH_EDGE_MARGIN))
				continue;

			fToZone[0] = g_fDanger_Pos[i][0] - fOrigin[0];
			fToZone[1] = g_fDanger_Pos[i][1] - fOrigin[1];
			fToZone[2] = 0.0;
			if (GetVectorLength(fToZone) <= 1.0)continue;
			NormalizeVector(fToZone, fToZone);

			fDot = GetVectorDotProduct(fWorld, fToZone);
			if (fDot <= 0.0)continue;

			fWorld[0] -= fToZone[0] * fDot;
			fWorld[1] -= fToZone[1] * fDot;
			bHit = true;
			bBlocked = true;
		}

		if (!bHit || GetVectorLength(fWorld) <= 1.0)break;
	}

	if (!bBlocked)return false;

	// Streak bookkeeping for ProcessBlockHold. A bot that keeps getting stopped here without getting anywhere
	// looks "stuck" to the game, and sb_unstick then teleports it.
	float fNow = GetGameTime();
	if (fNow - g_fBot_BlockLast[iClient] > BLOCK_STREAK_GAP)
	{
		g_fBot_BlockStart[iClient] = fNow;
		CopyVector(fOrigin, g_fBot_BlockStartPos[iClient]);
	}
	g_fBot_BlockLast[iClient] = fNow;
	CopyVector(fWant, g_fBot_BlockDir[iClient]);

	// Keep the original speed while sliding, a crawl along the edge looks broken and gets bots swarmed.
	float fLen = GetVectorLength(fWorld);
	if (fLen > 1.0)ScaleVector(fWorld, fSpeed / fLen);

	fVel[0] = (fWorld[0] * fCos) + (fWorld[1] * fSin);
	fVel[1] = (fWorld[0] * fSin) - (fWorld[1] * fCos);
	return true;
}

bool SteerBotToDodgePos(int iClient, int &iButtons, float fVel[3], const float fAngles[3])
{
	if (!IsValidVector(g_fBot_MovePos[iClient]) || GetGameTime() > g_fBot_StateExpire[iClient])
		return false;

	if (!IsFakeClient(iClient) || !IsPlayerAlive(iClient) || GetEntityMoveType(iClient) != MOVETYPE_WALK ||
		L4D_IsPlayerIncapacitated(iClient) || L4D_IsPlayerPinned(iClient))
		return false;

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);
	float fDir[3]; MakeVectorFromPoints(fOrigin, g_fBot_MovePos[iClient], fDir);
	fDir[2] = 0.0;

	// Reached the spot (or already outside the lane): freeze instead of letting the AI wander back in.
	if (g_bBot_DodgeHold[iClient] || GetVectorLength(fDir) <= 16.0)
	{
		fVel[0] = 0.0; fVel[1] = 0.0; fVel[2] = 0.0;
		iButtons &= ~(IN_FORWARD | IN_BACK | IN_MOVELEFT | IN_MOVERIGHT | IN_JUMP);
		return true;
	}

	NormalizeVector(fDir, fDir);

	// World direction -> forwardmove/sidemove relative to where the bot is looking (it's usually aiming
	// AT the charger, which is why the vanilla movement drifted forward). Right vector = (sin y, -cos y).
	float fYaw = DegToRad(fAngles[1]);
	float fCos = Cosine(fYaw), fSin = Sine(fYaw);

	fVel[0] = ((fDir[0] * fCos) + (fDir[1] * fSin)) * CHARGE_DODGE_SPEED;
	fVel[1] = ((fDir[0] * fSin) - (fDir[1] * fCos)) * CHARGE_DODGE_SPEED;
	fVel[2] = 0.0;

	iButtons &= ~(IN_SPEED | IN_DUCK | IN_FORWARD | IN_BACK | IN_MOVELEFT | IN_MOVERIGHT);
	return true;
}

public void OnClientDisconnect(int iClient)
{
	ResetBotData(iClient);
}

void Event_OnRoundChange(Event hEvent, const char[] sName, bool bBroadcast)
{
	ClearDeathPools();
	ResetProjectileTracking();
	g_fNextThinkTime = 0.0;
	g_iDangerCount = 0;
	g_iWitchCount = 0;
	ReleaseAllBotCommands();	// before the reset below forgets which bots we were commanding
	ResetAllBotData();
}

// The game tells us directly who provoked a witch; no need to poll m_rage per bot to find out.
void Event_OnWitchHarasserSet(Event hEvent, const char[] sName, bool bBroadcast)
{
	if (!g_bCvar_Enabled || !g_bCvar_SI_Enabled || (g_iCvar_SI_Flags & SI_FLAG_WITCH) == 0)
		return;

	int iWitch = hEvent.GetInt("witchid");
	int iUserId = hEvent.GetInt("userid");

	for (int i = 0; i < g_iWitchCount; i++)
	{
		if (g_iWitch_Entity[i] == iWitch)
		{
			g_iWitch_HarasserUserId[i] = iUserId;
			return;
		}
	}

	// Event arrived before our own scan ever spotted her (e.g. right after she spawned): add her now.
	if (g_iWitchCount < MAX_WITCHES)
	{
		g_iWitch_Entity[g_iWitchCount] = iWitch;
		g_iWitch_HarasserUserId[g_iWitchCount] = iUserId;
		g_iWitchCount++;
	}
}

// A survivor just went down. The hazard zones normally refresh every l4d2_sbavoid_interval, so for up to that long
// the plugin wouldn't know the downed survivor is lying in fresh acid/fire and bots would walk towards them
// unhindered. Refresh the zones right now instead.
void Event_OnPlayerIncapacitated(Event hEvent, const char[] sName, bool bBroadcast)
{
	if (!g_bCvar_Enabled || !g_bMapStarted || !g_bCvar_Flee_BlockRevive)
		return;

	int iVictim = GetClientOfUserId(hEvent.GetInt("userid"));
	if (!IsValidClient(iVictim) || GetClientTeam(iVictim) != 2)
		return;

	BuildDangerZoneList();
}

void Event_OnPlayerDeath(Event hEvent, const char[] sName, bool bBroadcast)
{
	int iClient = GetClientOfUserId(hEvent.GetInt("userid"));
	if (iClient <= 0)return;

	if (g_bCvar_Enabled && g_bCvar_Flee_Acid && g_bCvar_Flee_DeathPool && IsClientInGame(iClient) &&
		GetClientTeam(iClient) == 3 && L4D2_GetPlayerZombieClass(iClient) == L4D2ZombieClass_Spitter)
	{
		float fPos[3]; GetClientAbsOrigin(iClient, fPos);
		SnapPositionToGround(fPos);		// died mid-air / on a ledge: the puddle lands on the floor below
		AddDeathPool(fPos);

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] Spitter died, marking her puddle spot as acid.");
	}

	ResetBotData(iClient);
}

void AddDeathPool(const float fPos[3])
{
	float fNow = GetGameTime();
	int iSlot = 0;

	// Reuse an expired slot, otherwise overwrite whichever expires soonest.
	for (int i = 0; i < MAX_DEATH_POOLS; i++)
	{
		if (g_fDeathPool_Expire[i] < fNow){ iSlot = i; break; }
		if (g_fDeathPool_Expire[i] < g_fDeathPool_Expire[iSlot])iSlot = i;
	}

	CopyVector(fPos, g_fDeathPool_Pos[iSlot]);
	g_fDeathPool_Expire[iSlot] = fNow + g_fCvar_Flee_DeathPoolTime;

	// Don't wait for the next think: bots standing on the corpse should start moving now.
	g_fNextThinkTime = 0.0;
}

// Idle/takeover swaps: whichever side just changed hands shouldn't inherit a half-finished command.
void Event_OnBotSwap(Event hEvent, const char[] sName, bool bBroadcast)
{
	int iBot = GetClientOfUserId(hEvent.GetInt("bot"));
	int iPlayer = GetClientOfUserId(hEvent.GetInt("player"));
	// ResetBotData forgets that we commanded the bot, which turns ReleaseBotCommand into a no-op. Hand the order
	// back first, or a bot caught mid-hold/flee could keep it. (Only sends BOT_CMD_RESET for orders that were ours.)
	if (iBot > 0)
	{
		ReleaseBotCommand(iBot);
		ResetBotData(iBot);
	}
	if (iPlayer > 0)
	{
		ReleaseBotCommand(iPlayer);
		ResetBotData(iPlayer);
	}
}

void Event_OnPlayerSpawn(Event hEvent, const char[] sName, bool bBroadcast)
{
	int iClient = GetClientOfUserId(hEvent.GetInt("userid"));
	if (iClient > 0)ResetBotData(iClient);
}

void ResetAllBotData()
{
	for (int i = 1; i <= MAXPLAYERS; i++)ResetBotData(i);
}

void ResetBotData(int iClient)
{
	g_iBot_State[iClient] = STATE_NONE;
	g_iBot_RetreatTarget[iClient] = -1;
	g_bBot_Commanded[iClient] = false;

	g_fBot_StateExpire[iClient] = 0.0;
	g_fBot_NextCommandTime[iClient] = 0.0;
	g_fBot_NextSearchTime[iClient] = 0.0;
	g_fBot_ForceFleeTime[iClient] = 0.0;
	g_iBot_HurtType[iClient] = ZONE_TYPE_ACID;
	SetVectorToZero(g_fBot_HurtPos[iClient]);
	g_fBot_AvoidCooldown[iClient] = 0.0;
	SetVectorToZero(g_fBot_RetreatRefPos[iClient]);
	g_fBot_RetreatRefTime[iClient] = 0.0;
	g_fBot_RetreatBlockUntil[iClient] = 0.0;

	g_bBot_QuietWalk[iClient] = false;
	SetVectorToZero(g_fBot_WitchKeepPos[iClient]);
	g_fBot_WitchKeepStart[iClient] = 0.0;
	g_fBot_WitchKeepLast[iClient] = 0.0;
	g_fBot_WitchKeepBypass[iClient] = 0.0;
	SetVectorToZero(g_fBot_WitchKeepStartPos[iClient]);
	g_fBot_WitchKeepSide[iClient] = 0.0;
	g_fBot_WitchKeepDbg[iClient] = 0.0;
	g_fBot_WitchKeepDbgWhy[iClient] = 0.0;
	g_bBot_WitchFleeEarly[iClient] = false;
	g_fBot_WitchFleeNext[iClient] = 0.0;
	g_fBot_AttackedTime[iClient] = 0.0;
	g_fBot_DodgeSide[iClient] = 0.0;
	g_bBot_DodgeHold[iClient] = false;
	g_fClient_HazardHurtTime[iClient] = 0.0;
	g_bBot_ReviveBlocked[iClient] = false;
	g_bBot_ApproachHeld[iClient] = false;
	g_bBot_RegroupHeld[iClient] = false;
	ClearRockRegroupHold(iClient);
	for (int j = 0; j <= MAXPLAYERS; j++)	// this client as the bot (row) and as a tank (column)
	{
		g_fBot_RegroupTraced[iClient][j] = -100.0;
		g_fBot_RegroupSeen[iClient][j] = -100.0;
		g_fBot_RegroupTraced[j][iClient] = -100.0;
		g_fBot_RegroupSeen[j][iClient] = -100.0;
	}
	g_fBot_HoldBackTime[iClient] = 0.0;
	g_iBot_HoldTarget[iClient] = -1;
	g_fBot_HoldRecheck[iClient] = 0.0;
	SetVectorToZero(g_fBot_HoldLastPos[iClient]);
	g_fBot_BlockStart[iClient] = 0.0;
	g_fBot_BlockLast[iClient] = 0.0;
	g_fBot_BlockHoldUntil[iClient] = 0.0;
	g_iBot_RouteLen[iClient] = 0;
	g_iBot_RouteIdx[iClient] = 0;
	g_fBot_DetourNext[iClient] = 0.0;
	g_bBot_ProjCover[iClient] = false;
	for (int k = 0; k < 4; k++)g_fBot_ProjLogTime[iClient][k] = 0.0;
	g_bTank_Throwing[iClient] = false;
	g_fTank_ThrowTime[iClient] = 0.0;
	g_iInfected_Victim[iClient] = 0;
	g_fBot_ThrowPlanFor[iClient] = 0.0;
	g_iBot_ThrowReason[iClient] = 0;
	g_fBot_ThrowLogFor[iClient] = 0.0;
	g_fBot_CoverFailUntil[iClient] = 0.0;
	g_iBot_CoverFailRef[iClient] = 0;
	SetVectorToZero(g_fBot_BlockStartPos[iClient]);
	SetVectorToZero(g_fBot_BlockDir[iClient]);

	SetVectorToZero(g_fBot_MovePos[iClient]);
	SetVectorToZero(g_fBot_Origin[iClient]);
}

/*============ DAMAGE REACTION =======================================================================*/
// Taken from the AI improver's OnSurvivorTakeDamage: the inflictor tells us for certain that the bot is
// standing in something harmful, even when the hazard's origin is too far away for the proximity check.
Action OnSurvivorTakeDamage(int iClient, int &iAttacker, int &iInflictor, float &fDamage, int &iDamageType)
{
	// Every survivor, not just bots: a downed HUMAN in acid needs to be known too, so bots don't revive them.
	if (!g_bCvar_Enabled || !IsValidClient(iClient) || GetClientTeam(iClient) != 2 || !IsPlayerAlive(iClient))
		return Plugin_Continue;

	// Hit by infected of any kind: remembered so the witch quiet-walk doesn't slow down a bot that is in a fight.
	if (IsInfectedAttacker(iAttacker))
		g_fBot_AttackedTime[iClient] = GetGameTime();

	if (iInflictor <= 0 || !IsValidEntity(iInflictor))
		return Plugin_Continue;

	static char sInfClass[32];
	GetEntityClassname(iInflictor, sInfClass, sizeof(sInfClass));

	bool bAcid = (g_bCvar_Flee_Acid && strcmp(sInfClass, "insect_swarm") == 0);
	bool bFire = (g_bCvar_Flee_Fire && (strcmp(sInfClass, "inferno") == 0 || strcmp(sInfClass, "fire_cracker_blast") == 0));

	if (bAcid || bFire)
	{
		g_fClient_HazardHurtTime[iClient] = GetGameTime() + REVIVE_HURT_MEMORY;

		// Humans get a hurt zone too (BuildDangerZoneList adds it for every client): a downed human lying
		// in a puddle whose flames we couldn't read still has to show up as a hazard for the revive guard.
		// The forced flee itself only ever runs for bots (ProcessSurvivorBot).
		// Remember WHERE it hurt: that spot becomes a temporary danger zone (see BuildDangerZoneList),
		// otherwise the forced flee got cancelled on the very next tick whenever the proximity check missed.
		g_fBot_ForceFleeTime[iClient] = GetGameTime() + 1.5;
		g_iBot_HurtType[iClient] = (bAcid ? ZONE_TYPE_ACID : ZONE_TYPE_FIRE);
		GetClientAbsOrigin(iClient, g_fBot_HurtPos[iClient]);
	}

	return Plugin_Continue;
}

// A special infected (player-controlled or bot), a common infected or a witch.
bool IsInfectedAttacker(int iAttacker)
{
	if (iAttacker <= 0 || !IsValidEntity(iAttacker))
		return false;

	if (iAttacker <= MaxClients)
		return (IsClientInGame(iAttacker) && GetClientTeam(iAttacker) == 3);

	static char sClass[16];
	GetEntityClassname(iAttacker, sClass, sizeof(sClass));
	return (strcmp(sClass, "infected") == 0 || strcmp(sClass, "witch") == 0);
}

/*============ MAIN THINK ============================================================================*/
Action Timer_Think(Handle hTimer)
{
	if (!g_bCvar_Enabled || !g_bMapStarted)
		return Plugin_Continue;

	if (GetAliveSurvivorBotCount() <= 0)
	{
		// Nobody left to park: don't leave sb_unstick switched off (l4d2_sbavoid_revive_unstick 2).
		SetUnstickSuppressed(false);
		return Plugin_Continue;
	}

	// A charge covers ~100 units per 0.2s, so charges are re-checked on every 0.1s timer tick instead
	// of waiting for l4d2_sbavoid_interval like the slower hazards do.
	if (g_bCvar_SI_Enabled && (g_iCvar_SI_Flags & SI_FLAG_CHARGER) != 0)
	{
		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsChargerCharging(i))ProcessChargeDodges(i);
		}
	}

	// Rocks and flung cars are even faster than a charge, so they get the 0.1s tick too.
	if (g_iCvar_Proj_Flags != 0)
		ProcessProjectileThreats();

	ProcessThrowCover();

	float fNow = GetGameTime();

	// Belt and braces: a stamp further ahead than one interval can only come from the clock having gone backwards.
	if (g_fNextThinkTime - fNow > g_fCvar_Interval + 1.0)
		g_fNextThinkTime = 0.0;

	if (fNow + THINK_TIMER_SLACK < g_fNextThinkTime)
		return Plugin_Continue;

	g_fNextThinkTime = fNow + g_fCvar_Interval;

	BuildDangerZoneList();

	if (g_bCvar_SI_Enabled && (g_iCvar_SI_Flags & SI_FLAG_WITCH) != 0)
		BuildWitchList();

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsBotControllable(i))
		{
			g_bBot_QuietWalk[i] = false;
			SetVectorToZero(g_fBot_WitchKeepPos[i]);
			ReleaseBotCommand(i);
			continue;
		}

		GetClientAbsOrigin(i, g_fBot_Origin[i]);
		ProcessSurvivorBot(i);
	}

	UpdateUnstickSuppression();

	return Plugin_Continue;
}

void ProcessSurvivorBot(int iClient)
{
	float fNow = GetGameTime();

	// Only ever earned back below, this tick, by ProcessWitchAvoidance - never carried over stale.
	g_bBot_QuietWalk[iClient] = false;
	SetVectorToZero(g_fBot_WitchKeepPos[iClient]);

	// A charger dodge outranks everything else, it's the only threat that can't be walked off.
	if (g_iBot_State[iClient] == STATE_DODGE)
	{
		if (fNow <= g_fBot_StateExpire[iClient] && IsValidVector(g_fBot_MovePos[iClient]) && IsChargerCharging(g_iBot_RetreatTarget[iClient]))
		{
			UpdateMoveCommand(iClient);
			return;
		}
		ReleaseBotCommand(iClient);
	}

	// A rock / flying car in the bot's path: same idea as the charger dodge, OnPlayerRunCmd does the steering.
	if (g_iBot_State[iClient] == STATE_PROJ_DODGE)
	{
		if (fNow <= g_fBot_StateExpire[iClient] && IsValidVector(g_fBot_MovePos[iClient]))
			return;

		ReleaseBotCommand(iClient);
	}

	// Acid / fire.
	bool bForced = (fNow <= g_fBot_ForceFleeTime[iClient]);
	if (bForced && !IsPositionDangerous(g_fBot_Origin[iClient], g_fCvar_Flee_SafeMargin))
	{
		// Far enough out of whatever was hurting us, drop the forced state early.
		g_fBot_ForceFleeTime[iClient] = 0.0;
		bForced = false;
	}

	bool bInHazard = (bForced || GetThreateningZone(iClient) != -1);

	if (bInHazard)
	{
		// Keep running to an escape spot that's still valid.
		if (g_iBot_State[iClient] == STATE_FLEE && IsValidVector(g_fBot_MovePos[iClient]) &&
			fNow <= g_fBot_StateExpire[iClient] && !IsPositionDangerous(g_fBot_MovePos[iClient], g_fCvar_Flee_SafeMargin))
		{
			UpdateMoveCommand(iClient);
			return;
		}

		if (fNow >= g_fBot_NextSearchTime[iClient])
		{
			g_fBot_NextSearchTime[iClient] = fNow + BOT_SEARCH_COOLDOWN;

			float fEscapePos[3], fNoThreat[3];
			if (FindSafePosition(iClient, fNoThreat, 0.0, fEscapePos))
			{
				SetBotMovePosition(iClient, fEscapePos, STATE_FLEE, g_fCvar_Flee_Timeout);
				UpdateMoveCommand(iClient);

				if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is escaping a hazard (%.0f units away).", iClient, GetVectorDistance(g_fBot_Origin[iClient], fEscapePos));
				return;
			}

			if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N found no safe spot to escape to.", iClient);
		}

		// Nowhere to go: don't hold a stale command, let the vanilla AI keep doing its thing.
		if (g_iBot_State[iClient] == STATE_FLEE)ReleaseBotCommand(iClient);
		return;
	}
	else if (g_iBot_State[iClient] == STATE_FLEE)
	{
		ReleaseBotCommand(iClient);
	}

	// Witches: retreat if the bot just startled one, otherwise walk quietly past a calm one.
	if (g_bCvar_SI_Enabled && (g_iCvar_SI_Flags & SI_FLAG_WITCH) != 0 && ProcessWitchAvoidance(iClient))
		return;

	// Special infected.
	if (g_bCvar_SI_Enabled && ProcessSpecialInfectedAvoidance(iClient))
		return;

	// Downed teammate in acid/fire: park at the edge instead of fighting the AI's revive pathing. This is
	// after the SI checks on purpose (it used to come first): a parked bot never reached the tank retreat,
	// so it stood at the edge while a tank walked up to it. Once the retreat burst is over it parks again.
	if (g_bCvar_Flee_BlockRevive && ProcessReviveHold(iClient))
		return;

	// Stopped at a hazard edge for a while and going nowhere: park it. After the SI checks on purpose, a
	// boomer in its face or a tank coming at it matters more than waiting for the acid to go away.
	if (ProcessBlockHold(iClient))
		return;

	if (g_iBot_State[iClient] != STATE_NONE)ReleaseBotCommand(iClient);
}

/*============ REVIVE HOLD ===========================================================================*/
// Steering alone (HoldBackFromHazardRevive) leaves the bot pushing against an invisible wall, and the game's
// unstick logic then teleports it along its path, right next to the downed survivor. So once the steering
// has had to stop a bot, give it an actual goal: stay put at a safe spot. A bot that's "arrived" isn't stuck.
bool ProcessReviveHold(int iClient)
{
	float fNow = GetGameTime();
	bool bHolding = (g_iBot_State[iClient] == STATE_REVIVE_HOLD);

	if (!bHolding && fNow - g_fBot_HoldBackTime[iClient] > REVIVE_HOLD_TRIGGER)
		return false;

	int iTarget = (L4D_IsPlayerIncapacitated(iClient) ? -1 : GetNearestDownedSurvivorInHazard(iClient));
	if (iTarget == -1)
	{
		if (bHolding)
		{
			ReleaseBotCommand(iClient);
			if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N's downed teammate is out of the hazard, going to revive.", iClient);
		}
		return false;
	}

	// Pick a parking spot when: just started, the spot got swallowed by the hazard, the bot is waiting
	// on someone else now, or it's been a while and the current spot still can't see them.
	bool bRepick = (!bHolding || !IsValidVector(g_fBot_MovePos[iClient]) || iTarget != g_iBot_HoldTarget[iClient] ||
		IsPositionDangerous(g_fBot_MovePos[iClient], 0.0));

	if (!bRepick && fNow >= g_fBot_HoldRecheck[iClient])
	{
		g_fBot_HoldRecheck[iClient] = fNow + REVIVE_COVER_RECHECK;
		bRepick = !HasLineOfSightToClient(g_fBot_MovePos[iClient], iTarget);
	}

	if (bRepick)
	{
		float fSpot[3];
		bool bCover = PickReviveHoldSpot(iClient, iTarget, fSpot);

		SetBotMovePosition(iClient, fSpot, STATE_REVIVE_HOLD, 0.0);
		g_iBot_HoldTarget[iClient] = iTarget;
		g_fBot_HoldRecheck[iClient] = fNow + REVIVE_COVER_RECHECK;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is parking %s until %N is out of the hazard.", iClient, (bCover ? "where it can cover" : "at the hazard edge"), iTarget);
	}

	// Own refresh, not UpdateMoveCommand: that one releases the bot the moment it "arrives".
	if (fNow > g_fBot_NextCommandTime[iClient])
	{
		g_fBot_NextCommandTime[iClient] = fNow + REVIVE_HOLD_REFRESH;
		L4D2_CommandABot(iClient, 0, BOT_CMD_MOVE, g_fBot_MovePos[iClient]);
		g_bBot_Commanded[iClient] = true;
	}

	return true;
}

// Best spot = safe, reachable, can see the downed survivor (so the bot shoots whatever comes for them),
// as close to where the bot already is as possible. Returns false if it had to settle for no line of sight.
bool PickReviveHoldSpot(int iClient, int iTarget, float fResult[3])
{
	float fOrigin[3]; CopyVector(g_fBot_Origin[iClient], fOrigin);
	bool bOriginSafe = !IsPositionDangerous(fOrigin, g_fCvar_Revive_Margin);

	// Where it stands is already perfect.
	if (bOriginSafe && HasLineOfSightToClient(fOrigin, iTarget))
	{
		CopyVector(fOrigin, fResult);
		return true;
	}

	if (g_fCvar_Revive_CoverRadius > 0.0)
	{
		float fBestDist = -1.0, fCand[3], fDist, fAng;
		float fRadii[2]; fRadii[0] = g_fCvar_Revive_CoverRadius * 0.5; fRadii[1] = g_fCvar_Revive_CoverRadius;

		for (int r = 0; r < 2; r++)
		{
			for (int i = 0; i < REVIVE_COVER_SAMPLES; i++)
			{
				fAng = (6.2831853 / float(REVIVE_COVER_SAMPLES)) * float(i);
				fCand[0] = fOrigin[0] + (Cosine(fAng) * fRadii[r]);
				fCand[1] = fOrigin[1] + (Sine(fAng) * fRadii[r]);
				fCand[2] = fOrigin[2];

				if (!SnapPositionToGround(fCand) || FloatAbs(fCand[2] - fOrigin[2]) > DANGER_HEIGHT_TOLERANCE)
					continue;

				if (IsPositionDangerous(fCand, g_fCvar_Revive_Margin) || SegmentCrossesDanger(fOrigin, fCand))
					continue;

				fDist = GetVectorDistance(fOrigin, fCand, true);
				if (fBestDist >= 0.0 && fDist >= fBestDist)
					continue;

				// Expensive checks last.
				if (!HasLineOfSightToClient(fCand, iTarget) || !IsPositionOnNavMesh(fCand) || !IsPositionReachable(iClient, fCand))
					continue;

				fBestDist = fDist;
				CopyVector(fCand, fResult);
			}

			if (fBestDist >= 0.0)return true;	// the inner ring already had one, don't walk further than needed
		}
	}

	// No covering spot: just stay out of the hazard.
	float fNoThreat[3];
	if (bOriginSafe || !FindSafePosition(iClient, fNoThreat, 0.0, fResult))
		CopyVector(fOrigin, fResult);	// nothing better, still beats being teleported in

	return false;
}

bool HasLineOfSightToClient(const float fFrom[3], int iTarget)
{
	float fStart[3]; CopyVector(fFrom, fStart); fStart[2] += 56.0;	// roughly standing eye height
	float fEnd[3]; GetClientAbsOrigin(iTarget, fEnd); fEnd[2] += 20.0;	// a downed survivor is lying on the floor

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_SHOT, RayType_EndPoint, TraceFilter_WorldAndDoors, iTarget);
	bool bVisible = ((TR_GetFraction(hTrace) == 1.0 && !TR_StartSolid(hTrace)) || TR_GetEntityIndex(hTrace) == iTarget);
	delete hTrace;

	return bVisible;
}

int GetNearestDownedSurvivorInHazard(int iClient)
{
	int iBest = -1;
	float fPos[3], fDist, fBest = g_fCvar_Revive_Range * g_fCvar_Revive_Range;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iClient || !IsClientInGame(i) || GetClientTeam(i) != 2 || !IsPlayerAlive(i) || !L4D_IsPlayerIncapacitated(i))
			continue;

		GetClientAbsOrigin(i, fPos);
		fDist = GetVectorDistance(g_fBot_Origin[iClient], fPos, true);
		if (fDist <= fBest && IsSurvivorInHazard(i)){ fBest = fDist; iBest = i; }
	}

	return iBest;
}

// Mode 1: sb_unstick stays on for everyone. If a parked bot jumps a teleport-sized distance in one tick
// and lands in a hazard (or right on top of the survivor it's waiting on), put it back where it was.
void UndoHoldTeleport(int iClient, int iTarget)
{
	if (!IsFakeClient(iClient) || !IsPlayerAlive(iClient) || L4D_IsPlayerIncapacitated(iClient) || L4D_IsPlayerPinned(iClient))
	{
		SetVectorToZero(g_fBot_HoldLastPos[iClient]);
		return;
	}

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);

	if (IsValidVector(g_fBot_HoldLastPos[iClient]) && GetVectorDistance(fOrigin, g_fBot_HoldLastPos[iClient]) > REVIVE_TELEPORT_DIST)
	{
		bool bBad = IsPositionDangerous(fOrigin, g_fCvar_Revive_Margin);

		if (!bBad && IsValidClient(iTarget) && IsPlayerAlive(iTarget))
		{
			float fTargetPos[3]; GetClientAbsOrigin(iTarget, fTargetPos);
			bBad = (GetVectorDistance(fOrigin, fTargetPos) <= g_fCvar_Revive_Margin + 96.0);
		}

		if (bBad)
		{
			float fZero[3];
			TeleportEntity(iClient, g_fBot_HoldLastPos[iClient], NULL_VECTOR, fZero);
			if (g_bCvar_Debug)PrintToServer("[SBAvoid] Undid a teleport that put %N into the hazard.", iClient);
			return;		// keep the old position as the reference
		}
	}

	CopyVector(fOrigin, g_fBot_HoldLastPos[iClient]);
}

// Mode 2 only: pause sb_unstick server-wide while any bot is parked.
void UpdateUnstickSuppression()
{
	bool bAnyHolding = false;
	if (g_iCvar_Revive_Unstick == 2)
	{
		for (int i = 1; i <= MaxClients; i++)
		{
			if (g_iBot_State[i] == STATE_REVIVE_HOLD || g_iBot_State[i] == STATE_BLOCK_HOLD){ bAnyHolding = true; break; }
		}
	}

	SetUnstickSuppressed(bAnyHolding);
}

void SetUnstickSuppressed(bool bSuppress)
{
	if (g_hCvar_Unstick == null)
		return;

	if (bSuppress && g_iUnstick_Saved == -1)
	{
		g_iUnstick_Saved = g_hCvar_Unstick.IntValue;
		if (g_iUnstick_Saved != 0)g_hCvar_Unstick.SetInt(0);
	}
	else if (!bSuppress && g_iUnstick_Saved != -1)
	{
		if (g_iUnstick_Saved != 0)g_hCvar_Unstick.SetInt(g_iUnstick_Saved);
		g_iUnstick_Saved = -1;
	}
}

/*============ SPECIAL INFECTED AVOIDANCE ============================================================*/
// Did the bot, since the last check, move toward the tank instead of away from it? Ground plane only.
// A bot that hasn't moved far enough (standing, or pushing against a wall) isn't running at anything.
bool IsRetreatRunningAtTank(int iClient, int iTank)
{
	float fMoveX = g_fBot_Origin[iClient][0] - g_fBot_RetreatRefPos[iClient][0];
	float fMoveY = g_fBot_Origin[iClient][1] - g_fBot_RetreatRefPos[iClient][1];
	float fMoved = SquareRoot((fMoveX * fMoveX) + (fMoveY * fMoveY));
	if (fMoved < RETREAT_MIN_MOVE)
		return false;

	float fToX = g_fBot_Origin[iTank][0] - g_fBot_RetreatRefPos[iClient][0];
	float fToY = g_fBot_Origin[iTank][1] - g_fBot_RetreatRefPos[iClient][1];
	float fToLen = SquareRoot((fToX * fToX) + (fToY * fToY));
	if (fToLen < 1.0)
		return true;	// the bot started on top of the tank, there is no "away" to speak of

	return (((fMoveX * fToX) + (fMoveY * fToY)) / (fMoved * fToLen)) >= RETREAT_WRONG_WAY_COS;
}

// Does the straight line from fStart to fEnd come closer than fMinDist to fPoint? Ground plane only.
bool SegmentComesNear(const float fStart[3], const float fEnd[3], const float fPoint[3], float fMinDist)
{
	float fDirX = fEnd[0] - fStart[0], fDirY = fEnd[1] - fStart[1];
	float fLenSqr = (fDirX * fDirX) + (fDirY * fDirY);
	if (fLenSqr <= 1.0)
		return false;

	float fT = (((fPoint[0] - fStart[0]) * fDirX) + ((fPoint[1] - fStart[1]) * fDirY)) / fLenSqr;
	if (fT < 0.0)fT = 0.0;
	if (fT > 1.0)fT = 1.0;

	float fDeltaX = (fStart[0] + (fDirX * fT)) - fPoint[0];
	float fDeltaY = (fStart[1] + (fDirY * fT)) - fPoint[1];

	return ((fDeltaX * fDeltaX) + (fDeltaY * fDeltaY)) < (fMinDist * fMinDist);
}

// Own-spot tank retreat. The game's BOT_CMD_RETREAT chooses the direction itself and has been seen to send a bot
// back toward the tank (while a human survivor is standing, or past the tank when the bot is cornered). So pick the
// spot here: one the bot can path to, clearly farther from the tank than it is now, whose straight line does not
// swing in close to the tank. Nothing like that = the bot is cornered: it stays where it is (its AI can still
// shoot) and the search is not repeated for a moment (every search is a handful of VScript runs).
bool StartTankSpotRetreat(int iClient, int iTank, float fNow)
{
	float fCurDist = GetVectorDistance(g_fBot_Origin[iClient], g_fBot_Origin[iTank]);
	float fSpot[3];

	// The "line must not swing in close to the tank" rule is part of the search itself: a spot whose line does
	// is skipped and the next one is tried, instead of the best spot being picked first and the bot then
	// declared cornered when that one turns out to run past the tank.
	if (!FindRetreatSpot(iClient, iTank, fCurDist + TANK_SPOT_MIN_GAIN, fCurDist * TANK_SPOT_PASS_FRACTION, fSpot))
	{
		g_fBot_RetreatBlockUntil[iClient] = fNow + TANK_SPOT_RETRY;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N has no way away from tank %N, staying put.", iClient, iTank);
		return false;
	}

	SetBotMovePosition(iClient, fSpot, STATE_AVOID, g_fCvar_SI_Duration);
	g_iBot_RetreatTarget[iClient] = iTank;	// the back-off ends when it dies (see ProcessSpecialInfectedAvoidance)
	UpdateMoveCommand(iClient);

	if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is getting away from tank %N (%.0f units to the spot).", iClient, iTank, GetVectorDistance(g_fBot_Origin[iClient], fSpot));
	return true;
}

bool ProcessSpecialInfectedAvoidance(int iClient)
{
	float fNow = GetGameTime();

	// Continue whatever we already started.
	if (g_iBot_State[iClient] == STATE_AVOID)
	{
		// The infected this back-off was for is dead: nothing left to get away from. Without this the bot walks to
		// its spot for the rest of the burst, which with a long l4d2_sbavoid_si_duration is long after the kill.
		int iFrom = g_iBot_RetreatTarget[iClient];
		bool bGone = (iFrom > 0 && !IsSpecialInfectedAlive(iFrom));

		if (!bGone && fNow <= g_fBot_StateExpire[iClient] && IsValidVector(g_fBot_MovePos[iClient]))
		{
			UpdateMoveCommand(iClient);
			return true;
		}
		ReleaseBotCommand(iClient);	// sets the cooldown

		// No cooldown after a kill: it is there so bots can shoot back at something that is still alive, and the
		// next threat (another infected nearby) should get a reaction right away.
		if (bGone)
			g_fBot_AvoidCooldown[iClient] = 0.0;

		if (bGone && g_bCvar_Debug)PrintToServer("[SBAvoid] %N's back-off ended: infected %d is dead.", iClient, iFrom);
	}
	else if (g_iBot_State[iClient] == STATE_RETREAT)
	{
		int iTank = g_iBot_RetreatTarget[iClient];
		if (IsSpecialInfectedAlive(iTank))GetClientAbsOrigin(iTank, g_fBot_Origin[iTank]);

		if (fNow <= g_fBot_StateExpire[iClient] && IsSpecialInfectedAlive(iTank) &&
			GetVectorDistance(g_fBot_Origin[iClient], g_fBot_Origin[iTank]) <= g_fCvar_SI_Range * 2.0)
		{
			// Optional (l4d2_sbavoid_tank_watchdog, off by default like in v2.1): the game picks the direction of
			// BOT_CMD_RETREAT, and with a dead end behind the bot (or an unlucky route) it can pick the way past
			// the tank. Look at where the bot actually went: if it moved toward the tank, the order is doing
			// harm. Drop it and give this bot no new tank retreat for a while.
			if (g_bCvar_Tank_Watchdog && fNow - g_fBot_RetreatRefTime[iClient] >= RETREAT_CHECK_INTERVAL)
			{
				bool bWrongWay = IsRetreatRunningAtTank(iClient, iTank);

				CopyVector(g_fBot_Origin[iClient], g_fBot_RetreatRefPos[iClient]);
				g_fBot_RetreatRefTime[iClient] = fNow;

				if (bWrongWay)
				{
					ReleaseBotCommand(iClient);
					g_fBot_RetreatBlockUntil[iClient] = fNow + RETREAT_WRONG_WAY_BLOCK;

					if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N's retreat from tank %N was running at it, giving it up.", iClient, iTank);
					return false;
				}
			}

			if (fNow > g_fBot_NextCommandTime[iClient])
			{
				g_fBot_NextCommandTime[iClient] = fNow + BOT_CMD_MOVE_INTERVAL;
				L4D2_CommandABot(iClient, iTank, BOT_CMD_RETREAT);
				g_bBot_Commanded[iClient] = true;
			}
			return true;
		}
		ReleaseBotCommand(iClient);	// sets the cooldown
	}

	if (fNow < g_fBot_AvoidCooldown[iClient] || L4D_IsPlayerIncapacitated(iClient))
		return false;

	// Look for the nearest special infected we care about.
	int iThreat = -1, iTank = -1;
	float fThreatDist = -1.0, fTankDist = -1.0, fDist;
	float fRangeSqr = g_fCvar_SI_Range * g_fCvar_SI_Range;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsSpecialInfectedAlive(i) || i == iClient)
			continue;

		GetClientAbsOrigin(i, g_fBot_Origin[i]);
		fDist = GetVectorDistance(g_fBot_Origin[iClient], g_fBot_Origin[i], true);

		L4D2ZombieClassType iClass = L4D2_GetPlayerZombieClass(i);

		if (iClass == L4D2ZombieClass_Tank)
		{
			if ((g_iCvar_SI_Flags & SI_FLAG_TANK) != 0 && fNow >= g_fBot_RetreatBlockUntil[iClient] && fDist <= fRangeSqr * 4.0 && (fTankDist == -1.0 || fDist < fTankDist) && IsVisibleBetweenClients(iClient, i))
			{
				iTank = i;
				fTankDist = fDist;
			}
			continue;
		}

		if (fDist > fRangeSqr || fThreatDist != -1.0 && fDist >= fThreatDist)
			continue;

		bool bWanted = (iClass == L4D2ZombieClass_Boomer && (g_iCvar_SI_Flags & SI_FLAG_BOOMER) != 0 ||
						iClass == L4D2ZombieClass_Spitter && (g_iCvar_SI_Flags & SI_FLAG_SPITTER) != 0);

		if (!bWanted || L4D_GetPinnedSurvivor(i) > 0 || !IsVisibleBetweenClients(iClient, i))
			continue;

		iThreat = i;
		fThreatDist = fDist;
	}

	// Tanks: by default (l4d2_sbavoid_tank_spot 0) they get the game's own retreat order, which chooses the
	// direction on its own, exactly as in v2.1. With the cvar on, hazard avoidance picks the spot itself (see
	// StartTankSpotRetreat).
	if (iTank != -1 && g_bCvar_Tank_Spot)
	{
		if (StartTankSpotRetreat(iClient, iTank, fNow))
			return true;

		// No spot (cornered): leave the bot to its AI, but still deal with a boomer/spitter if there is one.
		iTank = -1;
	}

	if (iTank != -1)
	{
		g_iBot_State[iClient] = STATE_RETREAT;
		g_iBot_RetreatTarget[iClient] = iTank;
		g_fBot_StateExpire[iClient] = fNow + g_fCvar_SI_Duration + 1.0;
		g_fBot_NextCommandTime[iClient] = 0.0;
		SetVectorToZero(g_fBot_MovePos[iClient]);
		CopyVector(g_fBot_Origin[iClient], g_fBot_RetreatRefPos[iClient]);
		g_fBot_RetreatRefTime[iClient] = fNow;

		L4D2_CommandABot(iClient, iTank, BOT_CMD_RETREAT);
		g_bBot_Commanded[iClient] = true;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is retreating from tank %N.", iClient, iTank);
		return true;
	}

	if (iThreat == -1)
		return false;

	float fMovePos[3];
	if (!FindRetreatSpot(iClient, iThreat, g_fCvar_SI_Range, 0.0, fMovePos))
	{
		g_fBot_AvoidCooldown[iClient] = fNow + g_fCvar_SI_Cooldown;
		return false;
	}

	SetBotMovePosition(iClient, fMovePos, STATE_AVOID, g_fCvar_SI_Duration);
	g_iBot_RetreatTarget[iClient] = iThreat;	// the back-off ends when it dies (see above)
	UpdateMoveCommand(iClient);

	if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is backing away from %N.", iClient, iThreat);
	return true;
}

// Charger sidestep. The idea comes from Event_OnChargeStart in the AI improver, but the charge lane is
// treated as a corridor rather than a cone: a bot that's slightly left of the line must dodge LEFT, or
// it ends up walking across the charger's path to get to the "dodge" spot.
void Event_OnChargeStart(Event hEvent, const char[] sName, bool bBroadcast)
{
	if (!g_bCvar_Enabled || !g_bCvar_SI_Enabled || (g_iCvar_SI_Flags & SI_FLAG_CHARGER) == 0)
		return;

	int iCharger = GetClientOfUserId(hEvent.GetInt("userid"));
	if (!IsValidClient(iCharger) || !IsPlayerAlive(iCharger))
		return;

	ProcessChargeDodges(iCharger);
}

// Once the charge is over there's nothing to dodge, so give the bots their guns back immediately.
void Event_OnChargeEnd(Event hEvent, const char[] sName, bool bBroadcast)
{
	int iCharger = GetClientOfUserId(hEvent.GetInt("userid"));
	for (int i = 1; i <= MaxClients; i++)
	{
		if (g_iBot_State[i] == STATE_DODGE && (iCharger <= 0 || g_iBot_RetreatTarget[i] == iCharger))
			ReleaseBotCommand(i);
	}
}

void ProcessChargeDodges(int iCharger)
{
	float fChargerPos[3]; GetClientAbsOrigin(iCharger, fChargerPos);

	// Mid-charge the velocity is the truth; the model angles lag behind when the charger steers.
	float fForward[3]; GetEntPropVector(iCharger, Prop_Data, "m_vecAbsVelocity", fForward);
	fForward[2] = 0.0;
	if (GetVectorLength(fForward) < 150.0)
	{
		GetClientAbsAngles(iCharger, fForward);
		GetAngleVectors(fForward, fForward, NULL_VECTOR, NULL_VECTOR);
		fForward[2] = 0.0;
	}
	NormalizeVector(fForward, fForward);

	// Right-hand vector of the charge direction, flattened.
	float fRight[3];
	fRight[0] = fForward[1];
	fRight[1] = -fForward[0];
	fRight[2] = 0.0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsBotControllable(i) || L4D_IsPlayerIncapacitated(i) || L4D_IsPlayerPinned(i))
			continue;

		GetClientAbsOrigin(i, g_fBot_Origin[i]);
		TryDodgeCharge(i, iCharger, fChargerPos, fForward, fRight);
	}
}

bool TryDodgeCharge(int iBot, int iCharger, const float fChargerPos[3], const float fForward[3], const float fRight[3])
{
	// fAlong = how far ahead of the charger the bot is, fLateral = signed offset from the charge line.
	float fAlong = GetChargeOffset(g_fBot_Origin[iBot], fChargerPos, fForward);
	float fLateral = GetChargeOffset(g_fBot_Origin[iBot], fChargerPos, fRight);

	bool bDodgingThis = (g_iBot_State[iBot] == STATE_DODGE && g_iBot_RetreatTarget[iBot] == iCharger);

	// Charger already went past us: nothing left to dodge.
	if (fAlong < -32.0)
	{
		if (bDodgingThis)ReleaseBotCommand(iBot);
		return false;
	}

	if (fAlong > g_fCvar_SI_ChargeRange || FloatAbs(g_fBot_Origin[iBot][2] - fChargerPos[2]) > CHARGE_HEIGHT_TOLERANCE)
		return false;

	// Already clear of the lane. If we got here by dodging, STAY here until the charge ends (the old code
	// let the dodge expire at this point and the vanilla AI walked the bot straight back into the lane).
	if (FloatAbs(fLateral) >= g_fCvar_SI_ChargeClearance)
	{
		if (bDodgingThis)
		{
			g_bBot_DodgeHold[iBot] = true;
			g_fBot_StateExpire[iBot] = GetGameTime() + 0.5;
			return true;
		}
		return false;
	}

	// Only gate NEW dodges on visibility; an in-progress one keeps going even if a prop blinks the trace.
	if (!bDodgingThis && !IsVisibleBetweenClients(iCharger, iBot))
		return false;

	g_bBot_DodgeHold[iBot] = false;

	// Already on the way to a spot that still clears the (possibly re-steered) lane? Keep going.
	if (bDodgingThis && IsValidVector(g_fBot_MovePos[iBot]) &&
		GetChargeOffset(g_fBot_MovePos[iBot], fChargerPos, fRight) * g_fBot_DodgeSide[iBot] >= g_fCvar_SI_ChargeClearance)
	{
		g_fBot_StateExpire[iBot] = GetGameTime() + 1.0;
		return true;
	}

	// Pick a side ONCE per charge and stick to it. Re-picking from the sign of fLateral every tick is what
	// made bots near the centre line (or half out of it) flip-flop and run back across the charger's path
	// every time he steered a few degrees.
	float fPreferred;
	if (bDodgingThis && g_fBot_DodgeSide[iBot] != 0.0)
		fPreferred = g_fBot_DodgeSide[iBot];
	else if (FloatAbs(fLateral) > 24.0)
		fPreferred = (fLateral > 0.0 ? 1.0 : -1.0);
	else
		fPreferred = GetOpenerSide(iBot, fRight);	// dead centre: take the side with more room
	float fDodgePos[3];

	// 12 tries: 3 clearances x 2 sides x (pure sidestep, then diagonal AWAY from the charger). The diagonal
	// ones fit where a wall/railing blocks a flat sidestep and also buy extra time before impact.
	for (int iTry = 0; iTry < 12; iTry++)
	{
		float fAway = (iTry >= 6 ? 120.0 : 0.0);
		float fSide = ((iTry % 6) < 3 ? fPreferred : -fPreferred);
		float fClearance = g_fCvar_SI_ChargeClearance + (60.0 * float(iTry % 3));

		// The far side means crossing in front of the charger, only worth it with room to spare.
		if ((iTry % 6) >= 3 && (fAlong < 400.0 || bDodgingThis))
			continue;

		// Purely sideways: with no forward component the bot can't be sent towards the charger.
		float fStep = (fSide * fClearance) - fLateral;
		if (FloatAbs(fStep) < CHARGE_MIN_SIDESTEP)fStep = fSide * CHARGE_MIN_SIDESTEP;

		fDodgePos[0] = g_fBot_Origin[iBot][0] + (fRight[0] * fStep) + (fForward[0] * fAway);
		fDodgePos[1] = g_fBot_Origin[iBot][1] + (fRight[1] * fStep) + (fForward[1] * fAway);
		fDodgePos[2] = g_fBot_Origin[iBot][2];

		if (!SnapPositionToGround(fDodgePos) || !IsPositionOnNavMesh(fDodgePos))
			continue;

		if (IsPositionDangerous(fDodgePos, g_fCvar_Flee_SafeMargin) || !HasClearWalkPath(iBot, fDodgePos))
			continue;

		// Re-measure after the ground snap: it has to clear the lane and must not sit closer to the charger.
		float fNewLateral = GetChargeOffset(fDodgePos, fChargerPos, fRight);
		float fNewAlong = GetChargeOffset(fDodgePos, fChargerPos, fForward);

		if (FloatAbs(fNewLateral) < g_fCvar_SI_ChargeClearance || fNewLateral * fSide < 0.0 || fNewAlong < fAlong - 32.0)
			continue;

		SetBotMovePosition(iBot, fDodgePos, STATE_DODGE, 1.0);
		g_iBot_RetreatTarget[iBot] = iCharger;	// so charge_end only releases dodges from THIS charger
		g_fBot_DodgeSide[iBot] = fSide;
		g_bBot_DodgeHold[iBot] = false;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N dodges %N's charge: %.0f -> %.0f units off the lane.", iBot, iCharger, fLateral, fNewLateral);
		return true;
	}

	// Point blank / cramped: no nav-validated spot. Before, this fell back to the vanilla AI, which is the
	// "runs INTO the charger" case. Now just strafe hard to the committed side, only needing the wall trace.
	float fEmergencyStep = (fPreferred * g_fCvar_SI_ChargeClearance) - fLateral;
	if (FloatAbs(fEmergencyStep) < CHARGE_MIN_SIDESTEP)fEmergencyStep = fPreferred * CHARGE_MIN_SIDESTEP;

	for (int iTry = 0; iTry < 2; iTry++)
	{
		float fScale = (iTry == 0 ? 1.0 : 0.5);
		fDodgePos[0] = g_fBot_Origin[iBot][0] + (fRight[0] * fEmergencyStep * fScale);
		fDodgePos[1] = g_fBot_Origin[iBot][1] + (fRight[1] * fEmergencyStep * fScale);
		fDodgePos[2] = g_fBot_Origin[iBot][2];

		// Skips the nav checks (speed matters) and the bot is steered in a straight line: don't send it off a ledge.
		if (!HasClearWalkPath(iBot, fDodgePos) || !HasGroundBelow(fDodgePos))
			continue;

		SetBotMovePosition(iBot, fDodgePos, STATE_DODGE, 1.0);
		g_iBot_RetreatTarget[iBot] = iCharger;
		g_fBot_DodgeSide[iBot] = fPreferred;
		g_bBot_DodgeHold[iBot] = false;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N emergency-strafes away from %N's charge.", iBot, iCharger);
		return true;
	}

	// Truly boxed in: at least stop walking towards him.
	if (bDodgingThis)
	{
		g_bBot_DodgeHold[iBot] = true;
		g_fBot_StateExpire[iBot] = GetGameTime() + 0.5;
		return true;
	}

	return false;
}

// Which side of the lane has more walkable room? Used when the bot is standing dead centre.
float GetOpenerSide(int iBot, const float fRight[3])
{
	float fStart[3]; CopyVector(g_fBot_Origin[iBot], fStart); fStart[2] += 40.0;
	float fEnd[3], fFrac[2];

	for (int i = 0; i < 2; i++)
	{
		float fSide = (i == 0 ? 1.0 : -1.0);
		fEnd[0] = fStart[0] + (fRight[0] * fSide * 300.0);
		fEnd[1] = fStart[1] + (fRight[1] * fSide * 300.0);
		fEnd[2] = fStart[2];

		Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
		fFrac[i] = TR_GetFraction(hTrace);
		delete hTrace;
	}

	return (fFrac[0] >= fFrac[1] ? 1.0 : -1.0);
}

// Projects a position onto one of the charge axes, relative to the charger.
float GetChargeOffset(const float fPos[3], const float fChargerPos[3], const float fAxis[3])
{
	float fDelta[3];
	MakeVectorFromPoints(fChargerPos, fPos, fDelta);
	fDelta[2] = 0.0;

	return GetVectorDotProduct(fDelta, fAxis);
}

bool IsChargerCharging(int iCharger)
{
	if (!IsValidClient(iCharger) || GetClientTeam(iCharger) != 3 || !IsPlayerAlive(iCharger) || L4D_IsPlayerGhost(iCharger))
		return false;

	if (L4D2_GetPlayerZombieClass(iCharger) != L4D2ZombieClass_Charger)
		return false;

	if (!HasEntProp(iCharger, Prop_Send, "m_customAbility"))
		return false;

	int iAbility = GetEntPropEnt(iCharger, Prop_Send, "m_customAbility");
	if (!IsValidEntity(iAbility) || !HasEntProp(iAbility, Prop_Send, "m_isCharging"))
		return false;

	return (GetEntProp(iAbility, Prop_Send, "m_isCharging") != 0);
}

/*============ WITCH AVOIDANCE =======================================================================*/
// Adapted from the AI improver's witch handling: the game's witch_harasser_set event tells us exactly
// who provoked a given witch, so only that one bot needs to retreat - everyone else just needs to not
// be the next one to set her off, which means walking (not running) past her while she's still calm.
// m_rage / m_wanderrage and their calm-thresholds are lifted straight from that file's proven values.

void BuildWitchList()
{
	int iNewEntity[MAX_WITCHES];
	int iNewHarasser[MAX_WITCHES];
	int iNewCount;

	int iEntity = INVALID_ENT_REFERENCE;
	while ((iEntity = FindEntityByClassname(iEntity, "witch")) != INVALID_ENT_REFERENCE)
	{
		if (iNewCount >= MAX_WITCHES)
			break;

		if (GetEntityHealth(iEntity) <= 0)
			continue;

		iNewEntity[iNewCount] = iEntity;
		iNewHarasser[iNewCount] = GetWitchHarasserUserId(iEntity);	// carry forward what we already knew about her
		iNewCount++;
	}

	for (int i = 0; i < MAX_WITCHES; i++)
	{
		g_iWitch_Entity[i] = (i < iNewCount ? iNewEntity[i] : -1);
		g_iWitch_HarasserUserId[i] = (i < iNewCount ? iNewHarasser[i] : 0);
	}
	g_iWitchCount = iNewCount;
}

int GetWitchHarasserUserId(int iWitch)
{
	for (int i = 0; i < g_iWitchCount; i++)
	{
		if (g_iWitch_Entity[i] == iWitch)
			return g_iWitch_HarasserUserId[i];
	}
	return 0;
}

int GetEntityHealth(int iEntity)
{
	if (!IsValidEntity(iEntity) || !HasEntProp(iEntity, Prop_Data, "m_iHealth"))
		return 0;

	return GetEntProp(iEntity, Prop_Data, "m_iHealth");
}

bool IsWitchAlive(int iWitch)
{
	return (iWitch > 0 && IsValidEntity(iWitch) && GetEntityHealth(iWitch) > 0);
}

// Looser than IsWitchCalm: a witch whose rage has started to climb is the one a bot must stay away from most, so
// the keep-away only lets go once she is (nearly) enraged.
bool IsWitchUnenraged(int iWitch)
{
	if (!HasEntProp(iWitch, Prop_Send, "m_rage") || !HasEntProp(iWitch, Prop_Send, "m_wanderrage"))
		return false;

	return (GetEntPropFloat(iWitch, Prop_Send, "m_rage") < WITCH_KEEP_RAGE_MAX &&
			GetEntPropFloat(iWitch, Prop_Send, "m_wanderrage") < WITCH_KEEP_RAGE_MAX);
}

float GetWitchRage(int iWitch)
{
	return (HasEntProp(iWitch, Prop_Send, "m_rage") ? GetEntPropFloat(iWitch, Prop_Send, "m_rage") : 0.0);
}

// Her rage has climbed to the flee level but she hasn't flared up yet.
bool IsWitchAboutToRage(int iWitch)
{
	return (IsWitchUnenraged(iWitch) && GetWitchRage(iWitch) >= g_fCvar_SI_WitchFleeRage);
}

// Is a run from a witch that was about to be enraged still worth it? Not once she has been set off (the bots
// fight her then), has flared up, has settled again, the bot is clear of her or has infected to deal with.
bool IsWitchFleeStillNeeded(int iClient, int iWitch)
{
	if (g_fCvar_SI_WitchFleeRange <= 0.0 || GetWitchHarasserUserId(iWitch) != 0 || !IsWitchUnenraged(iWitch))
		return false;

	if (GetWitchRage(iWitch) < g_fCvar_SI_WitchFleeRage - WITCH_FLEE_RAGE_HYST)
		return false;

	float fPos[3];
	if (!GetEntityPosition(iWitch, fPos))
		return false;

	float fStay = g_fCvar_SI_WitchFleeRange + WITCH_FLEE_EXTRA;
	if (GetVectorDistance(g_fBot_Origin[iClient], fPos, true) >= (fStay * fStay))
		return false;

	return !IsBotInFight(iClient);
}

bool IsWitchCalm(int iWitch)
{
	if (!HasEntProp(iWitch, Prop_Send, "m_rage") || !HasEntProp(iWitch, Prop_Send, "m_wanderrage"))
		return false;

	return (GetEntPropFloat(iWitch, Prop_Send, "m_rage") <= WITCH_CALM_RAGE &&
			GetEntPropFloat(iWitch, Prop_Send, "m_wanderrage") <= WITCH_CALM_WANDERRAGE);
}

// Returns true if this tick's movement is spoken for (retreating), false if the bot is free for the
// normal special-infected checks. Either way it may still flag the bot for a quiet walk, and for the calm-witch
// keep-away (KeepAwayFromWitch), on the way out.
bool ProcessWitchAvoidance(int iClient)
{
	float fNow = GetGameTime();

	if (g_iBot_State[iClient] != STATE_WITCH_RETREAT)
		g_bBot_WitchFleeEarly[iClient] = false;

	// A tank retreat is the only thing that outranks a witch; let it run its course undisturbed.
	if (g_iBot_State[iClient] == STATE_RETREAT)
		return false;

	if (g_iBot_State[iClient] == STATE_WITCH_RETREAT)
	{
		int iWitch = g_iBot_RetreatTarget[iClient];
		bool bContinue = (fNow <= g_fBot_StateExpire[iClient] && IsWitchAlive(iWitch));
		if (bContinue && g_bBot_WitchFleeEarly[iClient] && !IsWitchFleeStillNeeded(iClient, iWitch))
			bContinue = false;

		if (bContinue)
		{
			if (fNow > g_fBot_NextCommandTime[iClient])
			{
				g_fBot_NextCommandTime[iClient] = fNow + BOT_CMD_MOVE_INTERVAL;
				L4D2_CommandABot(iClient, iWitch, BOT_CMD_RETREAT);
				g_bBot_Commanded[iClient] = true;
			}
			return true;
		}

		if (g_bBot_WitchFleeEarly[iClient])
		{
			g_bBot_WitchFleeEarly[iClient] = false;
			g_fBot_WitchFleeNext[iClient] = fNow + WITCH_FLEE_COOLDOWN;
			if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N stopped running from a witch.", iClient);
		}
		ReleaseBotCommand(iClient);
	}

	if (g_iWitchCount <= 0 || L4D_IsPlayerIncapacitated(iClient))
		return false;

	float fMaxRange = (g_fCvar_SI_WitchRetreatRange > g_fCvar_SI_WitchWalkRange ? g_fCvar_SI_WitchRetreatRange : g_fCvar_SI_WitchWalkRange);
	if (g_fCvar_SI_WitchKeepRange > fMaxRange)
		fMaxRange = g_fCvar_SI_WitchKeepRange;
	if (g_fCvar_SI_WitchFleeRange > fMaxRange)
		fMaxRange = g_fCvar_SI_WitchFleeRange;
	float fMaxRangeSqr = fMaxRange * fMaxRange;

	int iNearestWitch = -1;
	float fNearestDistSqr = -1.0, fDistSqr;
	float fWitchPos[3], fNearestPos[3];

	for (int i = 0; i < g_iWitchCount; i++)
	{
		int iWitch = g_iWitch_Entity[i];
		if (!IsWitchAlive(iWitch) || !GetEntityPosition(iWitch, fWitchPos))
			continue;

		fDistSqr = GetVectorDistance(g_fBot_Origin[iClient], fWitchPos, true);
		if (fDistSqr > fMaxRangeSqr || fNearestDistSqr != -1.0 && fDistSqr >= fNearestDistSqr)
			continue;

		iNearestWitch = iWitch;
		fNearestDistSqr = fDistSqr;
		CopyVector(fWitchPos, fNearestPos);
	}

	if (iNearestWitch == -1)
		return false;

	int iHarasserUserId = GetWitchHarasserUserId(iNearestWitch);
	int iHarasserClient = (iHarasserUserId > 0 ? GetClientOfUserId(iHarasserUserId) : 0);

	// This bot is the one who set her off: back away, same as a tank.
	if (iHarasserClient == iClient && g_fCvar_SI_WitchRetreatRange > 0.0 && fNearestDistSqr <= (g_fCvar_SI_WitchRetreatRange * g_fCvar_SI_WitchRetreatRange))
	{
		g_iBot_State[iClient] = STATE_WITCH_RETREAT;
		g_bBot_WitchFleeEarly[iClient] = false;
		g_iBot_RetreatTarget[iClient] = iNearestWitch;
		g_fBot_StateExpire[iClient] = fNow + g_fCvar_SI_Duration + 1.0;
		g_fBot_NextCommandTime[iClient] = 0.0;
		SetVectorToZero(g_fBot_MovePos[iClient]);

		L4D2_CommandABot(iClient, iNearestWitch, BOT_CMD_RETREAT);
		g_bBot_Commanded[iClient] = true;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N startled a witch and is retreating.", iClient);
		return true;
	}

	// About to be enraged (her rage has climbed, nobody has set her off yet): get away from her, fast. The game's
	// own retreat order does the running, as for a tank; IsWitchFleeStillNeeded ends it.
	if (g_fCvar_SI_WitchFleeRange > 0.0 && iHarasserClient == 0 && g_iBot_State[iClient] == STATE_NONE && fNow >= g_fBot_WitchFleeNext[iClient] &&
		fNearestDistSqr <= (g_fCvar_SI_WitchFleeRange * g_fCvar_SI_WitchFleeRange) &&
		FloatAbs(g_fBot_Origin[iClient][2] - fNearestPos[2]) <= WITCH_KEEP_HEIGHT &&
		IsWitchAboutToRage(iNearestWitch) && !IsBotInFight(iClient))
	{
		g_iBot_State[iClient] = STATE_WITCH_RETREAT;
		g_bBot_WitchFleeEarly[iClient] = true;
		g_iBot_RetreatTarget[iClient] = iNearestWitch;
		g_fBot_StateExpire[iClient] = fNow + WITCH_FLEE_MAX_TIME;
		g_fBot_NextCommandTime[iClient] = fNow + BOT_CMD_MOVE_INTERVAL;
		SetVectorToZero(g_fBot_MovePos[iClient]);

		L4D2_CommandABot(iClient, iNearestWitch, BOT_CMD_RETREAT);
		g_bBot_Commanded[iClient] = true;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is running from a witch that is about to be enraged (rage %.2f, %.0f units).", iClient, GetWitchRage(iNearestWitch), SquareRoot(fNearestDistSqr));
		return true;
	}

	// Nobody's angered her yet: hold the walk key so this bot isn't the one who does, and keep it from walking
	// right up to her (the steering itself is KeepAwayFromWitch, per frame in OnPlayerRunCmd).
	// Not while the bot is in a fight though: walking only costs health once something is already chewing on it.
	bool bInWalkRange = (fNearestDistSqr <= (g_fCvar_SI_WitchWalkRange * g_fCvar_SI_WitchWalkRange));
	bool bInKeepRange = (g_fCvar_SI_WitchKeepRange > 0.0 && fNearestDistSqr <= (g_fCvar_SI_WitchKeepRange * g_fCvar_SI_WitchKeepRange) &&
						FloatAbs(g_fBot_Origin[iClient][2] - fNearestPos[2]) <= WITCH_KEEP_HEIGHT);

	if (iHarasserClient == 0 && g_iBot_State[iClient] == STATE_NONE && (bInWalkRange || bInKeepRange) && !IsBotInFight(iClient))
	{
		if (bInWalkRange && IsWitchCalm(iNearestWitch))
			g_bBot_QuietWalk[iClient] = true;

		if (bInKeepRange)
		{
			if (IsWitchUnenraged(iNearestWitch))
				CopyVector(fNearestPos, g_fBot_WitchKeepPos[iClient]);
			else if (g_bCvar_Debug && fNow >= g_fBot_WitchKeepDbgWhy[iClient])
			{
				g_fBot_WitchKeepDbgWhy[iClient] = fNow + 2.0;
				PrintToServer("[SBAvoid] %N is %.0f units from a witch that is already enraged (rage %.2f), no keep-away.", iClient, SquareRoot(fNearestDistSqr), (HasEntProp(iNearestWitch, Prop_Send, "m_rage") ? GetEntPropFloat(iNearestWitch, Prop_Send, "m_rage") : -1.0));
			}
		}
	}
	else if (g_bCvar_Debug && bInKeepRange && fNow >= g_fBot_WitchKeepDbgWhy[iClient])
	{
		g_fBot_WitchKeepDbgWhy[iClient] = fNow + 2.0;
		PrintToServer("[SBAvoid] %N is %.0f units from a witch but not keeping away (harasser userid %d, bot state %d).", iClient, SquareRoot(fNearestDistSqr), iHarasserUserId, g_iBot_State[iClient]);
	}

	return false;
}

// True while a bot has more to deal with than a quiet stroll past a witch: infected hit it moments ago, or a
// special infected is close. (A horde that hasn't touched it yet isn't detected, only the first hit is.)
bool IsBotInFight(int iClient)
{
	if (g_fBot_AttackedTime[iClient] > 0.0 && GetGameTime() - g_fBot_AttackedTime[iClient] <= WITCH_WALK_FIGHT_MEMORY)
		return true;

	float fRangeSqr = WITCH_WALK_THREAT_RANGE * WITCH_WALK_THREAT_RANGE;
	float fPos[3];

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsSpecialInfectedAlive(i))
			continue;

		GetClientAbsOrigin(i, fPos);
		if (GetVectorDistance(g_fBot_Origin[iClient], fPos, true) <= fRangeSqr)
			return true;
	}

	return false;
}

/*============ WITCH KEEP-AWAY =======================================================================*/
// The quiet walk only stops a bot from running into a witch who hasn't noticed anybody yet; a bot that simply
// walks up to her can still get close enough to startle her. So bots are also steered away from a witch who is
// not enraged yet. It is a nudge, never a command (she never leaves, so a commanded move or a wall would trap
// a bot that only wants to follow the team down a corridor she sits beside):
//  - the part of the bot's movement that points at her is cut back the closer it gets, completely at
//    WITCH_KEEP_INNER_FRACTION of the keep range;
//  - a bot heading at her gets a sideways push as well, so it walks round her instead of standing in front of
//    her until it is let through (stripping alone leaves a head-on bot with nothing to move along);
//  - a bot deep inside is eased outward a little.
// A bot that is held back for WITCH_KEEP_MAX_HOLD seconds and has not got anywhere (stuck behind geometry:
// a corridor, a dead end) is let through, quietly walking, for WITCH_KEEP_BYPASS seconds.
// g_fBot_WitchKeepPos is only filled while she is not enraged, nobody has angered her and the bot isn't in a
// fight, so a startled witch, or a bot with infected on it, is never held up by any of this.
bool KeepAwayFromWitch(int iClient, float fVel[3], const float fAngles[3])
{
	if (!IsValidVector(g_fBot_WitchKeepPos[iClient]) || (fVel[0] == 0.0 && fVel[1] == 0.0))
		return false;

	float fNow = GetGameTime();
	if (fNow < g_fBot_WitchKeepBypass[iClient])
		return false;

	if (!IsFakeClient(iClient) || GetClientTeam(iClient) != 2 || !IsPlayerAlive(iClient) ||
		L4D_IsPlayerIncapacitated(iClient) || GetEntityMoveType(iClient) != MOVETYPE_WALK)
		return false;

	float fOrigin[3]; GetClientAbsOrigin(iClient, fOrigin);

	float fAway[3];
	fAway[0] = fOrigin[0] - g_fBot_WitchKeepPos[iClient][0];
	fAway[1] = fOrigin[1] - g_fBot_WitchKeepPos[iClient][1];
	fAway[2] = 0.0;

	float fDist = GetVectorLength(fAway);
	if (fDist >= g_fCvar_SI_WitchKeepRange || fDist <= 1.0)
		return false;

	NormalizeVector(fAway, fAway);

	float fYaw = DegToRad(fAngles[1]);
	float fCos = Cosine(fYaw), fSin = Sine(fYaw);

	// Local forwardmove/sidemove -> world, same conversion BlockHazardApproach uses.
	float fWorld[3];
	fWorld[0] = (fVel[0] * fCos) + (fVel[1] * fSin);
	fWorld[1] = (fVel[0] * fSin) - (fVel[1] * fCos);
	fWorld[2] = 0.0;

	float fSpeed = GetVectorLength(fWorld);
	if (fSpeed <= 1.0)
		return false;

	float fInner = g_fCvar_SI_WitchKeepRange * WITCH_KEEP_INNER_FRACTION;

	// 0 at the edge of the keep range, 1 from the inner radius inwards.
	float fStrip = (g_fCvar_SI_WitchKeepRange - fDist) / (g_fCvar_SI_WitchKeepRange - fInner);
	if (fStrip > 1.0)fStrip = 1.0;

	bool bAdjusted = false;
	bool bHeldBack = false;

	// Negative = the bot is heading toward her: cut that part back.
	float fRadial = GetVectorDotProduct(fWorld, fAway);
	if (fRadial < 0.0)
	{
		fWorld[0] -= fAway[0] * fRadial * fStrip;
		fWorld[1] -= fAway[1] * fRadial * fStrip;

		// ...and push it round her. Which way: the side it is already leaning to, else the side it took last time
		// (the choice is forgotten after a while), else one picked by client index.
		float fTan[3];
		fTan[0] = -fAway[1];
		fTan[1] = fAway[0];
		fTan[2] = 0.0;

		if (fNow - g_fBot_WitchKeepLast[iClient] > WITCH_KEEP_SIDE_MEMORY)
			g_fBot_WitchKeepSide[iClient] = 0.0;

		float fLean = GetVectorDotProduct(fWorld, fTan);
		if (fLean > fSpeed * WITCH_KEEP_SIDE_LEAN)g_fBot_WitchKeepSide[iClient] = 1.0;
		else if (fLean < -fSpeed * WITCH_KEEP_SIDE_LEAN)g_fBot_WitchKeepSide[iClient] = -1.0;
		else if (g_fBot_WitchKeepSide[iClient] == 0.0)g_fBot_WitchKeepSide[iClient] = ((iClient % 2) == 0 ? 1.0 : -1.0);

		float fSlide = fSpeed * WITCH_KEEP_SLIDE * fStrip * (-fRadial / fSpeed) * g_fBot_WitchKeepSide[iClient];
		fWorld[0] += fTan[0] * fSlide;
		fWorld[1] += fTan[1] * fSlide;

		bAdjusted = true;
		bHeldBack = true;
	}

	// Already well inside: ease outward as well, whatever direction it was going.
	if (fDist < fInner)
	{
		float fDrift = fSpeed * WITCH_KEEP_DRIFT * (1.0 - (fDist / fInner));
		fWorld[0] += fAway[0] * fDrift;
		fWorld[1] += fAway[1] * fDrift;
		bAdjusted = true;
	}

	if (!bAdjusted)
		return false;

	// Never faster than the bot wanted to go.
	float fLen = GetVectorLength(fWorld);
	if (fLen > fSpeed)
		ScaleVector(fWorld, fSpeed / fLen);

	if (bHeldBack)
	{
		if (g_bCvar_Debug && fNow >= g_fBot_WitchKeepDbg[iClient])
		{
			g_fBot_WitchKeepDbg[iClient] = fNow + 1.0;
			PrintToServer("[SBAvoid] %N is keeping away from a witch: %.0f units off, approach cut %.0f%%, going round her (side %.0f).", iClient, fDist, fStrip * 100.0, g_fBot_WitchKeepSide[iClient]);
		}

		// Held back for a while: has it actually got anywhere? A bot walking round her has; one pressed against a
		// wall hasn't, and standing there for ever is worse than walking past her.
		if (fNow - g_fBot_WitchKeepLast[iClient] > WITCH_KEEP_STREAK_GAP)
		{
			g_fBot_WitchKeepStart[iClient] = fNow;
			CopyVector(fOrigin, g_fBot_WitchKeepStartPos[iClient]);
		}
		g_fBot_WitchKeepLast[iClient] = fNow;

		if (fNow - g_fBot_WitchKeepStart[iClient] >= WITCH_KEEP_MAX_HOLD)
		{
			if (GetVectorDistance(fOrigin, g_fBot_WitchKeepStartPos[iClient]) < WITCH_KEEP_PROGRESS)
			{
				g_fBot_WitchKeepBypass[iClient] = fNow + WITCH_KEEP_BYPASS;
				g_fBot_WitchKeepStart[iClient] = 0.0;
				if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N was held back from a witch for %.1fs without getting anywhere and is let through for %.0fs.", iClient, WITCH_KEEP_MAX_HOLD, WITCH_KEEP_BYPASS);
				return false;
			}

			g_fBot_WitchKeepStart[iClient] = fNow;
			CopyVector(fOrigin, g_fBot_WitchKeepStartPos[iClient]);
		}
	}

	fVel[0] = (fWorld[0] * fCos) + (fWorld[1] * fSin);
	fVel[1] = (fWorld[0] * fSin) - (fWorld[1] * fCos);
	return true;
}

/*============ BLOCK HOLD ============================================================================*/
// BlockHazardApproach stops a bot at the edge of a hazard by stripping the part of its movement that points
// into it. To the game that bot is "trying to move but not getting anywhere", i.e. stuck, and sb_unstick then
// teleports it somewhere close, which can be right across (or into) the acid. It's the same problem the revive
// hold solves for downed survivors, just for any bot that wants to go through a hazard: following the team down
// a corridor, grabbing loot... So once a bot has been stopped for a while and really is going nowhere, give it
// an actual "stay here" goal instead, exactly like the revive hold does.
bool ProcessBlockHold(int iClient)
{
	float fNow = GetGameTime();

	// Walking a planned route round the hazard: carry on with that.
	if (g_iBot_State[iClient] == STATE_DETOUR)
		return ProcessDetour(iClient);

	if (g_iBot_State[iClient] == STATE_BLOCK_HOLD)
	{
		bool bRelease = (!g_bCvar_Block_Hold || !g_bCvar_Flee_BlockApproach || fNow >= g_fBot_BlockHoldUntil[iClient]);

		// Is the hazard that stopped it still in the way? Same look-ahead the approach block uses.
		if (!bRelease)
		{
			float fProbe[3];
			fProbe[0] = g_fBot_Origin[iClient][0] + (g_fBot_BlockDir[iClient][0] * APPROACH_PROBE_DIST);
			fProbe[1] = g_fBot_Origin[iClient][1] + (g_fBot_BlockDir[iClient][1] * APPROACH_PROBE_DIST);
			fProbe[2] = g_fBot_Origin[iClient][2];
			bRelease = !IsPositionDangerous(fProbe, APPROACH_EDGE_MARGIN);
		}

		if (bRelease)
		{
			// Forget the streak, so the bot has to be stopped for a while again before it's parked again.
			g_fBot_BlockStart[iClient] = 0.0;
			g_fBot_BlockLast[iClient] = 0.0;
			ReleaseBotCommand(iClient);

			if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is free to move on again.", iClient);
			return false;
		}

		// Still waiting for the hazard to clear: maybe there is a way round it after all (the first look may have
		// come up empty, or flames have burnt out since).
		if (TryStartDetour(iClient))
			return true;
	}
	else
	{
		if (!g_bCvar_Flee_BlockApproach || g_iBot_State[iClient] != STATE_NONE)
			return false;

		// Needs an ongoing streak of being stopped...
		if (g_fBot_BlockStart[iClient] <= 0.0 || fNow - g_fBot_BlockLast[iClient] > BLOCK_STREAK_GAP)
			return false;

		// ...that has lasted long enough to look for a way round, or to park.
		float fStopped = fNow - g_fBot_BlockStart[iClient];
		bool bWantDetour = (g_bCvar_Detour && fStopped >= g_fCvar_Detour_Time);
		bool bWantPark = (g_bCvar_Block_Hold && fStopped >= g_fCvar_Block_HoldTime);
		if (!bWantDetour && !bWantPark)
			return false;

		// ...during which the bot really went nowhere. One sliding around a puddle isn't stuck, it just
		// gets a fresh window.
		if (GetVectorDistance(g_fBot_Origin[iClient], g_fBot_BlockStartPos[iClient]) > BLOCK_PROGRESS_DIST)
		{
			g_fBot_BlockStart[iClient] = fNow;
			CopyVector(g_fBot_Origin[iClient], g_fBot_BlockStartPos[iClient]);
			return false;
		}

		// Looking for a route round the hazard comes first; parking is what's left when there isn't one.
		if (bWantDetour && TryStartDetour(iClient))
			return true;

		if (!bWantPark)
			return false;

		// Park right where it stands: the approach block guarantees that's outside the hazard.
		SetBotMovePosition(iClient, g_fBot_Origin[iClient], STATE_BLOCK_HOLD, 0.0);
		g_iBot_HoldTarget[iClient] = -1;
		g_fBot_BlockHoldUntil[iClient] = fNow + BLOCK_HOLD_MAX;

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N has been stopped at a hazard edge for %.1fs, parking so the game doesn't call it stuck.", iClient, fNow - g_fBot_BlockStart[iClient]);
	}

	// Own refresh, not UpdateMoveCommand: that one releases the bot the moment it "arrives".
	if (fNow > g_fBot_NextCommandTime[iClient])
	{
		g_fBot_NextCommandTime[iClient] = fNow + REVIVE_HOLD_REFRESH;
		L4D2_CommandABot(iClient, 0, BOT_CMD_MOVE, g_fBot_MovePos[iClient]);
		g_bBot_Commanded[iClient] = true;
	}

	return true;
}

/*============ HAZARD DETOUR =========================================================================*/
// The approach block stops a bot at the edge of acid/fire, and parking it there is fine for a puddle that burns
// out in a few seconds. It is not fine in a corridor the puddle fills, or while the team keeps walking on: the
// game's own pathing doesn't know the hazard is there, so it keeps pushing the bot straight at it. So before
// parking, look for a way round. A small grid is laid over the ground around the bot, cells inside (or too close
// to) a hazard are thrown out, and an A* search finds the shortest walkable route to a point past the hazard on
// the way the bot was heading. The route is smoothed into a few waypoints and walked with the bot's own pathing.
// At the end the bot is handed back to the normal AI, which carries on to wherever it was going.

bool TryStartDetour(int iClient)
{
	float fNow = GetGameTime();

	if (!g_bCvar_Detour || !g_bCvar_Flee_BlockApproach || fNow < g_fBot_DetourNext[iClient] || fNow < g_fDetourGate)
		return false;

	// Planning is the costly part: one plan per tick server-wide, and a failed one isn't repeated at once.
	g_fDetourGate = fNow + DETOUR_GATE;
	g_fBot_DetourNext[iClient] = fNow + DETOUR_RETRY_FAIL;

	if (!PlanHazardDetour(iClient))
		return false;

	return ProcessDetour(iClient);
}

// Keeps a bot walking its route. Returns true while the bot is still on it.
bool ProcessDetour(int iClient)
{
	if (g_iBot_State[iClient] != STATE_DETOUR)
		return false;

	float fNow = GetGameTime();
	bool bGiveUp = (!g_bCvar_Detour || fNow > g_fBot_StateExpire[iClient]);

	// On to the next waypoint once this one is reached.
	while (!bGiveUp && g_iBot_RouteIdx[iClient] < g_iBot_RouteLen[iClient] &&
		DetourFlatDistance(g_fBot_Origin[iClient], g_fBot_Route[iClient][g_iBot_RouteIdx[iClient]]) <= DETOUR_ARRIVE)
	{
		g_iBot_RouteIdx[iClient]++;
	}

	// Past the last one: round the hazard.
	if (!bGiveUp && g_iBot_RouteIdx[iClient] >= g_iBot_RouteLen[iClient])
	{
		g_fBot_DetourNext[iClient] = fNow + DETOUR_RETRY_DONE;
		g_fBot_BlockStart[iClient] = 0.0;
		g_fBot_BlockLast[iClient] = 0.0;
		ReleaseBotCommand(iClient);

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N is round the hazard, handing it back to the AI.", iClient);
		return false;
	}

	if (!bGiveUp)
	{
		float fWaypoint[3];
		CopyVector(g_fBot_Route[iClient][g_iBot_RouteIdx[iClient]], fWaypoint);

		// Something new turned up on the way (acid spreading, fresh fire): stop and let the bot look again.
		if (IsPositionDangerous(fWaypoint, 0.0) || SegmentCrossesDanger(g_fBot_Origin[iClient], fWaypoint))
		{
			bGiveUp = true;
		}
		else
		{
			CopyVector(fWaypoint, g_fBot_MovePos[iClient]);

			if (fNow > g_fBot_NextCommandTime[iClient])
			{
				g_fBot_NextCommandTime[iClient] = fNow + BOT_CMD_MOVE_INTERVAL;
				L4D2_CommandABot(iClient, 0, BOT_CMD_MOVE, fWaypoint);
				g_bBot_Commanded[iClient] = true;
			}

			return true;
		}
	}

	g_fBot_DetourNext[iClient] = fNow + DETOUR_RETRY_DONE;
	g_fBot_BlockStart[iClient] = 0.0;
	g_fBot_BlockLast[iClient] = 0.0;
	ReleaseBotCommand(iClient);

	if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N gave up its detour (took too long, or the route is no longer clear).", iClient);
	return false;
}

// Plans the route and puts the bot on it. False = no way round that it could find.
bool PlanHazardDetour(int iClient)
{
	float fOrigin[3];
	CopyVector(g_fBot_Origin[iClient], fOrigin);

	// The way it was trying to go when it got stopped.
	float fWant[3];
	CopyVector(g_fBot_BlockDir[iClient], fWant);
	fWant[2] = 0.0;
	if (GetVectorLength(fWant) < 0.5)
		return false;
	NormalizeVector(fWant, fWant);

	// How far along that heading the hazard reaches: from the first stretch inside a zone to where it ends.
	float fProbe[3];
	fProbe[2] = fOrigin[2];
	float fFirst = -1.0, fEnd = -1.0;
	float fMaxProbe = DETOUR_GRID_STEP * (float(DETOUR_GRID_HALF) - 1.0);

	for (float fDist = 16.0; fDist <= fMaxProbe; fDist += 16.0)
	{
		fProbe[0] = fOrigin[0] + (fWant[0] * fDist);
		fProbe[1] = fOrigin[1] + (fWant[1] * fDist);

		bool bInside = IsPositionDangerous(fProbe, DETOUR_EDGE_MARGIN);
		if (bInside && fFirst < 0.0)
		{
			fFirst = fDist;
		}
		else if (!bInside && fFirst >= 0.0)
		{
			fEnd = fDist;
			break;
		}
	}

	if (fFirst < 0.0 || fEnd < 0.0)
	{
		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N: no detour planned, %s.", iClient, (fFirst < 0.0 ? "nothing in the way on its heading" : "the hazard is too long to get round"));
		return false;
	}

	float fGoalAlong = fEnd + DETOUR_PAST_MARGIN;
	float fMaxAlong = DETOUR_GRID_STEP * (float(DETOUR_GRID_HALF) - 0.5);
	if (fGoalAlong > fMaxAlong)fGoalAlong = fMaxAlong;

	// Fresh scratch grid, the bot in the middle.
	for (int i = 0; i < DETOUR_CELLS; i++)
	{
		g_iDetour_Cell[i] = 0;
		g_iDetour_List[i] = 0;
		g_iDetour_Parent[i] = -1;
		g_fDetour_G[i] = 0.0;
		g_fDetour_Z[i] = 0.0;
	}

	int iStart = (DETOUR_GRID_HALF * DETOUR_DIM) + DETOUR_GRID_HALF;
	g_iDetour_Cell[iStart] = 1;
	g_fDetour_Z[iStart] = fOrigin[2];
	g_iDetour_List[iStart] = 1;

	// A*: cost = walked distance, estimate = how far along the heading is still missing to get past the hazard.
	int iGoal = -1, iExpanded = 0;
	float fCur[3], fNeighbour[3], fScore, fBestScore, fNewCost;

	while (iExpanded < DETOUR_MAX_EXPAND)
	{
		int iCurrent = -1;

		for (int c = 0; c < DETOUR_CELLS; c++)
		{
			if (g_iDetour_List[c] != 1)
				continue;

			DetourCellPos(c, fOrigin, fCur);
			fScore = g_fDetour_G[c] + DetourRemaining(fCur, fOrigin, fWant, fGoalAlong);
			if (iCurrent == -1 || fScore < fBestScore)
			{
				iCurrent = c;
				fBestScore = fScore;
			}
		}

		if (iCurrent == -1)
			break;

		g_iDetour_List[iCurrent] = 2;
		iExpanded++;

		DetourCellPos(iCurrent, fOrigin, fCur);
		if (DetourRemaining(fCur, fOrigin, fWant, fGoalAlong) <= 0.0)
		{
			iGoal = iCurrent;
			break;
		}

		int iCellX = iCurrent / DETOUR_DIM;
		int iCellY = iCurrent % DETOUR_DIM;

		for (int iDX = -1; iDX <= 1; iDX++)
		{
			for (int iDY = -1; iDY <= 1; iDY++)
			{
				if (iDX == 0 && iDY == 0)
					continue;

				int iNX = iCellX + iDX;
				int iNY = iCellY + iDY;
				if (iNX < 0 || iNX >= DETOUR_DIM || iNY < 0 || iNY >= DETOUR_DIM)
					continue;

				int iNeighbour = (iNX * DETOUR_DIM) + iNY;
				if (g_iDetour_List[iNeighbour] == 2 || !DetourCellUsable(iNeighbour, fOrigin, fWant))
					continue;

				DetourCellPos(iNeighbour, fOrigin, fNeighbour);
				fNewCost = g_fDetour_G[iCurrent] + GetVectorDistance(fCur, fNeighbour);
				if (g_iDetour_List[iNeighbour] == 1 && fNewCost >= g_fDetour_G[iNeighbour])
					continue;

				// The expensive part (a trace) last.
				if (FloatAbs(fCur[2] - fNeighbour[2]) > DETOUR_MAX_STEP_Z || !DetourSegmentSafe(fCur, fNeighbour))
					continue;

				g_fDetour_G[iNeighbour] = fNewCost;
				g_iDetour_Parent[iNeighbour] = iCurrent;
				g_iDetour_List[iNeighbour] = 1;
			}
		}
	}

	if (iGoal == -1)
	{
		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N: no way round the hazard (%d cells searched).", iClient, iExpanded);
		return false;
	}

	// Cells from the bot to the goal.
	int iChain[DETOUR_CELLS];
	int iLength = 0;
	for (int c = iGoal; c != -1 && iLength < DETOUR_CELLS; c = g_iDetour_Parent[c])
		iChain[iLength++] = c;

	float fPath[DETOUR_CELLS][3];
	for (int k = 0; k < iLength; k++)
		DetourCellPos(iChain[iLength - 1 - k], fOrigin, fPath[k]);

	// Smooth it: join cells a few steps apart wherever the straight line between them is just as safe.
	float fRoute[DETOUR_MAX_WAYPOINTS][3];
	int iRoute = 0, iFrom = 0;

	while (iFrom < iLength - 1)
	{
		if (iRoute >= DETOUR_MAX_WAYPOINTS)
		{
			if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N: the way round needs too many turns, not taking it.", iClient);
			return false;
		}

		int iNext = iFrom + 1;
		int iFarthest = iFrom + DETOUR_PULL_CELLS;
		if (iFarthest > iLength - 1)iFarthest = iLength - 1;

		for (int j = iFarthest; j > iFrom + 1; j--)
		{
			if (FloatAbs(fPath[j][2] - fPath[iFrom][2]) > DETOUR_MAX_STEP_Z)
				continue;

			if (DetourSegmentSafe(fPath[iFrom], fPath[j]))
			{
				iNext = j;
				break;
			}
		}

		CopyVector(fPath[iNext], fRoute[iRoute]);
		iRoute++;
		iFrom = iNext;
	}

	if (iRoute == 0)
		return false;

	float fTotal = GetVectorDistance(fOrigin, fRoute[0]);
	for (int r = 0; r < iRoute; r++)
	{
		CopyVector(fRoute[r], g_fBot_Route[iClient][r]);
		if (r > 0)fTotal += GetVectorDistance(fRoute[r - 1], fRoute[r]);
	}

	g_iBot_RouteLen[iClient] = iRoute;
	g_iBot_RouteIdx[iClient] = 0;

	SetBotMovePosition(iClient, g_fBot_Route[iClient][0], STATE_DETOUR, 2.0);
	g_fBot_StateExpire[iClient] = GetGameTime() + (fTotal / 150.0) + 2.0;	// the whole route, not just the first leg

	if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N found a way round the hazard: %d waypoints, %.0f units (%d cells searched).", iClient, iRoute, fTotal, iExpanded);
	return true;
}

// Where a grid cell is on the ground. (The height is only known once the cell has been looked at.)
void DetourCellPos(int iCell, const float fOrigin[3], float fResult[3])
{
	fResult[0] = fOrigin[0] + (float((iCell / DETOUR_DIM) - DETOUR_GRID_HALF) * DETOUR_GRID_STEP);
	fResult[1] = fOrigin[1] + (float((iCell % DETOUR_DIM) - DETOUR_GRID_HALF) * DETOUR_GRID_STEP);
	fResult[2] = g_fDetour_Z[iCell];
}

// How much further along the wanted heading a spot still has to get to count as past the hazard (0 = it is).
float DetourRemaining(const float fPos[3], const float fOrigin[3], const float fWant[3], float fGoalAlong)
{
	float fAlong = ((fPos[0] - fOrigin[0]) * fWant[0]) + ((fPos[1] - fOrigin[1]) * fWant[1]);
	float fLeft = (fGoalAlong - (DETOUR_GRID_STEP * 0.5)) - fAlong;
	return (fLeft > 0.0 ? fLeft : 0.0);
}

// Looks at a cell once: solid ground at about the bot's level, on the nav mesh, outside every hazard, and not
// way off to the side of or behind the bot.
bool DetourCellUsable(int iCell, const float fOrigin[3], const float fWant[3])
{
	if (g_iDetour_Cell[iCell] != 0)
		return (g_iDetour_Cell[iCell] == 1);

	g_iDetour_Cell[iCell] = 2;

	float fPos[3];
	DetourCellPos(iCell, fOrigin, fPos);
	fPos[2] = fOrigin[2];

	float fDX = fPos[0] - fOrigin[0], fDY = fPos[1] - fOrigin[1];
	float fAlong = (fDX * fWant[0]) + (fDY * fWant[1]);
	float fLateral = FloatAbs((fDX * fWant[1]) - (fDY * fWant[0]));
	if (fLateral > DETOUR_LATERAL_LIMIT || fAlong < -(DETOUR_GRID_STEP * 2.0))
		return false;

	if (!SnapPositionToGround(fPos) || FloatAbs(fPos[2] - fOrigin[2]) > DETOUR_MAX_RISE)
		return false;

	if (IsPositionDangerous(fPos, DETOUR_EDGE_MARGIN) || !IsPositionOnNavMesh(fPos))
		return false;

	g_fDetour_Z[iCell] = fPos[2];
	g_iDetour_Cell[iCell] = 1;
	return true;
}

// A straight stretch of the route: clear of hazards (with a margin) the whole way, and a player-sized hull can
// walk it without hitting a wall. The hull starts above step height, so stairs and kerbs don't count as walls.
bool DetourSegmentSafe(const float fA[3], const float fB[3])
{
	float fLength = GetVectorDistance(fA, fB);
	int iSamples = RoundToCeil(fLength / DETOUR_SAMPLE_GAP);
	float fPoint[3], fT;

	for (int i = 1; i <= iSamples; i++)
	{
		fT = float(i) / float(iSamples);
		fPoint[0] = fA[0] + ((fB[0] - fA[0]) * fT);
		fPoint[1] = fA[1] + ((fB[1] - fA[1]) * fT);
		fPoint[2] = fA[2] + ((fB[2] - fA[2]) * fT);

		if (IsPositionDangerous(fPoint, DETOUR_EDGE_MARGIN))
			return false;
	}

	float fMins[3] = {-14.0, -14.0, 18.0};
	float fMaxs[3] = {14.0, 14.0, 60.0};

	Handle hTrace = TR_TraceHullFilterEx(fA, fB, fMins, fMaxs, MASK_PLAYERSOLID, TraceFilter_WorldAndDoors, -1);
	bool bClear = (TR_GetFraction(hTrace) >= 1.0 && !TR_StartSolid(hTrace));
	delete hTrace;

	return bClear;
}

float DetourFlatDistance(const float fA[3], const float fB[3])
{
	float fDX = fA[0] - fB[0], fDY = fA[1] - fB[1];
	return SquareRoot((fDX * fDX) + (fDY * fDY));
}

/*============ PROJECTILE DODGE ======================================================================*/
// Tank rocks and the cars/dumpsters a tank sends flying are lanes just like a charge: a moving object with a
// direction, a width and a time of arrival. Bots standing in that lane get the same steered sidestep the
// charger dodge uses (OnPlayerRunCmd does the steering). Velocity is derived from how far the object moved since
// the previous sample, which works the same for a rock (projectile) and a hittable (physics prop) without
// relying on either one's physics netprops.

void ProcessProjectileThreats()
{
	if ((g_iCvar_Proj_Flags & PROJ_FLAG_ROCK) != 0)
	{
		int iRock = INVALID_ENT_REFERENCE;
		while ((iRock = FindEntityByClassname(iRock, "tank_rock")) != INVALID_ENT_REFERENCE)
			SampleProjectile(iRock, true);
	}

	// Only a tank sends hittables flying at anyone, and they're slower than a rock: a coarser look will do.
	if ((g_iCvar_Proj_Flags & PROJ_FLAG_HITTABLE) != 0)
	{
		float fNow = GetGameTime();
		if (fNow >= g_fNextHittableScan && IsAnyTankAlive())
		{
			g_fNextHittableScan = fNow + PROJ_HITTABLE_INTERVAL;
			SampleHittables("prop_physics");
			SampleHittables("prop_car_alarm");
		}
	}
}

void SampleHittables(const char[] sClassname)
{
	int iEntity = INVALID_ENT_REFERENCE;
	while ((iEntity = FindEntityByClassname(iEntity, sClassname)) != INVALID_ENT_REFERENCE)
		SampleProjectile(iEntity, false);
}

// Records where the object is, derives its velocity from the previous sample and, if it's moving fast
// enough to matter, checks which bots are in its way.
void SampleProjectile(int iEntity, bool bRock)
{
	if (iEntity <= 0 || iEntity >= MAX_TRACKED_ENTITIES)
		return;

	float fPos[3];
	if (!GetEntityPosition(iEntity, fPos))
		return;

	float fNow = GetGameTime();
	int iRef = EntIndexToEntRef(iEntity);
	if (g_iTrack_Ref[iEntity] != iRef)g_fTrack_VelTime[iEntity] = 0.0;	// a different entity now: forget the old velocity

	float fVel[3];
	bool bHaveVel = false;

	if (g_iTrack_Ref[iEntity] == iRef)
	{
		float fDt = fNow - g_fTrack_Time[iEntity];

		// Sampled twice in the same tick: keep the older sample.
		if (fDt < PROJ_MIN_SAMPLE_DT)
			return;

		if (fDt <= PROJ_MAX_SAMPLE_DT)
		{
			for (int i = 0; i < 3; i++)fVel[i] = (fPos[i] - g_fTrack_Pos[iEntity][i]) / fDt;
			bHaveVel = true;
		}
	}

	g_iTrack_Ref[iEntity] = iRef;
	CopyVector(fPos, g_fTrack_Pos[iEntity]);
	g_fTrack_Time[iEntity] = fNow;

	if (!bHaveVel)
		return;

	float fSpeed = GetVectorLength(fVel);
	if (fSpeed < (bRock ? PROJ_ROCK_MIN_SPEED : PROJ_HITTABLE_MIN_SPEED) || fSpeed > PROJ_MAX_SPEED)
		return;

	// How fast it is really accelerating up/down, from the change in its vertical velocity since the last sample.
	// Not sv_gravity: a rock turned out to fly nearly straight, and servers and mods change this kind of thing.
	float fAz = 0.0;
	bool bHaveAz = false;
	if (g_fTrack_VelTime[iEntity] > 0.0)
	{
		float fVelDt = fNow - g_fTrack_VelTime[iEntity];
		if (fVelDt >= PROJ_MIN_SAMPLE_DT && fVelDt <= PROJ_MAX_SAMPLE_DT)
		{
			fAz = (fVel[2] - g_fTrack_VelZ[iEntity]) / fVelDt;
			bHaveAz = (fAz <= 100.0 && fAz >= -1600.0);     // anything else is a bounce or a teleport, not flight
		}
	}
	g_fTrack_VelZ[iEntity] = fVel[2];
	g_fTrack_VelTime[iEntity] = fNow;

	float fHalfWidth = g_fCvar_RockRadius;
	if (bRock)
	{
		// Still in the tank's hands: the swing alone is fast enough to look like a throw.
		if (HasEntProp(iEntity, Prop_Data, "m_pParent") && GetEntPropEnt(iEntity, Prop_Data, "m_pParent") > 0)
			return;
	}
	else
	{
		fHalfWidth = GetHittableHalfSize(iEntity);
		if (fHalfWidth <= 0.0)
			return;     // too small to be worth running from
	}

	if (g_bCvar_DebugProj && g_iTrack_LogRef[iEntity] != iRef)
	{
		g_iTrack_LogRef[iEntity] = iRef;
		PrintToServer("[SBAvoid/proj] %s in flight: %.0f units/s (%.0f along the ground), lane half-width %.0f.", (bRock ? "tank rock" : "flying hittable"), fSpeed, SquareRoot((fVel[0] * fVel[0]) + (fVel[1] * fVel[1])), fHalfWidth);
	}

	DodgeAroundProjectile(iEntity, bRock, fPos, fVel, fHalfWidth, bHaveAz, fAz);
}

// Half of the biggest dimension of the prop (it tumbles, so any side can end up facing the bot).
// 0.0 = too small to bother with.
float GetHittableHalfSize(int iEntity)
{
	if (!HasEntProp(iEntity, Prop_Send, "m_vecMins") || !HasEntProp(iEntity, Prop_Send, "m_vecMaxs"))
		return PROJ_HITTABLE_DEFAULT_HALF;

	float fMins[3], fMaxs[3];
	GetEntPropVector(iEntity, Prop_Send, "m_vecMins", fMins);
	GetEntPropVector(iEntity, Prop_Send, "m_vecMaxs", fMaxs);

	float fBiggest = 0.0, fSize;
	for (int i = 0; i < 3; i++)
	{
		fSize = fMaxs[i] - fMins[i];
		if (fSize > fBiggest)fBiggest = fSize;
	}

	if (fBiggest < PROJ_HITTABLE_MIN_SIZE)
		return 0.0;

	float fHalf = fBiggest * 0.5;
	return (fHalf > PROJ_HITTABLE_MAX_HALF ? PROJ_HITTABLE_MAX_HALF : fHalf);
}

bool IsAnyTankAlive()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsSpecialInfectedAlive(i) && L4D2_GetPlayerZombieClass(i) == L4D2ZombieClass_Tank)
			return true;
	}
	return false;
}

void ResetProjectileTracking()
{
	for (int i = 0; i < MAX_TRACKED_ENTITIES; i++)
	{
		g_iTrack_Ref[i] = 0;
		g_iTrack_LogRef[i] = 0;
		g_fTrack_VelTime[i] = 0.0;
	}
	g_fNextHittableScan = 0.0;
}

void DodgeAroundProjectile(int iProjectile, bool bRock, const float fPos[3], const float fVel[3], float fHalfWidth, bool bHaveAz, float fAz)
{
	float fDir[3];
	fDir[0] = fVel[0]; fDir[1] = fVel[1]; fDir[2] = 0.0;

	float fHSpeed = GetVectorLength(fDir);
	if (fHSpeed < PROJ_MIN_HSPEED)
		return;

	ScaleVector(fDir, 1.0 / fHSpeed);

	float fRight[3];
	fRight[0] = fDir[1]; fRight[1] = -fDir[0]; fRight[2] = 0.0;

	float fAlong, fEta, fLateral, fReach, fCenter, fWindow, fZStraight, fZFalling, fZShown;
	bool bInHeight, bMiss;

	// A tank rock also counts for a bot it is going to miss (beside its path, or over/under it): see
	// l4d2_sbavoid_rock_always. Hittables don't, they are slow and everyone can see where they go.
	bool bAlways = (bRock && g_bCvar_Rock_Always);

	char sWhat[24];
	strcopy(sWhat, sizeof(sWhat), (bRock ? "tank rock" : "flying hittable"));

	for (int i = 1; i <= MaxClients; i++)
	{
		// A charger dodge is already handling this bot, and it outranks us.
		if (!IsBotControllable(i) || L4D_IsPlayerIncapacitated(i) || g_iBot_State[i] == STATE_DODGE)
			continue;

		GetClientAbsOrigin(i, g_fBot_Origin[i]);

		// Already running for cover from the tank's throw (see ProcessThrowCover): stay committed for as long as
		// the rock is in the air, instead of re-planning from scratch with a rock that's now visible.
		if (g_iBot_State[i] == STATE_PROJ_DODGE && g_bBot_ProjCover[i] && g_iBot_RetreatTarget[i] > 0 && g_iBot_RetreatTarget[i] <= MaxClients)
		{
			if (g_fBot_StateExpire[i] < GetGameTime() + 1.0)
				g_fBot_StateExpire[i] = GetGameTime() + 1.0;

			continue;
		}

		// In front of it, and arriving in a time that can still be acted on.
		fAlong = GetChargeOffset(g_fBot_Origin[i], fPos, fDir);
		if (fAlong <= 0.0 || fAlong > PROJ_MAX_RANGE)
			continue;

		fEta = fAlong / fHSpeed;
		if (fEta < PROJ_MIN_ETA || fEta > PROJ_MAX_ETA)
		{
			LogProj(i, 0, 0.5, "ignores the %s: %.0f units ahead of it, arrives in %.2fs (it acts between %.2fs and %.1fs).", sWhat, fAlong, fEta, PROJ_MIN_ETA, PROJ_MAX_ETA);
			continue;
		}

		// Inside its path sideways?
		// With bAlways a bot beside the path (up to l4d2_sbavoid_rock_always_range past its edge) is still counted,
		// as one the rock is going to miss.
		fLateral = FloatAbs(GetChargeOffset(g_fBot_Origin[i], fPos, fRight));
		fReach = fHalfWidth + PROJ_BOT_RADIUS;
		bMiss = false;

		if (fLateral > fReach)
		{
			if (!bAlways || fLateral > fReach + g_fCvar_Rock_AlwaysRange)
			{
				LogProj(i, 0, 0.5, "is not in the way of the %s: %.0f units off its path, it reaches %.0f.", sWhat, fLateral, fReach);
				continue;
			}

			bMiss = true;
		}

		// ...and at the right height when it gets there?
		fCenter = g_fBot_Origin[i][2] + 36.0;
		fWindow = 36.0 + fHalfWidth + PROJ_HEIGHT_SLACK;
		fZStraight = fPos[2] + (fVel[2] * fEta);
		fZFalling = fZStraight - (0.5 * g_fCvar_ServerGravity * fEta * fEta);

		if (bRock && bHaveAz)
		{
			// We've watched this rock for a few samples: use the arc it is actually flying.
			fZShown = fZStraight + (0.5 * fAz * fEta * fEta);
			bInHeight = (FloatAbs(fZShown - fCenter) <= fWindow);
		}
		else
		{
			// Nobody knows yet what pulls on it (a hittable might be sliding along the floor, a rock was found
			// to fly almost straight), so count the bot as in the way if either a straight or a falling path hits.
			bInHeight = (FloatAbs(fZStraight - fCenter) <= fWindow || FloatAbs(fZFalling - fCenter) <= fWindow);
			fZShown = fZStraight;
		}

		if (!bInHeight)
		{
			if (!bAlways)
			{
				LogProj(i, 0, 0.5, "is not in the way of the %s: it passes at height %.0f (%s), the bot's chest is at %.0f (window +/-%.0f).", sWhat, fZShown, (bRock && bHaveAz ? "measured arc" : "straight line"), fCenter, fWindow);
				continue;
			}

			bMiss = true;	// in its path, but it flies over or under the bot
		}

		// A wall in between and it never gets there.
		if (IsProjectilePathBlocked(fPos, g_fBot_Origin[i]))
		{
			LogProj(i, 0, 0.5, "is not in the way of the %s: a wall is between them.", sWhat);
			continue;
		}

		if (bMiss)
		{
			// Nothing about this needs the bot to move, so it does not get to take a bot away from something that
			// does: only a free bot (or one already stepping aside for this rock) goes, and not in the middle of a revive.
			if ((g_iBot_State[i] != STATE_NONE && g_iBot_State[i] != STATE_PROJ_DODGE) || IsBotReviving(i))
				continue;

			LogProj(i, 1, 1.0, "would be missed by a %s (%.0f units off its path, it reaches %.0f) and sidesteps anyway, it arrives in %.2fs.", sWhat, fLateral, fReach, fEta);
		}
		else
			LogProj(i, 1, 1.0, "is in the way of a %s: %.0f units off its path, it arrives in %.2fs.", sWhat, fLateral, fEta);

		if (!TryDodgeProjectile(i, iProjectile, bRock, fPos, fDir, fRight, fHalfWidth, fHSpeed, fEta, bMiss))
		{
			if (bMiss)
				LogProj(i, 2, 1.0, "has no room to step away from the %s (it would miss anyway), staying put.", sWhat);
			else
				LogProj(i, 2, 1.0, "found NO way to dodge the %s: no sidestep, no cover, no room to strafe.", sWhat);
		}
	}
}

// Mid-revive (the game names who). Used to keep a dodge that isn't needed from interrupting one.
bool IsBotReviving(int iBot)
{
	if (!HasEntProp(iBot, Prop_Send, "m_reviveTarget"))
		return false;

	return IsValidClient(GetEntPropEnt(iBot, Prop_Send, "m_reviveTarget"));
}

// The sidestep above only tries straight lateral spots, which is nothing in a corridor with walls on both sides.
// When it comes up empty, look for any spot the bot can still walk to in time that is out of the projectile's way:
// either well off its path (a side passage, the next room) or with the world between the spot and the path
// (behind a corner, a wall, a pillar). The bot's own pathing takes it there, so unlike the steered sidestep it can
// go round corners. Nearest spot wins, because time is what's short.
bool TryTakeProjectileCover(int iBot, int iProjectile, bool bRock, const float fProjPos[3], const float fDir[3], const float fRight[3], float fHalfWidth, float fHSpeed, float fEta, float fNeeded)
{
	if (g_fCvar_Proj_Cover <= 0.0)
		return false;

	// How far it can get before the thing arrives, and how far we're willing to send it.
	float fReach = (fEta + PROJ_COVER_GRACE) * PROJ_BOT_SPEED;
	if (fReach > g_fCvar_Proj_Cover)fReach = g_fCvar_Proj_Cover;
	if (fReach < PROJ_COVER_MIN_DIST)
	{
		LogProj(iBot, 3, 1.0, "has no time for cover: it arrives in %.2fs, which is only %.0f units of running (it needs %.0f).", fEta, fReach, PROJ_COVER_MIN_DIST);
		return false;
	}

	// A search that has just come up empty for this very projectile won't find more a few samples later, and this
	// is reached on every sample while a bot that can only take a partial step along a wall keeps re-planning.
	int iRef = EntIndexToEntRef(iProjectile);
	if (g_iBot_CoverFailRef[iBot] == iRef && GetGameTime() < g_fBot_CoverFailUntil[iBot])
		return false;

	float fBestPos[3], fBestPath;
	bool bBestShielded;
	int iStats[COVER_STAT_COUNT];

	if (ScanForCover(iBot, COVER_SCAN_PROJECTILE, fReach, fProjPos, fDir, fRight, fHalfWidth, fHSpeed, fEta, fNeeded, fBestPos, fBestPath, bBestShielded, iStats))
	{
		CommitCoverSpot(iBot, fBestPos, iProjectile, fEta + 0.6);
		if (bRock)StartRockRegroupHold(iBot, iProjectile, 0);

		if (g_bCvar_Debug || g_bCvar_DebugProj)PrintToServer("[SBAvoid] %N has no room to sidestep a %s, running %.0f units for cover (%s), %.1fs until it arrives.", iBot, (bRock ? "tank rock" : "flying hittable"), fBestPath, (bBestShielded ? "behind the world" : "out of its path"), fEta);
		return true;
	}

	g_iBot_CoverFailRef[iBot] = iRef;
	g_fBot_CoverFailUntil[iBot] = GetGameTime() + PROJ_COVER_RETRY;

	LogProj(iBot, 3, 1.0, "found no cover within %.0f units: %d spots tried, %d on usable ground; rejected %d as towards the %s, %d in acid/fire, %d still in its way, %d out of reach in time.", fReach, iStats[COVER_STAT_CHECKED], iStats[COVER_STAT_ONNAV], iStats[COVER_STAT_TOWARD], (bRock ? "rock" : "hittable"), iStats[COVER_STAT_HAZARD], iStats[COVER_STAT_EXPOSED], iStats[COVER_STAT_TOOFAR]);
	return false;
}

/*============ COVER SCAN ============================================================================*/
// Shared by the rock/hittable cover and the tank throw cover: both look for a spot the bot can still walk to in
// time that is out of the way of something. They only differ in two questions:
//
//   COVER_SCAN_PROJECTILE  fSource = where the projectile is, fDir = the way it flies.
//       "towards it" = further along its flight line than the bot is now.
//       "exposed"    = within reach of its path and not shielded from it by the world.
//   COVER_SCAN_THROW       fSource = the tank's eye, fDir = flat direction from the bot to the tank.
//       "towards it" = heading at the tank.
//       "exposed"    = the tank has a clear line to the spot.
//
// fRight, fHalfWidth, fHSpeed, fEta and fNeeded only matter for COVER_SCAN_PROJECTILE.
// Returns true with the spot nearest by walking distance on the first ring that has one. iStats counts why spots
// were rejected (COVER_STAT_*), for the debug line when nothing is found.
bool ScanForCover(int iBot, int iMode, float fReach, const float fSource[3], const float fDir[3], const float fRight[3], float fHalfWidth, float fHSpeed, float fEta, float fNeeded, float fBestPos[3], float &fBestPath, bool &bBestShielded, int iStats[COVER_STAT_COUNT])
{
	// Cover that is also at least SPOT_SI_CLEARANCE away from every living special infected (a second tank, the
	// smoker next to the boomer, the tank that is throwing) is preferred. It is only a preference: if the search
	// finds nothing that way, and it was that rule that ruled spots out, it is run again without it.
	g_iCoverSINum = 0;
	g_iCoverSIRejected = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iBot || !IsSpecialInfectedAlive(i))
			continue;

		GetClientAbsOrigin(i, g_fCoverSIPos[g_iCoverSINum]);
		g_iCoverSINum++;
	}

	bool bFound = ScanForCoverPass(iBot, iMode, fReach, fSource, fDir, fRight, fHalfWidth, fHSpeed, fEta, fNeeded, fBestPos, fBestPath, bBestShielded, iStats);

	if (!bFound && g_iCoverSIRejected > 0)
	{
		g_iCoverSINum = 0;
		bFound = ScanForCoverPass(iBot, iMode, fReach, fSource, fDir, fRight, fHalfWidth, fHSpeed, fEta, fNeeded, fBestPos, fBestPath, bBestShielded, iStats);
	}

	g_iCoverSINum = 0;
	return bFound;
}

// One search (see ScanForCover). Skips spots near the infected in g_fCoverSIPos while g_iCoverSINum > 0, and counts them.
bool ScanForCoverPass(int iBot, int iMode, float fReach, const float fSource[3], const float fDir[3], const float fRight[3], float fHalfWidth, float fHSpeed, float fEta, float fNeeded, float fBestPos[3], float &fBestPath, bool &bBestShielded, int iStats[COVER_STAT_COUNT])
{
	fBestPath = -1.0;
	bBestShielded = false;
	for (int i = 0; i < COVER_STAT_COUNT; i++)iStats[i] = 0;

	float fBotAlong = 0.0, fPathStart[3], fPathEnd[3];
	if (iMode == COVER_SCAN_PROJECTILE)
	{
		fBotAlong = GetChargeOffset(g_fBot_Origin[iBot], fSource, fDir);

		// Where the thing is actually going: its path up to the first wall it hits. A spot is out of its way if it's
		// far enough from THAT, not from the infinite line the path happens to lie on: the part of the line past the
		// wall is no danger to anyone. This is what makes "round the corner" count.
		GetProjectilePath(fSource, fDir, fHSpeed, fEta, g_fBot_Origin[iBot][2] + 36.0, fPathStart, fPathEnd);
	}

	float fCandidate[3], fToSpot[3];
	float fAngle, fRadius, fLateral, fPathDist;
	bool bToward, bShielded;

	for (int iRing = 1; iRing <= PROJ_COVER_RINGS; iRing++)
	{
		fRadius = fReach * float(iRing) / float(PROJ_COVER_RINGS);
		if (fRadius < PROJ_COVER_MIN_DIST)
			continue;

		fBestPath = -1.0;

		for (int iDirection = 0; iDirection < PROJ_COVER_DIRECTIONS; iDirection++)
		{
			fAngle = DegToRad(float(iDirection) * (360.0 / float(PROJ_COVER_DIRECTIONS)));

			fCandidate[0] = g_fBot_Origin[iBot][0] + (Cosine(fAngle) * fRadius);
			fCandidate[1] = g_fBot_Origin[iBot][1] + (Sine(fAngle) * fRadius);
			fCandidate[2] = g_fBot_Origin[iBot][2];

			iStats[COVER_STAT_CHECKED]++;
			if (!SnapPositionToGround(fCandidate) || !IsPositionOnNavMesh(fCandidate))
				continue;

			iStats[COVER_STAT_ONNAV]++;

			// Never towards the thing that's coming.
			if (iMode == COVER_SCAN_PROJECTILE)
				bToward = (GetChargeOffset(fCandidate, fSource, fDir) < fBotAlong - PROJ_COVER_TOWARD_SLACK);
			else
			{
				fToSpot[0] = fCandidate[0] - g_fBot_Origin[iBot][0]; fToSpot[1] = fCandidate[1] - g_fBot_Origin[iBot][1]; fToSpot[2] = 0.0;
				NormalizeVector(fToSpot, fToSpot);
				bToward = (GetVectorDotProduct(fDir, fToSpot) > 0.2);
			}

			if (bToward)
			{
				iStats[COVER_STAT_TOWARD]++;
				continue;
			}

			if (IsPositionDangerous(fCandidate, g_fCvar_Flee_SafeMargin) || SegmentCrossesDanger(g_fBot_Origin[iBot], fCandidate))
			{
				iStats[COVER_STAT_HAZARD]++;
				continue;
			}

			// Too close to another special infected (cheap maths, so before the shield traces and the path distance).
			bool bNearInfected = false;
			for (int s = 0; s < g_iCoverSINum; s++)
			{
				if (GetVectorDistance(fCandidate, g_fCoverSIPos[s], true) < (SPOT_SI_CLEARANCE * SPOT_SI_CLEARANCE))
				{
					bNearInfected = true;
					break;
				}
			}

			if (bNearInfected)
			{
				g_iCoverSIRejected++;
				continue;
			}

			bShielded = false;

			if (iMode == COVER_SCAN_PROJECTILE)
			{
				// Out of its way: far enough from its path, or with the world in between. A spot hugging the path
				// doesn't count as cover however thin the wall, it has to be at least a little way off it.
				fLateral = FloatAbs(GetChargeOffset(fCandidate, fSource, fRight));

				if (DistanceToSegment2D(fCandidate, fPathStart, fPathEnd) < fNeeded - 8.0)
				{
					if (fLateral < fHalfWidth * 0.6 || !IsSpotShieldedFromProjectile(fSource, fDir, fHSpeed, fEta, fCandidate))
					{
						iStats[COVER_STAT_EXPOSED]++;
						continue;
					}

					bShielded = true;
				}
			}
			else if (!IsProjectilePathBlocked(fSource, fCandidate))
			{
				// The point of a throw cover: the tank can't see it.
				iStats[COVER_STAT_EXPOSED]++;
				continue;
			}

			// Last and most expensive: can it walk there in time, the way it actually has to go?
			fPathDist = GetPathDistance(g_fBot_Origin[iBot], fCandidate);
			if (fPathDist < 0.0 || fPathDist > fReach)
			{
				iStats[COVER_STAT_TOOFAR]++;
				continue;
			}

			if (fBestPath < 0.0 || fPathDist < fBestPath)
			{
				CopyVector(fCandidate, fBestPos);
				fBestPath = fPathDist;
				bBestShielded = bShielded;
			}
		}

		if (fBestPath >= 0.0)
			return true;
	}

	return false;
}

// Send the bot to a cover spot found by ScanForCover. iThreat is what the plan is for: the projectile's entity
// index, or the tank's client index for a throw plan (that's how the two are told apart).
void CommitCoverSpot(int iBot, float fSpot[3], int iThreat, float fDuration)
{
	SetBotMovePosition(iBot, fSpot, STATE_PROJ_DODGE, fDuration);
	g_iBot_RetreatTarget[iBot] = iThreat;
	g_fBot_DodgeSide[iBot] = 0.0;
	g_bBot_DodgeHold[iBot] = false;
	g_bBot_ProjCover[iBot] = true;

	// The bot's own pathing, not the steering: that can only go in a straight line.
	g_fBot_NextCommandTime[iBot] = GetGameTime() + REVIVE_HOLD_REFRESH;
	L4D2_CommandABot(iBot, 0, BOT_CMD_MOVE, fSpot);
	g_bBot_Commanded[iBot] = true;
}

// The projectile's path from where it is to the first wall it hits (or far enough past the bot that it makes no
// difference), flattened to the given height.
void GetProjectilePath(const float fProjPos[3], const float fDir[3], float fHSpeed, float fEta, float fHeight, float fStart[3], float fEnd[3])
{
	fStart[0] = fProjPos[0]; fStart[1] = fProjPos[1]; fStart[2] = fHeight;

	float fLength = fHSpeed * (fEta + 2.0);
	fEnd[0] = fStart[0] + (fDir[0] * fLength);
	fEnd[1] = fStart[1] + (fDir[1] * fLength);
	fEnd[2] = fHeight;

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	if (TR_DidHit(hTrace))
		TR_GetEndPosition(fEnd, hTrace);
	delete hTrace;
}

// Distance on the ground plane from a point to the line segment A-B.
float DistanceToSegment2D(const float fPoint[3], const float fA[3], const float fB[3])
{
	float fABx = fB[0] - fA[0], fABy = fB[1] - fA[1];
	float fLengthSqr = (fABx * fABx) + (fABy * fABy);

	float fT = 0.0;
	if (fLengthSqr > 0.001)
	{
		fT = (((fPoint[0] - fA[0]) * fABx) + ((fPoint[1] - fA[1]) * fABy)) / fLengthSqr;
		if (fT < 0.0)fT = 0.0;
		else if (fT > 1.0)fT = 1.0;
	}

	float fDx = fPoint[0] - (fA[0] + (fABx * fT));
	float fDy = fPoint[1] - (fA[1] + (fABy * fT));
	return SquareRoot((fDx * fDx) + (fDy * fDy));
}

// Verbose tracing for the projectile dodge (l4d2_sbavoid_debug_projectiles). Every kind of message has its own
// cooldown per bot, so a rock in flight doesn't print ten lines a second.
void LogProj(int iBot, int iKind, float fCooldown, const char[] sFormat, any ...)
{
	if (!g_bCvar_DebugProj)
		return;

	float fNow = GetGameTime();
	if (fNow < g_fBot_ProjLogTime[iBot][iKind])
		return;

	g_fBot_ProjLogTime[iBot][iKind] = fNow + fCooldown;

	char sMessage[320];
	VFormat(sMessage, sizeof(sMessage), sFormat, 5);
	PrintToServer("[SBAvoid/proj] %N %s", iBot, sMessage);
}

// True if the world blocks the view between the spot and the projectile's whole remaining path, so it can't
// reach the spot directly. The path is followed up to the first wall it hits (past that the thing is gone).
bool IsSpotShieldedFromProjectile(const float fProjPos[3], const float fDir[3], float fHSpeed, float fEta, const float fSpot[3])
{
	// Worst case: it comes down its path at chest height.
	float fChest = fSpot[2] + 36.0;

	float fTarget[3];
	fTarget[0] = fSpot[0]; fTarget[1] = fSpot[1]; fTarget[2] = fChest;

	// From where it is now to half a second past the bot, or the first wall it hits.
	float fLength = fHSpeed * (fEta + 0.5);
	float fStart[3], fEnd[3];
	fStart[0] = fProjPos[0]; fStart[1] = fProjPos[1]; fStart[2] = fChest;
	fEnd[0] = fProjPos[0] + (fDir[0] * fLength); fEnd[1] = fProjPos[1] + (fDir[1] * fLength); fEnd[2] = fChest;

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	float fReached = TR_GetFraction(hTrace);
	delete hTrace;

	float fPoint[3], fT, fSeen;
	int iConclusive = 0;
	bool bInsideWorld;

	for (int i = 0; i <= PROJ_COVER_SAMPLES; i++)
	{
		fT = fReached * float(i) / float(PROJ_COVER_SAMPLES);
		fPoint[0] = fStart[0] + ((fEnd[0] - fStart[0]) * fT);
		fPoint[1] = fStart[1] + ((fEnd[1] - fStart[1]) * fT);
		fPoint[2] = (i == 0 ? fProjPos[2] : fChest);

		hTrace = TR_TraceRayFilterEx(fPoint, fTarget, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
		bInsideWorld = TR_StartSolid(hTrace);
		fSeen = TR_GetFraction(hTrace);
		delete hTrace;

		// A sample point inside a wall tells us nothing (the thing can't be there).
		if (bInsideWorld)
			continue;

		iConclusive++;
		if (fSeen >= 1.0)
			return false;       // clear line from somewhere on its path: not cover
	}

	return (iConclusive > 0);
}

// GetFeatureStatus is a string lookup and GetPathDistance runs once per candidate spot, so ask once and remember.
// Left4DHooks loading or unloading while the server runs changes the answer, hence the library callbacks below.
static int g_iHasTravelDistance = -1;	// -1 = not asked yet

bool HasTravelDistanceNative()
{
	if (g_iHasTravelDistance == -1)
		g_iHasTravelDistance = (GetFeatureStatus(FeatureType_Native, "L4D2_NavAreaTravelDistance") == FeatureStatus_Available ? 1 : 0);

	return (g_iHasTravelDistance == 1);
}

public void OnLibraryAdded(const char[] sName)
{
	if (StrEqual(sName, "left4dhooks"))
		g_iHasTravelDistance = -1;
}

public void OnLibraryRemoved(const char[] sName)
{
	if (StrEqual(sName, "left4dhooks"))
		g_iHasTravelDistance = -1;
}

// How far the bot really has to walk, along the nav mesh. -1.0 = no path. Left4DHooks builds without the native
// get a straight-line guess instead.
float GetPathDistance(const float fFrom[3], const float fTo[3])
{
	float fStraight = GetVectorDistance(fFrom, fTo);

	if (!HasTravelDistanceNative())
		return fStraight * 1.4;

	float fStart[3], fEnd[3];
	CopyVector(fFrom, fStart);
	CopyVector(fTo, fEnd);

	float fDistance = L4D2_NavAreaTravelDistance(fStart, fEnd, false);
	if (fDistance < 0.0)
		return -1.0;

	// 0.0 = both ends are in the same nav area.
	return (fDistance < fStraight ? fStraight : fDistance);
}

/*---- cover from the throw itself ----*/
// The rock only exists for the last ~0.7 seconds before it arrives, which in a tight space is not enough to get
// anywhere (that is what the debug log from the Construction Site showed). The tank starts its throw animation well
// before the rock exists, and it throws at its victim. So react to the throw itself, the same idea as the AI
// Improver's "take cover from tank rocks": a bot that is in the line of fire and that the tank can see goes
// somewhere the tank can't see, and the rock hits a wall instead.

public void L4D_OnCThrowActivate_Post(int iAbility)
{
	if (!g_bCvar_Enabled || !IsValidEntity(iAbility))
		return;

	int iTank = GetEntPropEnt(iAbility, Prop_Data, "m_hOwnerEntity");
	if (!IsValidClient(iTank))
		return;

	g_bTank_Throwing[iTank] = true;
	g_fTank_ThrowTime[iTank] = GetGameTime();
}

public void L4D_TankRock_OnRelease_Post(int iTank, int iRock, const float fVecPos[3], const float fVecAng[3], const float fVecVel[3], const float fVecRot[3])
{
	if (!g_bCvar_Enabled || !IsValidClient(iTank))
		return;

	float fNow = GetGameTime();
	float fRockSpeed = SquareRoot((fVecVel[0] * fVecVel[0]) + (fVecVel[1] * fVecVel[1]));

	// Learn how long a throw takes and how fast the rock leaves, instead of trusting my guesses. The first
	// measurement replaces the guess, after that it's a moving average so one odd throw doesn't swing it.
	float fWindup = (g_bTank_Throwing[iTank] ? fNow - g_fTank_ThrowTime[iTank] : -1.0);
	if (fWindup >= 0.1 && fWindup <= THROW_MAX_TIME)
	{
		g_fThrowWindup = (g_iThrowWindupSamples == 0 ? fWindup : (g_fThrowWindup * 0.7) + (fWindup * 0.3));
		g_iThrowWindupSamples++;
	}
	if (fRockSpeed >= 300.0 && fRockSpeed <= PROJ_MAX_SPEED)
	{
		g_fThrowRockSpeed = (g_iThrowSpeedSamples == 0 ? fRockSpeed : (g_fThrowRockSpeed * 0.7) + (fRockSpeed * 0.3));
		g_iThrowSpeedSamples++;
	}

	if (g_bCvar_DebugProj)PrintToServer("[SBAvoid/proj] tank %N released a rock %.2fs after starting the throw (average now %.2fs), leaving at %.0f units/s along the ground (average now %.0f).", iTank, fWindup, g_fThrowWindup, fRockSpeed, g_fThrowRockSpeed);

	// Bots that hid from this throw now have a rock to wait for. (Before the throwing flag is cleared: that flag
	// is what keeps their hold alive until the rock exists.)
	if (iRock > 0 && IsValidEntity(iRock))
	{
		int iRockRef = EntIndexToEntRef(iRock);
		for (int i = 1; i <= MaxClients; i++)
		{
			if (g_iBot_RockHoldTank[i] == iTank && g_iBot_RockHoldRef[i] == 0)
			{
				g_iBot_RockHoldRef[i] = iRockRef;
				g_iBot_RockHoldTank[i] = 0;
			}
		}
	}

	g_bTank_Throwing[iTank] = false;

	if ((g_iCvar_Proj_Flags & PROJ_FLAG_ROCK) == 0 || iRock <= 0 || iRock >= MAX_TRACKED_ENTITIES || fRockSpeed < PROJ_ROCK_MIN_SPEED)
		return;

	// Now its real direction is known. Bots that hid from this throw although the rock isn't coming near them
	// go back to what they were doing...
	ReleaseBystanders(iTank, fVecPos, fVecVel);

	// ...and the sampling in SampleProjectile gets a head start: it knows where the rock began and how it was
	// moving, so the first sample 0.1s from now already gives a velocity.
	int iRef = EntIndexToEntRef(iRock);
	g_iTrack_Ref[iRock] = iRef;
	CopyVector(fVecPos, g_fTrack_Pos[iRock]);
	g_fTrack_Time[iRock] = fNow;
	g_fTrack_VelTime[iRock] = 0.0;	// the arc needs two MEASURED velocities: one against the launch velocity comes out at half its size
	g_iTrack_LogRef[iRock] = iRef;      // this release has already had its debug line

	// Bots in its way don't wait for that sample: they react right now, with the exact launch velocity.
	DodgeAroundProjectile(iRock, true, fVecPos, fVecVel, g_fCvar_RockRadius, false, 0.0);
}

// Who an infected is going for: the game decides this, we just keep track of it.
public Action L4D2_OnChooseVictim(int iInfected, int &iTarget)
{
	if (iInfected > 0 && iInfected <= MaxClients)g_iInfected_Victim[iInfected] = iTarget;
	return Plugin_Continue;
}

// A throw plan is made from guesses (who the tank is after, which way it faces). When the rock leaves its real
// path is known: a bot that is running for cover but nowhere near that path stops hiding.
void ReleaseBystanders(int iTank, const float fRockPos[3], const float fRockVel[3])
{
	float fDir[3];
	fDir[0] = fRockVel[0]; fDir[1] = fRockVel[1]; fDir[2] = 0.0;

	float fHSpeed = GetVectorLength(fDir);
	if (fHSpeed < PROJ_MIN_HSPEED)
		return;

	ScaleVector(fDir, 1.0 / fHSpeed);

	float fRight[3];
	fRight[0] = fDir[1]; fRight[1] = -fDir[0]; fRight[2] = 0.0;

	float fLane = g_fCvar_RockRadius + PROJ_BOT_RADIUS + THROW_RELEASE_SLACK;
	float fAlong, fLateral;

	for (int i = 1; i <= MaxClients; i++)
	{
		// Hiding from this tank's throw, or stepping out of its line of fire (a projectile plan has the rock's
		// entity index here, never a client index).
		if (g_iBot_State[i] != STATE_PROJ_DODGE || g_iBot_RetreatTarget[i] != iTank)
			continue;

		GetClientAbsOrigin(i, g_fBot_Origin[i]);

		fAlong = GetChargeOffset(g_fBot_Origin[i], fRockPos, fDir);
		fLateral = FloatAbs(GetChargeOffset(g_fBot_Origin[i], fRockPos, fRight));

		// Might still be in its way: keep running.
		if (fAlong > 0.0 && fLateral <= fLane)
			continue;

		if (g_bCvar_DebugProj)PrintToServer("[SBAvoid/proj] %N moved out of the way of tank %N's throw for nothing: the rock is flying %.0f units to the side of it (lane %.0f). Back to what it was doing.", i, iTank, fLateral, fLane);

		ReleaseBotCommand(i);
	}
}

// One line per bot and throw (and another if the decision changes as the tank turns), saying why the bot
// was or wasn't picked to take cover. l4d2_sbavoid_debug_projectiles only.
void LogThrowDecision(int iBot, int iTank, int iCode, const char[] sFormat, any ...)
{
	if (!g_bCvar_DebugProj)
		return;

	if (g_fBot_ThrowLogFor[iBot] == g_fTank_ThrowTime[iTank] && g_iBot_ThrowReason[iBot] == iCode)
		return;

	g_fBot_ThrowLogFor[iBot] = g_fTank_ThrowTime[iTank];
	g_iBot_ThrowReason[iBot] = iCode;

	char sMessage[320];
	VFormat(sMessage, sizeof(sMessage), sFormat, 5);
	PrintToServer("[SBAvoid/proj] %N, tank %N's throw: %s", iBot, iTank, sMessage);
}

void ProcessThrowCover()
{
	if (!g_bCvar_Throw_Cover || g_fCvar_Proj_Cover <= 0.0 || (g_iCvar_Proj_Flags & PROJ_FLAG_ROCK) == 0)
		return;

	float fNow = GetGameTime();
	float fEye[3], fAngles[3], fDir[3], fRight[3], fVictimPos[3];
	float fDistance, fAlong, fLateral, fVictimDist;
	float fLane = g_fCvar_RockRadius + PROJ_BOT_RADIUS + THROW_LANE_SLACK;
	char sVictim[MAX_NAME_LENGTH];
	int iWhy;

	for (int iTank = 1; iTank <= MaxClients; iTank++)
	{
		if (!g_bTank_Throwing[iTank])
			continue;

		// The release hook normally clears this; the timeout is for a throw that gets interrupted.
		if (fNow - g_fTank_ThrowTime[iTank] > THROW_MAX_TIME || !IsSpecialInfectedAlive(iTank))
		{
			g_bTank_Throwing[iTank] = false;
			continue;
		}

		GetClientEyePosition(iTank, fEye);
		GetClientEyeAngles(iTank, fAngles);

		// The lane in front of it, the way it's facing right now (it turns towards its target as it winds up,
		// so this is re-checked every tick until a bot has been picked).
		fDir[0] = Cosine(DegToRad(fAngles[1])); fDir[1] = Sine(DegToRad(fAngles[1])); fDir[2] = 0.0;
		fRight[0] = fDir[1]; fRight[1] = -fDir[0]; fRight[2] = 0.0;

		// Who the game says it's after. That isn't always who the rock ends up going at, hence the lane too.
		int iVictim = g_iInfected_Victim[iTank];
		bool bKnownVictim = (IsValidClient(iVictim) && GetClientTeam(iVictim) == 2 && IsPlayerAlive(iVictim));
		if (bKnownVictim)
		{
			GetClientAbsOrigin(iVictim, fVictimPos);
			GetClientName(iVictim, sVictim, sizeof(sVictim));
		}
		else strcopy(sVictim, sizeof(sVictim), "nobody known");

		// The line the rock will most likely fly along, for a step out of it (TryThrowSidestep): from the tank to
		// who it is after, which is where its facing ends up as it turns. Its current facing when it has no victim.
		float fAxis[3];
		fAxis[0] = fDir[0]; fAxis[1] = fDir[1]; fAxis[2] = 0.0;
		if (bKnownVictim)
		{
			float fToVictim[3];
			fToVictim[0] = fVictimPos[0] - fEye[0]; fToVictim[1] = fVictimPos[1] - fEye[1]; fToVictim[2] = 0.0;
			if (GetVectorLength(fToVictim) > 128.0)
			{
				NormalizeVector(fToVictim, fAxis);
				fAxis[2] = 0.0;
			}
		}

		for (int i = 1; i <= MaxClients; i++)
		{
			if (!IsBotControllable(i) || L4D_IsPlayerIncapacitated(i) || g_iBot_State[i] == STATE_DODGE)
				continue;

			// One plan per throw.
			if (g_fBot_ThrowPlanFor[i] == g_fTank_ThrowTime[iTank])
				continue;

			GetClientAbsOrigin(i, g_fBot_Origin[i]);

			fDistance = GetVectorDistance(g_fBot_Origin[i], fEye);
			if (fDistance > THROW_RANGE)
			{
				LogThrowDecision(i, iTank, 1, "skipped: %.0f units from the tank, it throws up to %.0f.", fDistance, THROW_RANGE);
				continue;
			}

			fAlong = GetChargeOffset(g_fBot_Origin[i], fEye, fDir);
			fLateral = FloatAbs(GetChargeOffset(g_fBot_Origin[i], fEye, fRight));

			// In the line of fire if: it's who the tank is after, it's close enough to be caught with them, or it
			// is standing in the lane the tank is facing.
			iWhy = 0;
			fVictimDist = (bKnownVictim ? GetVectorDistance(g_fBot_Origin[i], fVictimPos) : -1.0);

			if (bKnownVictim && i == iVictim)
				iWhy = 4;
			else if (bKnownVictim && fVictimDist <= THROW_VICTIM_RADIUS)
				iWhy = 5;
			else if (fAlong > 0.0 && fLateral <= fLane)
				iWhy = 6;

			if (iWhy == 0)
			{
				LogThrowDecision(i, iTank, 2, "skipped: not who it's after (%s, %.0f units away) and %.0f units off the line it's facing (lane %.0f).", sVictim, fVictimDist, fLateral, fLane);
				continue;
			}

			// If the tank can't see it, the rock can't reach it.
			if (IsProjectilePathBlocked(fEye, g_fBot_Origin[i]))
			{
				LogThrowDecision(i, iTank, 3, "skipped: the tank can't see it, so the rock can't reach it.");
				continue;
			}

			switch (iWhy)
			{
				case 4: LogThrowDecision(i, iTank, 4, "picked: it's who the tank is after.");
				case 5: LogThrowDecision(i, iTank, 5, "picked: %.0f units from who the tank is after (%s), close enough to be caught with them.", fVictimDist, sVictim);
				case 6: LogThrowDecision(i, iTank, 6, "picked: standing in the lane the tank is facing (%.0f units off its line).", fLateral);
			}

			g_fBot_ThrowPlanFor[i] = g_fTank_ThrowTime[iTank];
			// Nowhere to hide: a bot that is merely standing in the line of fire gets a head start on the sidestep.
			// Not the victim or the bots next to it: the tank keeps aiming at its target until the rock leaves, so a
			// step taken now would only be followed.
			if (!TryTakeThrowCover(i, iTank, fEye, fNow - g_fTank_ThrowTime[iTank]) && iWhy == 6 && g_bCvar_Throw_Step)
				TryThrowSidestep(i, iTank, fEye, fAxis, fNow - g_fTank_ThrowTime[iTank]);
		}
	}
}

bool TryTakeThrowCover(int iBot, int iTank, const float fEye[3], float fElapsed)
{
	float fDistance = GetVectorDistance(g_fBot_Origin[iBot], fEye);

	// How long until the rock could land on this bot: what's left of the throw animation (using how long
	// throws have actually been taking) plus the flight (using how fast rocks have actually been leaving).
	float fRemaining = g_fThrowWindup - fElapsed;
	if (fRemaining < THROW_MIN_REMAINING)fRemaining = THROW_MIN_REMAINING;

	float fTime = fRemaining + (fDistance / g_fThrowRockSpeed);
	float fReach = fTime * PROJ_BOT_SPEED;
	if (fReach > g_fCvar_Proj_Cover)fReach = g_fCvar_Proj_Cover;
	if (fReach < PROJ_COVER_MIN_DIST)
	{
		LogProj(iBot, 3, 1.0, "has no time to take cover from tank %N's throw: %.2fs left, %.0f units of running (it needs %.0f).", iTank, fTime, fReach, PROJ_COVER_MIN_DIST);
		return false;
	}

	float fToTank[3];
	fToTank[0] = fEye[0] - g_fBot_Origin[iBot][0]; fToTank[1] = fEye[1] - g_fBot_Origin[iBot][1]; fToTank[2] = 0.0;
	NormalizeVector(fToTank, fToTank);

	float fBestPos[3], fBestPath, fNone[3];
	bool bBestShielded;
	int iStats[COVER_STAT_COUNT];

	// A throw has no flight path to dodge, so the lane/width/speed arguments of the projectile scan stay unused.
	if (ScanForCover(iBot, COVER_SCAN_THROW, fReach, fEye, fToTank, fNone, 0.0, 0.0, 0.0, 0.0, fBestPos, fBestPath, bBestShielded, iStats))
	{
		CommitCoverSpot(iBot, fBestPos, iTank, fTime + 0.8);
		StartRockRegroupHold(iBot, 0, iTank);	// the rock isn't out yet: handed over by L4D_TankRock_OnRelease_Post

		if (g_bCvar_Debug || g_bCvar_DebugProj)PrintToServer("[SBAvoid] %N takes cover from tank %N's throw: running %.0f units to a spot it can't see, %.2fs until the rock could land.", iBot, iTank, fBestPath, fTime);
		return true;
	}

	LogProj(iBot, 3, 1.0, "found no spot hidden from tank %N within %.0f units: %d tried, %d on usable ground; rejected %d as towards the tank, %d in acid/fire, %d still in its sight, %d out of reach in time.", iTank, fReach, iStats[COVER_STAT_CHECKED], iStats[COVER_STAT_ONNAV], iStats[COVER_STAT_TOWARD], iStats[COVER_STAT_HAZARD], iStats[COVER_STAT_EXPOSED], iStats[COVER_STAT_TOOFAR]);
	return false;
}

// Nowhere to hide from a throw. Waiting for the rock to exist leaves a bot only its flight time (about half a second
// or less up close) to get out of a lane that is at least the rock's radius + a bot's width to either side, which is
// more than it can run in that time. The wind-up before that is free, so use it: step straight out of the line the
// rock will fly along, to just past its edge.
//
// Only for bots that are standing in that line but are not who the tank is after (the caller checks): the tank
// keeps aiming at its target until the rock leaves, so a step by the target itself would only be followed.
// fAxis is flat and normalised: tank -> victim, or the tank's facing when it has no victim.
bool TryThrowSidestep(int iBot, int iTank, const float fEye[3], const float fAxis[3], float fElapsed)
{
	float fRight[3];
	fRight[0] = fAxis[1]; fRight[1] = -fAxis[0]; fRight[2] = 0.0;

	float fAlong = GetChargeOffset(g_fBot_Origin[iBot], fEye, fAxis);
	float fLateral = GetChargeOffset(g_fBot_Origin[iBot], fEye, fRight);
	float fNeeded = g_fCvar_RockRadius + PROJ_BOT_RADIUS + g_fCvar_Rock_Margin;

	// Not in the line it will fly along after all (what picked this bot was the tank's facing, which is still turning).
	if (fAlong <= 0.0 || FloatAbs(fLateral) >= fNeeded - 8.0)
		return false;

	// The side it is already on; dead centre, the side with more room.
	float fSide;
	if (FloatAbs(fLateral) > 24.0)
		fSide = (fLateral > 0.0 ? 1.0 : -1.0);
	else
		fSide = GetOpenerSide(iBot, fRight);

	float fRemaining = g_fThrowWindup - fElapsed;
	if (fRemaining < THROW_MIN_REMAINING)fRemaining = THROW_MIN_REMAINING;
	float fTime = fRemaining + (GetVectorDistance(g_fBot_Origin[iBot], fEye) / g_fThrowRockSpeed);

	float fDodgePos[3], fStep, fNewLateral;

	for (int iTry = 0; iTry < 2; iTry++)
	{
		// Purely sideways, like the sidestep in TryDodgeProjectile. The first try ends a little past the edge of
		// the lane, the second right on it.
		fStep = (fSide * (fNeeded + (iTry == 0 ? THROW_STEP_EXTRA : 0.0))) - fLateral;
		if (FloatAbs(fStep) < PROJ_MIN_SIDESTEP)fStep = fSide * PROJ_MIN_SIDESTEP;

		fDodgePos[0] = g_fBot_Origin[iBot][0] + (fRight[0] * fStep);
		fDodgePos[1] = g_fBot_Origin[iBot][1] + (fRight[1] * fStep);
		fDodgePos[2] = g_fBot_Origin[iBot][2];

		if (!SnapPositionToGround(fDodgePos) || !IsPositionOnNavMesh(fDodgePos))
			continue;

		if (IsPositionDangerous(fDodgePos, g_fCvar_Flee_SafeMargin) || SegmentCrossesDanger(g_fBot_Origin[iBot], fDodgePos) || !HasClearWalkPath(iBot, fDodgePos))
			continue;

		// Re-measure after the ground snap: it has to clear the lane, on the side we meant.
		fNewLateral = GetChargeOffset(fDodgePos, fEye, fRight);
		if (FloatAbs(fNewLateral) < fNeeded - 8.0 || fNewLateral * fSide < 0.0)
			continue;

		SetBotMovePosition(iBot, fDodgePos, STATE_PROJ_DODGE, fTime + 0.3);
		g_iBot_RetreatTarget[iBot] = iTank;		// the rock takes over once it exists (see TryDodgeProjectile)
		g_fBot_DodgeSide[iBot] = fSide;
		g_bBot_DodgeHold[iBot] = false;
		g_bBot_ProjCover[iBot] = false;
		StartRockRegroupHold(iBot, 0, iTank);

		if (g_bCvar_Debug || g_bCvar_DebugProj)PrintToServer("[SBAvoid] %N has nowhere to hide from tank %N's throw: stepping out of its line of fire early, %.0f -> %.0f units off the line, %.2fs until the rock could land.", iBot, iTank, fLateral, fNewLateral, fTime);
		return true;
	}

	LogProj(iBot, 3, 1.0, "found no step out of tank %N's line of fire either (%.0f units off the line, it needs %.0f).", iTank, fLateral, fNeeded);
	return false;
}

bool IsProjectilePathBlocked(const float fFrom[3], const float fBotOrigin[3])
{
	float fTo[3]; CopyVector(fBotOrigin, fTo); fTo[2] += 36.0;

	Handle hTrace = TR_TraceRayFilterEx(fFrom, fTo, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	bool bBlocked = (TR_GetFraction(hTrace) < 1.0);
	delete hTrace;

	return bBlocked;
}

// bMiss: the projectile is going to miss this bot (see l4d2_sbavoid_rock_always). It still sidesteps: a bot that is
// already clear of the path steps further out, a bot under the path steps out of it. No cover run, no emergency
// strafe and no crossing of the path for it: if there is no room for a plain step it stays where it is.
bool TryDodgeProjectile(int iBot, int iProjectile, bool bRock, const float fProjPos[3], const float fDir[3], const float fRight[3], float fHalfWidth, float fHSpeed, float fEta, bool bMiss)
{
	float fNow = GetGameTime();
	float fLateral = GetChargeOffset(g_fBot_Origin[iBot], fProjPos, fRight);
	float fNeeded = fHalfWidth + PROJ_BOT_RADIUS + (bRock ? g_fCvar_Rock_Margin : g_fCvar_Proj_Clearance);     // sideways distance that counts as clear
	bool bDodgingThis = (g_iBot_State[iBot] == STATE_PROJ_DODGE && g_iBot_RetreatTarget[iBot] == iProjectile);

	// A sidestep planned during the tank's wind-up (TryThrowSidestep) was aimed at the lane the tank seemed to be
	// throwing along. If its spot also clears the lane the rock really took, and the bot doesn't have to cross
	// that lane to get there, keep it and just make the rock its reason for being there.
	if (g_iBot_State[iBot] == STATE_PROJ_DODGE && !g_bBot_ProjCover[iBot] && g_iBot_RetreatTarget[iBot] > 0 &&
		g_iBot_RetreatTarget[iBot] <= MaxClients && IsValidVector(g_fBot_MovePos[iBot]))
	{
		float fStepLateral = GetChargeOffset(g_fBot_MovePos[iBot], fProjPos, fRight);

		if (FloatAbs(fStepLateral) >= fNeeded - 8.0 && (fStepLateral * fLateral >= 0.0 || FloatAbs(fLateral) <= 24.0))
		{
			g_iBot_RetreatTarget[iBot] = iProjectile;
			g_fBot_DodgeSide[iBot] = (fStepLateral > 0.0 ? 1.0 : -1.0);
			g_fBot_StateExpire[iBot] = fNow + fEta + 0.4;
			return true;
		}
	}

	// Already running for cover: keep going while the spot is still out of the thing's way.
	if (bDodgingThis && g_bBot_ProjCover[iBot] && IsValidVector(g_fBot_MovePos[iBot]))
	{
		if (FloatAbs(GetChargeOffset(g_fBot_MovePos[iBot], fProjPos, fRight)) >= fNeeded - 8.0 || IsProjectilePathBlocked(fProjPos, g_fBot_MovePos[iBot]))
		{
			g_fBot_StateExpire[iBot] = fNow + fEta + 0.6;

			if (fNow > g_fBot_NextCommandTime[iBot])
			{
				g_fBot_NextCommandTime[iBot] = fNow + REVIVE_HOLD_REFRESH;
				L4D2_CommandABot(iBot, 0, BOT_CMD_MOVE, g_fBot_MovePos[iBot]);
				g_bBot_Commanded[iBot] = true;
			}
			return true;
		}

		g_bBot_ProjCover[iBot] = false;     // the spot stopped being safe: plan again
	}

	// Already on the way to a spot that clears the path: keep going instead of re-planning every sample.
	if (bDodgingThis && !g_bBot_ProjCover[iBot] && IsValidVector(g_fBot_MovePos[iBot]) &&
		GetChargeOffset(g_fBot_MovePos[iBot], fProjPos, fRight) * g_fBot_DodgeSide[iBot] >= fNeeded - 8.0)
	{
		g_fBot_StateExpire[iBot] = fNow + fEta + 0.4;
		return true;
	}

	// One side per projectile, then stick to it: re-picking from the sign of fLateral every sample is what
	// makes bots near the centre line flip-flop.
	float fPreferred;
	if (bDodgingThis && g_fBot_DodgeSide[iBot] != 0.0)
		fPreferred = g_fBot_DodgeSide[iBot];
	else if (FloatAbs(fLateral) > 24.0)
		fPreferred = (fLateral > 0.0 ? 1.0 : -1.0);
	else
		fPreferred = GetOpenerSide(iBot, fRight);       // dead centre: the side with more room

	// Already clear of the path (the rock is passing beside it): the edge of the path is behind the bot, so the
	// usual "step to the edge" would walk it back towards it. Step the other way, further out.
	bool bClear = (bMiss && FloatAbs(fLateral) >= fNeeded - 8.0);
	if (bClear)
		fPreferred = (fLateral > 0.0 ? 1.0 : -1.0);

	float fDodgePos[3], fSide, fStep, fNewLateral;

	// 4 tries: two clearances on the preferred side, then the far side. The far side means crossing the path
	// itself, which is only worth it with plenty of time to spare (and never for a bot that is being missed).
	for (int iTry = 0; iTry < 4; iTry++)
	{
		if (iTry >= 2 && (fEta < 0.9 || bDodgingThis || bMiss))
			break;

		fSide = (iTry < 2 ? fPreferred : -fPreferred);

		// Purely sideways: with no forward component the bot can't be sent towards the thing it's dodging.
		if (bClear)
			fStep = fSide * (PROJ_ALWAYS_STEP + (50.0 * float(iTry % 2)));
		else
		{
			fStep = (fSide * (fNeeded + (50.0 * float(iTry % 2)))) - fLateral;
			if (FloatAbs(fStep) < PROJ_MIN_SIDESTEP)fStep = fSide * PROJ_MIN_SIDESTEP;
		}

		fDodgePos[0] = g_fBot_Origin[iBot][0] + (fRight[0] * fStep);
		fDodgePos[1] = g_fBot_Origin[iBot][1] + (fRight[1] * fStep);
		fDodgePos[2] = g_fBot_Origin[iBot][2];

		if (!SnapPositionToGround(fDodgePos) || !IsPositionOnNavMesh(fDodgePos))
			continue;

		// Don't dodge a rock by running through a puddle to get out of its way.
		if (IsPositionDangerous(fDodgePos, g_fCvar_Flee_SafeMargin) || SegmentCrossesDanger(g_fBot_Origin[iBot], fDodgePos) || !HasClearWalkPath(iBot, fDodgePos))
			continue;

		// Re-measure after the ground snap: it has to clear the path, on the side we meant.
		fNewLateral = GetChargeOffset(fDodgePos, fProjPos, fRight);
		if (FloatAbs(fNewLateral) < fNeeded - 8.0 || fNewLateral * fSide < 0.0)
			continue;

		SetBotMovePosition(iBot, fDodgePos, STATE_PROJ_DODGE, fEta + 0.4);
		g_iBot_RetreatTarget[iBot] = iProjectile;
		g_fBot_DodgeSide[iBot] = fSide;
		g_bBot_DodgeHold[iBot] = false;
		g_bBot_ProjCover[iBot] = false;
		if (bRock)StartRockRegroupHold(iBot, iProjectile, 0);

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N sidesteps a %s: %.0f -> %.0f units off its path, %.1fs until it gets there.", iBot, (bRock ? "tank rock" : "flying hittable"), fLateral, fNewLateral, fEta);
		return true;
	}

	// Nothing needs this bot to go anywhere: no cover run or hard strafe for a rock that is going to miss it.
	if (bMiss)
		return false;

	// No room to sidestep (a corridor with walls on both sides, say): look for cover instead.
	if (TryTakeProjectileCover(iBot, iProjectile, bRock, fProjPos, fDir, fRight, fHalfWidth, fHSpeed, fEta, fNeeded))
		return true;

	// Cramped, or no nav-validated spot: strafe hard to the preferred side with only the wall and ledge checks.
	float fEmergencyStep = (fPreferred * fNeeded) - fLateral;
	if (FloatAbs(fEmergencyStep) < PROJ_MIN_SIDESTEP)fEmergencyStep = fPreferred * PROJ_MIN_SIDESTEP;

	for (int iTry = 0; iTry < 4; iTry++)
	{
		// Hug the wall: when the whole step is blocked, take as much of it as there is room for. Even a partial
		// step moves a bot that's right at the edge of the rock's lane out of it.
		float fScale = 1.0 - (0.25 * float(iTry));
		if (FloatAbs(fEmergencyStep * fScale) < PROJ_HUG_MIN_STEP)
			continue;

		fDodgePos[0] = g_fBot_Origin[iBot][0] + (fRight[0] * fEmergencyStep * fScale);
		fDodgePos[1] = g_fBot_Origin[iBot][1] + (fRight[1] * fEmergencyStep * fScale);
		fDodgePos[2] = g_fBot_Origin[iBot][2];

		if (!HasClearWalkPath(iBot, fDodgePos) || !HasGroundBelow(fDodgePos))
			continue;

		SetBotMovePosition(iBot, fDodgePos, STATE_PROJ_DODGE, fEta + 0.4);
		g_iBot_RetreatTarget[iBot] = iProjectile;
		g_fBot_DodgeSide[iBot] = fPreferred;
		g_bBot_DodgeHold[iBot] = false;
		g_bBot_ProjCover[iBot] = false;
		if (bRock)StartRockRegroupHold(iBot, iProjectile, 0);

		if (g_bCvar_Debug)PrintToServer("[SBAvoid] %N emergency-strafes away from a %s.", iBot, (bRock ? "tank rock" : "flying hittable"));
		return true;
	}

	return false;
}

/*============ DANGER ZONES ==========================================================================*/
void BuildDangerZoneList()
{
	g_iDangerCount = 0;

	if (g_bCvar_Flee_Acid)
		AddEntityZonesByClassname("insect_swarm", ZONE_TYPE_ACID, g_fCvar_Flee_AcidRadius);

	if (g_bCvar_Flee_Fire)
	{
		AddEntityZonesByClassname("inferno", ZONE_TYPE_FIRE, g_fCvar_Flee_FireRadius);
		AddEntityZonesByClassname("fire_cracker_blast", ZONE_TYPE_FIRE, g_fCvar_Flee_FireRadius);
	}

	// Spots where a bot actually got hurt but none of the zones above covered it.
	float fNow = GetGameTime();
	for (int i = 1; i <= MaxClients; i++)
	{
		if (fNow <= g_fBot_ForceFleeTime[i] && IsValidVector(g_fBot_HurtPos[i]))
			AddDangerZone(g_fBot_HurtPos[i], FLAME_RADIUS, g_iBot_HurtType[i]);
	}

	if (g_bCvar_Flee_Acid && g_bCvar_Flee_Predict)
		AddPredictedSpitZones();

	if (g_bCvar_Flee_Acid && g_bCvar_Flee_DeathPool)
	{
		for (int i = 0; i < MAX_DEATH_POOLS; i++)
		{
			if (g_fDeathPool_Expire[i] >= fNow)
				AddDangerZone(g_fDeathPool_Pos[i], g_fCvar_Flee_AcidRadius, ZONE_TYPE_ACID);
		}
	}
}

void AddEntityZonesByClassname(const char[] sClassname, int iType, float fRadius)
{
	int iEntity = INVALID_ENT_REFERENCE;
	float fPos[3];

	while ((iEntity = FindEntityByClassname(iEntity, sClassname)) != INVALID_ENT_REFERENCE)
	{
		// Not MAX_DANGER_ZONES: the last slots belong to the zones added after these (hurt spots, predicted spit,
		// death pools). On a crowded finale the flames alone used to fill the list and those got dropped.
		if (g_iDangerCount >= ENTITY_ZONE_LIMIT)
			return;

		if (!GetEntityPosition(iEntity, fPos))
			continue;

		// insect_swarm and fire_cracker_blast are CInferno children: each one networks its individual
		// flames, so use their real footprint instead of a guessed circle around the entity origin.
		if (!AddInfernoFlameZones(iEntity, fPos, iType))
			AddDangerZone(fPos, fRadius, iType);
	}
}

bool AddInfernoFlameZones(int iEntity, const float fOrigin[3], int iType)
{
	if (!HasEntProp(iEntity, Prop_Send, "m_fireCount") || !HasEntProp(iEntity, Prop_Send, "m_fireXDelta"))
		return false;

	int iCount = GetEntProp(iEntity, Prop_Send, "m_fireCount");
	if (iCount <= 0)return false;
	int iArraySize = GetEntPropArraySize(iEntity, Prop_Send, "m_fireXDelta");
	if (iCount > iArraySize)iCount = iArraySize;
	if (iCount > MAX_INFERNO_FLAMES)iCount = MAX_INFERNO_FLAMES;
	if (iCount <= 0)return false;

	bool bHasBurning = HasEntProp(iEntity, Prop_Send, "m_bFireIsBurning");
	float fFlame[3];

	for (int i = 0; i < iCount; i++)
	{
		if (g_iDangerCount >= ENTITY_ZONE_LIMIT)
			break;

		if (bHasBurning && GetEntProp(iEntity, Prop_Send, "m_bFireIsBurning", _, i) == 0)
			continue;

		fFlame[0] = fOrigin[0] + float(GetEntProp(iEntity, Prop_Send, "m_fireXDelta", _, i));
		fFlame[1] = fOrigin[1] + float(GetEntProp(iEntity, Prop_Send, "m_fireYDelta", _, i));
		fFlame[2] = fOrigin[2] + float(GetEntProp(iEntity, Prop_Send, "m_fireZDelta", _, i));

		AddDangerZone(fFlame, FLAME_RADIUS, iType);
	}

	// The flame list WAS readable. If none of them is burning (all burnt out, entity not removed yet) there is
	// no hazard: returning false here would make the caller drop its guessed full-size circle on the entity origin.
	return true;
}

// Simulate the spit arc so bots can leave before the pool even exists.
void AddPredictedSpitZones()
{
	int iEntity = INVALID_ENT_REFERENCE;
	float fPos[3], fVel[3], fImpact[3];

	while ((iEntity = FindEntityByClassname(iEntity, "spitter_projectile")) != INVALID_ENT_REFERENCE)
	{
		if (g_iDangerCount >= MAX_DANGER_ZONES)
			return;

		if (!GetEntityPosition(iEntity, fPos) || !HasEntProp(iEntity, Prop_Data, "m_vecVelocity"))
			continue;

		GetEntPropVector(iEntity, Prop_Data, "m_vecVelocity", fVel);
		if (GetVectorLength(fVel) <= 0.0)
			continue;

		float fGravityScale = 1.0;
		if (HasEntProp(iEntity, Prop_Data, "m_flGravity"))
		{
			float fValue = GetEntPropFloat(iEntity, Prop_Data, "m_flGravity");
			if (fValue > 0.0)fGravityScale = fValue;
		}

		if (PredictProjectileImpact(fPos, fVel, fGravityScale, fImpact))
			AddDangerZone(fImpact, g_fCvar_Flee_AcidRadius, ZONE_TYPE_INCOMING);
	}
}

bool PredictProjectileImpact(const float fStartPos[3], const float fStartVel[3], float fGravityScale, float fImpact[3])
{
	float fPos[3]; CopyVector(fStartPos, fPos);
	float fVel[3]; CopyVector(fStartVel, fVel);
	float fNext[3];

	float fStep = 0.08;
	float fGravity = g_fCvar_ServerGravity * fGravityScale * fStep;

	for (int i = 0; i < 40; i++)
	{
		fVel[2] -= fGravity;

		fNext[0] = fPos[0] + (fVel[0] * fStep);
		fNext[1] = fPos[1] + (fVel[1] * fStep);
		fNext[2] = fPos[2] + (fVel[2] * fStep);

		Handle hTrace = TR_TraceRayFilterEx(fPos, fNext, MASK_SOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
		bool bHit = TR_DidHit(hTrace);
		if (bHit)TR_GetEndPosition(fImpact, hTrace);
		delete hTrace;

		if (bHit)return true;

		fPos = fNext;
	}

	return false;
}

void AddDangerZone(const float fPos[3], float fRadius, int iType)
{
	if (g_iDangerCount >= MAX_DANGER_ZONES)
		return;

	CopyVector(fPos, g_fDanger_Pos[g_iDangerCount]);
	g_fDanger_Radius[g_iDangerCount] = fRadius;
	g_iDanger_Type[g_iDangerCount] = iType;
	g_iDangerCount++;
}

// Returns the index of the hazard the bot is standing in (or right next to), -1 if there's none.
int GetThreateningZone(int iClient)
{
	if (g_iDangerCount <= 0)
		return -1;

	if (L4D_IsPlayerIncapacitated(iClient) && (!g_bCvar_Flee_Incapped || !g_bCvar_AllowCrawling))
		return -1;

	for (int i = 0; i < g_iDangerCount; i++)
	{
		if (IsInsideZone(i, g_fBot_Origin[iClient], 0.0))
			return i;
	}

	return -1;
}

bool IsPositionDangerous(const float fPos[3], float fExtraMargin)
{
	for (int i = 0; i < g_iDangerCount; i++)
	{
		if (IsInsideZone(i, fPos, fExtraMargin))
			return true;
	}

	return false;
}

bool IsInsideZone(int iZone, const float fPos[3], float fExtraMargin)
{
	// Fire climbs and spreads a little more than acid does, so give it a taller box.
	float fHeightTolerance = (g_iDanger_Type[iZone] == ZONE_TYPE_FIRE ? DANGER_HEIGHT_TOLERANCE * 1.5 : DANGER_HEIGHT_TOLERANCE);

	if (FloatAbs(fPos[2] - g_fDanger_Pos[iZone][2]) > fHeightTolerance)
		return false;

	float fRadius = g_fDanger_Radius[iZone] + fExtraMargin;
	float fDeltaX = fPos[0] - g_fDanger_Pos[iZone][0];
	float fDeltaY = fPos[1] - g_fDanger_Pos[iZone][1];

	return ((fDeltaX * fDeltaX) + (fDeltaY * fDeltaY) <= (fRadius * fRadius));
}

/*============ ESCAPE POSITION SEARCH ================================================================*/
// A spot to get away from one special infected (iThreat, avoided out to fAvoidRadius from where it stands). FindSafePosition
// does the work; this adds two limits that only make sense for a living threat:
//  - fPassMin > 0: the straight line from the bot to the spot may not come within fPassMin of the threat. Checked per
//    candidate, so a spot that runs past the threat is skipped and the next-best one gets its turn.
//  - the spot should keep SPOT_SI_CLEARANCE away from every OTHER special infected (a second tank, the smoker next to
//    the boomer...). That one is a preference: if no spot passes it, the search is run again without it, so having
//    another special infected around never turns a spot that exists into "cornered".
bool FindRetreatSpot(int iClient, int iThreat, float fAvoidRadius, float fPassMin, float fResult[3])
{
	g_bSpotPassCheck = (fPassMin > 0.0);
	if (g_bSpotPassCheck)
	{
		CopyVector(g_fBot_Origin[iThreat], g_fSpotPassPos);
		g_fSpotPassMin = fPassMin;
	}

	g_iSpotSINum = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iThreat || i == iClient || !IsSpecialInfectedAlive(i))
			continue;

		GetClientAbsOrigin(i, g_fSpotSIPos[g_iSpotSINum]);
		g_iSpotSINum++;
	}

	bool bFound = false;
	if (g_iSpotSINum > 0)
	{
		bFound = FindSafePosition(iClient, g_fBot_Origin[iThreat], fAvoidRadius, fResult);
		g_iSpotSINum = 0;	// second try without the clearance (nothing to repeat when there was nobody else)
	}

	if (!bFound)
		bFound = FindSafePosition(iClient, g_fBot_Origin[iThreat], fAvoidRadius, fResult);

	g_bSpotPassCheck = false;
	g_iSpotSINum = 0;
	return bFound;
}

// fAvoidPos/fAvoidRadius are optional: pass a zeroed vector to only care about acid/fire zones.
bool FindSafePosition(int iClient, const float fAvoidPos[3], float fAvoidRadius, float fResult[3])
{
	bool bHasAvoidPos = IsValidVector(fAvoidPos);
	float fCurAvoidDist = (bHasAvoidPos ? GetVectorDistance(g_fBot_Origin[iClient], fAvoidPos) : 0.0);

	float fBestPos[3], fCandidate[3];

	float fBestDist = -1.0, fDist;
	bool bFound = false;

	// Pass 1: ask the game itself for spots the bot can actually path to.
	if (g_bCvar_UseVScript)
	{
		// Ascending radii from 200 up to the search range itself (anything further is thrown away by
		// IsCandidateAcceptable anyway). Every call is a full VScript run, so the loop stops at the first spot
		// that doesn't cut through the hazard instead of always asking ten times.
		float fStep = (g_fCvar_Flee_SearchRange - 200.0) / float(FLEE_VSCRIPT_SAMPLES - 1);

		for (int i = 0; i < FLEE_VSCRIPT_SAMPLES; i++)
		{
			GetPathableLocationWithin(iClient, 200.0 + (fStep * float(i)), fCandidate);

			if (!IsCandidateAcceptable(iClient, fCandidate, fAvoidPos, bHasAvoidPos, fAvoidRadius, fCurAvoidDist, false))
				continue;

			fDist = ScoreEscapeCandidate(iClient, fCandidate);
			if (fBestDist != -1.0 && fDist >= fBestDist)
				continue;

			fBestDist = fDist;
			CopyVector(fCandidate, fBestPos);
			bFound = true;

			if (fBestDist < CROSSING_PENALTY)
				break;
		}

		// Only settle for a spot whose straight line runs THROUGH the hazard if the fan-out finds nothing better.
		if (bFound && fBestDist < CROSSING_PENALTY)
		{
			CopyVector(fBestPos, fResult);
			return true;
		}
	}

	// Pass 2: fan out around the bot and keep whatever lands on the nav mesh.
	float fAngle, fRadius;
	for (int iRing = 0; iRing < 3; iRing++)
	{
		fRadius = 200.0 + (float(iRing) * (g_fCvar_Flee_SearchRange - 200.0) / 3.0);

		for (int i = 0; i < 12; i++)
		{
			fAngle = DegToRad(float(i) * 30.0);

			fCandidate[0] = g_fBot_Origin[iClient][0] + (Cosine(fAngle) * fRadius);
			fCandidate[1] = g_fBot_Origin[iClient][1] + (Sine(fAngle) * fRadius);
			fCandidate[2] = g_fBot_Origin[iClient][2];

			if (!SnapPositionToGround(fCandidate))
				continue;

			if (!IsCandidateAcceptable(iClient, fCandidate, fAvoidPos, bHasAvoidPos, fAvoidRadius, fCurAvoidDist, true))
				continue;

			fDist = ScoreEscapeCandidate(iClient, fCandidate);
			if (fBestDist != -1.0 && fDist >= fBestDist)
				continue;

			fBestDist = fDist;
			CopyVector(fCandidate, fBestPos);
			bFound = true;
		}

		if (bFound && fBestDist < CROSSING_PENALTY)break;
	}

	if (bFound)CopyVector(fBestPos, fResult);
	return bFound;
}

// Lower is better. Nearest spot wins, but "nearest" used to happily pick the far side of the pool,
// sending the bot straight through the middle of it.
float ScoreEscapeCandidate(int iClient, const float fPos[3])
{
	float fScore = GetVectorDistance(g_fBot_Origin[iClient], fPos, true);
	if (SegmentCrossesDanger(g_fBot_Origin[iClient], fPos))fScore += CROSSING_PENALTY;
	return fScore;
}

bool SegmentCrossesDanger(const float fStart[3], const float fEnd[3])
{
	float fDirX = fEnd[0] - fStart[0], fDirY = fEnd[1] - fStart[1];
	float fLenSqr = (fDirX * fDirX) + (fDirY * fDirY);
	if (fLenSqr <= 1.0)return false;

	for (int i = 0; i < g_iDangerCount; i++)
	{
		float fToX = g_fDanger_Pos[i][0] - fStart[0], fToY = g_fDanger_Pos[i][1] - fStart[1];
		float fDot = (fToX * fDirX) + (fToY * fDirY);

		// Zone is behind us: walking away from it is exactly what we want.
		if (fDot <= 0.0)continue;

		if (IsInsideZone(i, fStart, 0.0))
			return true;	// standing in it and heading towards its centre

		float fT = fDot / fLenSqr;
		if (fT > 1.0)fT = 1.0;

		float fClosest[3];
		fClosest[0] = fStart[0] + (fDirX * fT);
		fClosest[1] = fStart[1] + (fDirY * fT);
		fClosest[2] = fStart[2] + ((fEnd[2] - fStart[2]) * fT);

		if (IsInsideZone(i, fClosest, 0.0))
			return true;
	}

	return false;
}

bool IsCandidateAcceptable(int iClient, const float fPos[3], const float fAvoidPos[3], bool bHasAvoidPos, float fAvoidRadius, float fCurAvoidDist, bool bCheckWalkPath)
{
	if (!IsValidVector(fPos))
		return false;

	// Has to be an actual move, not a shuffle in place.
	if (GetVectorDistance(g_fBot_Origin[iClient], fPos, true) <= 4096.0)
		return false;

	if (GetVectorDistance(g_fBot_Origin[iClient], fPos, true) > (g_fCvar_Flee_SearchRange * g_fCvar_Flee_SearchRange))
		return false;

	if (IsPositionDangerous(fPos, g_fCvar_Flee_SafeMargin))
		return false;

	if (bHasAvoidPos)
	{
		float fNewDist = GetVectorDistance(fPos, fAvoidPos);
		if (fNewDist < fAvoidRadius || fNewDist <= fCurAvoidDist + 32.0)
			return false;
	}

	// Limits from FindRetreatSpot (all off for the acid/fire escapes). Plain maths, so before the nav checks.
	if (g_bSpotPassCheck && SegmentComesNear(g_fBot_Origin[iClient], fPos, g_fSpotPassPos, g_fSpotPassMin))
		return false;

	for (int i = 0; i < g_iSpotSINum; i++)
	{
		if (GetVectorDistance(fPos, g_fSpotSIPos[i], true) < (SPOT_SI_CLEARANCE * SPOT_SI_CLEARANCE))
			return false;
	}

	if (!IsPositionOnNavMesh(fPos))
		return false;

	if (bCheckWalkPath && !HasClearWalkPath(iClient, fPos))
		return false;

	return IsPositionReachable(iClient, fPos);
}

// Straight out of the AI improver: the game's own "give me somewhere I can walk to" helper.
void GetPathableLocationWithin(int iClient, float fRadius, float fBuffer[3])
{
	SetVectorToZero(fBuffer);

	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient))
		return;

	char sCode[512], sOutput[128];
	FormatEx(sCode, sizeof(sCode), "local ply = GetPlayerFromUserID(%i);\
		local location = ply.TryGetPathableLocationWithin(%f);\
		local spaceChar = 32;\
		<RETURN>location.x.tostring() + spaceChar.tochar() + location.y.tostring() + spaceChar.tochar() + location.z.tostring()</RETURN>", GetClientUserId(iClient), fRadius);

	if (!L4D2_GetVScriptOutput(sCode, sOutput, sizeof(sOutput)))
		return;

	// "x y z". Explode instead of peeling coordinates off with ReplaceString: that removes EVERY occurrence of the
	// text it was given, so a y that happens to end in x's digits got mangled.
	char sParts[3][32];
	if (ExplodeString(sOutput, " ", sParts, sizeof(sParts), sizeof(sParts[])) != 3)
		return;

	for (int i = 0; i < 3; i++)
		fBuffer[i] = StringToFloat(sParts[i]);
}

bool SnapPositionToGround(float fPos[3])
{
	float fStart[3]; CopyVector(fPos, fStart); fStart[2] += 36.0;
	float fEnd[3]; CopyVector(fPos, fEnd); fEnd[2] -= 256.0;

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	bool bHit = (TR_DidHit(hTrace) && !TR_StartSolid(hTrace));
	if (bHit)TR_GetEndPosition(fPos, hTrace);
	delete hTrace;

	if (bHit)fPos[2] += 2.0;
	return bHit;
}

bool IsPositionOnNavMesh(const float fPos[3])
{
	return (L4D_GetNearestNavArea(fPos, 100.0, false, false, false, 2) != 0);
}

bool IsPositionReachable(int iClient, const float fPos[3])
{
	int iStartArea = L4D_GetLastKnownArea(iClient);
	if (!iStartArea)return false;

	int iGoalArea = L4D_GetNearestNavArea(fPos, 100.0, false, false, false, 2);
	if (!iGoalArea)return false;

	if (iStartArea == iGoalArea)return true;

	return L4D2_NavAreaBuildPath(view_as<Address>(iStartArea), view_as<Address>(iGoalArea), g_fCvar_Flee_SearchRange * 2.0, 2, false);
}

// Cheap sanity check so bots don't get told to run into a wall.
bool HasClearWalkPath(int iClient, const float fPos[3])
{
	float fStart[3]; CopyVector(g_fBot_Origin[iClient], fStart); fStart[2] += 40.0;
	float fEnd[3]; CopyVector(fPos, fEnd); fEnd[2] += 40.0;

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	bool bClear = (TR_GetFraction(hTrace) == 1.0 && !TR_StartSolid(hTrace));
	delete hTrace;

	return bClear;
}

// Is there solid floor within a short drop of this spot? (Open air all the way down = a ledge or a pit.)
bool HasGroundBelow(const float fPos[3])
{
	float fTop[3]; CopyVector(fPos, fTop); fTop[2] += 48.0;
	float fBottom[3]; CopyVector(fPos, fBottom); fBottom[2] -= 96.0;

	Handle hTrace = TR_TraceRayFilterEx(fTop, fBottom, MASK_PLAYERSOLID, RayType_EndPoint, TraceFilter_WorldAndDoors, -1);
	bool bGround = TR_DidHit(hTrace);
	delete hTrace;

	return bGround;
}

/*============ BOT COMMANDING ========================================================================*/
void SetBotMovePosition(int iClient, const float fMovePos[3], int iState, float fDuration)
{
	CopyVector(fMovePos, g_fBot_MovePos[iClient]);
	g_iBot_State[iClient] = iState;
	g_iBot_RetreatTarget[iClient] = -1;
	g_fBot_NextCommandTime[iClient] = 0.0;

	// Give the bot enough time to actually cover the distance before we give up on it.
	float fTravelTime = GetVectorDistance(g_fBot_Origin[iClient], fMovePos) / 200.0;
	if (iState == STATE_AVOID && fTravelTime > 1.0)fTravelTime = 1.0;	// SI back-offs must stay short, bots can't shoot meanwhile
	g_fBot_StateExpire[iClient] = GetGameTime() + fDuration + fTravelTime;
}

void UpdateMoveCommand(int iClient)
{
	float fNow = GetGameTime();
	float fMovePos[3]; CopyVector(g_fBot_MovePos[iClient], fMovePos);

	if (!IsValidVector(fMovePos))
	{
		ReleaseBotCommand(iClient);
		return;
	}

	// Dodges are steered frame-by-frame in OnPlayerRunCmd. Don't also hand the pathfinder a goal: it would
	// keep pulling the bot along its own route, and "arriving" mid-charge used to release the bot straight
	// back to the vanilla AI, which walked it right back into the lane.
	if (g_iBot_State[iClient] == STATE_DODGE)
		return;

	// Arrived and out of trouble: hand control straight back to the AI so the bot can shoot again.
	if (GetVectorDistance(g_fBot_Origin[iClient], fMovePos, true) <= (BOT_ARRIVE_TOLERANCE * BOT_ARRIVE_TOLERANCE) &&
		!IsPositionDangerous(g_fBot_Origin[iClient], 0.0))
	{
		ReleaseBotCommand(iClient);
		return;
	}

	if (fNow > g_fBot_NextCommandTime[iClient])
	{
		g_fBot_NextCommandTime[iClient] = fNow + BOT_CMD_MOVE_INTERVAL;
		L4D2_CommandABot(iClient, 0, BOT_CMD_MOVE, fMovePos);
		g_bBot_Commanded[iClient] = true;
	}
}

// Only ever reset a command we issued ourselves, so we don't stomp on other plugins' bot commands.
void ReleaseBotCommand(int iClient)
{
	if (g_iBot_State[iClient] == STATE_NONE && !g_bBot_Commanded[iClient])
		return;

	bool bWasCommanded = g_bBot_Commanded[iClient];

	// Cooldown lives here so it also applies when the bot ARRIVES early (UpdateMoveCommand releases
	// it directly). Before, arriving skipped the cooldown and the bot backed off again next tick, forever.
	if (g_iBot_State[iClient] == STATE_AVOID || g_iBot_State[iClient] == STATE_RETREAT)
		g_fBot_AvoidCooldown[iClient] = GetGameTime() + g_fCvar_SI_Cooldown;

	g_iBot_State[iClient] = STATE_NONE;
	g_iBot_RetreatTarget[iClient] = -1;
	g_iBot_RouteLen[iClient] = 0;
	g_bBot_Commanded[iClient] = false;
	g_fBot_DodgeSide[iClient] = 0.0;
	g_bBot_DodgeHold[iClient] = false;
	g_fBot_StateExpire[iClient] = 0.0;
	SetVectorToZero(g_fBot_MovePos[iClient]);

	if (bWasCommanded && IsValidClient(iClient) && IsFakeClient(iClient) && GetClientTeam(iClient) == 2 && IsPlayerAlive(iClient))
		L4D2_CommandABot(iClient, 0, BOT_CMD_RESET);
}

/*============ STOCKS ================================================================================*/
bool IsValidClient(int iClient)
{
	return (1 <= iClient <= MaxClients && IsClientInGame(iClient));
}

bool IsSurvivorBot(int iClient)
{
	return (IsValidClient(iClient) && IsFakeClient(iClient) && GetClientTeam(iClient) == 2 && IsPlayerAlive(iClient));
}

// Everything that would make commanding the bot pointless or actively harmful.
bool IsBotControllable(int iClient)
{
	if (!IsSurvivorBot(iClient))
		return false;

	if (L4D_IsPlayerPinned(iClient))
		return false;

	// Without crawling enabled a downed bot can't move at all; commanding it just burns VScript calls.
	if (L4D_IsPlayerIncapacitated(iClient) && (!g_bCvar_Flee_Incapped || !g_bCvar_AllowCrawling))
		return false;

	if (HasEntProp(iClient, Prop_Send, "m_isHangingFromLedge") && GetEntProp(iClient, Prop_Send, "m_isHangingFromLedge") != 0)
		return false;

	if (GetEntityMoveType(iClient) == MOVETYPE_LADDER)
		return false;

	return (L4D_GetLastKnownArea(iClient) != 0);
}

bool IsSpecialInfectedAlive(int iClient)
{
	return (IsValidClient(iClient) && GetClientTeam(iClient) == 3 && IsPlayerAlive(iClient) && !L4D_IsPlayerGhost(iClient) && !L4D_IsPlayerIncapacitated(iClient));
}

bool IsVisibleBetweenClients(int iClient, int iTarget)
{
	float fStart[3]; GetClientEyePosition(iClient, fStart);
	float fEnd[3]; GetClientEyePosition(iTarget, fEnd);

	Handle hTrace = TR_TraceRayFilterEx(fStart, fEnd, MASK_SHOT, RayType_EndPoint, TraceFilter_WorldAndDoors, iTarget);
	bool bVisible = (TR_GetFraction(hTrace) == 1.0 && !TR_StartSolid(hTrace) || TR_GetEntityIndex(hTrace) == iTarget);
	delete hTrace;

	return bVisible;
}

bool GetEntityPosition(int iEntity, float fResult[3])
{
	if (!IsValidEntity(iEntity))
		return false;

	if (HasEntProp(iEntity, Prop_Send, "m_vecOrigin"))GetEntPropVector(iEntity, Prop_Send, "m_vecOrigin", fResult);
	else if (HasEntProp(iEntity, Prop_Data, "m_vecAbsOrigin"))GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", fResult);
	else return false;

	return true;
}

bool IsValidVector(const float fVector[3])
{
	int iCheck;
	for (int i = 0; i < 3; ++i)
	{
		if (fVector[i] != 0.0000)break;
		++iCheck;
	}
	return view_as<bool>(iCheck != 3);
}

void SetVectorToZero(float fVec[3])
{
	for (int i = 0; i < 3; i++)fVec[i] = 0.0;
}

void CopyVector(const float fSource[3], float fDestination[3])
{
	for (int i = 0; i < 3; i++)fDestination[i] = fSource[i];
}

int GetAliveSurvivorBotCount()
{
	int iCount;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsSurvivorBot(i))iCount++;
	}
	return iCount;
}

// Same filter the AI improver uses: only world geometry and shut doors block the ray.
bool TraceFilter_WorldAndDoors(int iEntity, int iContentsMask, int iData)
{
	return (iEntity == iData || HasEntProp(iEntity, Prop_Data, "m_eDoorState") && L4D_GetDoorState(iEntity) != DOOR_STATE_OPENED);
}
