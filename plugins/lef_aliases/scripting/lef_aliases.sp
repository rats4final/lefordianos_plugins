/*
 * Lefordianos Aliases
 *
 * Easy names for the commands people use most, in Spanish and English: !equipos runs !teams,
 * !pasar runs !pass, and so on. The list is configs/lef_aliases.cfg; !atajos / !shortcuts shows it.
 *
 * An alias runs the real command as the player typed it (same arguments, same admin rights, the
 * answer in chat when it was typed in chat). An alias another plugin already registered is skipped,
 * so this never takes a command away from anyone.
 */
#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <colors>

#define PLUGIN_VERSION "1.0.0"
#define CONFIG_PATH    "configs/lef_aliases.cfg"

public Plugin myinfo =
{
	name        = "[L4D2] Lefordianos Aliases",
	author      = "rats4final",
	description = "Spanish and English shortcuts for the most used commands",
	version     = PLUGIN_VERSION,
	url         = "https://github.com/rats4final/lefordianos_plugins"
};

StringMap g_smTarget;     // "sm_equipos" -> "sm_teams"
StringMap g_smOurs;       // aliases this plugin registered (a command can't be unregistered)
ArrayList g_aGroups;      // group section names, in file order
KeyValues g_kv;

public void OnPluginStart()
{
	LoadTranslations("lef_aliases.phrases");
	CreateConVar("lef_aliases_version", PLUGIN_VERSION, "Lefordianos Aliases version", FCVAR_NOTIFY | FCVAR_DONTRECORD);

	g_smTarget = new StringMap();
	g_smOurs   = new StringMap();
	g_aGroups  = new ArrayList(ByteCountToCells(64));

	RegConsoleCmd("sm_atajos", Cmd_List, "List the command shortcuts");
	RegConsoleCmd("sm_shortcuts", Cmd_List, "List the command shortcuts");
	RegAdminCmd("sm_aliases_reload", Cmd_Reload, ADMFLAG_ROOT, "Reload configs/lef_aliases.cfg");
}

// Every plugin's commands exist by now, so a taken name can be told apart from a free one.
public void OnAllPluginsLoaded()
{
	Load();
}

Action Cmd_Reload(int client, int args)
{
	int count = Load();
	ReplyToCommand(client, "[Aliases] %d shortcuts loaded from %s.", count, CONFIG_PATH);
	return Plugin_Handled;
}

int Load()
{
	g_smTarget.Clear();
	g_aGroups.Clear();
	delete g_kv;

	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), CONFIG_PATH);
	g_kv = new KeyValues("Aliases");
	if (!g_kv.ImportFromFile(path))
	{
		LogError("Couldn't read %s: no shortcuts.", path);
		return 0;
	}

	int count;
	char group[64], target[64], list[256], aliases[16][32], alias[40];
	if (g_kv.GotoFirstSubKey())
	{
		do
		{
			g_kv.GetSectionName(group, sizeof(group));
			g_aGroups.PushString(group);
			if (!g_kv.GotoFirstSubKey(false))
			{
				continue;
			}
			do
			{
				if (g_kv.GetDataType(NULL_STRING) == KvData_None)
				{
					continue;   // the "title" section
				}
				g_kv.GetSectionName(target, sizeof(target));
				g_kv.GetString(NULL_STRING, list, sizeof(list));
				int n = ExplodeString(list, " ", aliases, sizeof(aliases), sizeof(aliases[]));
				for (int i = 0; i < n; i++)
				{
					TrimString(aliases[i]);
					if (aliases[i][0] == '\0')
					{
						continue;
					}
					FormatEx(alias, sizeof(alias), "sm_%s", aliases[i]);
					StringToLowerCase(alias);
					if (Register(alias, target))
					{
						count++;
					}
				}
			}
			while (g_kv.GotoNextKey(false));
			g_kv.GoBack();
		}
		while (g_kv.GotoNextKey());
	}
	g_kv.Rewind();
	return count;
}

bool Register(const char[] alias, const char[] target)
{
	bool ours;
	if (!g_smOurs.GetValue(alias, ours))
	{
		if (CommandExists(alias))
		{
			LogMessage("Shortcut !%s skipped: another plugin already has %s.", alias[3], alias);
			return false;
		}
		RegConsoleCmd(alias, Cmd_Alias, "Shortcut (lef_aliases)");
		g_smOurs.SetValue(alias, true);
	}
	g_smTarget.SetString(alias, target);
	return true;
}

