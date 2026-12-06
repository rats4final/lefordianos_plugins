// ---------------------------------------------------------------------------
// Joining a team from the panel
// ---------------------------------------------------------------------------

void JoinTeam(int client, int team)
{
	if (!IsClientInGame(client))
	{
		return;
	}

	char teamPhrase[16];
	FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", team);

	if (GetClientTeam(client) == team && GetIdleBot(client) == 0)
	{
		CPrintToChat(client, "%t %t", "Tag", "Already On Team", teamPhrase);
		return;
	}

	// Prefer the server's join plugin (l4d_afk_commands / playermanagement):
	// it has the anti-abuse rules, and players get the same behaviour as typing the command.
	static const char joinCommands[][] = { "", "sm_spec", "sm_survivors", "sm_infected" };
	if (CommandExists(joinCommands[team]))
	{
		FakeClientCommand(client, joinCommands[team]);
		return;
	}

	// Basic fallback when no join plugin is installed.
	if (team == TEAM_INFECTED && !HasInfectedTeam())
	{
		CPrintToChat(client, "%t %t", "Tag", "No Infected Team");
		return;
	}

	if (GetClientTeam(client) == TEAM_SURVIVOR && IsPlayerAlive(client) && (L4D_IsPlayerPinned(client) || L4D_IsPlayerIncapacitated(client)))
	{
		CPrintToChat(client, "%t %t", "Tag", "Cannot Leave Pinned");
		return;
	}

	if (!PutOnTeam(client, team))
	{
		CPrintToChat(client, "%t %t", "Tag", "Team Full", teamPhrase);
		return;
	}

	char name[MAX_NAME_LENGTH];
	GetClientName(client, name, sizeof(name));
	CPrintToChatAll("%t %t", "Tag", "Joined Team", name, teamPhrase);
}
