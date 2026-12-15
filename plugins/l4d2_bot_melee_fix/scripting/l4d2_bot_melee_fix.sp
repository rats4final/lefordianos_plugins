#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <left4dhooks>

stock bool IsEntityExists(int iEntity)
{
	return (IsValidEntity(iEntity) && iEntity != INVALID_ENT_REFERENCE);
}

stock bool IsValidVector(const float fVec[3])
{
	return (fVec[0] != 0.0 || fVec[1] != 0.0 || fVec[2] != 0.0);
}

// Lefordianos patched copy (1.0-lef1) of MoRanYue's "Survivor Bot Melee Fix" 1.0
// (https://forums.alliedmods.net/showthread.php?p=2845505); original in alliedmodders/MoRanYue/.
// lef1:
//  - Distances were compared squared against plain numbers, so bots only "saw" infected ~63 units
//    away and the horde count (500 units) was almost always 0. Ranges are squared now.
//  - Only living common infected count, and the target must be in the bot's line of sight
//    (it used to aim and walk at infected behind walls).
//  - Never takes out the melee weapon for a Tank or a Boomer (walking up to them is a death or a vomit).
//  - The "walk to the target" order (a VScript CommandABot) went out every tick per bot; now at most
//    every 0.3 s, and it is cancelled when the bot stops approaching (it used to keep walking to an old spot).
#define PLUGIN_VERSION "1.0-lef1"
#define BOT_CMD_MOVE_INTERVAL 0.8
#define LEF_MOVE_INTERVAL 0.3
#define MAXENTITIES 2048

public Plugin myinfo = 
{
	name 		= "[L4D2] Bot Melee Fix",
	author 		= "MoRanYue (from Emana202's l4d2_sb_ai_improver); Lefordianos fixes",
	description = "Extracted melee behaviour for survivor bots from l4d2_sb_ai_improver.",
	version 	= PLUGIN_VERSION,
	url 		= "https://forums.alliedmods.net/showthread.php?p=2845505"
}

// ===== MELEE CONVARS =====
static ConVar g_hCvar_Enabled;
static ConVar g_hCvar_MaxCount;
static ConVar g_hCvar_SwitchCount;
static ConVar g_hCvar_SwitchRange;
static ConVar g_hCvar_ApproachRange;
static ConVar g_hCvar_AimRange;
static ConVar g_hCvar_AttackRange;
static ConVar g_hCvar_ShoveChance;
static ConVar g_hCvar_ChainsawLimit;
static ConVar g_hCvar_SwitchCount2;

static bool g_bCvar_Enabled;
static int g_iCvar_SwitchCount;
static int g_iCvar_ShoveChance;
static float g_fCvar_SwitchRange;
static float g_fCvar_ApproachRange;
static float g_fCvar_AimRange;
static float g_fCvar_AttackRange;
static int g_iCvar_ChainsawLimit;
static int g_iCvar_SwitchCount2;

// ===== GAME CONVARS =====
static ConVar g_hCvar_GameDifficulty;
static char g_sCvar_GameDifficulty[12];
static ConVar g_hCvar_MaxMeleeSurvivors;

// ===== VARIABLES =====
static float g_fSurvivorBot_NextMoveCommandTime[MAXPLAYERS+1];
static float g_fSurvivorBot_MeleeApproachTime[MAXPLAYERS+1];
static float g_fSurvivorBot_MeleeAttackTime[MAXPLAYERS+1];
static float g_fClient_ThinkFunctionDelay[MAXPLAYERS+1];
static float g_fClientEyePos[MAXPLAYERS+1][3];
static float g_fClientAbsOrigin[MAXPLAYERS+1][3];
static float g_fClientCenteroid[MAXPLAYERS+1][3];
static int g_iClientNavArea[MAXPLAYERS+1];
static int g_iClientInventory[MAXPLAYERS+1][6];
static int g_iWeapon_Clip1[MAXENTITIES+1];

