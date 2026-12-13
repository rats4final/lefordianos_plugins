#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <clientprefs>
#include <colors>

#define PLUGIN_NAME        "L4D2 Santa Hats"
#define PLUGIN_AUTHOR      "CyberZoio"
#define PLUGIN_DESCRIPTION "Anexa gorro de Natal na cabeca de sobreviventes, infectados especiais e Witch com ajuste individual salvo (Modelo B.M.O.C.: Valve / Noel TF2)"
#define PLUGIN_VERSION     "1.5.3-lef1"

#define TEAM_SURVIVOR      2
#define TEAM_INFECTED      3

#define ZC_SMOKER          1
#define ZC_BOOMER          2
#define ZC_HUNTER          3
#define ZC_SPITTER         4
#define ZC_JOCKEY          5
#define ZC_CHARGER         6
#define ZC_TANK            8

#define MAX_EDICT_SAFE     1850

// Limites de seguranca para o ajuste individual dos jogadores
#define PLAYER_POS_MIN     -15.0
#define PLAYER_POS_MAX      15.0
#define PLAYER_SCALE_MIN     0.50
#define PLAYER_SCALE_MAX     2.00

// ============================================================================
// Modelo unico: B.M.O.C. Santa Hat (418 verts, skins 0=vermelho / 1=azul)
// ============================================================================

#define MODEL_SANTA_HAT    "models/santahats/santahat.mdl"

static const char g_sDownloadFiles[][] = {
	"models/santahats/santahat.mdl",
	"models/santahats/santahat.vvd",
	"models/santahats/santahat.dx90.vtx",
	"models/santahats/santahat.sw.vtx",
	"materials/models/santahats/xms_santahat.vmt",
	"materials/models/santahats/xms_santahat_blue.vmt",
	"materials/models/santahats/xms_santahat.vtf"
};

// Offsets padrao globais relativos ao attachment "eyes" (+X frente, +Y esquerda, +Z cima)
float g_fHatPos[3]   = {  -1.0, 0.0, -5.0 };
float g_fHatAng[3]   = { -45.0, 0.0,  0.0 };
float g_fHatScale    = 1.0;

// Offsets dedicados para Witch e Tank (calibraveis ao vivo por admin)
float g_fWitchPos[3] = {  -1.0,  0.0, -2.0 };
float g_fWitchAng[3] = {   0.0, -90.0, 45.0 };
float g_fTankPos[3]  = {  -5.5,  0.0,  5.0 };
float g_fTankAng[3]  = { -45.0,  0.0,  0.0 };

// ============================================================================
// Dados individuais por jogador (salvos via clientprefs)
// ============================================================================

enum struct PlayerHatPrefs
{
	bool  disabled;
	bool  hasCustom;
	bool  cookiesLoaded;
	bool  downloadFilterAllowed;
	bool  allowDownloadOk;
	float pos[3];
	float ang[3];
	float scale;
	int   skin;       // 0=Vermelho, 1=Azul
	int   posStepIdx; // 0=0.5, 1=1.0, 2=2.0
	int   angStepIdx; // 0=5.0, 1=15.0
}

static const float g_fPosSteps[3] = { 0.5, 1.0, 2.0 };
static const float g_fAngSteps[2] = { 5.0, 15.0 };

PlayerHatPrefs g_Prefs[MAXPLAYERS + 1];

// ============================================================================
// ConVars, Cookie e estado global
// ============================================================================

ConVar g_cvEnable;
ConVar g_cvSurvivors;
ConVar g_cvSpecials;
ConVar g_cvTank;
ConVar g_cvWitch;
ConVar g_cvTeamSkin;

Cookie g_hPrefsCookie;

int g_iClientHatRef[MAXPLAYERS + 1] = { INVALID_ENT_REFERENCE, ... };

// Controle de gorros em entidades NPC (Witch)
ArrayList g_aNpcHats;

// Mapeamento hatEntIndex -> ownerClient (para SDKHook_SetTransmit rapido)
int g_iHatOwnerClient[2049];

// ============================================================================
// Plugin Info & Lifecycle
// ============================================================================

public Plugin myinfo =
{
	name        = PLUGIN_NAME,
	author      = PLUGIN_AUTHOR,
	description = PLUGIN_DESCRIPTION,
	version     = PLUGIN_VERSION,
	url         = ""
};

bool g_bLateLoad = false;

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	g_bLateLoad = late;
	return APLRes_Success;
}

