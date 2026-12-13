/*
 * Lefordianos Reports
 *
 * Players report a bug or suggest an idea from inside the game: !bug <what happened> or
 * !idea <what you'd change>. Each one becomes a thread in the Discord forum channel for reports
 * (a webhook), with what the admin needs to find it: the official map name, mode, round, how far
 * the survivors were, the server's date and time (to match the error log) and who sent it.
 * Every report is also written to logs/lef_reports.log, so nothing is lost when Discord is down
 * or no webhook is set.
 *
 * The webhook address is a password: set lef_reports_webhook in the server's ignored
 * cfg/secrets_server.cfg, never in a file that goes to git.
 */
#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>
#include <ripext>
#include <colors>
#include <lef_mapnames>

#define PLUGIN_VERSION "1.0.0"
#define KIND_BUG  0
#define KIND_IDEA 1

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Reports",
	author      = "rats4final",
	description = "!bug and !idea from the game to a Discord forum channel",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

ConVar g_cvWebhook, g_cvCooldown, g_cvMinLength, g_cvTagBug, g_cvTagIdea;
float  g_fLastReport[MAXPLAYERS + 1];
char   g_sLog[PLATFORM_MAX_PATH];

public void OnPluginStart()
{
	LoadTranslations("lef_reports.phrases");
	CreateConVar("lef_reports_version", PLUGIN_VERSION, "Lefordianos Reports version", FCVAR_NOTIFY | FCVAR_DONTRECORD);
	g_cvWebhook   = CreateConVar("lef_reports_webhook", "", "Discord webhook of the reports forum channel. A password: set it in cfg/secrets_server.cfg. Empty = reports only go to logs/lef_reports.log.", FCVAR_PROTECTED | FCVAR_DONTRECORD);
	g_cvCooldown  = CreateConVar("lef_reports_cooldown", "60", "Seconds a player waits between two reports.", _, true, 0.0);
	g_cvMinLength = CreateConVar("lef_reports_min_length", "8", "Shortest report text accepted, in characters.", _, true, 1.0);
	g_cvTagBug    = CreateConVar("lef_reports_tag_bug", "", "Discord forum tag ID put on !bug threads (optional).");
	g_cvTagIdea   = CreateConVar("lef_reports_tag_idea", "", "Discord forum tag ID put on !idea threads (optional).");
	AutoExecConfig(true, "lef_reports");

	RegConsoleCmd("sm_bug", Cmd_Bug, "Report a bug to the admins' Discord: !bug <what happened>");
	RegConsoleCmd("sm_reporte", Cmd_Bug, "Report a bug to the admins' Discord: !reporte <what happened>");
	RegConsoleCmd("sm_reportar", Cmd_Bug, "Report a bug to the admins' Discord");
	RegConsoleCmd("sm_idea", Cmd_Idea, "Suggest an idea on the admins' Discord: !idea <what you'd change>");
	RegConsoleCmd("sm_sugerencia", Cmd_Idea, "Suggest an idea on the admins' Discord");

	BuildPath(Path_SM, g_sLog, sizeof(g_sLog), "logs/lef_reports.log");
}

public void OnClientDisconnect(int client)
{
	g_fLastReport[client] = 0.0;
}

Action Cmd_Bug(int client, int args)
{
	Report(client, KIND_BUG);
	return Plugin_Handled;
}

Action Cmd_Idea(int client, int args)
{
	Report(client, KIND_IDEA);
	return Plugin_Handled;
}

