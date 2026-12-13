#define PLUGIN_VERSION		"1.6.1"

/*=======================================================================================
	Plugin Info:

*	Name	:	[L4D & L4D2] Lift Music
*	Author	:	SilverShot
*	Descrp	:	Plays music when players are travelling inside an elevator or ferry.
*	Link	:	https://forums.alliedmods.net/showthread.php?t=157267
*	Plugins	:	https://sourcemod.net/plugins.php?exact=exact&sortby=title&search=1&author=Silvers

========================================================================================
	Change Log:

1.6.1 (08-Dec-2026)
	- Added ConVars "l4d_lift_music_level" (default 120, wider sound radius) and "l4d_lift_music_volume" (default 1.0) with AutoExecConfig.

1.6 (08-Dec-2026)
	- Added ferry support for "c3m1_plankcountry" (Swamp Fever).
	- Fixed missing return value warnings in tmrStart.
	- Fixed g_iElevator not initialized/reset to INVALID_ENT_REFERENCE.
	- Fixed duplicate round_start timer hooks and overlapping music playback.
	- Fixed music not stopping on round_end, map end, or plugin unload.
	- Fixed c6m3_port targeting the wrong func_elevator when multiple exist.
	- Fixed OnReachedTop/OnReachedBottom hooks being consumed prematurely.
	- Increased track path buffer size to PLATFORM_MAX_PATH and ignored comment lines in config.

1.5 (10-May-2020)
	- Various changes to tidy up code.

1.4 (05-May-2018)
	- Converted plugin source to the latest syntax utilizing methodmaps. Requires SourceMod 1.8 or newer.

1.3 (10-May-2012)
	- Small changes and fixes.

1.2 (20-May-2011)
	- Added elevator from c6m3_port.

1.1 (20-May-2011)
	- Added "l4d_vs_hospital04_interior" as Visual77 suggested.

1.0 (18-May-2011)
	- Initial release.

======================================================================================*/

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>

#define MAX_TRACKS			32

bool g_bLeft4Dead2;
bool g_bPlaying;
char g_sTracks[MAX_TRACKS][PLATFORM_MAX_PATH];
int g_iElevator = INVALID_ENT_REFERENCE;
int g_iMapType, g_iPlaying, g_iTracks;
Handle g_hTimerStart;
ConVar g_hCvarLevel, g_hCvarVolume;
int g_iSoundLevel = 120;
float g_fSoundVolume = 1.0;

enum
{
	C1M1 = 1,
	C1M4,
	C3M1,
	C4M2,
	C4M3,
	C6M3,
	C8M4,
	L4D_C8M4
}



public Plugin myinfo =
{
	name = "[L4D & L4D2] Lift Music",
	author = "SilverShot",
	description = "Plays music when players are travelling inside an elevator or ferry.",
	version = PLUGIN_VERSION,
	url = "https://forums.alliedmods.net/showthread.php?t=157267"
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	EngineVersion test = GetEngineVersion();
	if( test == Engine_Left4Dead ) g_bLeft4Dead2 = false;
	else if( test == Engine_Left4Dead2 ) g_bLeft4Dead2 = true;
	else
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 1 & 2.");
		return APLRes_SilentFailure;
	}
	return APLRes_Success;
}