static int g_iSurvivorBot_TargetInfected[MAXPLAYERS+1];
static int g_iSurvivorBot_ThreatInfectedCount[MAXPLAYERS+1];
static int g_iSurvivorBot_NearestInfectedCount[MAXPLAYERS+1];
static int g_iSurvivorBot_NearbyInfectedCount[MAXPLAYERS+1];
static int g_iSurvivorBot_NearbyFriends[MAXPLAYERS+1];

static int g_iBotProcessing_ProcessedCount;
static bool g_bBotProcessing_IsProcessed[MAXPLAYERS+1];
static float g_fBotProcessing_NextProcessTime;
static bool g_bLefMoveIssued[MAXPLAYERS+1];  // lef1: a melee move order is running

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	EngineVersion test = GetEngineVersion();
	if (test != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}
	return APLRes_Success;
}

public void OnPluginStart()
{
	g_hCvar_GameDifficulty = FindConVar("z_difficulty");
	g_hCvar_MaxMeleeSurvivors = FindConVar("sb_max_team_melee_weapons");

	g_hCvar_Enabled = CreateConVar("l4d2_bot_melee_fix_enabled", "1", "Enables survivor bots' improved melee behaviour.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_hCvar_MaxCount = CreateConVar("l4d2_bot_melee_fix_max_team", "1", "The total number of melee weapons allowed on the team. <0: Bots never use melee>", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_SwitchCount = CreateConVar("l4d2_bot_melee_fix_switch_count", "3", "The nearby infected count required for bot to switch to their melee weapon.", FCVAR_NOTIFY, true, 1.0);
	g_hCvar_SwitchRange = CreateConVar("l4d2_bot_melee_fix_switch_range", "250", "Range at which bot's target should be to switch to melee weapon.", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_ApproachRange = CreateConVar("l4d2_bot_melee_fix_approach_range", "400", "Range at which bot's target should be to approach it. <0: Disable Approaching>", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_AimRange = CreateConVar("l4d2_bot_melee_fix_aim_range", "125", "Range at which bot's target should be to start taking aim at it.", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_AttackRange = CreateConVar("l4d2_bot_melee_fix_attack_range", "70", "Range at which bot's target should be to start attacking it.", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_ShoveChance = CreateConVar("l4d2_bot_melee_fix_shove_chance", "4", "Chance for bot to bash target instead of attacking with melee. <0: Disable Bashing>", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_ChainsawLimit = CreateConVar("l4d2_bot_melee_fix_chainsaw_limit", "1", "The total number of chainsaws allowed on the team. <0: Bots never use chainsaw>", FCVAR_NOTIFY, true, 0.0);
	g_hCvar_SwitchCount2 = CreateConVar("l4d2_bot_melee_fix_chainsaw_switch_count", "6", "The nearby infected count required for bot to switch to chainsaw.", FCVAR_NOTIFY, true, 1.0);

	AutoExecConfig(true, "l4d2_bot_melee_fix");

	HookConVarChange(g_hCvar_Enabled, OnConVarChanged);
	HookConVarChange(g_hCvar_MaxCount, OnConVarChanged);
	HookConVarChange(g_hCvar_SwitchCount, OnConVarChanged);
	HookConVarChange(g_hCvar_SwitchRange, OnConVarChanged);
	HookConVarChange(g_hCvar_ApproachRange, OnConVarChanged);
	HookConVarChange(g_hCvar_AimRange, OnConVarChanged);
	HookConVarChange(g_hCvar_AttackRange, OnConVarChanged);
	HookConVarChange(g_hCvar_ShoveChance, OnConVarChanged);
	HookConVarChange(g_hCvar_ChainsawLimit, OnConVarChanged);
	HookConVarChange(g_hCvar_SwitchCount2, OnConVarChanged);
	HookConVarChange(g_hCvar_GameDifficulty, OnConVarChanged);

	UpdateConVarValues();
}

public void OnConfigsExecuted()
{
	UpdateConVarValues();
}

void OnConVarChanged(Handle convar, const char[] oldValue, const char[] newValue)
{
	UpdateConVarValues();
}

void UpdateConVarValues()
{
	g_hCvar_GameDifficulty.GetString(g_sCvar_GameDifficulty, sizeof(g_sCvar_GameDifficulty));

	g_bCvar_Enabled = g_hCvar_Enabled.BoolValue;
	g_iCvar_SwitchCount = g_hCvar_SwitchCount.IntValue;
	g_iCvar_ShoveChance = g_hCvar_ShoveChance.IntValue;
	g_fCvar_SwitchRange = (g_hCvar_SwitchRange.FloatValue * g_hCvar_SwitchRange.FloatValue);
	g_fCvar_ApproachRange = (g_hCvar_ApproachRange.FloatValue * g_hCvar_ApproachRange.FloatValue);
	g_fCvar_AimRange = (g_hCvar_AimRange.FloatValue * g_hCvar_AimRange.FloatValue);
	g_fCvar_AttackRange = g_hCvar_AttackRange.FloatValue;
	g_iCvar_ChainsawLimit = g_hCvar_ChainsawLimit.IntValue;
	g_iCvar_SwitchCount2 = g_hCvar_SwitchCount2.IntValue;

	g_hCvar_MaxMeleeSurvivors.IntValue = g_hCvar_MaxCount.IntValue;
}

public void OnMapStart()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		ResetClientPluginVariables(i);
	}
}

public void OnClientPutInServer(int iClient)
{
	SDKHook(iClient, SDKHook_WeaponSwitch, OnSurvivorSwitchWeapon);
	ResetClientPluginVariables(iClient);
}

public void OnClientDisconnect(int iClient)
{
	SDKUnhook(iClient, SDKHook_WeaponSwitch, OnSurvivorSwitchWeapon);
	ResetClientPluginVariables(iClient);
}

void ResetClientPluginVariables(int iClient)
{
	g_bBotProcessing_IsProcessed[iClient] = false;
	g_iSurvivorBot_TargetInfected[iClient] = -1;
	g_iSurvivorBot_ThreatInfectedCount[iClient] = 0;
	g_iSurvivorBot_NearbyInfectedCount[iClient] = 0;
	g_iSurvivorBot_NearestInfectedCount[iClient] = 0;
	g_fSurvivorBot_MeleeApproachTime[iClient] = GetGameTime();
	g_fSurvivorBot_MeleeAttackTime[iClient] = GetGameTime();
	g_fSurvivorBot_NextMoveCommandTime[iClient] = GetGameTime() + BOT_CMD_MOVE_INTERVAL;
	g_fClient_ThinkFunctionDelay[iClient] = GetGameTime() + 5.0;
	g_bLefMoveIssued[iClient] = false;
}

public Action OnPlayerRunCmd(int iClient, int &iButtons, int &iImpulse, float fVel[3], float fAngles[3])
{
	if (!g_bCvar_Enabled)
		return Plugin_Continue;

	GetClientEyePosition(iClient, g_fClientEyePos[iClient]);
	GetClientAbsOrigin(iClient, g_fClientAbsOrigin[iClient]);
	GetEntityCenteroid(iClient, g_fClientCenteroid[iClient]);
	g_iClientNavArea[iClient] = L4D_GetLastKnownArea(iClient);

	if (!IsClientSurvivor(iClient) || !IsFakeClient(iClient) || !g_iClientNavArea[iClient])
		return Plugin_Continue;

	if (GetGameTime() <= g_fClient_ThinkFunctionDelay[iClient])
		return Plugin_Continue;

	ProcessClientData(iClient);
	SurvivorBotMeleeThink(iClient, iButtons);

	return Plugin_Continue;
}

void ProcessClientData(int iClient)
{
	int iWpnSlots[6];
	int iWpnSlot;
	for (int i = 0; i <= 5; i++)
	{
		iWpnSlot = GetPlayerWeaponSlot(iClient, i);
		iWpnSlots[i] = (!IsEntityWeapon(iWpnSlot, true) ? -1 : iWpnSlot);
	}
	g_iClientInventory[iClient] = iWpnSlots;

	if (iWpnSlots[0] != -1)
		g_iWeapon_Clip1[iWpnSlots[0]] = GetWeaponClip1(iWpnSlots[0]);

	// Periodic data processing
	if (!g_bBotProcessing_IsProcessed[iClient] && GetGameTime() > g_fBotProcessing_NextProcessTime)
	{
		g_iSurvivorBot_NearbyFriends[iClient] = 0;
		g_iSurvivorBot_TargetInfected[iClient] = GetClosestInfected(iClient, 1000.0 * 1000.0);  // lef1: squared (was 4000.0 = ~63 units)
		g_iSurvivorBot_ThreatInfectedCount[iClient] = GetInfectedCount(iClient, 125.0);
		g_iSurvivorBot_NearestInfectedCount[iClient] = GetInfectedCount(iClient, 300.0);
		g_iSurvivorBot_NearbyInfectedCount[iClient] = GetInfectedCount(iClient, 500.0);

		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && IsPlayerAlive(i) && GetClientTeam(i) == 2 && i != iClient)
			{
				if (GetClientDistance(iClient, i, true) <= 262144.0 && !L4D_IsPlayerIncapacitated(i) && !L4D_IsPlayerPinned(i))
					g_iSurvivorBot_NearbyFriends[iClient] += 1;
			}
		}

		g_iBotProcessing_ProcessedCount++;
		g_bBotProcessing_IsProcessed[iClient] = true;
	}

	if (g_iBotProcessing_ProcessedCount >= GetTeamPlayerCount(2, true, true))
	{
		g_iBotProcessing_ProcessedCount = 0;
		g_fBotProcessing_NextProcessTime = GetGameTime() + 0.1;
		for (int i = 1; i <= MaxClients; i++)
			g_bBotProcessing_IsProcessed[i] = false;
	}
}

// ===== MELEE THINK =====
void SurvivorBotMeleeThink(int iClient, int &iButtons)
{
	int iWpnSlots[6];
	GetClientInventory(iClient, iWpnSlots);

	int iCurWeapon = L4D_GetPlayerCurrentWeapon(iClient);
	int iInfectedTarget = g_iSurvivorBot_TargetInfected[iClient];

	if (iInfectedTarget == -1 || !IsEntityExists(iInfectedTarget))
	{
		ClearMoveToPosition(iClient);  // lef1
		return;
	}

	float fInfectedPos[3];
	GetEntityCenteroid(iInfectedTarget, fInfectedPos);
	float fInfectedOrigin[3];
	GetEntityAbsOrigin(iInfectedTarget, fInfectedOrigin);
	float fInfectedDist = GetVectorDistance(g_fClientAbsOrigin[iClient], fInfectedOrigin, true);

	int iMeleeType = SurvivorHasMeleeWeapon(iClient);
	if (iMeleeType == 0)
		return;

	// === MELEE EQUIPPED ===
	if (iCurWeapon == iWpnSlots[1]) // Secondary slot (melee)
	{
		float fAimPosition[3];
		GetClosestToEyePosEntityBonePos(iClient, iInfectedTarget, fAimPosition);
		float fMeleeDistance = GetVectorDistance(g_fClientEyePos[iClient], fAimPosition, true);

		// Aim at target when in range
		if (fMeleeDistance <= g_fCvar_AimRange)
		{
			g_fSurvivorBot_MeleeAttackTime[iClient] = (GetGameTime() + (iMeleeType == 2 ? 3.0 : 1.0));
			SnapViewToPosition(iClient, fAimPosition);
		}

		// Start melee attack timing
		float fAttackRangeSqr = g_fCvar_AttackRange * g_fCvar_AttackRange;
		if (fMeleeDistance <= fAttackRangeSqr)
		{
			float fAttackTime = (iMeleeType == 2 ? GetRandomFloat(0.33, 0.8) : GetRandomFloat(0.1, 0.33));
			g_fSurvivorBot_MeleeAttackTime[iClient] = (GetGameTime() + fAttackTime);
		}

		// Execute attack
		if (GetGameTime() < g_fSurvivorBot_MeleeAttackTime[iClient])
		{
			bool bShouldShove = (GetRandomInt(1, (iMeleeType == 2 ? 200 : g_iCvar_ShoveChance)) == 1);
			iButtons |= (bShouldShove ? IN_ATTACK2 : IN_ATTACK);
		}

		// Approach target
		bool bStopApproaching = true;
		if (g_fCvar_ApproachRange > 0.0
			&& GetGameTime() > g_fSurvivorBot_MeleeApproachTime[iClient]
			&& !IsSurvivorBotBlindedByVomit(iClient)
			&& LBI_IsReachableEntity(iClient, iInfectedTarget))
		{
			float fTravelDist = GetVectorDistance(fInfectedOrigin, g_fClientAbsOrigin[iClient], true);
			if (fTravelDist != -1.0 && fTravelDist <= g_fCvar_ApproachRange)
			{
				float fMovePos[3]; fMovePos = fInfectedOrigin;
				SetMoveToPosition(iClient, fMovePos, 2, "ApproachMelee");
				bStopApproaching = false;
			}
		}
		if (bStopApproaching)
			ClearMoveToPosition(iClient, "ApproachMelee");
	}
	else if (iCurWeapon == iWpnSlots[0]) // Primary slot - consider switching to melee
	{
		ClearMoveToPosition(iClient);  // lef1: back on the gun, no melee approach running
		int iMeleeSwitchCount = ((iMeleeType != 2) ? g_iCvar_SwitchCount : g_iCvar_SwitchCount2);
		float fMeleeSwitchRange = (g_fCvar_SwitchRange * ((iMeleeType == 2) ? 1.5 : 1.0));

		if (fInfectedDist <= fMeleeSwitchRange)
		{
			bool bShouldSwitch = false;
			int iClientClass = -1;
			if (IsValidClient(iInfectedTarget))
				iClientClass = L4D2_GetPlayerZombieClass(iInfectedTarget);

			if (iClientClass != -1) // SI target
			{
				if (iClientClass != L4D2ZombieClass_Charger || L4D_GetPinnedSurvivor(iInfectedTarget) != 0 || L4D_IsPlayerStaggering(iInfectedTarget))
				{
					bShouldSwitch = true;
				}
			}
			else if (g_iSurvivorBot_NearbyInfectedCount[iClient] >= iMeleeSwitchCount)
			{
				bShouldSwitch = true;
			}

			if (bShouldSwitch)
			{
				SwitchWeaponSlot(iClient, 1);
				g_fSurvivorBot_MeleeApproachTime[iClient] = GetGameTime() + ((iMeleeType == 2) ? 2.0 : 0.66);
			}
		}
	}
}

// ===== HELPER FUNCTIONS =====

stock int GetWeaponClip1(int iWeapon)
{
	return (GetEntProp(iWeapon, Prop_Send, "m_iClip1"));
}

stock int GetTeamPlayerCount(int iTeam, bool bOnlyAlive = false, bool bOnlyBots = false)
{
	int iCount;
	int iTeamCount = GetTeamClientCount(iTeam);
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && (!bOnlyAlive || IsPlayerAlive(i)) && (!bOnlyBots || IsFakeClient(i)) && GetClientTeam(i) == iTeam)
		{
			iCount++;
			if (iCount >= iTeamCount) break;
		}
	}
	return iCount;
}