public void OnPluginStart()
{
	g_cvEnable    = CreateConVar("l4d2_santahat_enable",     "1",  "Ativa (1) ou desativa (0) os gorros de Natal.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvSurvivors = CreateConVar("l4d2_santahat_survivors",  "1",  "Colocar gorro nos sobreviventes (1=Sim, 0=Nao).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvSpecials  = CreateConVar("l4d2_santahat_specials",   "1",  "Colocar gorro nos infectados especiais (exceto Tank) (1=Sim, 0=Nao).", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvTank      = CreateConVar("l4d2_santahat_tank",       "0",  "Colocar gorro no Tank (1=Sim, 0=Nao). [AVISO: Em correcao de angulo/posicao - desativado por padrao]", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvWitch     = CreateConVar("l4d2_santahat_witch",      "0",  "Colocar gorro na Witch (1=Sim, 0=Nao). [AVISO: Em correcao de angulo/posicao - desativado por padrao]", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_cvTeamSkin  = CreateConVar("l4d2_santahat_skin_team",  "0",  "Cor do gorro: 0=todos vermelhos, 1=sobreviventes vermelho / infectados azul.", FCVAR_NOTIFY, true, 0.0, true, 1.0);

	AutoExecConfig(true, "l4d2_santa_hats");
	LoadTranslations("l4d2_santa_hats.phrases");

	g_hPrefsCookie = new Cookie("l4d2_santa_hats_prefs", "Preferencias individuais de posicao/rotacao/escala do gorro de Natal", CookieAccess_Protected);

	g_cvEnable.AddChangeHook(OnCvarChanged);
	g_cvSurvivors.AddChangeHook(OnCvarChanged);
	g_cvSpecials.AddChangeHook(OnCvarChanged);
	g_cvTank.AddChangeHook(OnCvarChanged);
	g_cvWitch.AddChangeHook(OnCvarChanged);
	g_cvTeamSkin.AddChangeHook(OnCvarChanged);

	HookEvent("player_spawn",        Event_PlayerSpawn,        EventHookMode_Post);
	HookEvent("player_death",        Event_PlayerDeath,        EventHookMode_Post);
	HookEvent("player_team",         Event_PlayerTeam,         EventHookMode_Post);
	HookEvent("player_bot_replace",  Event_BotReplace,         EventHookMode_Post);
	HookEvent("bot_player_replace",  Event_BotReplace,         EventHookMode_Post);
	HookEvent("round_start",         Event_RoundStart,         EventHookMode_PostNoCopy);
	HookEvent("round_end",           Event_RoundEnd,           EventHookMode_PostNoCopy);
	HookEvent("mission_lost",        Event_RoundEnd,           EventHookMode_PostNoCopy);
	HookEvent("witch_spawn",         Event_WitchSpawn,         EventHookMode_Post);

	RegConsoleCmd("sm_gorro",        Cmd_ToggleHat,    "Ativa ou desativa o gorro de Natal no seu personagem.");
	RegConsoleCmd("sm_santahat",     Cmd_ToggleHat,    "Ativa ou desativa o gorro de Natal no seu personagem.");
	RegConsoleCmd("sm_santahatmenu", Cmd_SantaHatMenu, "Abre o menu individual para ajustar seu gorro de Natal.");
	RegConsoleCmd("sm_gorromenu",    Cmd_SantaHatMenu, "Abre o menu individual para ajustar seu gorro de Natal.");

	RegAdminCmd("sm_santahatpos",      Cmd_SetPos,       ADMFLAG_GENERIC, "Ajusta offset padrao global: !santahatpos <x> <y> <z>");
	RegAdminCmd("sm_santahatang",      Cmd_SetAng,       ADMFLAG_GENERIC, "Ajusta rotacao padrao global: !santahatang <pitch> <yaw> <roll>");
	RegAdminCmd("sm_santahatscale",    Cmd_SetScale,     ADMFLAG_GENERIC, "Ajusta escala padrao global: !santahatscale <valor>");
	RegAdminCmd("sm_santahatwitchpos", Cmd_SetWitchPos,  ADMFLAG_GENERIC, "Ajusta offset da Witch: !santahatwitchpos <x> <y> <z>");
	RegAdminCmd("sm_santahatwitchang", Cmd_SetWitchAng,  ADMFLAG_GENERIC, "Ajusta rotacao da Witch: !santahatwitchang <pitch> <yaw> <roll>");
	RegAdminCmd("sm_santahattankpos",  Cmd_SetTankPos,   ADMFLAG_GENERIC, "Ajusta offset do Tank: !santahattankpos <x> <y> <z>");
	RegAdminCmd("sm_santahattankang",  Cmd_SetTankAng,   ADMFLAG_GENERIC, "Ajusta rotacao do Tank: !santahattankang <pitch> <yaw> <roll>");
	RegAdminCmd("sm_santahatinfo",     Cmd_HatInfo,      ADMFLAG_GENERIC, "Mostra posicao, angulo e escala padrao atuais.");
	RegAdminCmd("sm_santahatreload",   Cmd_HatReload,    ADMFLAG_GENERIC, "Recria todos os gorros ativos no mapa.");

	g_aNpcHats = new ArrayList();

	for (int i = 0; i <= MAXPLAYERS; i++)
	{
		g_iClientHatRef[i] = INVALID_ENT_REFERENCE;
		ResetClientPrefs(i);
	}

	// Suporte a late-load: se carregado com mapa ja rodando, registra downloads e precache na hora
	if (g_bLateLoad)
	{
		RegisterDownloadsAndPrecache();
	}

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i))
		{
			InitClientDownloadCheck(i);
			if (!IsFakeClient(i) && AreClientCookiesCached(i))
			{
				OnClientCookiesCached(i);
			}
		}
	}
}

public void OnPluginEnd()
{
	RemoveAllHats();
}

public void OnMapStart()
{
	RegisterDownloadsAndPrecache();

	if (g_aNpcHats != null)
	{
		g_aNpcHats.Clear();
	}
}

void RegisterDownloadsAndPrecache()
{
	PrecacheModel(MODEL_SANTA_HAT, true);

	for (int i = 0; i < sizeof(g_sDownloadFiles); i++)
	{
		AddFileToDownloadsTable(g_sDownloadFiles[i]);
	}
}

public void OnMapEnd()
{
	RemoveAllHats();
}

public void OnClientPutInServer(int client)
{
	InitClientDownloadCheck(client);
	if (!IsFakeClient(client) && AreClientCookiesCached(client) && !g_Prefs[client].cookiesLoaded)
	{
		OnClientCookiesCached(client);
	}
}

public void OnClientDisconnect(int client)
{
	RemoveClientHat(client);
	ResetClientPrefs(client);
}

public void OnClientCookiesCached(int client)
{
	if (client <= 0 || client > MaxClients || IsFakeClient(client))
	{
		return;
	}

	char raw[128];
	g_hPrefsCookie.Get(client, raw, sizeof(raw));

	if (raw[0] != '\0')
	{
		char parts[9][16];
		int count = ExplodeString(raw, ";", parts, sizeof(parts), sizeof(parts[]));
		if (count >= 8)
		{
			g_Prefs[client].disabled  = (StringToInt(parts[0]) != 0);
			g_Prefs[client].hasCustom = true;
			g_Prefs[client].pos[0]    = ClampFloat(StringToFloat(parts[1]), PLAYER_POS_MIN, PLAYER_POS_MAX);
			g_Prefs[client].pos[1]    = ClampFloat(StringToFloat(parts[2]), PLAYER_POS_MIN, PLAYER_POS_MAX);
			g_Prefs[client].pos[2]    = ClampFloat(StringToFloat(parts[3]), PLAYER_POS_MIN, PLAYER_POS_MAX);
			g_Prefs[client].ang[0]    = NormalizeAngle(StringToFloat(parts[4]));
			g_Prefs[client].ang[1]    = NormalizeAngle(StringToFloat(parts[5]));
			g_Prefs[client].ang[2]    = NormalizeAngle(StringToFloat(parts[6]));
			g_Prefs[client].scale     = ClampFloat(StringToFloat(parts[7]), PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);
			g_Prefs[client].skin      = (count >= 9 && StringToInt(parts[8]) == 1) ? 1 : 0;
		}
	}

	g_Prefs[client].cookiesLoaded = true;

	if (IsClientInGame(client) && IsPlayerAlive(client) && CanClientUseHats(client))
	{
		if (g_Prefs[client].disabled)
		{
			RemoveClientHat(client);
		}
		else
		{
			AttachPlayerHat(client);
		}
	}
}

void ResetClientPrefs(int client)
{
	g_Prefs[client].disabled              = false;
	g_Prefs[client].hasCustom             = false;
	g_Prefs[client].cookiesLoaded         = false;
	g_Prefs[client].downloadFilterAllowed = false;
	g_Prefs[client].allowDownloadOk       = true;
	g_Prefs[client].pos                   = g_fHatPos;
	g_Prefs[client].ang                   = g_fHatAng;
	g_Prefs[client].scale                 = g_fHatScale;
	g_Prefs[client].skin                  = 0;
	g_Prefs[client].posStepIdx            = 0;
	g_Prefs[client].angStepIdx            = 0;
}

void SaveClientPrefs(int client)
{
	if (!IsValidClient(client) || IsFakeClient(client) || !AreClientCookiesCached(client))
	{
		return;
	}

	if (!g_Prefs[client].hasCustom && !g_Prefs[client].disabled && g_Prefs[client].skin == 0)
	{
		g_hPrefsCookie.Set(client, "");
		return;
	}

	char raw[128];
	Format(raw, sizeof(raw), "%d;%.2f;%.2f;%.2f;%.1f;%.1f;%.1f;%.2f;%d",
		g_Prefs[client].disabled ? 1 : 0,
		g_Prefs[client].pos[0], g_Prefs[client].pos[1], g_Prefs[client].pos[2],
		g_Prefs[client].ang[0], g_Prefs[client].ang[1], g_Prefs[client].ang[2],
		g_Prefs[client].scale,
		g_Prefs[client].skin);
	g_hPrefsCookie.Set(client, raw);
}

void InitClientDownloadCheck(int client)
{
	if (client <= 0 || client > MaxClients)
	{
		return;
	}

	if (IsFakeClient(client))
	{
		g_Prefs[client].downloadFilterAllowed = true;
		g_Prefs[client].allowDownloadOk = true;
		return;
	}

	// Fail-closed ate confirmar cl_downloadfilter e cl_allowdownload do cliente
	g_Prefs[client].downloadFilterAllowed = false;
	g_Prefs[client].allowDownloadOk = true;

	int userid = GetClientUserId(client);
	QueryClientConVar(client, "cl_downloadfilter", ConVarQuery_ClientDownloads, userid);
	QueryClientConVar(client, "cl_allowdownload",  ConVarQuery_ClientDownloads, userid);
}

public void ConVarQuery_ClientDownloads(QueryCookie cookie, int client, ConVarQueryResult result, const char[] cvarName, const char[] cvarValue, any userid)
{
	if (client <= 0 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client) || GetClientUserId(client) != userid)
	{
		return;
	}

	if (StrEqual(cvarName, "cl_downloadfilter", false))
	{
		// Fail-closed: mostra gorros apenas para quem usa "all" ou "nosounds"
		g_Prefs[client].downloadFilterAllowed = (result == ConVarQuery_Okay &&
			(StrEqual(cvarValue, "all", false) || StrEqual(cvarValue, "nosounds", false)));
	}
	else if (StrEqual(cvarName, "cl_allowdownload", false))
	{
		g_Prefs[client].allowDownloadOk = (result == ConVarQuery_Okay && StringToInt(cvarValue) != 0);
	}

	if (!CanClientUseHats(client))
	{
		RemoveClientHat(client);
		return;
	}

	if (g_cvEnable.BoolValue && IsPlayerAlive(client) && !g_Prefs[client].disabled && g_iClientHatRef[client] == INVALID_ENT_REFERENCE)
	{
		AttachPlayerHat(client);
	}
}