public void OnPluginStart()
{
	CreateConVar("l4d_lift_music_version", PLUGIN_VERSION, "Lift Music plugin version.", FCVAR_NOTIFY|FCVAR_DONTRECORD);
	g_hCvarLevel = CreateConVar("l4d_lift_music_level", "120", "Sound level in dB controlling the audio radius (0 = global/no attenuation, 75 = default/small, 100-140 = wide radius).", FCVAR_NOTIFY, true, 0.0, true, 180.0);
	g_hCvarVolume = CreateConVar("l4d_lift_music_volume", "1.0", "Music playback volume (0.1 to 1.0).", FCVAR_NOTIFY, true, 0.1, true, 1.0);

	g_hCvarLevel.AddChangeHook(ConVarChanged_Cvars);
	g_hCvarVolume.AddChangeHook(ConVarChanged_Cvars);
	AutoExecConfig(true, "l4d_lift_music");
	GetCvars();

	// Load tracks
	char sPath[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, sPath, sizeof(sPath), "data/l4d_lift_music.cfg");

	if( FileExists(sPath) )
	{
		File hFile = OpenFile(sPath, "r");
		if( hFile != null )
		{
			char sLine[PLATFORM_MAX_PATH];
			while( g_iTracks < MAX_TRACKS && !hFile.EndOfFile() && hFile.ReadLine(sLine, sizeof(sLine)) )
			{
				TrimString(sLine);
				if( sLine[0] == '\0' || sLine[0] == ';' || sLine[0] == '#' || (sLine[0] == '/' && sLine[1] == '/') )
					continue;

				if( strncmp(sLine, "sound/", 6, false) == 0 || strncmp(sLine, "sound\\", 6, false) == 0 )
					strcopy(g_sTracks[g_iTracks], sizeof(g_sTracks[]), sLine[6]);
				else
					strcopy(g_sTracks[g_iTracks], sizeof(g_sTracks[]), sLine);

				if( g_sTracks[g_iTracks][0] != '\0' )
					g_iTracks++;
			}
		}
		delete hFile;
	}

	if( g_iTracks == 0 )
		LogMessage("No music tracks loaded from '%s'.", sPath);

	HookEvent("round_start", Event_RoundStart, EventHookMode_PostNoCopy);
	HookEvent("round_end", Event_RoundEnd, EventHookMode_PostNoCopy);
}

public void ConVarChanged_Cvars(ConVar convar, const char[] oldValue, const char[] newValue)
{
	GetCvars();
}

void GetCvars()
{
	g_iSoundLevel = g_hCvarLevel.IntValue;
	g_fSoundVolume = g_hCvarVolume.FloatValue;
}

public void OnPluginEnd()
{
	StopCurrentSound();
}

public void OnMapStart()
{
	g_iElevator = INVALID_ENT_REFERENCE;
	g_bPlaying = false;
	g_hTimerStart = null;

	char sMap[64];
	GetCurrentMap(sMap, sizeof(sMap));

	g_iMapType = 0;
	if( g_bLeft4Dead2 )
	{
		if( StrEqual(sMap, "c1m1_hotel", false) ) g_iMapType = C1M1;
		else if( StrEqual(sMap, "c1m4_atrium", false) ) g_iMapType = C1M4;
		else if( StrEqual(sMap, "c3m1_plankcountry", false) ) g_iMapType = C3M1;
		else if( StrEqual(sMap, "c4m2_sugarmill_a", false) ) g_iMapType = C4M2;
		else if( StrEqual(sMap, "c4m3_sugarmill_b", false) ) g_iMapType = C4M3;
		else if( StrEqual(sMap, "c6m3_port", false) ) g_iMapType = C6M3;
		else if( StrEqual(sMap, "c8m4_interior", false) ) g_iMapType = C8M4;
	}
	else
	{
		if( StrEqual(sMap, "l4d_hospital04_interior", false) || StrEqual(sMap, "l4d_vs_hospital04_interior", false) ) g_iMapType = L4D_C8M4;
	}

	if( g_iMapType )
		for( int i = 0; i < g_iTracks; i++ )
			PrecacheSound(g_sTracks[i], true);
}

