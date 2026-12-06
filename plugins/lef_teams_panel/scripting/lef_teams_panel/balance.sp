// ---------------------------------------------------------------------------
// Roster and balanced shuffle
// ---------------------------------------------------------------------------

void LoadRoster()
{
	g_smRoster.Clear();

	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), ROSTER_FILE);
	if (!FileExists(path))
	{
		return;
	}

	KeyValues kv = new KeyValues("Roster");
	if (!kv.ImportFromFile(path))
	{
		LogError("Couldn't read %s", ROSTER_FILE);
		delete kv;
		return;
	}

	if (kv.GotoFirstSubKey())
	{
		char id[64];
		do
		{
			kv.GetSectionName(id, sizeof(id));
			NormalizeSteamId(id);

			RosterEntry entry;
			kv.GetString("name", entry.name, sizeof(entry.name), id);
			entry.level = kv.GetNum("level", -1);
			g_smRoster.SetArray(id, entry, sizeof(entry));
		}
		while (kv.GotoNextKey());
	}

	delete kv;
}

// Accepts STEAM_0:/STEAM_1: (made STEAM_1:, as L4D2 reports it), [U:1:n] and 7656... as given.
void NormalizeSteamId(char[] id)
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

// A player's level for the balanced shuffle: from the roster (by any SteamID format), else the default.
// A player's strength for the balanced shuffle, in lef_ranks points: their ranking once they have
// enough ranked maps, else their roster (or default) level turned into points.
int GetPlayerStrength(int client, bool &inRoster, bool &ranked, int &level, char[] rosterName = "", int nameLength = 0)
{
	level  = GetPlayerLevel(client, inRoster, rosterName, nameLength);
	ranked = false;
	if (GetFeatureStatus(FeatureType_Native, "LefRanks_GetRating") == FeatureStatus_Available)
	{
		int games;
		int rating = LefRanks_GetRating(client, games);
		if (games >= g_cvRankedGames.IntValue)
		{
			ranked = true;
			return rating;
		}
	}
	return 1000 + (level - 3) * g_cvLevelPoints.IntValue;
}

int GetPlayerLevel(int client, bool &inRoster, char[] rosterName = "", int nameLength = 0)
{
	static const AuthIdType types[] = { AuthId_Steam2, AuthId_Steam3, AuthId_SteamID64 };

	char auth[64];
	RosterEntry entry;
	for (int t = 0; t < sizeof(types); t++)
	{
		if (!GetClientAuthId(client, types[t], auth, sizeof(auth)))
		{
			continue;
		}
		NormalizeSteamId(auth);
		if (g_smRoster.GetArray(auth, entry, sizeof(entry)))
		{
			inRoster = true;
			if (nameLength > 0)
			{
				strcopy(rosterName, nameLength, entry.name);
			}
			return entry.level >= 0 ? entry.level : g_cvRosterLevel.IntValue;
		}
	}

	inRoster = false;
	return g_cvRandomLevel.IntValue;
}