bool CanClientUseHats(int client)
{
	if (client <= 0 || client > MaxClients || !IsClientInGame(client))
	{
		return false;
	}
	if (IsFakeClient(client))
	{
		return true;
	}
	return (g_Prefs[client].downloadFilterAllowed && g_Prefs[client].allowDownloadOk);
}

bool CheckClientDownloadsForCommand(int client)
{
	if (CanClientUseHats(client))
	{
		return true;
	}

	CPrintToChat(client, "%t", "SH_Downloads");
	return false;
}

public void OnEntityCreated(int entity, const char[] classname)
{
	if (!g_cvEnable.BoolValue)
	{
		return;
	}

	if (StrEqual(classname, "witch"))
	{
		if (g_cvWitch.BoolValue)
		{
			SDKHook(entity, SDKHook_SpawnPost, OnWitchSpawnPost);
		}
	}
}

public void OnEntityDestroyed(int entity)
{
	if (entity > 0 && entity < sizeof(g_iHatOwnerClient))
	{
		g_iHatOwnerClient[entity] = 0;
	}

	if (entity <= MaxClients || !IsValidEntity(entity))
	{
		return;
	}

	char cls[32];
	GetEntityClassname(entity, cls, sizeof(cls));
	if (StrEqual(cls, "prop_dynamic") || StrEqual(cls, "prop_dynamic_override"))
	{
		int ref = EntIndexToEntRef(entity);
		if (g_aNpcHats != null)
		{
			int idx = g_aNpcHats.FindValue(ref);
			if (idx != -1)
			{
				g_aNpcHats.Erase(idx);
			}
		}
	}
}

// ============================================================================
// Eventos
// ============================================================================

public void OnCvarChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	RebuildAllHats();
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	if (g_aNpcHats != null)
	{
		g_aNpcHats.Clear();
	}
	CreateTimer(1.0, Timer_RebuildAll, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	RemoveAllHats();
}

public void Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
	if (!g_cvEnable.BoolValue)
	{
		return;
	}

	int userid = event.GetInt("userid");
	CreateTimer(0.25, Timer_AttachPlayerHat, userid, TIMER_FLAG_NO_MAPCHANGE);
}

public void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client > 0)
	{
		RemoveClientHat(client);
	}
}

public void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client > 0)
	{
		RemoveClientHat(client);
		if (g_cvEnable.BoolValue)
		{
			CreateTimer(0.3, Timer_AttachPlayerHat, event.GetInt("userid"), TIMER_FLAG_NO_MAPCHANGE);
		}
	}
}

public void Event_BotReplace(Event event, const char[] name, bool dontBroadcast)
{
	int player = GetClientOfUserId(event.GetInt("player"));
	int bot    = GetClientOfUserId(event.GetInt("bot"));

	if (player > 0) RemoveClientHat(player);
	if (bot > 0)    RemoveClientHat(bot);

	if (g_cvEnable.BoolValue)
	{
		if (player > 0) CreateTimer(0.25, Timer_AttachPlayerHat, GetClientUserId(player), TIMER_FLAG_NO_MAPCHANGE);
		if (bot > 0)    CreateTimer(0.25, Timer_AttachPlayerHat, GetClientUserId(bot), TIMER_FLAG_NO_MAPCHANGE);
	}
}

public void Event_WitchSpawn(Event event, const char[] name, bool dontBroadcast)
{
	if (!g_cvEnable.BoolValue || !g_cvWitch.BoolValue)
	{
		return;
	}

	int witch = event.GetInt("witchid");
	if (witch > MaxClients && IsValidEntity(witch))
	{
		CreateTimer(0.2, Timer_AttachNpcHat, EntIndexToEntRef(witch), TIMER_FLAG_NO_MAPCHANGE);
	}
}

public void OnWitchSpawnPost(int entity)
{
	if (!g_cvEnable.BoolValue || !g_cvWitch.BoolValue)
	{
		return;
	}

	CreateTimer(0.2, Timer_AttachNpcHat, EntIndexToEntRef(entity), TIMER_FLAG_NO_MAPCHANGE);
}

