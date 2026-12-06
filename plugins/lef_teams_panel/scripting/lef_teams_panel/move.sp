// ---------------------------------------------------------------------------
// Moving players
// ---------------------------------------------------------------------------

/**
 * Puts each client i on team want[i] (TEAM_NONE = leave alone).
 * Everyone who changes side steps out to spectators first, so seats and survivor
 * bots free up before anyone is placed — the same order playermanagement uses.
 *
 * @return  How many players could not be placed (they end up as spectators).
 */
int ApplyAssignment(const int[] want, int notify)
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (want[i] == TEAM_NONE || !IsClientInGame(i))
		{
			continue;
		}

		int team = GetClientTeam(i);
		if (team != want[i] && (team == TEAM_SURVIVOR || team == TEAM_INFECTED))
		{
			StepAside(i);
		}
	}

	int failed;
	char name[MAX_NAME_LENGTH], teamPhrase[16];

	for (int i = 1; i <= MaxClients; i++)
	{
		if (want[i] == TEAM_NONE || !IsClientInGame(i) || PutOnTeam(i, want[i]))
		{
			continue;
		}

		failed++;
		GetClientName(i, name, sizeof(name));
		FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", want[i]);
		ReplyToAdmin(notify, "%t %t", "Tag", "Could Not Move", name, teamPhrase);
	}

	return failed;
}

// Moves a player to spectators. A living Special Infected dies instead of being
// handed to the AI; a Tank is left to the game (it passes to another player or the AI).
void StepAside(int client)
{
	if (GetClientTeam(client) == TEAM_INFECTED && IsPlayerAlive(client) && GetEntProp(client, Prop_Send, "m_zombieClass") != ZC_TANK)
	{
		ForcePlayerSuicide(client);
	}

	ChangeClientTeam(client, TEAM_SPECTATOR);
}

bool PutOnTeam(int client, int team)
{
	int current = GetClientTeam(client);
	if (current == team && GetIdleBot(client) == 0)
	{
		return true;
	}

	if (team == TEAM_SPECTATOR)
	{
		StepAside(client);
		return true;
	}

	if (CountHumans(team) >= GetTeamCapacity(team))
	{
		return false;
	}

	if (team == TEAM_INFECTED)
	{
		if (current == TEAM_SURVIVOR)
		{
			StepAside(client);
		}

		ChangeClientTeam(client, TEAM_INFECTED);
		return GetClientTeam(client) == TEAM_INFECTED;
	}

	// An idle player just takes their own bot back.
	if (GetIdleBot(client) != 0)
	{
		L4D_TakeOverBot(client);
		return GetClientTeam(client) == TEAM_SURVIVOR;
	}

	// Survivors: take over a free survivor bot, the way Left4DHooks documents it.
	int bot = FindFreeSurvivorBot();
	if (bot == 0)
	{
		return false;
	}

	if (current != TEAM_SPECTATOR)
	{
		StepAside(client);
	}

	L4D_SetHumanSpec(bot, client);
	L4D_TakeOverBot(client);
	return GetClientTeam(client) == TEAM_SURVIVOR;
}

// Prefers a living bot nobody has gone idle on; falls back to a dead one.
int FindFreeSurvivorBot()
{
	int dead;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || !IsFakeClient(i) || GetClientTeam(i) != TEAM_SURVIVOR || GetIdleOwner(i) != 0)
		{
			continue;
		}

		if (IsPlayerAlive(i))
		{
			return i;
		}

		if (dead == 0)
		{
			dead = i;
		}
	}

	return dead;
}