Action Cmd_Alias(int client, int args)
{
	char alias[40], target[64], argString[256], line[320];
	GetCmdArg(0, alias, sizeof(alias));
	StringToLowerCase(alias);
	if (!g_smTarget.GetString(alias, target, sizeof(target)))
	{
		return Plugin_Continue;   // removed by a reload
	}
	if (!CommandExists(target))
	{
		CReplyToCommand2(client, "Not Available", target);
		return Plugin_Handled;
	}

	GetCmdArgString(argString, sizeof(argString));
	FormatEx(line, sizeof(line), "%s %s", target, argString);
	TrimString(line);
	if (client == 0)
	{
		ServerCommand("%s", line);
	}
	else
	{
		// Runs right away, inside this command, so the reply goes where the player typed it.
		FakeClientCommand(client, "%s", line);
	}
	return Plugin_Handled;
}

// --- !atajos ---

Action Cmd_List(int client, int args)
{
	bool spanish = IsSpanish(client);
	ReplySource source = GetCmdReplySource();
	if (source == SM_REPLY_TO_CHAT)
	{
		CPrintToChat(client, "%T", "List Title", client);
	}
	else
	{
		ReplyToCommand(client, "%T", "List Title Plain", client);
	}

	char group[64], title[64], target[64], list[256], line[512], entry[160];
	for (int g = 0; g < g_aGroups.Length; g++)
	{
		g_aGroups.GetString(g, group, sizeof(group));
		if (!g_kv.JumpToKey(group))
		{
			continue;
		}
		g_kv.GetString(spanish ? "title/es" : "title/en", title, sizeof(title), group);
		FormatEx(line, sizeof(line), "{green}%s:{default}", title);
		bool any;
		if (g_kv.GotoFirstSubKey(false))
		{
			do
			{
				if (g_kv.GetDataType(NULL_STRING) == KvData_None)
				{
					continue;
				}
				g_kv.GetSectionName(target, sizeof(target));
				g_kv.GetString(NULL_STRING, list, sizeof(list));
				if (!CommandExists(target) || (client != 0 && !CheckCommandAccess(client, target, 0)))
				{
					continue;   // missing plugin, or an admin command this player can't use
				}
				FormatShortcuts(target, list, entry, sizeof(entry));
				if (entry[0] == '\0')
				{
					continue;
				}
				if (strlen(line) + strlen(entry) > 230 && any)
				{
					Send(client, source, line);
					strcopy(line, sizeof(line), " ");
				}
				Format(line, sizeof(line), "%s%s %s", line, any ? " ·" : "", entry);
				any = true;
			}
			while (g_kv.GotoNextKey(false));
			g_kv.GoBack();
		}
		g_kv.Rewind();
		if (any)
		{
			Send(client, source, line);
		}
	}
	return Plugin_Handled;
}

// "!pasar !dar = !pass", only with the aliases this plugin really registered.
void FormatShortcuts(const char[] target, const char[] list, char[] out, int maxlength)
{
	out[0] = '\0';
	char aliases[16][32], alias[40], stored[64];
	int n = ExplodeString(list, " ", aliases, sizeof(aliases), sizeof(aliases[]));
	for (int i = 0; i < n; i++)
	{
		TrimString(aliases[i]);
		FormatEx(alias, sizeof(alias), "sm_%s", aliases[i]);
		StringToLowerCase(alias);
		if (aliases[i][0] == '\0' || !g_smTarget.GetString(alias, stored, sizeof(stored)) || !StrEqual(stored, target, false))
		{
			continue;
		}
		Format(out, maxlength, "%s%s{olive}!%s{default}", out, out[0] == '\0' ? "" : " ", aliases[i]);
	}
	if (out[0] != '\0')
	{
		Format(out, maxlength, "%s = !%s", out, target[3]);
	}
}

void Send(int client, ReplySource source, const char[] line)
{
	if (client != 0 && source == SM_REPLY_TO_CHAT)
	{
		CPrintToChat(client, "%s", line);
	}
	else
	{
		char plain[512];
		strcopy(plain, sizeof(plain), line);
		CRemoveTags(plain, sizeof(plain));
		ReplyToCommand(client, "%s", plain);
	}
}

void CReplyToCommand2(int client, const char[] phrase, const char[] target)
{
	if (client != 0 && GetCmdReplySource() == SM_REPLY_TO_CHAT)
	{
		CPrintToChat(client, "%T", phrase, client, target[3]);
	}
	else
	{
		char text[192];
		FormatEx(text, sizeof(text), "%T", phrase, client, target[3]);
		CRemoveTags(text, sizeof(text));
		ReplyToCommand(client, "%s", text);
	}
}

// Steam's "Spanish - Latin America" is "las" in SourceMod, apart from "es".
bool IsSpanish(int client)
{
	char code[8], name[32];
	GetLanguageInfo(client == 0 ? GetServerLanguage() : GetClientLanguage(client), code, sizeof(code), name, sizeof(name));
	return StrEqual(code, "es") || StrEqual(code, "las");
}

void StringToLowerCase(char[] text)
{
	for (int i = 0; text[i] != '\0'; i++)
	{
		text[i] = CharToLower(text[i]);
	}
}