// ============================================================================
// Timers
// ============================================================================

public Action Timer_RebuildAll(Handle timer)
{
	RebuildAllHats();
	return Plugin_Stop;
}

public Action Timer_AttachPlayerHat(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (client > 0)
	{
		AttachPlayerHat(client);
	}
	return Plugin_Stop;
}

public Action Timer_AttachNpcHat(Handle timer, int entRef)
{
	int ent = EntRefToEntIndex(entRef);
	if (ent == INVALID_ENT_REFERENCE || !IsValidEntity(ent))
	{
		return Plugin_Stop;
	}

	AttachNpcHat(ent);
	return Plugin_Stop;
}

// ============================================================================
// Logica de criacao, atualizacao ao vivo e remocao dos gorros
// ============================================================================

void AttachPlayerHat(int client)
{
	RemoveClientHat(client);

	if (!g_cvEnable.BoolValue || !IsValidClient(client) || !IsPlayerAlive(client))
	{
		return;
	}

	if (g_Prefs[client].disabled || !CanClientUseHats(client))
	{
		return;
	}

	int team = GetClientTeam(client);
	if (team == TEAM_SURVIVOR)
	{
		if (!g_cvSurvivors.BoolValue)
		{
			return;
		}
	}
	else if (team == TEAM_INFECTED)
	{
		int zc = GetEntProp(client, Prop_Send, "m_zombieClass");
		if (zc == ZC_TANK)
		{
			if (!g_cvTank.BoolValue)
			{
				return;
			}
		}
		else if (!g_cvSpecials.BoolValue)
		{
			return;
		}
	}
	else
	{
		return;
	}

	if (GetEntityCount() >= MAX_EDICT_SAFE)
	{
		return;
	}

	float pos[3], ang[3], scale;
	GetOffsetsForPlayer(client, pos, ang, scale);

	int skin = GetSkinForPlayer(client);

	int hat = CreateHatEntity(client, MODEL_SANTA_HAT, pos, ang, scale, skin);
	if (hat == -1)
	{
		return;
	}

	g_iClientHatRef[client] = EntIndexToEntRef(hat);
	g_iHatOwnerClient[hat] = client;
	HookHatTransmit(hat);
}

// Atualiza posicao/angulo/escala do gorro do jogador instantaneamente sem recriar a entidade
void UpdateClientHatTransform(int client)
{
	if (!IsValidClient(client) || !IsPlayerAlive(client) || g_Prefs[client].disabled || !CanClientUseHats(client))
	{
		return;
	}

	int ref = g_iClientHatRef[client];
	if (ref == INVALID_ENT_REFERENCE)
	{
		AttachPlayerHat(client);
		return;
	}

	int hat = EntRefToEntIndex(ref);
	if (hat == INVALID_ENT_REFERENCE || !IsValidEntity(hat))
	{
		AttachPlayerHat(client);
		return;
	}

	float pos[3], ang[3], scale;
	GetOffsetsForPlayer(client, pos, ang, scale);

	SetEntProp(hat, Prop_Send, "m_nSkin", GetSkinForPlayer(client));
	SetEntPropFloat(hat, Prop_Send, "m_flModelScale", scale);
	TeleportEntity(hat, pos, ang, NULL_VECTOR);
}

int GetSkinForPlayer(int client)
{
	int team = GetClientTeam(client);
	if (team == TEAM_INFECTED && g_cvTeamSkin.BoolValue)
	{
		return 1;
	}
	if (!IsFakeClient(client))
	{
		return g_Prefs[client].skin;
	}
	return 0;
}