stock bool IsClientSurvivor(int iClient)
{
	return (IsValidClient(iClient) && GetClientTeam(iClient) == 2 && IsPlayerAlive(iClient));
}

stock bool IsValidClient(int iClient)
{
	return (1 <= iClient <= MaxClients && IsClientInGame(iClient));
}

stock void SetVectorToZero(float fVec[3])
{
	for (int i = 0; i < 3; i++) fVec[i] = 0.0;
}

stock bool GetEntityAbsOrigin(int iEntity, float fResult[3])
{
	if (!IsEntityExists(iEntity)) return false;
	GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", fResult);
	return (IsValidVector(fResult));
}

stock bool GetEntityCenteroid(int iEntity, float fResult[3])
{
	int iOffset;
	static char sClass[64];
	GetEntityAbsOrigin(iEntity, fResult);

	if (!GetEntityNetClass(iEntity, sClass, sizeof(sClass)) || (iOffset = FindSendPropInfo(sClass, "m_vecMins")) == -1)
		return false;

	float fMins[3], fMaxs[3];
	GetEntDataVector(iEntity, iOffset, fMins);
	GetEntPropVector(iEntity, Prop_Send, "m_vecMaxs", fMaxs);

	fResult[0] += (fMins[0] + fMaxs[0]) * 0.5;
	fResult[1] += (fMins[1] + fMaxs[1]) * 0.5;
	fResult[2] += (fMins[2] + fMaxs[2]) * 0.5;

	return true;
}

