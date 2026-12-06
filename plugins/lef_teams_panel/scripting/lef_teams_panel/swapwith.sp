// ---------------------------------------------------------------------------
// !swapwith — ask someone on another team to trade places
// ---------------------------------------------------------------------------

Action Cmd_SwapWith(int client, int args)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[Teams] This command is for players.");
		return Plugin_Handled;
	}

	if (!g_cvSwapRequests.BoolValue)
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap Disabled");
		return Plugin_Handled;
	}

	float wait = g_fNextRequest[client] - GetGameTime();
	if (wait > 0.0)
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap Cooldown", RoundToCeil(wait));
		return Plugin_Handled;
	}

	if (args > 0)
	{
		char arg[MAX_NAME_LENGTH];
		GetCmdArg(1, arg, sizeof(arg));

		int target = FindTarget(client, arg, true, false);
		if (target > 0)
		{
			SendSwapRequest(client, target);
		}

		return Plugin_Handled;
	}

	Menu menu    = new Menu(SwapWithMenu_Handler);
	int  myTeam  = GetClientTeam(client);
	char title[64], info[16], display[96], name[MAX_NAME_LENGTH], shortTeam[16];

	FormatEx(title, sizeof(title), "%T", "Swap Menu Title", client);
	menu.SetTitle(title);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == client || !IsClientInGame(i) || IsFakeClient(i))
		{
			continue;
		}

		int team = GetClientTeam(i);
		if (team < TEAM_SPECTATOR || team == myTeam)
		{
			continue;
		}

		GetClientName(i, name, sizeof(name));
		FormatEx(shortTeam, sizeof(shortTeam), "Short %d", team);
		FormatEx(display, sizeof(display), "[%T] %s", shortTeam, client, name);
		IntToString(GetClientUserId(i), info, sizeof(info));
		menu.AddItem(info, display);
	}

	if (menu.ItemCount == 0)
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap No Targets");
		delete menu;
		return Plugin_Handled;
	}

	menu.Display(client, PANEL_TIME);
	return Plugin_Handled;
}

int SwapWithMenu_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Select)
	{
		char info[16];
		menu.GetItem(param2, info, sizeof(info));

		int target = GetClientOfUserId(StringToInt(info));
		if (target == 0)
		{
			CPrintToChat(param1, "%t %t", "Tag", "Player Gone");
		}
		else
		{
			SendSwapRequest(param1, target);
		}
	}

	return 0;
}

void SendSwapRequest(int client, int target)
{
	char targetName[MAX_NAME_LENGTH];
	GetClientName(target, targetName, sizeof(targetName));

	if (target == client)
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap Self");
		return;
	}

	int fromTeam = GetClientTeam(client);
	int toTeam   = GetClientTeam(target);

	if (fromTeam == toTeam)
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap Same Team", targetName);
		return;
	}

	if (g_iRequestFrom[target] != 0 && g_fRequestExpire[target] > GetGameTime())
	{
		CPrintToChat(client, "%t %t", "Tag", "Swap Target Busy", targetName);
		return;
	}

	g_iRequestFrom[target]     = GetClientUserId(client);
	g_iRequestFromTeam[target] = fromTeam;
	g_iRequestToTeam[target]   = toTeam;
	g_fRequestExpire[target]   = GetGameTime() + g_cvRequestTimeout.FloatValue;
	g_fNextRequest[client]     = GetGameTime() + g_cvRequestCooldown.FloatValue;

	char clientName[MAX_NAME_LENGTH], title[192], teamPhrase[16], item[64], info[16];
	GetClientName(client, clientName, sizeof(clientName));
	FormatEx(teamPhrase, sizeof(teamPhrase), "Team %d", fromTeam);

	Menu menu = new Menu(SwapRequestMenu_Handler);
	FormatEx(title, sizeof(title), "%T", "Swap Request Title", target, clientName, teamPhrase);
	menu.SetTitle(title);

	// Each answer carries the requester's userid, so a leftover menu from an
	// older request can't answer (or cancel) a newer one.
	FormatEx(item, sizeof(item), "%T", "Swap Accept", target);
	FormatEx(info, sizeof(info), "y%d", g_iRequestFrom[target]);
	menu.AddItem(info, item);
	FormatEx(item, sizeof(item), "%T", "Swap Decline", target);
	FormatEx(info, sizeof(info), "n%d", g_iRequestFrom[target]);
	menu.AddItem(info, item);
	menu.ExitButton = false;
	menu.Display(target, g_cvRequestTimeout.IntValue);

	CPrintToChat(client, "%t %t", "Tag", "Swap Sent", targetName);
}

int SwapRequestMenu_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}

	if (action != MenuAction_Select && action != MenuAction_Cancel)
	{
		return 0;
	}

	int target = param1;
	if (!IsClientInGame(target))
	{
		return 0;
	}

	// Which request is this menu about? (Item 0 carries it even when the menu was cancelled.)
	char info[16];
	menu.GetItem(action == MenuAction_Select ? param2 : 0, info, sizeof(info));
	if (StringToInt(info[1]) != g_iRequestFrom[target] || g_iRequestFrom[target] == 0)
	{
		return 0;
	}

	int requester = GetClientOfUserId(g_iRequestFrom[target]);
	g_iRequestFrom[target] = 0;

	if (requester == 0)
	{
		if (action == MenuAction_Select)
		{
			CPrintToChat(target, "%t %t", "Tag", "Swap Invalid");
		}
		return 0;
	}

	char targetName[MAX_NAME_LENGTH], requesterName[MAX_NAME_LENGTH];
	GetClientName(target, targetName, sizeof(targetName));
	GetClientName(requester, requesterName, sizeof(requesterName));

	if (action == MenuAction_Cancel)
	{
		CPrintToChat(requester, "%t %t", "Tag", "Swap Expired", targetName);
		return 0;
	}

	if (info[0] != 'y')
	{
		CPrintToChat(requester, "%t %t", "Tag", "Swap Declined", targetName);
		return 0;
	}

	// Someone may have switched team while the question was open.
	if (GetClientTeam(requester) != g_iRequestFromTeam[target] || GetClientTeam(target) != g_iRequestToTeam[target])
	{
		CPrintToChat(target, "%t %t", "Tag", "Swap Invalid");
		CPrintToChat(requester, "%t %t", "Tag", "Swap Invalid");
		return 0;
	}

	int want[MAXPLAYERS + 1];
	want[requester] = g_iRequestToTeam[target];
	want[target]    = g_iRequestFromTeam[target];

	if (ApplyAssignment(want, requester) == 0)
	{
		CPrintToChatAll("%t %t", "Tag", "Swap Done", requesterName, targetName);
	}

	return 0;
}