void AttachNpcHat(int entity)
{
	if (!g_cvEnable.BoolValue || !g_cvWitch.BoolValue || entity <= MaxClients || !IsValidEntity(entity))
	{
		return;
	}

	if (GetEntityCount() >= MAX_EDICT_SAFE)
	{
		return;
	}

	char cls[32];
	GetEntityClassname(entity, cls, sizeof(cls));
	if (!StrEqual(cls, "witch"))
	{
		return;
	}

	if (GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
	{
		return;
	}

	float pos[3], ang[3], scale;
	pos   = g_fWitchPos;
	ang   = g_fWitchAng;
	scale = g_fHatScale * 0.95;

	int skin = g_cvTeamSkin.BoolValue ? 1 : 0;

	int hat = CreateHatEntity(entity, MODEL_SANTA_HAT, pos, ang, scale, skin, "forward");
	if (hat == -1)
	{
		return;
	}

	g_iHatOwnerClient[hat] = 0;
	HookHatTransmit(hat);

	if (g_aNpcHats != null)
	{
		g_aNpcHats.Push(EntIndexToEntRef(hat));
	}
}

void HookHatTransmit(int ent)
{
	int flags = GetEdictFlags(ent);
	if (flags & FL_EDICT_ALWAYS)
	{
		SetEdictFlags(ent, flags & ~FL_EDICT_ALWAYS);
	}
	SDKHook(ent, SDKHook_SetTransmit, Hook_HatSetTransmit);
}

static const char g_sHeadAttachments[][] = {
	"eyes",
	"forward",
	"mouth",
	"smoker_mouth",
	"head"
};

void GetPreferredAttachmentName(int target, char[] buffer, int maxlen)
{
	if (target > 0 && target <= MaxClients && IsClientInGame(target))
	{
		if (GetClientTeam(target) == TEAM_SURVIVOR)
		{
			strcopy(buffer, maxlen, "eyes");
			return;
		}

		if (GetClientTeam(target) == TEAM_INFECTED)
		{
			int zc = GetEntProp(target, Prop_Send, "m_zombieClass");
			switch (zc)
			{
				case ZC_BOOMER, ZC_SPITTER, ZC_TANK:
				{
					strcopy(buffer, maxlen, "mouth");
					return;
				}
				case ZC_SMOKER:
				{
					strcopy(buffer, maxlen, "smoker_mouth");
					return;
				}
				default:
				{
					strcopy(buffer, maxlen, "forward");
					return;
				}
			}
		}
	}

	strcopy(buffer, maxlen, "forward");
}

int CreateHatEntity(int target, const char[] model, const float offset[3], const float angles[3], float scale, int skin, const char[] preferredAttachment = "")
{
	int hat = CreateEntityByName("prop_dynamic_override");
	if (hat == -1)
	{
		return -1;
	}

	DispatchKeyValue(hat, "model", model);
	DispatchKeyValue(hat, "solid", "0");
	DispatchKeyValue(hat, "disableshadows", "1");
	DispatchKeyValue(hat, "disablereceiveshadows", "1");
	DispatchKeyValue(hat, "spawnflags", "256");

	if (!DispatchSpawn(hat))
	{
		RemoveEntity(hat);
		return -1;
	}

	SetEntProp(hat, Prop_Send, "m_nSolidType", 0);
	SetEntProp(hat, Prop_Send, "m_CollisionGroup", 2);
	SetEntProp(hat, Prop_Send, "m_nSkin", skin);

	if (scale > 0.05 && scale != 1.0)
	{
		SetEntPropFloat(hat, Prop_Send, "m_flModelScale", scale);
	}

	SetVariantString("!activator");
	AcceptEntityInput(hat, "SetParent", target, hat, 0);

	// Tenta primeiro o attachment nativo da classe (evita spam de ERROR no console)
	bool attached = false;
	bool usedMouth = false;

	char firstAttach[32];
	if (preferredAttachment[0] != '\0')
	{
		strcopy(firstAttach, sizeof(firstAttach), preferredAttachment);
	}
	else
	{
		GetPreferredAttachmentName(target, firstAttach, sizeof(firstAttach));
	}

	SetVariantString(firstAttach);
	AcceptEntityInput(hat, "SetParentAttachment", hat, hat, 0);
	if (GetEntProp(hat, Prop_Send, "m_iParentAttachment") > 0)
	{
		attached = true;
		usedMouth = (StrContains(firstAttach, "mouth", false) != -1);
	}

	// Fallback apenas para modelos customizados que nao tenham o attachment padrao
	if (!attached)
	{
		for (int i = 0; i < sizeof(g_sHeadAttachments); i++)
		{
			if (StrEqual(g_sHeadAttachments[i], firstAttach, false))
			{
				continue;
			}
			SetVariantString(g_sHeadAttachments[i]);
			AcceptEntityInput(hat, "SetParentAttachment", hat, hat, 0);
			if (GetEntProp(hat, Prop_Send, "m_iParentAttachment") > 0)
			{
				attached = true;
				usedMouth = (StrContains(g_sHeadAttachments[i], "mouth", false) != -1);
				break;
			}
		}
	}

	if (!attached)
	{
		RemoveEntity(hat);
		return -1;
	}

	float finalPos[3];
	finalPos = offset;
	if (usedMouth)
	{
		// Attachment "mouth" fica um pouco abaixo de "eyes", compensa subindo no eixo Z
		finalPos[2] += 4.0;
	}

	TeleportEntity(hat, finalPos, angles, NULL_VECTOR);
	return hat;
}

void GetOffsetsForPlayer(int client, float pos[3], float ang[3], float &scale)
{
	int team = GetClientTeam(client);

	// Sobrevivente humano com ajuste individual salvo usa sua propria calibracao
	if (team == TEAM_SURVIVOR && !IsFakeClient(client) && g_Prefs[client].hasCustom)
	{
		pos   = g_Prefs[client].pos;
		ang   = g_Prefs[client].ang;
		scale = g_Prefs[client].scale;
		return;
	}

	pos   = g_fHatPos;
	ang   = g_fHatAng;
	scale = g_fHatScale;

	if (team == TEAM_INFECTED)
	{
		int zc = GetEntProp(client, Prop_Send, "m_zombieClass");
		switch (zc)
		{
			case ZC_TANK:
			{
				pos   = g_fTankPos;
				ang   = g_fTankAng;
				scale *= 1.35;
			}
			case ZC_BOOMER:
			{
				pos[2] += 1.0;
				scale *= 1.15;
			}
			case ZC_CHARGER:
			{
				pos[2] += 1.0;
				scale *= 1.15;
			}
			case ZC_JOCKEY:
			{
				scale *= 0.90;
			}
		}
	}
}

void RemoveClientHat(int client)
{
	if (client <= 0 || client > MaxClients)
	{
		return;
	}

	int ref = g_iClientHatRef[client];
	g_iClientHatRef[client] = INVALID_ENT_REFERENCE;

	if (ref != INVALID_ENT_REFERENCE)
	{
		int ent = EntRefToEntIndex(ref);
		if (ent != INVALID_ENT_REFERENCE && IsValidEntity(ent))
		{
			g_iHatOwnerClient[ent] = 0;
			SDKUnhook(ent, SDKHook_SetTransmit, Hook_HatSetTransmit);
			RemoveEntity(ent);
		}
	}
}

void RemoveAllHats()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		RemoveClientHat(i);
	}

	if (g_aNpcHats != null)
	{
		for (int i = g_aNpcHats.Length - 1; i >= 0; i--)
		{
			int ref = g_aNpcHats.Get(i);
			int ent = EntRefToEntIndex(ref);
			if (ent != INVALID_ENT_REFERENCE && IsValidEntity(ent))
			{
				RemoveEntity(ent);
			}
		}
		g_aNpcHats.Clear();
	}
}

void RebuildAllHats()
{
	RemoveAllHats();

	if (!g_cvEnable.BoolValue)
	{
		return;
	}

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidClient(i) && IsPlayerAlive(i))
		{
			AttachPlayerHat(i);
		}
	}

	if (g_cvWitch.BoolValue)
	{
		int ent = -1;
		while ((ent = FindEntityByClassname(ent, "witch")) != -1)
		{
			AttachNpcHat(ent);
		}
	}
}

// ============================================================================
// Visibilidade em 1a / 3a pessoa e modo Ghost de Infectados
// ============================================================================

public Action Hook_HatSetTransmit(int entity, int client)
{
	if (entity <= 0 || entity >= sizeof(g_iHatOwnerClient))
	{
		return Plugin_Continue;
	}

	// Esconde TODOS os gorros (jogadores, especiais, Witch e comuns) para quem desativou downloads personalizados (zero ERROR)
	if (!CanClientUseHats(client))
	{
		return Plugin_Handled;
	}

	int owner = g_iHatOwnerClient[entity];
	if (owner == 0)
	{
		return Plugin_Continue;
	}

	if (!IsValidClient(owner) || !IsPlayerAlive(owner))
	{
		return Plugin_Handled;
	}

	if (GetClientTeam(owner) == TEAM_INFECTED && GetEntProp(owner, Prop_Send, "m_isGhost") == 1)
	{
		return Plugin_Handled;
	}

	if (client == owner)
	{
		if (IsInThirdPersonState(owner))
		{
			return Plugin_Continue;
		}
		return Plugin_Handled;
	}

	if (!IsPlayerAlive(client))
	{
		int obsMode = GetEntProp(client, Prop_Send, "m_iObserverMode");
		if (obsMode == 4) // OBS_MODE_IN_EYE
		{
			int obsTarget = GetEntPropEnt(client, Prop_Send, "m_hObserverTarget");
			if (obsTarget == owner)
			{
				return Plugin_Handled;
			}
		}
	}

	return Plugin_Continue;
}