stock void GetClosestToEyePosEntityBonePos(int iClient, int iEntity, float fResult[3])
{
	GetEntityCenteroid(iEntity, fResult);
}

stock void SnapViewToPosition(int iClient, const float fTargetPos[3])
{
	float fEyePos[3]; GetClientEyePosition(iClient, fEyePos);
	float fVec[3]; MakeVectorFromPoints(fEyePos, fTargetPos, fVec);
	GetVectorAngles(fVec, fVec);
	TeleportEntity(iClient, NULL_VECTOR, fVec, NULL_VECTOR);
}

stock bool PressAttackButton(int iClient, int &iButtons)
{
	iButtons |= IN_ATTACK;
	return true;
}

stock void SetMoveToPosition(int iClient, const float fPos[3], int iPriority = 0, const char[] sName = "", float fTolerance = -1.0, float fDuration = 0.0, bool bIgnoreDamaging = false)
{
	// lef1: each call runs a VScript; send it at most every LEF_MOVE_INTERVAL seconds.
	float fNow = GetGameTime();
	if (g_bLefMoveIssued[iClient] && fNow < g_fSurvivorBot_NextMoveCommandTime[iClient])
		return;

	float vec[3]; vec = fPos;
	L4D2_CommandABot(iClient, 0, BOT_CMD_MOVE, vec);
	g_bLefMoveIssued[iClient] = true;
	g_fSurvivorBot_NextMoveCommandTime[iClient] = fNow + LEF_MOVE_INTERVAL;
}

