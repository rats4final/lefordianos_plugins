/**
 * Lefordianos smoke test helper. NOT part of the package: tools/smoke_test.py compiles it, drops it
 * in the server's plugins folder for one short run, and deletes it afterwards.
 *
 * As soon as every plugin has loaded, and again when the map has started, it writes what every plugin
 * and extension ended up as (running, failed...) to addons/sourcemod/data/lef_smoke_test.txt. The
 * Python tool reads that file and then stops the server itself.
 *
 * Why it doesn't wait a few seconds and quit on its own: an empty L4D2 server doesn't tick. No frames,
 * so no timers and not even OnConfigsExecuted, until a player connects (sv_hibernate_when_empty 0 and
 * SourceTV don't change that; tried 2026-12-05). Only the load-time forwards used here still run.
 */
#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>

#define REPORT_FILE "data/lef_smoke_test.txt"
public Plugin myinfo =
{
	name = "Lefordianos smoke test helper",
	author = "rats4final",
	description = "Writes the state of every plugin to a file. Only used by tools/smoke_test.py.",
	version = "1.0.0",
	url = "https://github.com/rats4final/lefordianos_plugins"
};

// Same order as SourceMod's PluginStatus enum.
static const char g_sStatus[][] =
{
	"running", "paused", "error", "loaded", "failed", "created", "uncompiled", "badload", "evicted"
};

public void OnAllPluginsLoaded()
{
	WriteReport("loaded");
}

public void OnMapStart()
{
	WriteReport("map");
}

void WriteReport(const char[] stage)
{
	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), REPORT_FILE);
	File file = OpenFile(path, "w");
	if (file == null)
	{
		LogError("Could not write %s", path);
		return;
	}

	char map[64];
	GetCurrentMap(map, sizeof(map));
	file.WriteLine("map\t%s", map);

	Handle iter = GetPluginIterator();
	while (MorePlugins(iter))
	{
		Handle plugin = ReadPlugin(iter);
		char filename[PLATFORM_MAX_PATH], name[128];
		GetPluginFilename(plugin, filename, sizeof(filename));
		GetPluginInfo(plugin, PlInfo_Name, name, sizeof(name));
		int status = view_as<int>(GetPluginStatus(plugin));
		file.WriteLine("plugin\t%s\t%s\t%s", filename,
			(status >= 0 && status < sizeof(g_sStatus)) ? g_sStatus[status] : "unknown", name);
	}
	delete iter;

	static char output[16384];
	ServerCommandEx(output, sizeof(output), "sm exts list");
	file.WriteLine("exts-begin");
	file.WriteString(output, false);
	file.WriteLine("");
	file.WriteLine("exts-end");

	file.WriteLine("done\t%s", stage);
	delete file;
}