// Tries every way to split the playing players (8 players = 70 even splits) and keeps the one
// where the two teams' levels add up closest. Ties: spread the roster players evenly, then pick
// at random, so the same group doesn't always end up with the same teams.
void AdminBalanceTeams(int admin)
{
	int  players[MAXPLAYERS], levels[MAXPLAYERS];
	bool inRoster[MAXPLAYERS];
	int  count;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) >= TEAM_SURVIVOR)
		{
			if (count == MAX_BALANCE)
			{
				ReplyToAdmin(admin, "%t %t", "Tag", "Too Many To Balance", MAX_BALANCE);
				return;
			}
			players[count] = i;
			bool ranked;
			int  level;
			levels[count]  = GetPlayerStrength(i, inRoster[count], ranked, level);
			count++;
		}
	}

	if (count < 2 || !HasInfectedTeam())
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Not Enough Players");
		return;
	}

	int survivorCap = GetTeamCapacity(TEAM_SURVIVOR);
	int infectedCap = GetTeamCapacity(TEAM_INFECTED);
	int small = count / 2, big = count - small;

	int best = -1, bestDiff, bestRosterDiff, bestSurvivors, bestInfected, ties;
	for (int mask = 0; mask < (1 << count); mask++)   // bit k set = players[k] on survivors
	{
		int survivors, levelS, levelI, rosterS, rosterI;
		for (int k = 0; k < count; k++)
		{
			if (mask & (1 << k))
			{
				survivors++;
				levelS  += levels[k];
				rosterS += view_as<int>(inRoster[k]);
			}
			else
			{
				levelI  += levels[k];
				rosterI += view_as<int>(inRoster[k]);
			}
		}

		if ((survivors != small && survivors != big) || survivors > survivorCap || count - survivors > infectedCap)
		{
			continue;
		}

		int diff       = levelS > levelI ? levelS - levelI : levelI - levelS;
		int rosterDiff = rosterS > rosterI ? rosterS - rosterI : rosterI - rosterS;

		if (best == -1 || diff < bestDiff || (diff == bestDiff && rosterDiff < bestRosterDiff))
		{
			ties = 1;
		}
		else if (diff == bestDiff && rosterDiff == bestRosterDiff)
		{
			if (GetRandomInt(1, ++ties) != 1)
			{
				continue;
			}
		}
		else
		{
			continue;
		}

		best           = mask;
		bestDiff       = diff;
		bestRosterDiff = rosterDiff;
		bestSurvivors  = levelS;
		bestInfected   = levelI;
	}

	if (best == -1)
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Not Enough Players");
		return;
	}

	int want[MAXPLAYERS + 1];
	for (int k = 0; k < count; k++)
	{
		want[players[k]] = (best & (1 << k)) ? TEAM_SURVIVOR : TEAM_INFECTED;
	}

	ApplyAssignment(want, admin);
	LogAction(admin, -1, "\"%L\" balanced the teams (points %d vs %d)", admin, bestSurvivors, bestInfected);
	CPrintToChatAll("%t %t", "Tag", "Admin Balanced", AdminName(admin), bestSurvivors, bestInfected);
}

void AdminMovePlayer(int admin, int target, int team)
{
	char teamPhrase[16], targetName[MAX_NAME_LENGTH];
	FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", team);
	GetClientName(target, targetName, sizeof(targetName));

	if (GetClientTeam(target) == team)
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Player Already On Team", targetName, teamPhrase);
		return;
	}

	if (team == TEAM_INFECTED && !HasInfectedTeam())
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "No Infected Team");
		return;
	}

	int want[MAXPLAYERS + 1];
	want[target] = team;

	if (ApplyAssignment(want, admin) == 0)
	{
		LogAction(admin, target, "\"%L\" moved \"%L\" to team %d", admin, target, team);
		CPrintToChatAll("%t %t", "Tag", "Admin Moved", AdminName(admin), targetName, teamPhrase);
	}
}

void AdminSwapPlayers(int admin, int first, int second)
{
	char firstName[MAX_NAME_LENGTH], secondName[MAX_NAME_LENGTH];
	GetClientName(first, firstName, sizeof(firstName));
	GetClientName(second, secondName, sizeof(secondName));

	int firstTeam  = GetClientTeam(first);
	int secondTeam = GetClientTeam(second);

	if (first == second || firstTeam == secondTeam)
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Swap Players Same Team", firstName, secondName);
		return;
	}

	int want[MAXPLAYERS + 1];
	want[first]  = secondTeam;
	want[second] = firstTeam;

	if (ApplyAssignment(want, admin) == 0)
	{
		LogAction(admin, -1, "\"%L\" swapped \"%L\" and \"%L\"", admin, first, second);
		CPrintToChatAll("%t %t", "Tag", "Admin Swapped", AdminName(admin), firstName, secondName);
	}
}

void AdminFlipTeams(int admin)
{
	int want[MAXPLAYERS + 1];
	int moved;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i))
		{
			continue;
		}

		switch (GetClientTeam(i))
		{
			case TEAM_SURVIVOR: want[i] = TEAM_INFECTED;
			case TEAM_INFECTED: want[i] = TEAM_SURVIVOR;
			default: continue;
		}

		moved++;
	}

	if (moved == 0 || !HasInfectedTeam())
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Not Enough Players");
		return;
	}

	ApplyAssignment(want, admin);
	LogAction(admin, -1, "\"%L\" flipped the teams", admin);
	CPrintToChatAll("%t %t", "Tag", "Admin Flipped", AdminName(admin));
}

