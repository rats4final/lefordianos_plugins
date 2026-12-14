/**
 * Lefordianos roster: our regulars, listed by the admin in addons/sourcemod/configs/lef_roster.cfg
 * (format in plugins/lef_teams_panel/configs/lef_roster.example.cfg). Shared by lef_teams_panel
 * (levels for the balanced shuffle) and lef_crash_slots (only regulars get a kept spot).
 */
#if defined _lef_roster_included
 #endinput
#endif
#define _lef_roster_included

#define LEF_ROSTER_FILE "configs/lef_roster.cfg"

/**
 * Makes SteamIDs comparable: STEAM_0:/STEAM_1: become STEAM_1: (as L4D2 reports it), [u:1:n]
 * becomes [U:1:n], 7656... stays as given.
 */
stock void LefRoster_Normalize(char[] id)
{
	TrimString(id);
	if (strncmp(id, "steam_", 6, false) == 0)
	{
		for (int i = 0; i < 5; i++)
		{
			id[i] = CharToUpper(id[i]);
		}
		if (id[6] == '0')
		{
			id[6] = '1';
		}
	}
	else if (id[0] == '[')
	{
		id[1] = CharToUpper(id[1]);
	}
}

/**
 * True if any of the client's SteamIDs (Steam2, Steam3, 64-bit), normalized, is a key of the map.
 * Works from OnClientAuthorized on (unvalidated IDs: the server runs with Steam checks bypassed).
 */
stock bool LefRoster_HasClient(StringMap roster, int client)
{
	static const AuthIdType types[] = { AuthId_Steam2, AuthId_Steam3, AuthId_SteamID64 };

	char auth[64];
	for (int t = 0; t < sizeof(types); t++)
	{
		if (GetClientAuthId(client, types[t], auth, sizeof(auth), false))
		{
			LefRoster_Normalize(auth);
			if (roster.ContainsKey(auth))
			{
				return true;
			}
		}
	}
	return false;
}
