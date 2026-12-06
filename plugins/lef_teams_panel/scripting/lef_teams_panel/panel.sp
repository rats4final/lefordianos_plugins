// ---------------------------------------------------------------------------
// !teams and !lastteams
// ---------------------------------------------------------------------------

Action Cmd_Teams(int client, int args)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[Teams] This command is for players.");
		return Plugin_Handled;
	}

	ShowTeamsPanel(client);
	return Plugin_Handled;
}

void ShowTeamsPanel(int client)
{
	Panel panel = new Panel();
	char  line[128];
	bool  canJoin = g_cvJoinFromPanel.BoolValue;

	FormatEx(line, sizeof(line), "%T", "Panel Title", client);
	panel.SetTitle(line);

	// Item numbers 1, 2, 3 line up with the team numbers so the handler can use them directly.
	FormatEx(line, sizeof(line), "%T", "Panel Spectators", client, CountHumans(TEAM_SPECTATOR) - CountIdleHumans());
	DrawHeader(panel, line, canJoin);
	DrawSpectators(panel, client);

	FormatEx(line, sizeof(line), "%T", "Panel Survivors", client, CountHumans(TEAM_SURVIVOR) + CountIdleHumans(), GetTeamCapacity(TEAM_SURVIVOR));
	DrawHeader(panel, line, canJoin);
	DrawSurvivors(panel, client);

	if (HasInfectedTeam())
	{
		FormatEx(line, sizeof(line), "%T", "Panel Infected", client, CountHumans(TEAM_INFECTED), GetTeamCapacity(TEAM_INFECTED));
		DrawHeader(panel, line, canJoin);
		DrawInfected(panel, client);
	}

	FormatEx(line, sizeof(line), "%T", "Panel Close", client);
	panel.CurrentKey = 10;
	panel.DrawItem(line, ITEMDRAW_CONTROL);

	panel.Send(client, TeamsPanel_Handler, PANEL_TIME);
	delete panel;
}

void DrawHeader(Panel panel, const char[] text, bool selectable)
{
	if (selectable)
	{
		panel.DrawItem(text);
	}
	else
	{
		panel.DrawText(text);
	}
}

void DrawSpectators(Panel panel, int viewer)
{
	char line[128], name[MAX_NAME_LENGTH];
	bool any;

	for (int i = 1; i <= MaxClients; i++)
	{
		// Idle survivors are technically spectators; they're listed with their bot instead.
		if (!IsClientInGame(i) || IsFakeClient(i) || GetClientTeam(i) != TEAM_SPECTATOR || GetIdleBot(i) != 0)
		{
			continue;
		}

		GetPanelName(i, name, sizeof(name));
		FormatEx(line, sizeof(line), "   %s", name);
		panel.DrawText(line);
		any = true;
	}

	DrawNobodyIfEmpty(panel, viewer, any);
}

void DrawSurvivors(Panel panel, int viewer)
{
	char line[128], name[MAX_NAME_LENGTH], status[32];
	bool any;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != TEAM_SURVIVOR)
		{
			continue;
		}

		int shown = i;
		if (IsFakeClient(i))
		{
			// A bot covering for an idle player shows that player's name.
			int idle = GetIdleOwner(i);
			if (idle != 0)
			{
				shown = idle;
			}
		}

		GetPanelName(shown, name, sizeof(name));

		if (!IsPlayerAlive(i))
		{
			FormatEx(status, sizeof(status), " (%T)", "Status Dead", viewer);
		}
		else if (L4D_IsPlayerIncapacitated(i))
		{
			FormatEx(status, sizeof(status), " (%T)", "Status Down", viewer);
		}
		else
		{
			status[0] = '\0';
		}

		if (shown != i)
		{
			Format(status, sizeof(status), "%s (%T)", status, "Status Away", viewer);
		}

		if (shown == i && IsFakeClient(i))
		{
			FormatEx(line, sizeof(line), "   [%T] %s%s", "Bot", viewer, name, status);
		}
		else
		{
			FormatEx(line, sizeof(line), "   %s%s", name, status);
		}

		panel.DrawText(line);
		any = true;
	}

	DrawNobodyIfEmpty(panel, viewer, any);
}