void AdminShuffleTeams(int admin)
{
	int players[MAXPLAYERS];
	int count;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) >= TEAM_SURVIVOR)
		{
			players[count++] = i;
		}
	}

	if (count < 2 || !HasInfectedTeam())
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Not Enough Players");
		return;
	}

	// Fisher-Yates shuffle, then deal the players out alternately.
	for (int i = count - 1; i > 0; i--)
	{
		int j    = GetRandomInt(0, i);
		int tmp  = players[i];
		players[i] = players[j];
		players[j] = tmp;
	}

	int want[MAXPLAYERS + 1];
	int survivorCap = GetTeamCapacity(TEAM_SURVIVOR);
	int infectedCap = GetTeamCapacity(TEAM_INFECTED);
	int survivors, infected;

	for (int k = 0; k < count; k++)
	{
		bool toSurvivors = (k % 2 == 0);
		if (toSurvivors && survivors >= survivorCap)
		{
			toSurvivors = false;
		}
		else if (!toSurvivors && infected >= infectedCap)
		{
			toSurvivors = true;
		}

		if (toSurvivors)
		{
			want[players[k]] = TEAM_SURVIVOR;
			survivors++;
		}
		else
		{
			want[players[k]] = TEAM_INFECTED;
			infected++;
		}
	}

	ApplyAssignment(want, admin);
	LogAction(admin, -1, "\"%L\" shuffled the teams", admin);
	CPrintToChatAll("%t %t", "Tag", "Admin Shuffled", AdminName(admin));
}

void AdminRestoreTeams(int admin)
{
	if (g_aLastTeams.Length == 0)
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "No Saved Teams");
		return;
	}

	bool flipped = AreTeamsFlipped();
	int  want[MAXPLAYERS + 1];
	bool known[MAXPLAYERS + 1];
	int  wanted[TEAM_INFECTED + 1];
	char auth[32];
	SavedPlayer p;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i) || !GetClientAuthId(i, AuthId_Steam2, auth, sizeof(auth)))
		{
			continue;
		}

		int index = g_aLastTeams.FindString(auth);
		if (index == -1)
		{
			continue;
		}

		g_aLastTeams.GetArray(index, p);
		want[i]  = SlotToTeam(p.slot, flipped);
		known[i] = true;
		wanted[want[i]]++;
	}

	// Players who weren't saved keep their seat if there's room left, otherwise they step aside.
	int free[TEAM_INFECTED + 1];
	free[TEAM_SURVIVOR] = GetTeamCapacity(TEAM_SURVIVOR) - wanted[TEAM_SURVIVOR];
	free[TEAM_INFECTED] = GetTeamCapacity(TEAM_INFECTED) - wanted[TEAM_INFECTED];

	for (int i = 1; i <= MaxClients; i++)
	{
		if (known[i] || !IsClientInGame(i) || IsFakeClient(i))
		{
			continue;
		}

		int team = GetClientTeam(i);
		if (team == TEAM_SURVIVOR || team == TEAM_INFECTED)
		{
			if (free[team] > 0)
			{
				free[team]--;
			}
			else
			{
				want[i] = TEAM_SPECTATOR;
			}
		}
	}

	bool anyChange;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (want[i] != TEAM_NONE && IsClientInGame(i) && GetClientTeam(i) != want[i])
		{
			anyChange = true;
			break;
		}
	}

	if (!anyChange)
	{
		ReplyToAdmin(admin, "%t %t", "Tag", "Teams Already Match");
		return;
	}

	ApplyAssignment(want, admin);
	LogAction(admin, -1, "\"%L\" restored the teams saved on %s", admin, g_sLastTeamsMap);
	CPrintToChatAll("%t %t", "Tag", "Admin Restored", AdminName(admin));
}
