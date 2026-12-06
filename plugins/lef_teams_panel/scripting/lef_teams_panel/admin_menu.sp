// ---------------------------------------------------------------------------
// Admin menu ("Team Management" category in !admin)
// ---------------------------------------------------------------------------

public void OnAdminMenuReady(Handle aTopMenu)
{
	TopMenu topmenu = TopMenu.FromHandle(aTopMenu);
	if (topmenu == g_hTopMenu)
	{
		return;
	}

	g_hTopMenu    = topmenu;
	g_tmoCategory = g_hTopMenu.AddCategory("lef_teams", AdminCategory_Handler, "sm_moveplayer", ADMFLAG_KICK);
	if (g_tmoCategory == INVALID_TOPMENUOBJECT)
	{
		return;
	}

	// The command names let server owners change access with admin_overrides.cfg.
	g_hTopMenu.AddItem("lef_teams_show", AdminItem_Handler, g_tmoCategory, "sm_teams", ADMFLAG_KICK, "show");
	g_hTopMenu.AddItem("lef_teams_move", AdminItem_Handler, g_tmoCategory, "sm_moveplayer", ADMFLAG_KICK, "move");
	g_hTopMenu.AddItem("lef_teams_swap", AdminItem_Handler, g_tmoCategory, "sm_swapplayers", ADMFLAG_KICK, "swap");
	g_hTopMenu.AddItem("lef_teams_flip", AdminItem_Handler, g_tmoCategory, "sm_flipteams", ADMFLAG_KICK, "flip");
	g_hTopMenu.AddItem("lef_teams_shuffle", AdminItem_Handler, g_tmoCategory, "sm_shuffleteams", ADMFLAG_KICK, "shuffle");
	g_hTopMenu.AddItem("lef_teams_balance", AdminItem_Handler, g_tmoCategory, "sm_balanceteams", ADMFLAG_KICK, "balance");
	g_hTopMenu.AddItem("lef_teams_restore", AdminItem_Handler, g_tmoCategory, "sm_restoreteams", ADMFLAG_KICK, "restore");
}

void AdminCategory_Handler(TopMenu topmenu, TopMenuAction action, TopMenuObject object_id, int param, char[] buffer, int maxlength)
{
	if (action == TopMenuAction_DisplayTitle || action == TopMenuAction_DisplayOption)
	{
		FormatEx(buffer, maxlength, "%T", "Menu Category", param);
	}
}

void AdminItem_Handler(TopMenu topmenu, TopMenuAction action, TopMenuObject object_id, int param, char[] buffer, int maxlength)
{
	char info[16];
	topmenu.GetInfoString(object_id, info, sizeof(info));

	if (action == TopMenuAction_DisplayOption)
	{
		char phrase[32];
		FormatEx(phrase, sizeof(phrase), "Menu %s", info);
		FormatEx(buffer, maxlength, "%T", phrase, param);
	}
	else if (action == TopMenuAction_SelectOption)
	{
		if (StrEqual(info, "show"))
		{
			ShowTeamsPanel(param);
		}
		else if (StrEqual(info, "move") || StrEqual(info, "swap"))
		{
			ShowPlayerPicker(param, StrEqual(info, "swap"));
		}
		else
		{
			ShowConfirm(param, info);
		}
	}
}

void ShowPlayerPicker(int admin, bool isSwap)
{
	Menu menu = new Menu(isSwap ? PickFirstForSwap_Handler : PickForMove_Handler);
	char title[64];
	FormatEx(title, sizeof(title), "%T", "Menu Pick Player", admin);
	menu.SetTitle(title);
	menu.ExitBackButton = true;

	AddPlayersToMenu(menu, admin, TEAM_NONE);

	if (menu.ItemCount == 0)
	{
		CPrintToChat(admin, "%t %t", "Tag", "Not Enough Players");
		delete menu;
		ReturnToCategory(admin);
		return;
	}

	menu.Display(admin, MENU_TIME_FOREVER);
}

// Adds every human the admin can target, tagged with their team. Skips anyone on excludeTeam.
void AddPlayersToMenu(Menu menu, int admin, int excludeTeam)
{
	char info[16], display[96], name[MAX_NAME_LENGTH], shortTeam[16];

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || IsFakeClient(i) || !CanUserTarget(admin, i))
		{
			continue;
		}

		int team = GetClientTeam(i);
		if (team < TEAM_SPECTATOR || team == excludeTeam)
		{
			continue;
		}

		GetClientName(i, name, sizeof(name));
		FormatEx(shortTeam, sizeof(shortTeam), "Short %d", team);
		FormatEx(display, sizeof(display), "[%T] %s", shortTeam, admin, name);
		IntToString(GetClientUserId(i), info, sizeof(info));
		menu.AddItem(info, display);
	}
}

