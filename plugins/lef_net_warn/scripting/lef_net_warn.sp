/**
 * Lefordianos Net Warn
 *
 * Tells a player, privately, when their connection keeps going bad: packets lost, "choke" (the
 * server can't send them everything) or a very high ping. Most players never open net_graph, so they
 * blame the game ("I shot him!") without knowing their Wi-Fi drops packets. The message says what is
 * wrong in plain words and links the server's guide (/rendimiento on the MOTD web server).
 *
 * !conexion (sm_net) shows your own numbers at any time; admins can list everyone's with sm_net_all.
 *
 * The numbers are the server's own measurements of each connection (the same ones net_graph shows).
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <colors>

#define PLUGIN_VERSION "1.0.0"
#define SAMPLE_SECONDS 10.0
#define WINDOW         6      // samples looked at: one minute
#define BAD_NEEDED     4      // bad samples in the window before warning

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Net Warn",
	author      = "rats4final",
	description = "Tells a player when their connection keeps losing packets, choking or lagging",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

enum
{
	Problem_None = 0,
	Problem_Loss,
	Problem_Choke,
	Problem_Ping
}

ConVar g_cvEnable, g_cvLoss, g_cvChoke, g_cvPing, g_cvCooldown, g_cvUrl;

// Last WINDOW samples per player: which problem each one had (Problem_None if fine).
int g_iSamples[MAXPLAYERS + 1][WINDOW];
int g_iNext[MAXPLAYERS + 1];
int g_iLastWarn[MAXPLAYERS + 1];

char g_sGuideUrl[192];

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	if (GetEngineVersion() != Engine_Left4Dead2)
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}
	return APLRes_Success;
}

public void OnPluginStart()
{
	CreateConVar("lef_net_warn_version", PLUGIN_VERSION, "Lefordianos Net Warn version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvEnable   = CreateConVar("lef_netwarn_enable", "1", "Warn players whose connection keeps going bad. 0 = off (!conexion still works).", _, true, 0.0, true, 1.0);
	g_cvLoss     = CreateConVar("lef_netwarn_loss", "3", "Packet loss, in percent, that counts as bad.", _, true, 0.0, true, 100.0);
	g_cvChoke    = CreateConVar("lef_netwarn_choke", "10", "Choke, in percent, that counts as bad.", _, true, 0.0, true, 100.0);
	g_cvPing     = CreateConVar("lef_netwarn_ping", "180", "Ping, in milliseconds, that counts as bad.", _, true, 0.0);
	g_cvCooldown = CreateConVar("lef_netwarn_cooldown", "600", "Seconds before the same player is warned again.", _, true, 60.0);
	g_cvUrl      = CreateConVar("lef_netwarn_url", "auto", "Link to the connection guide. auto = the MOTD web server's /rendimiento (from the hostfile), empty = no link.");
	AutoExecConfig(true, "lef_net_warn");
	LoadTranslations("lef_net_warn.phrases");

	RegConsoleCmd("sm_net", Cmd_Net, "Show your connection: ping, packet loss and choke.");
	RegAdminCmd("sm_net_all", Cmd_NetAll, ADMFLAG_GENERIC, "Show every player's ping, packet loss and choke.");

	CreateTimer(SAMPLE_SECONDS, Timer_Sample, _, TIMER_REPEAT);
}

public void OnConfigsExecuted()
{
	FindGuideUrl();
}

public void OnClientConnected(int client)
{
	for (int i = 0; i < WINDOW; i++)
	{
		g_iSamples[client][i] = Problem_None;
	}
	g_iNext[client] = 0;
	g_iLastWarn[client] = 0;
}

// The guide lives next to the MOTD banner: hostfile (myhost.txt) holds "http://<ip>:27080/host",
// so the guide is the same address with /rendimiento instead of /host.
void FindGuideUrl()
{
	g_sGuideUrl[0] = '\0';
	char setting[192];
	g_cvUrl.GetString(setting, sizeof(setting));
	if (!StrEqual(setting, "auto", false))
	{
		strcopy(g_sGuideUrl, sizeof(g_sGuideUrl), setting);
		return;
	}

	ConVar hostfile = FindConVar("hostfile");
	if (hostfile == null)
	{
		return;
	}
	char file[PLATFORM_MAX_PATH];
	hostfile.GetString(file, sizeof(file));
	File f = OpenFile(file, "r", true);
	if (f == null)
	{
		return;
	}
	char line[192];
	bool read = f.ReadLine(line, sizeof(line));
	delete f;
	if (!read)
	{
		return;
	}
	TrimString(line);
	int slash = FindCharInString(line, '/', true);
	if (strncmp(line, "http", 4) != 0 || slash < 8) // past "http://x"
	{
		return;
	}
	line[slash] = '\0';
	FormatEx(g_sGuideUrl, sizeof(g_sGuideUrl), "%s/rendimiento", line);
}

void GetNet(int client, int &ping, float &loss, float &choke)
{
	ping  = RoundToNearest(GetClientAvgLatency(client, NetFlow_Both) * 1000.0);
	loss  = GetClientAvgLoss(client, NetFlow_Both) * 100.0;
	choke = GetClientAvgChoke(client, NetFlow_Both) * 100.0;
}

// The worst problem right now. Loss first (the most common and the most felt), then choke, then ping.
int GetProblem(int client)
{
	int ping;
	float loss, choke;
	GetNet(client, ping, loss, choke);
	if (loss >= g_cvLoss.FloatValue)
	{
		return Problem_Loss;
	}
	if (choke >= g_cvChoke.FloatValue)
	{
		return Problem_Choke;
	}
	if (ping >= g_cvPing.IntValue)
	{
		return Problem_Ping;
	}
	return Problem_None;
}

Action Timer_Sample(Handle timer)
{
	if (!g_cvEnable.BoolValue)
	{
		return Plugin_Continue;
	}

	int now = GetTime();
	for (int client = 1; client <= MaxClients; client++)
	{
		// The first minute and a half after joining or a map change is always noisy: skip it.
		if (!IsClientInGame(client) || IsFakeClient(client) || GetClientTime(client) < 90.0)
		{
			continue;
		}

		g_iSamples[client][g_iNext[client]] = GetProblem(client);
		g_iNext[client] = (g_iNext[client] + 1) % WINDOW;

		int counts[4];
		for (int i = 0; i < WINDOW; i++)
		{
			counts[g_iSamples[client][i]]++;
		}
		int bad = WINDOW - counts[Problem_None];
		if (bad < BAD_NEEDED || (g_iLastWarn[client] != 0 && now - g_iLastWarn[client] < g_cvCooldown.IntValue))
		{
			continue;
		}

		// Warn about the problem seen most often in the window.
		int problem = Problem_Loss;
		for (int p = Problem_Choke; p <= Problem_Ping; p++)
		{
			if (counts[p] > counts[problem])
			{
				problem = p;
			}
		}
		g_iLastWarn[client] = now;
		Warn(client, problem);
	}
	return Plugin_Continue;
}

void Warn(int client, int problem)
{
	int ping;
	float loss, choke;
	GetNet(client, ping, loss, choke);

	switch (problem)
	{
		case Problem_Loss:  CPrintToChat(client, "%t", "Warn Loss", RoundToNearest(loss));
		case Problem_Choke: CPrintToChat(client, "%t", "Warn Choke", RoundToNearest(choke));
		case Problem_Ping:  CPrintToChat(client, "%t", "Warn Ping", ping);
	}
	if (g_sGuideUrl[0] != '\0')
	{
		CPrintToChat(client, "%t", "Guide", g_sGuideUrl);
	}
	CPrintToChat(client, "%t", "Check Command");
	LogMessage("Warned %L about their connection: ping %d ms, loss %.1f%%, choke %.1f%%.", client, ping, loss, choke);
}

Action Cmd_Net(int client, int args)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[SM] In game only. Use sm_net_all.");
		return Plugin_Handled;
	}
	int ping;
	float loss, choke;
	GetNet(client, ping, loss, choke);
	CPrintToChat(client, "%t", "Your Net", ping, RoundToNearest(loss), RoundToNearest(choke));

	switch (GetProblem(client))
	{
		case Problem_None:  CPrintToChat(client, "%t", "All Good");
		case Problem_Loss:  CPrintToChat(client, "%t", "Warn Loss", RoundToNearest(loss));
		case Problem_Choke: CPrintToChat(client, "%t", "Warn Choke", RoundToNearest(choke));
		case Problem_Ping:  CPrintToChat(client, "%t", "Warn Ping", ping);
	}
	if (g_sGuideUrl[0] != '\0')
	{
		CPrintToChat(client, "%t", "Guide", g_sGuideUrl);
	}
	return Plugin_Handled;
}

Action Cmd_NetAll(int client, int args)
{
	int ping;
	float loss, choke;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i))
		{
			GetNet(i, ping, loss, choke);
			char name[MAX_NAME_LENGTH];
			GetClientName(i, name, sizeof(name));
			ReplyToCommand(client, "%-24s  ping %4d ms  loss %4.1f%%  choke %4.1f%%", name, ping, loss, choke);
		}
	}
	return Plugin_Handled;
}