void Report(int client, int kind)
{
	char text[512];
	GetCmdArgString(text, sizeof(text));
	StripQuotes(text);
	TrimString(text);

	if (client == 0)
	{
		ReplyToCommand(client, "[Reports] Players only.");
		return;
	}
	if (strlen(text) < g_cvMinLength.IntValue)
	{
		CPrintToChat(client, "%T", kind == KIND_BUG ? "Usage Bug" : "Usage Idea", client);
		return;
	}
	float wait = g_fLastReport[client] + g_cvCooldown.FloatValue - GetGameTime();
	if (g_fLastReport[client] > 0.0 && wait > 0.0)
	{
		CPrintToChat(client, "%T", "Wait", client, RoundToCeil(wait));
		return;
	}
	g_fLastReport[client] = GetGameTime();

	// What the admin needs to find it later.
	char name[MAX_NAME_LENGTH], auth[32], map[64], mapName[96], mode[32], when[32], team[16], progress[16];
	GetClientName(client, name, sizeof(name));
	if (!GetClientAuthId(client, AuthId_Steam2, auth, sizeof(auth)))
	{
		strcopy(auth, sizeof(auth), "?");
	}
	GetCurrentMap(map, sizeof(map));
	LefMapName(map, mapName, sizeof(mapName));
	FindConVar("mp_gamemode").GetString(mode, sizeof(mode));
	FormatTime(when, sizeof(when), "%Y-%m-%d %H:%M:%S");
	TeamName(GetClientTeam(client), team, sizeof(team));
	SurvivorProgress(progress, sizeof(progress));
	int half = L4D_IsVersusMode() ? (InSecondHalfOfRound() ? 2 : 1) : 0;

	LogToFileEx(g_sLog, "[%s] %s <%s> %s (%s, %s, %s): %s", kind == KIND_BUG ? "bug" : "idea", name, auth, map, mode, team, progress, text);

	char webhook[256];
	g_cvWebhook.GetString(webhook, sizeof(webhook));
	if (webhook[0] == '\0')
	{
		CPrintToChat(client, "%T", "Saved Only", client);
		return;
	}

	// The forum thread: title from the text, the details as fields.
	char title[100], details[512];
	FormatEx(title, sizeof(title), "%s %s", kind == KIND_BUG ? "[Error]" : "[Idea]", text);
	if (strlen(title) >= 96)
	{
		int cut = 92;
		while (cut > 0 && (title[cut] & 0xC0) == 0x80)
		{
			cut--;   // don't split an accented letter (UTF-8) in half
		}
		strcopy(title[cut], sizeof(title) - cut, "...");
	}
	FormatEx(details, sizeof(details), "**Mapa:** %s (`%s`)\n**Modo:** %s%s\n**Progreso:** %s\n**Hora del servidor:** %s\n**Jugador:** %s (%s, `%s`)",
		mapName, map, mode, half == 0 ? "" : half == 1 ? ", 1.ª mitad" : ", 2.ª mitad", progress, when, name, team, auth);

	JSONObject embed = new JSONObject();
	embed.SetString("description", text);
	embed.SetInt("color", kind == KIND_BUG ? 0xC0392B : 0x2E86C1);
	JSONArray fields = new JSONArray();
	JSONObject field = new JSONObject();
	field.SetString("name", "Detalles");
	field.SetString("value", details);
	fields.Push(field);
	delete field;
	embed.Set("fields", fields);
	delete fields;
	JSONObject footer = new JSONObject();
	footer.SetString("text", kind == KIND_BUG ? "!bug desde el juego" : "!idea desde el juego");
	embed.Set("footer", footer);
	delete footer;

	JSONObject body = new JSONObject();
	body.SetString("thread_name", title);
	JSONArray embeds = new JSONArray();
	embeds.Push(embed);
	delete embed;
	body.Set("embeds", embeds);
	delete embeds;
	JSONObject mentions = new JSONObject();   // a report saying @everyone pings nobody
	JSONArray parse = new JSONArray();
	mentions.Set("parse", parse);
	delete parse;
	body.Set("allowed_mentions", mentions);
	delete mentions;

	char tag[32];
	(kind == KIND_BUG ? g_cvTagBug : g_cvTagIdea).GetString(tag, sizeof(tag));
	if (tag[0] != '\0')
	{
		JSONArray tags = new JSONArray();
		tags.PushString(tag);
		body.Set("applied_tags", tags);
		delete tags;
	}

	StrCat(webhook, sizeof(webhook), StrContains(webhook, "?") == -1 ? "?wait=true" : "&wait=true");
	HTTPRequest request = new HTTPRequest(webhook);
	request.SetHeader("User-Agent", "DiscordBot (lefordianos-reports, 1.0)");   // Discord refuses blank agents
	request.Post(body, OnPosted, GetClientUserId(client));
	delete body;
}

void OnPosted(HTTPResponse response, int userid, const char[] error)
{
	int client = GetClientOfUserId(userid);
	int status = view_as<int>(response.Status);
	bool ok = status >= 200 && status < 300;
	if (!ok)
	{
		char detail[256];
		if (response.Data != null)
		{
			response.Data.ToString(detail, sizeof(detail));
		}
		LogError("Discord refused a report (HTTP %d): %s %s%s", status, error, detail,
			status == 400 ? " (if the forum requires a tag: set lef_reports_tag_bug/_idea, or turn that rule off)" : "");
	}
	if (client != 0 && IsClientInGame(client))
	{
		CPrintToChat(client, "%T", ok ? "Sent" : "Saved Only", client);
	}
}

void TeamName(int team, char[] out, int maxlength)
{
	strcopy(out, maxlength, team == 2 ? "superviviente" : team == 3 ? "infectado" : "espectador");
}

// How far the furthest survivor got, like the game's own flow percent.
void SurvivorProgress(char[] out, int maxlength)
{
	float max = L4D2Direct_GetMapMaxFlowDistance();
	if (max <= 0.0)
	{
		strcopy(out, maxlength, "?");
		return;
	}
	float flow = L4D2_GetFurthestSurvivorFlow();
	int percent = RoundToNearest(flow / max * 100.0);
	if (percent < 0) percent = 0;
	if (percent > 100) percent = 100;
	FormatEx(out, maxlength, "%d%%", percent);
}

bool InSecondHalfOfRound()
{
	return GameRules_GetProp("m_bInSecondHalfOfRound") != 0;
}