int PickForMove_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		ReturnToCategory(param1);
	}
	else if (action == MenuAction_Select)
	{
		int target = GetMenuTarget(menu, param2, param1);
		if (target == 0)
		{
			ShowPlayerPicker(param1, false);
			return 0;
		}

		g_iMenuFirstTarget[param1] = GetClientUserId(target);

		char title[96], name[MAX_NAME_LENGTH], item[32], phrase[16], info[4];
		GetClientName(target, name, sizeof(name));

		Menu teams = new Menu(PickTeam_Handler);
		FormatEx(title, sizeof(title), "%T", "Menu Pick Team", param1, name);
		teams.SetTitle(title);
		teams.ExitBackButton = true;

		int current = GetClientTeam(target);
		int lastTeam = HasInfectedTeam() ? TEAM_INFECTED : TEAM_SURVIVOR;
		for (int team = TEAM_SPECTATOR; team <= lastTeam; team++)
		{
			FormatEx(phrase, sizeof(phrase), "Team %d", team);
			FormatEx(item, sizeof(item), "%T", phrase, param1);
			IntToString(team, info, sizeof(info));
			teams.AddItem(info, item, team == current ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
		}

		teams.Display(param1, MENU_TIME_FOREVER);
	}

	return 0;
}

int PickTeam_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		ShowPlayerPicker(param1, false);
	}
	else if (action == MenuAction_Select)
	{
		char info[4];
		menu.GetItem(param2, info, sizeof(info));

		int target = GetClientOfUserId(g_iMenuFirstTarget[param1]);
		if (target == 0)
		{
			CPrintToChat(param1, "%t %t", "Tag", "Player Gone");
		}
		else
		{
			AdminMovePlayer(param1, target, StringToInt(info));
		}

		ReturnToCategory(param1);
	}

	return 0;
}

int PickFirstForSwap_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		ReturnToCategory(param1);
	}
	else if (action == MenuAction_Select)
	{
		int first = GetMenuTarget(menu, param2, param1);
		if (first == 0)
		{
			ShowPlayerPicker(param1, true);
			return 0;
		}

		g_iMenuFirstTarget[param1] = GetClientUserId(first);

		char title[96], name[MAX_NAME_LENGTH];
		GetClientName(first, name, sizeof(name));

		Menu second = new Menu(PickSecondForSwap_Handler);
		FormatEx(title, sizeof(title), "%T", "Menu Pick Second", param1, name);
		second.SetTitle(title);
		second.ExitBackButton = true;

		AddPlayersToMenu(second, param1, GetClientTeam(first));

		if (second.ItemCount == 0)
		{
			CPrintToChat(param1, "%t %t", "Tag", "Swap No Targets");
			delete second;
			ShowPlayerPicker(param1, true);
			return 0;
		}

		second.Display(param1, MENU_TIME_FOREVER);
	}

	return 0;
}

int PickSecondForSwap_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		ShowPlayerPicker(param1, true);
	}
	else if (action == MenuAction_Select)
	{
		int first  = GetClientOfUserId(g_iMenuFirstTarget[param1]);
		int second = GetMenuTarget(menu, param2, param1);

		if (first == 0)
		{
			CPrintToChat(param1, "%t %t", "Tag", "Player Gone");
		}
		else if (second != 0)
		{
			AdminSwapPlayers(param1, first, second);
		}

		ReturnToCategory(param1);
	}

	return 0;
}

// Flip, shuffle and restore move a lot of people at once, so ask first.
void ShowConfirm(int admin, const char[] what)
{
	Menu menu = new Menu(Confirm_Handler);
	char title[96], phrase[32], item[32];

	FormatEx(phrase, sizeof(phrase), "Menu %s", what);
	FormatEx(title, sizeof(title), "%T", "Menu Confirm", admin, phrase);
	menu.SetTitle(title);
	menu.ExitBackButton = true;

	FormatEx(item, sizeof(item), "%T", "Yes", admin);
	menu.AddItem(what, item);
	FormatEx(item, sizeof(item), "%T", "No", admin);
	menu.AddItem("", item);

	menu.Display(admin, MENU_TIME_FOREVER);
}

int Confirm_Handler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
	}
	else if (action == MenuAction_Cancel && param2 == MenuCancel_ExitBack)
	{
		ReturnToCategory(param1);
	}
	else if (action == MenuAction_Select)
	{
		char info[16];
		menu.GetItem(param2, info, sizeof(info));

		if (StrEqual(info, "flip"))
		{
			AdminFlipTeams(param1);
		}
		else if (StrEqual(info, "shuffle"))
		{
			AdminShuffleTeams(param1);
		}
		else if (StrEqual(info, "restore"))
		{
			AdminRestoreTeams(param1);
		}
		else if (StrEqual(info, "balance"))
		{
			AdminBalanceTeams(param1);
		}

		ReturnToCategory(param1);
	}

	return 0;
}

int GetMenuTarget(Menu menu, int item, int admin)
{
	char info[16];
	menu.GetItem(item, info, sizeof(info));

	int target = GetClientOfUserId(StringToInt(info));
	if (target == 0)
	{
		CPrintToChat(admin, "%t %t", "Tag", "Player Gone");
	}

	return target;
}

void ReturnToCategory(int admin)
{
	if (g_hTopMenu != null && g_tmoCategory != INVALID_TOPMENUOBJECT && IsClientInGame(admin))
	{
		g_hTopMenu.DisplayCategory(g_tmoCategory, admin);
	}
}
