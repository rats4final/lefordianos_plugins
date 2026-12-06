// ---------------------------------------------------------------------------
// Admin commands
// ---------------------------------------------------------------------------

Action Cmd_MovePlayer(int client, int args)
{
	if (args < 2)
	{
		CReplyToCommand(client, "%t %t", "Tag", "Usage Move");
		return Plugin_Handled;
	}

	char arg[MAX_NAME_LENGTH];
	GetCmdArg(1, arg, sizeof(arg));
	int target = FindTarget(client, arg, true, false);
	if (target <= 0)
	{
		return Plugin_Handled;
	}

	GetCmdArg(2, arg, sizeof(arg));
	int team = ParseTeam(arg);
	if (team == TEAM_NONE)
	{
		CReplyToCommand(client, "%t %t", "Tag", "Bad Team", arg);
		return Plugin_Handled;
	}

	AdminMovePlayer(client, target, team);
	return Plugin_Handled;
}

Action Cmd_SwapPlayers(int client, int args)
{
	if (args < 2)
	{
		CReplyToCommand(client, "%t %t", "Tag", "Usage Swap");
		return Plugin_Handled;
	}

	char arg[MAX_NAME_LENGTH];
	GetCmdArg(1, arg, sizeof(arg));
	int first = FindTarget(client, arg, true, false);
	if (first <= 0)
	{
		return Plugin_Handled;
	}

	GetCmdArg(2, arg, sizeof(arg));
	int second = FindTarget(client, arg, true, false);
	if (second <= 0)
	{
		return Plugin_Handled;
	}

	AdminSwapPlayers(client, first, second);
	return Plugin_Handled;
}

Action Cmd_FlipTeams(int client, int args)
{
	AdminFlipTeams(client);
	return Plugin_Handled;
}

Action Cmd_ShuffleTeams(int client, int args)
{
	AdminShuffleTeams(client);
	return Plugin_Handled;
}

Action Cmd_RestoreTeams(int client, int args)
{
	AdminRestoreTeams(client);
	return Plugin_Handled;
}

Action Cmd_BalanceTeams(int client, int args)
{
	AdminBalanceTeams(client);
	return Plugin_Handled;
}

Action Cmd_Roster(int client, int args)
{
	ReplyToCommand(client, "[Teams] %d player(s) in the roster. Strength of the players here (balanced shuffle):", g_smRoster.Size);

	bool inRoster;
	char name[MAX_NAME_LENGTH], rosterName[MAX_NAME_LENGTH];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i))
		{
			continue;
		}
		bool ranked;
		int  level;
		int  points = GetPlayerStrength(i, inRoster, ranked, level, rosterName, sizeof(rosterName));
		GetClientName(i, name, sizeof(name));
		ReplyToCommand(client, "  %s: %d points (%s; level %d, %s)", name, points,
			ranked ? "from the ranking" : "from the level", level, inRoster ? rosterName : "not in roster");
	}
	return Plugin_Handled;
}

Action Cmd_RosterReload(int client, int args)
{
	LoadRoster();
	ReplyToCommand(client, "[Teams] %d player(s) in the roster.", g_smRoster.Size);
	return Plugin_Handled;
}