stock void ClearMoveToPosition(int iClient, const char[] sName = "")
{
	// lef1: give the bot back to its own AI once, instead of leaving the last move order running.
	if (!g_bLefMoveIssued[iClient])
		return;

	g_bLefMoveIssued[iClient] = false;
	L4D2_CommandABot(iClient, 0, BOT_CMD_RESET);
}

stock int SurvivorHasMeleeWeapon(int iClient)
{
	int iWeapon = GetPlayerWeaponSlot(iClient, 1);
	if (!IsEntityExists(iWeapon))
		return 0;

	static char sClass[64];
	GetEdictClassname(iWeapon, sClass, sizeof(sClass));

	if (strcmp(sClass, "weapon_melee") == 0)
		return 1;

	if (strcmp(sClass, "weapon_chainsaw") == 0)
		return 2;

	return 0;
}

stock int GetClosestInfected(int iClient, float fMaxRangeSqr = 4000.0)
{
	int iClosest = -1;
	float fLastDist = -1.0;
	float fPos[3], fClientPos[3];
	GetClientEyePosition(iClient, fClientPos);

	int iEntity = -1;
	while ((iEntity = FindEntityByClassname(iEntity, "infected")) != INVALID_ENT_REFERENCE)
	{
		if (!IsEntityExists(iEntity) || !IsCommonAlive(iEntity))  // lef1: living commons only
			continue;

		GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", fPos);
		float fDist = GetVectorDistance(fClientPos, fPos, true);
		if (fDist <= fMaxRangeSqr && (fLastDist == -1.0 || fDist < fLastDist))
		{
			fLastDist = fDist;
			iClosest = iEntity;
		}
	}

	// Also check SI players
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || !IsPlayerAlive(i) || GetClientTeam(i) != 3 || L4D_IsPlayerGhost(i))
			continue;

		// lef1: never go melee on a Tank or a Boomer.
		L4D2ZombieClassType iClass = L4D2_GetPlayerZombieClass(i);
		if (iClass == L4D2ZombieClass_Tank || iClass == L4D2ZombieClass_Boomer)
			continue;

		GetClientEyePosition(i, fPos);
		float fDist = GetVectorDistance(fClientPos, fPos, true);
		if (fDist <= fMaxRangeSqr && (fLastDist == -1.0 || fDist < fLastDist))
		{
			fLastDist = fDist;
			iClosest = i;
		}
	}

	// lef1: only a target the bot can see.
	if (iClosest != -1 && !IsVisibleToBot(iClient, iClosest))
		return -1;

	return iClosest;
}