bool IsInThirdPersonState(int client)
{
	if (GetEntPropFloat(client, Prop_Send, "m_TimeForceExternalView") > GetGameTime())
	{
		return true;
	}

	if (GetClientTeam(client) == TEAM_SURVIVOR)
	{
		if (GetEntProp(client, Prop_Send, "m_isIncapacitated") == 1)
			return true;
		if (GetEntProp(client, Prop_Send, "m_isHangingFromLedge") == 1)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_pounceAttacker") > 0)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_jockeyAttacker") > 0)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_pummelAttacker") > 0)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_carryAttacker") > 0)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_tongueOwner") > 0)
			return true;
		if (GetEntPropEnt(client, Prop_Send, "m_reviveTarget") > 0)
			return true;
	}

	return false;
}

// ============================================================================
// Menu Individual (!santahatmenu / !gorromenu)
// ============================================================================

public Action Cmd_SantaHatMenu(int client, int args)
{
	if (!IsValidClient(client))
	{
		return Plugin_Handled;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return Plugin_Handled;
	}

	if (!g_cvEnable.BoolValue)
	{
		CPrintToChat(client, "%t", "SH_ServerOff");
		return Plugin_Handled;
	}

	ShowMainHatMenu(client);
	return Plugin_Handled;
}

void EnsureCustomInit(int client)
{
	if (!g_Prefs[client].hasCustom)
	{
		g_Prefs[client].pos   = g_fHatPos;
		g_Prefs[client].ang   = g_fHatAng;
		g_Prefs[client].scale = g_fHatScale;
		g_Prefs[client].hasCustom = true;
	}
}

void ShowMainHatMenu(int client)
{
	float pos[3], ang[3], scale;
	if (g_Prefs[client].hasCustom)
	{
		pos   = g_Prefs[client].pos;
		ang   = g_Prefs[client].ang;
		scale = g_Prefs[client].scale;
	}
	else
	{
		pos   = g_fHatPos;
		ang   = g_fHatAng;
		scale = g_fHatScale;
	}

	Menu menu = new Menu(MenuHandler_Main);
	menu.SetTitle("%T\nPos: %.1f, %.1f, %.1f | Ang: %.0f, %.0f, %.0f\n%T: %.2f (%T)",
		"SH_MainTitle", client,
		pos[0], pos[1], pos[2],
		ang[0], ang[1], ang[2],
		"SH_Size", client, scale,
		g_Prefs[client].hasCustom ? "SH_Custom" : "SH_Default", client);

	char item[64];
	Format(item, sizeof(item), "%T", g_Prefs[client].disabled ? "SH_ItemHatOff" : "SH_ItemHatOn", client);
	menu.AddItem("toggle", item);
	Format(item, sizeof(item), "%T", g_Prefs[client].skin == 1 ? "SH_ItemBlue" : "SH_ItemRed", client);
	menu.AddItem("color",  item);
	Format(item, sizeof(item), "%T", "SH_ItemPos", client);   menu.AddItem("pos",   item);
	Format(item, sizeof(item), "%T", "SH_ItemAng", client);   menu.AddItem("ang",   item);
	Format(item, sizeof(item), "%T", "SH_ItemScale", client); menu.AddItem("scale", item);
	Format(item, sizeof(item), "%T", "SH_ItemReset", client); menu.AddItem("reset", item);

	menu.ExitButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Main(Menu menu, MenuAction action, int client, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}

	if (action != MenuAction_Select || !IsValidClient(client))
	{
		return 0;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return 0;
	}

	char info[16];
	menu.GetItem(param2, info, sizeof(info));

	if (StrEqual(info, "toggle"))
	{
		g_Prefs[client].disabled = !g_Prefs[client].disabled;
		if (g_Prefs[client].disabled)
		{
			RemoveClientHat(client);
		}
		else
		{
			AttachPlayerHat(client);
		}
		SaveClientPrefs(client);
		ShowMainHatMenu(client);
	}
	else if (StrEqual(info, "color"))
	{
		g_Prefs[client].skin = (g_Prefs[client].skin == 0) ? 1 : 0;
		SaveClientPrefs(client);
		UpdateClientHatTransform(client);
		ShowMainHatMenu(client);
	}
	else if (StrEqual(info, "pos"))
	{
		ShowPosHatMenu(client);
	}
	else if (StrEqual(info, "ang"))
	{
		ShowAngHatMenu(client);
	}
	else if (StrEqual(info, "scale"))
	{
		ShowScaleHatMenu(client);
	}
	else if (StrEqual(info, "reset"))
	{
		g_Prefs[client].hasCustom = false;
		g_Prefs[client].pos       = g_fHatPos;
		g_Prefs[client].ang       = g_fHatAng;
		g_Prefs[client].scale     = g_fHatScale;
		g_Prefs[client].skin      = 0;
		SaveClientPrefs(client);
		UpdateClientHatTransform(client);
		CPrintToChat(client, "%t", "SH_Reset");
		ShowMainHatMenu(client);
	}

	return 0;
}

void ShowPosHatMenu(int client)
{
	EnsureCustomInit(client);
	float step = g_fPosSteps[g_Prefs[client].posStepIdx];

	Menu menu = new Menu(MenuHandler_Pos);
	menu.SetTitle("%T\nX: %.1f  |  Y: %.1f  |  Z: %.1f\n%T", "SH_PosTitle", client,
		g_Prefs[client].pos[0], g_Prefs[client].pos[1], g_Prefs[client].pos[2], "SH_ThirdPerson", client);

	char line[64];
	Format(line, sizeof(line), "%T (+%.1f X)", "SH_Forward", client, step); menu.AddItem("x+", line);
	Format(line, sizeof(line), "%T (-%.1f X)", "SH_Back", client, step); menu.AddItem("x-", line);
	Format(line, sizeof(line), "%T (+%.1f Y)", "SH_Left", client, step); menu.AddItem("y+", line);
	Format(line, sizeof(line), "%T (-%.1f Y)", "SH_Right", client, step); menu.AddItem("y-", line);
	Format(line, sizeof(line), "%T (+%.1f Z)", "SH_Up", client, step); menu.AddItem("z+", line);
	Format(line, sizeof(line), "%T (-%.1f Z)", "SH_Down", client, step); menu.AddItem("z-", line);
	Format(line, sizeof(line), "%T: [%.1f]", "SH_Step", client, step); menu.AddItem("step", line);

	menu.ExitBackButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Pos(Menu menu, MenuAction action, int client, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}

	if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		if (IsValidClient(client)) ShowMainHatMenu(client);
		return 0;
	}

	if (action != MenuAction_Select || !IsValidClient(client))
	{
		return 0;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return 0;
	}

	EnsureCustomInit(client);
	float step = g_fPosSteps[g_Prefs[client].posStepIdx];

	char info[16];
	menu.GetItem(param2, info, sizeof(info));

	if (StrEqual(info, "x+"))      g_Prefs[client].pos[0] = ClampFloat(g_Prefs[client].pos[0] + step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "x-")) g_Prefs[client].pos[0] = ClampFloat(g_Prefs[client].pos[0] - step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "y+")) g_Prefs[client].pos[1] = ClampFloat(g_Prefs[client].pos[1] + step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "y-")) g_Prefs[client].pos[1] = ClampFloat(g_Prefs[client].pos[1] - step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "z+")) g_Prefs[client].pos[2] = ClampFloat(g_Prefs[client].pos[2] + step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "z-")) g_Prefs[client].pos[2] = ClampFloat(g_Prefs[client].pos[2] - step, PLAYER_POS_MIN, PLAYER_POS_MAX);
	else if (StrEqual(info, "step"))
	{
		g_Prefs[client].posStepIdx = (g_Prefs[client].posStepIdx + 1) % sizeof(g_fPosSteps);
		ShowPosHatMenu(client);
		return 0;
	}

	SaveClientPrefs(client);
	UpdateClientHatTransform(client);
	ShowPosHatMenu(client);
	return 0;
}

