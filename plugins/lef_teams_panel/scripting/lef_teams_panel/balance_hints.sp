// ---------------------------------------------------------------------------
// Balance hints
// ---------------------------------------------------------------------------

// Humans per side; idle players count for survivors (their bot keeps their place).
int CountSideHumans(int team)
{
	return team == TEAM_SURVIVOR ? CountHumans(TEAM_SURVIVOR) + CountIdleHumans() : CountHumans(team);
}

void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
	if (!g_cvBalanceHints.BoolValue || event.GetBool("disconnect") || event.GetBool("isbot"))
	{
		return;
	}
	int team = event.GetInt("team");
	if (team == TEAM_SURVIVOR || team == TEAM_INFECTED)
	{
		// The event fires before the team changes; check once it has.
		CreateTimer(1.0, Timer_CheckNewcomer, event.GetInt("userid"), TIMER_FLAG_NO_MAPCHANGE);
	}
}

Action Timer_CheckNewcomer(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (client == 0 || !IsClientInGame(client) || !HasInfectedTeam())
	{
		return Plugin_Stop;
	}

	int team = GetClientTeam(client);
	if (team != TEAM_SURVIVOR && team != TEAM_INFECTED)
	{
		return Plugin_Stop;
	}

	int other = team == TEAM_SURVIVOR ? TEAM_INFECTED : TEAM_SURVIVOR;
	int mine = CountSideHumans(team), theirs = CountSideHumans(other);
	if (mine >= theirs + 2 && theirs < GetTeamCapacity(other))
	{
		char teamPhrase[16];
		FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", other);
		CPrintToChat(client, "%t %t", "Tag", "Hint Switch", mine, theirs, teamPhrase, JoinCommand(other));
	}
	return Plugin_Stop;
}

Action Timer_SpecHint(Handle timer)
{
	static float next;
	float interval = g_cvSpecHintInterval.FloatValue;
	if (!g_cvBalanceHints.BoolValue || interval <= 0.0 || GetGameTime() < next || !HasInfectedTeam())
	{
		return Plugin_Continue;
	}

	// Suggest the side with fewer humans that still has room.
	int survivors = CountSideHumans(TEAM_SURVIVOR), infected = CountSideHumans(TEAM_INFECTED);
	int team;
	if (survivors <= infected && survivors < GetTeamCapacity(TEAM_SURVIVOR) && FindFreeSurvivorBot() != 0)
	{
		team = TEAM_SURVIVOR;
	}
	else if (infected < survivors && infected < GetTeamCapacity(TEAM_INFECTED))
	{
		team = TEAM_INFECTED;
	}
	else
	{
		return Plugin_Continue;
	}

	char teamPhrase[16];
	FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", team);
	bool told;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) == TEAM_SPECTATOR && GetIdleBot(i) == 0)
		{
			CPrintToChat(i, "%T %T", "Tag", i, team == TEAM_SURVIVOR ? "Hint Free Bot" : "Hint Free Spot", i, teamPhrase, JoinCommand(team));
			told = true;
		}
	}
	if (told)
	{
		next = GetGameTime() + interval;
	}
	return Plugin_Continue;
}

// The command to suggest: l4d_afk_commands' if loaded (its anti-abuse rules apply), else our panel.
char[] JoinCommand(int team)
{
	char command[16] = "!teams";
	if (CommandExists(team == TEAM_SURVIVOR ? "sm_survivors" : "sm_infected"))
	{
		strcopy(command, sizeof(command), team == TEAM_SURVIVOR ? "!survivors" : "!infected");
	}
	return command;
}