// lef1: a common infected that is still alive (dead ones linger a moment before they're removed).
stock bool IsCommonAlive(int iEntity)
{
	return (GetEntProp(iEntity, Prop_Data, "m_iHealth") > 0);
}

// lef1: nothing solid (world, doors, props) between the bot's eyes and the target's middle.
stock bool IsVisibleToBot(int iClient, int iTarget)
{
	float fEye[3], fEnd[3];
	GetClientEyePosition(iClient, fEye);
	if (!GetEntityCenteroid(iTarget, fEnd))
		return false;

	Handle hTrace = TR_TraceRayFilterEx(fEye, fEnd, MASK_SHOT, RayType_EndPoint, TraceFilter_IgnoreCharacters, iTarget);
	bool bVisible = !TR_DidHit(hTrace) || TR_GetEntityIndex(hTrace) == iTarget;
	delete hTrace;
	return bVisible;
}

public bool TraceFilter_IgnoreCharacters(int iEntity, int iContentsMask, any iTarget)
{
	if (iEntity == iTarget)
		return true;
	if (iEntity >= 1 && iEntity <= MaxClients)
		return false;

	static char sClass[16];
	GetEntityClassname(iEntity, sClass, sizeof(sClass));
	return (strcmp(sClass, "infected") != 0 && strcmp(sClass, "witch") != 0);
}