void DrawInfected(Panel panel, int viewer)
{
	char line[128], name[MAX_NAME_LENGTH], status[32];
	bool any;

	// Survivors don't normally get to see the infected lineup, so don't leak it here.
	bool showClasses = GetClientTeam(viewer) != TEAM_SURVIVOR;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i) || GetClientTeam(i) != TEAM_INFECTED)
		{
			continue;
		}

		GetPanelName(i, name, sizeof(name));
		status[0] = '\0';

		int zclass = GetEntProp(i, Prop_Send, "m_zombieClass");

		if (!IsPlayerAlive(i))
		{
			if (showClasses)
			{
				FormatEx(status, sizeof(status), " (%T)", "Status Dead", viewer);
			}
		}
		else if (zclass == ZC_TANK)
		{
			// Everyone knows when a Tank is up.
			strcopy(status, sizeof(status), " (Tank)");
		}
		else if (showClasses)
		{
			if (L4D_IsPlayerGhost(i))
			{
				FormatEx(status, sizeof(status), " (%s, %T)", g_sClassNames[ClampClass(zclass)], "Status Ghost", viewer);
			}
			else
			{
				FormatEx(status, sizeof(status), " (%s)", g_sClassNames[ClampClass(zclass)]);
			}
		}

		FormatEx(line, sizeof(line), "   %s%s", name, status);
		panel.DrawText(line);
		any = true;
	}

	DrawNobodyIfEmpty(panel, viewer, any);
}

void DrawNobodyIfEmpty(Panel panel, int viewer, bool any)
{
	if (!any)
	{
		char line[64];
		FormatEx(line, sizeof(line), "%T", "Panel Nobody", viewer);
		panel.DrawText(line);
	}

	panel.DrawText(" ");
}

int TeamsPanel_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_Select && param2 >= TEAM_SPECTATOR && param2 <= TEAM_INFECTED && g_cvJoinFromPanel.BoolValue)
	{
		JoinTeam(param1, param2);
	}

	return 0;
}

Action Cmd_LastTeams(int client, int args)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[Teams] This command is for players.");
		return Plugin_Handled;
	}

	if (g_aLastTeams.Length == 0)
	{
		CPrintToChat(client, "%t %t", "Tag", "No Saved Teams");
		return Plugin_Handled;
	}

	Panel panel = new Panel();
	char  line[128];

	FormatEx(line, sizeof(line), "%T", "Panel Last Title", client, g_sLastTeamsMap);
	panel.SetTitle(line);

	// Show each saved group under the side it plays on right now.
	DrawSavedGroup(panel, client, TEAM_SURVIVOR);
	if (HasInfectedTeam())
	{
		DrawSavedGroup(panel, client, TEAM_INFECTED);
	}
	DrawSavedGroup(panel, client, TEAM_SPECTATOR);

	FormatEx(line, sizeof(line), "%T", "Panel Close", client);
	panel.CurrentKey = 10;
	panel.DrawItem(line, ITEMDRAW_CONTROL);

	panel.Send(client, LastTeamsPanel_Handler, PANEL_TIME);
	delete panel;
	return Plugin_Handled;
}

void DrawSavedGroup(Panel panel, int viewer, int team)
{
	char line[128], phrase[32];
	bool flipped = AreTeamsFlipped();
	bool any;
	SavedPlayer p;

	FormatEx(phrase, sizeof(phrase), "Team %d", team);
	FormatEx(line, sizeof(line), "%T", phrase, viewer);
	panel.DrawText(line);

	for (int i = 0; i < g_aLastTeams.Length; i++)
	{
		g_aLastTeams.GetArray(i, p);
		if (SlotToTeam(p.slot, flipped) != team)
		{
			continue;
		}

		TruncateUtf8(p.name, PANEL_NAME_LEN);

		if (FindClientByAuth(p.auth) == 0)
		{
			FormatEx(line, sizeof(line), "   %s (%T)", p.name, "Status Not Here", viewer);
		}
		else
		{
			FormatEx(line, sizeof(line), "   %s", p.name);
		}

		panel.DrawText(line);
		any = true;
	}

	DrawNobodyIfEmpty(panel, viewer, any);
}

int LastTeamsPanel_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	return 0;
}