void ShowAngHatMenu(int client)
{
	EnsureCustomInit(client);
	float step = g_fAngSteps[g_Prefs[client].angStepIdx];

	Menu menu = new Menu(MenuHandler_Ang);
	menu.SetTitle("%T\nPitch: %.0f  |  Yaw: %.0f  |  Roll: %.0f", "SH_AngTitle", client,
		g_Prefs[client].ang[0], g_Prefs[client].ang[1], g_Prefs[client].ang[2]);

	char line[64];
	Format(line, sizeof(line), "%T (+%.0f Pitch)", "SH_Tilt", client, step); menu.AddItem("p+", line);
	Format(line, sizeof(line), "%T (-%.0f Pitch)", "SH_Tilt", client, step); menu.AddItem("p-", line);
	Format(line, sizeof(line), "%T (+%.0f Yaw)", "SH_Turn", client, step); menu.AddItem("y+", line);
	Format(line, sizeof(line), "%T (-%.0f Yaw)", "SH_Turn", client, step); menu.AddItem("y-", line);
	Format(line, sizeof(line), "%T (+%.0f Roll)", "SH_Roll", client, step); menu.AddItem("r+", line);
	Format(line, sizeof(line), "%T (-%.0f Roll)", "SH_Roll", client, step); menu.AddItem("r-", line);
	Format(line, sizeof(line), "%T: [%.0f]", "SH_StepDeg", client, step); menu.AddItem("step", line);

	menu.ExitBackButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Ang(Menu menu, MenuAction action, int client, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}

	if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		if (IsValidClient(client)) ShowMainHatMenu(client);
		return 0;
	}

	if (action != MenuAction_Select || !IsValidClient(client))
	{
		return 0;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return 0;
	}

	EnsureCustomInit(client);
	float step = g_fAngSteps[g_Prefs[client].angStepIdx];

	char info[16];
	menu.GetItem(param2, info, sizeof(info));

	if (StrEqual(info, "p+"))      g_Prefs[client].ang[0] = NormalizeAngle(g_Prefs[client].ang[0] + step);
	else if (StrEqual(info, "p-")) g_Prefs[client].ang[0] = NormalizeAngle(g_Prefs[client].ang[0] - step);
	else if (StrEqual(info, "y+")) g_Prefs[client].ang[1] = NormalizeAngle(g_Prefs[client].ang[1] + step);
	else if (StrEqual(info, "y-")) g_Prefs[client].ang[1] = NormalizeAngle(g_Prefs[client].ang[1] - step);
	else if (StrEqual(info, "r+")) g_Prefs[client].ang[2] = NormalizeAngle(g_Prefs[client].ang[2] + step);
	else if (StrEqual(info, "r-")) g_Prefs[client].ang[2] = NormalizeAngle(g_Prefs[client].ang[2] - step);
	else if (StrEqual(info, "step"))
	{
		g_Prefs[client].angStepIdx = (g_Prefs[client].angStepIdx + 1) % sizeof(g_fAngSteps);
		ShowAngHatMenu(client);
		return 0;
	}

	SaveClientPrefs(client);
	UpdateClientHatTransform(client);
	ShowAngHatMenu(client);
	return 0;
}

void ShowScaleHatMenu(int client)
{
	EnsureCustomInit(client);

	Menu menu = new Menu(MenuHandler_Scale);
	menu.SetTitle("%T\n%.2f (Min %.2f / Max %.2f)", "SH_ScaleTitle", client,
		g_Prefs[client].scale, PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);

	char line[64];
	Format(line, sizeof(line), "%T (+0.05)", "SH_Bigger", client);      menu.AddItem("s+1", line);
	Format(line, sizeof(line), "%T (-0.05)", "SH_Smaller", client);     menu.AddItem("s-1", line);
	Format(line, sizeof(line), "%T (+0.15)", "SH_BiggerFast", client);  menu.AddItem("s+2", line);
	Format(line, sizeof(line), "%T (-0.15)", "SH_SmallerFast", client); menu.AddItem("s-2", line);
	Format(line, sizeof(line), "%T (1.00)", "SH_SizeDefault", client);  menu.AddItem("s0",  line);

	menu.ExitBackButton = true;
	menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Scale(Menu menu, MenuAction action, int client, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}

	if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		if (IsValidClient(client)) ShowMainHatMenu(client);
		return 0;
	}

	if (action != MenuAction_Select || !IsValidClient(client))
	{
		return 0;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return 0;
	}

	EnsureCustomInit(client);

	char info[16];
	menu.GetItem(param2, info, sizeof(info));

	if (StrEqual(info, "s+1"))      g_Prefs[client].scale = ClampFloat(g_Prefs[client].scale + 0.05, PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);
	else if (StrEqual(info, "s-1")) g_Prefs[client].scale = ClampFloat(g_Prefs[client].scale - 0.05, PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);
	else if (StrEqual(info, "s+2")) g_Prefs[client].scale = ClampFloat(g_Prefs[client].scale + 0.15, PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);
	else if (StrEqual(info, "s-2")) g_Prefs[client].scale = ClampFloat(g_Prefs[client].scale - 0.15, PLAYER_SCALE_MIN, PLAYER_SCALE_MAX);
	else if (StrEqual(info, "s0"))  g_Prefs[client].scale = g_fHatScale;

	SaveClientPrefs(client);
	UpdateClientHatTransform(client);
	ShowScaleHatMenu(client);
	return 0;
}

// ============================================================================
// Comandos
// ============================================================================