stock int GetInfectedCount(int iClient, float fRange)
{
	int iCount;
	float fPos[3], fClientPos[3];
	GetClientEyePosition(iClient, fClientPos);

	float fRangeSqr = fRange * fRange;  // lef1: GetVectorDistance(..., true) is squared
	int iEntity = -1;
	while ((iEntity = FindEntityByClassname(iEntity, "infected")) != INVALID_ENT_REFERENCE)
	{
		if (!IsEntityExists(iEntity) || !IsCommonAlive(iEntity))
			continue;

		GetEntPropVector(iEntity, Prop_Data, "m_vecAbsOrigin", fPos);
		if (GetVectorDistance(fClientPos, fPos, true) <= fRangeSqr)
			iCount++;
	}

	return iCount;
}

stock float GetClientDistance(int iClient, int iTarget, bool bSquared = false)
{
	float fPos[3], fTargetPos[3];
	GetClientAbsOrigin(iClient, fPos);
	GetClientAbsOrigin(iTarget, fTargetPos);
	return GetVectorDistance(fPos, fTargetPos, bSquared);
}

stock int GetClientInventory(int iClient, int iSlots[6])
{
	for (int i = 0; i <= 5; i++)
	{
		iSlots[i] = g_iClientInventory[iClient][i];
	}
	return 0;
}

stock bool IsEntityWeapon(int iEntity, bool bAllowNoAmmo = false)
{
	return IsEntityExists(iEntity);
}

stock void SwitchWeaponSlot(int iClient, int iSlot)
{
	int iWeapon = GetPlayerWeaponSlot(iClient, iSlot);
	if (IsEntityExists(iWeapon))
		SetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon", iWeapon);
}

stock bool IsSurvivorBotBlindedByVomit(int iClient)
{
	return false; // Simplified
}

stock bool LBI_IsReachableEntity(int iClient, int iEntity)
{
	return true; // Simplified
}

public Action OnSurvivorSwitchWeapon(int iClient, int iWeapon)
{
	return Plugin_Continue;
}
