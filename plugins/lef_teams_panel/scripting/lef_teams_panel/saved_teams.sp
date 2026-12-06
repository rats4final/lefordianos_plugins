// ---------------------------------------------------------------------------
// Saving teams at the end of each round
// ---------------------------------------------------------------------------

// Pre-hook on purpose: the game hasn't flipped the sides yet, so the
// "which side is team A" answer still matches the round that just ended.
public Action L4D2_OnEndVersusModeRound(bool countSurvivors)
{
	SaveTeams();
	return Plugin_Continue;
}

void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	// Versus is handled by the forward above.
	if (L4D_GetGameModeType() != GAMEMODE_VERSUS)
	{
		SaveTeams();
	}
}

void SaveTeams()
{
	ArrayList snapshot = new ArrayList(sizeof(SavedPlayer));
	bool      flipped  = AreTeamsFlipped();
	bool      anyoneOnATeam;
	SavedPlayer p;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i) || !GetClientAuthId(i, AuthId_Steam2, p.auth, sizeof(p.auth)))
		{
			continue;
		}

		switch (GetClientTeam(i))
		{
			case TEAM_SURVIVOR: p.slot = flipped ? SLOT_TEAM_B : SLOT_TEAM_A;
			case TEAM_INFECTED: p.slot = flipped ? SLOT_TEAM_A : SLOT_TEAM_B;
			case TEAM_SPECTATOR: p.slot = SLOT_SPECTATOR;
			default: continue;
		}

		if (p.slot != SLOT_SPECTATOR)
		{
			anyoneOnATeam = true;
		}

		GetClientName(i, p.name, sizeof(p.name));
		snapshot.PushArray(p);
	}

	// An empty server ending a round shouldn't wipe the last real teams.
	if (!anyoneOnATeam)
	{
		delete snapshot;
		return;
	}

	delete g_aLastTeams;
	g_aLastTeams = snapshot;
	GetCurrentMap(g_sLastTeamsMap, sizeof(g_sLastTeamsMap));
}