public Action Cmd_ToggleHat(int client, int args)
{
	if (!IsValidClient(client))
	{
		return Plugin_Handled;
	}

	if (!CheckClientDownloadsForCommand(client))
	{
		return Plugin_Handled;
	}

	g_Prefs[client].disabled = !g_Prefs[client].disabled;
	if (g_Prefs[client].disabled)
	{
		RemoveClientHat(client);
		CPrintToChat(client, "%t", "SH_Off");
	}
	else
	{
		AttachPlayerHat(client);
		CPrintToChat(client, "%t", "SH_On");
	}
	SaveClientPrefs(client);
	return Plugin_Handled;
}

public Action Cmd_SetPos(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahatpos <x> <y> <z> (Padrao global: %.2f %.2f %.2f)",
			g_fHatPos[0], g_fHatPos[1], g_fHatPos[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fHatPos[0] = StringToFloat(a1);
	g_fHatPos[1] = StringToFloat(a2);
	g_fHatPos[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Padrao global Pos = (%.2f, %.2f, %.2f)", g_fHatPos[0], g_fHatPos[1], g_fHatPos[2]);
	return Plugin_Handled;
}

public Action Cmd_SetAng(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahatang <pitch> <yaw> <roll> (Padrao global: %.1f %.1f %.1f)",
			g_fHatAng[0], g_fHatAng[1], g_fHatAng[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fHatAng[0] = StringToFloat(a1);
	g_fHatAng[1] = StringToFloat(a2);
	g_fHatAng[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Padrao global Ang = (%.1f, %.1f, %.1f)", g_fHatAng[0], g_fHatAng[1], g_fHatAng[2]);
	return Plugin_Handled;
}

public Action Cmd_SetScale(int client, int args)
{
	if (args < 1)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahatscale <escala> (Padrao global: %.2f)", g_fHatScale);
		return Plugin_Handled;
	}

	char a1[16];
	GetCmdArg(1, a1, sizeof(a1));
	float sc = StringToFloat(a1);
	if (sc < 0.1 || sc > 10.0)
	{
		ReplyToCommand(client, "[Santa Hats] Escala deve ficar entre 0.1 e 10.0.");
		return Plugin_Handled;
	}

	g_fHatScale = sc;
	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Padrao global Scale = %.2f", sc);
	return Plugin_Handled;
}

public Action Cmd_SetWitchPos(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahatwitchpos <x> <y> <z> (Atual: %.2f %.2f %.2f)",
			g_fWitchPos[0], g_fWitchPos[1], g_fWitchPos[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fWitchPos[0] = StringToFloat(a1);
	g_fWitchPos[1] = StringToFloat(a2);
	g_fWitchPos[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Witch Pos = (%.2f, %.2f, %.2f)", g_fWitchPos[0], g_fWitchPos[1], g_fWitchPos[2]);
	return Plugin_Handled;
}

public Action Cmd_SetWitchAng(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahatwitchang <pitch> <yaw> <roll> (Atual: %.1f %.1f %.1f)",
			g_fWitchAng[0], g_fWitchAng[1], g_fWitchAng[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fWitchAng[0] = StringToFloat(a1);
	g_fWitchAng[1] = StringToFloat(a2);
	g_fWitchAng[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Witch Ang = (%.1f, %.1f, %.1f)", g_fWitchAng[0], g_fWitchAng[1], g_fWitchAng[2]);
	return Plugin_Handled;
}

public Action Cmd_SetTankPos(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahattankpos <x> <y> <z> (Atual: %.2f %.2f %.2f)",
			g_fTankPos[0], g_fTankPos[1], g_fTankPos[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fTankPos[0] = StringToFloat(a1);
	g_fTankPos[1] = StringToFloat(a2);
	g_fTankPos[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Tank Pos = (%.2f, %.2f, %.2f)", g_fTankPos[0], g_fTankPos[1], g_fTankPos[2]);
	return Plugin_Handled;
}

public Action Cmd_SetTankAng(int client, int args)
{
	if (args < 3)
	{
		ReplyToCommand(client, "[Santa Hats] Uso: !santahattankang <pitch> <yaw> <roll> (Atual: %.1f %.1f %.1f)",
			g_fTankAng[0], g_fTankAng[1], g_fTankAng[2]);
		return Plugin_Handled;
	}

	char a1[16], a2[16], a3[16];
	GetCmdArg(1, a1, sizeof(a1));
	GetCmdArg(2, a2, sizeof(a2));
	GetCmdArg(3, a3, sizeof(a3));

	g_fTankAng[0] = StringToFloat(a1);
	g_fTankAng[1] = StringToFloat(a2);
	g_fTankAng[2] = StringToFloat(a3);

	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Tank Ang = (%.1f, %.1f, %.1f)", g_fTankAng[0], g_fTankAng[1], g_fTankAng[2]);
	return Plugin_Handled;
}

public Action Cmd_HatInfo(int client, int args)
{
	int table = FindStringTable("downloadables");
	int inTable = 0;
	if (table != INVALID_STRING_TABLE)
	{
		for (int i = 0; i < sizeof(g_sDownloadFiles); i++)
		{
			if (FindStringIndex(table, g_sDownloadFiles[i]) != INVALID_STRING_INDEX)
			{
				inTable++;
			}
		}
	}

	ReplyToCommand(client, "[Santa Hats v%s] Padrao -> Pos: %.2f %.2f %.2f | Ang: %.1f %.1f %.1f | Scale: %.2f",
		PLUGIN_VERSION,
		g_fHatPos[0], g_fHatPos[1], g_fHatPos[2],
		g_fHatAng[0], g_fHatAng[1], g_fHatAng[2],
		g_fHatScale);
	ReplyToCommand(client, "[Santa Hats] DownloadTable: %d/%d arquivos | MDL no servidor: %s",
		inTable, sizeof(g_sDownloadFiles), FileExists(MODEL_SANTA_HAT, true) ? "SIM" : "NAO");
	if (IsValidClient(client))
	{
		ReplyToCommand(client, "[Santa Hats] Seu cliente -> filterOk=%d | allowDl=%d | podeVer=%d",
			g_Prefs[client].downloadFilterAllowed ? 1 : 0,
			g_Prefs[client].allowDownloadOk ? 1 : 0,
			CanClientUseHats(client) ? 1 : 0);
	}
	return Plugin_Handled;
}

public Action Cmd_HatReload(int client, int args)
{
	RebuildAllHats();
	ReplyToCommand(client, "[Santa Hats] Todos os gorros foram recriados.");
	return Plugin_Handled;
}

// ============================================================================
// Utilitarios
// ============================================================================

bool IsValidClient(int client)
{
	return (client > 0 && client <= MaxClients && IsClientInGame(client));
}

float ClampFloat(float val, float minVal, float maxVal)
{
	if (val < minVal) return minVal;
	if (val > maxVal) return maxVal;
	return val;
}

float NormalizeAngle(float ang)
{
	while (ang > 180.0)  ang -= 360.0;
	while (ang < -180.0) ang += 360.0;
	return ang;
}