public void OnMapEnd()
{
	StopCurrentSound();
	g_hTimerStart = null;
	g_iElevator = INVALID_ENT_REFERENCE;
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	StopCurrentSound();
	g_iElevator = INVALID_ENT_REFERENCE;
	delete g_hTimerStart;

	if( g_iMapType == 0 || g_iTracks == 0 )
		return;

	g_hTimerStart = CreateTimer(5.0, tmrStart, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	StopCurrentSound();
	delete g_hTimerStart;
}

public Action tmrStart(Handle timer)
{
	g_hTimerStart = null;

	if( g_iTracks == 0 || g_iMapType == 0 )
		return Plugin_Continue;

	int ent = -1;

	if( g_bLeft4Dead2 )
	{
		if( g_iMapType == C1M1 && (ent = FindByClassTargetName("logic_relay", "relay_stop1")) != -1 )
			HookSingleEntityOutput(ent, "OnTrigger", OnOutputStartSound, true);
		else if( g_iMapType == C1M4 && (ent = FindByClassTargetName("func_button", "button_elev_3rdfloor")) != -1 )
			HookSingleEntityOutput(ent, "OnPressed", OnOutputStartSound, true);
		else if( g_iMapType == C3M1 && (ent = FindByClassTargetName("logic_relay", "ferry_tram_button_relay")) != -1 )
			HookSingleEntityOutput(ent, "OnTrigger", OnOutputStartSound, true);
		else if( g_iMapType == C4M2 && (ent = FindByClassTargetName("logic_relay", "relay_elevator_down")) != -1 )
			HookSingleEntityOutput(ent, "OnTrigger", OnOutputStartSound, true);
		else if( g_iMapType == C4M3 && (ent = FindByClassTargetName("logic_relay", "relay_elevator_up")) != -1 )
			HookSingleEntityOutput(ent, "OnTrigger", OnOutputStartSound, true);
		else if( g_iMapType == C6M3 && (ent = FindByClassTargetName("func_button", "generator_elevator_button")) != -1 )
			HookSingleEntityOutput(ent, "OnPressed", OnOutputStartSound, true);
		else if( g_iMapType == C8M4 && (ent = FindByClassTargetName("func_button", "elevator_button")) != -1 )
			HookSingleEntityOutput(ent, "OnPressed", OnOutputStartSound, true);
	}
	else
	{
		if( g_iMapType == L4D_C8M4 && (ent = FindByClassTargetName("func_button", "elevator_button")) != -1 )
			HookSingleEntityOutput(ent, "OnPressed", OnOutputStartSound, true);
	}

	if( ent == INVALID_ENT_REFERENCE )
		return Plugin_Continue;

	// Hook ferry or lift arriving at destination to stop sound.
	if( g_iMapType == C3M1 )
	{
		int ferry = FindByClassTargetName("func_tracktrain", "ferry_tram");
		int endRelay = FindByClassTargetName("logic_relay", "ferry_tram_end_relay");
		if( ferry != INVALID_ENT_REFERENCE )
		{
			g_iElevator = EntIndexToEntRef(ferry);
			if( endRelay != INVALID_ENT_REFERENCE )
				HookSingleEntityOutput(endRelay, "OnTrigger", OnOutputStopSound, true);
		}
	}
	else
	{
		int elevator = (g_iMapType == C6M3)
			? FindByClassTargetName("func_elevator", "generator_elevator")
			: FindEntityByClassname(-1, "func_elevator");

		if( elevator != INVALID_ENT_REFERENCE )
		{
			HookSingleEntityOutput(elevator, "OnReachedTop", OnOutputStopSound, false);
			HookSingleEntityOutput(elevator, "OnReachedBottom", OnOutputStopSound, false);
			g_iElevator = EntIndexToEntRef(elevator);
		}
	}

	return Plugin_Continue;
}

public void OnOutputStartSound(const char[] output, int caller, int activator, float delay)
{
	if( g_iTracks == 0 )
		return;

	int ent = EntRefToEntIndex(g_iElevator);
	if( ent != INVALID_ENT_REFERENCE )
	{
		if( g_bPlaying )
			StopCurrentSound();

		g_iPlaying = GetRandomInt(0, g_iTracks - 1);
		g_bPlaying = true;
		EmitSoundToAll(g_sTracks[g_iPlaying], ent, SNDCHAN_AUTO, g_iSoundLevel, SND_NOFLAGS, g_fSoundVolume, SNDPITCH_NORMAL, -1, NULL_VECTOR, NULL_VECTOR, true, 0.0);
	}
}

public void OnOutputStopSound(const char[] output, int caller, int activator, float delay)
{
	StopCurrentSound();
}

void StopCurrentSound()
{
	if( !g_bPlaying )
		return;

	g_bPlaying = false;

	int ent = EntRefToEntIndex(g_iElevator);
	if( ent != INVALID_ENT_REFERENCE )
		StopSound(ent, SNDCHAN_AUTO, g_sTracks[g_iPlaying]);
}

int FindByClassTargetName(const char[] sClass, const char[] sTarget)
{
	char sName[64];
	int ent = -1;
	while( (ent = FindEntityByClassname(ent, sClass)) != INVALID_ENT_REFERENCE )
	{
		GetEntPropString(ent, Prop_Data, "m_iName", sName, sizeof(sName));
		if( strcmp(sTarget, sName) == 0 ) return ent;
	}
	return -1;
}
