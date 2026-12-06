// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

// The human who went idle on this survivor bot, or 0.
int GetIdleOwner(int bot)
{
	if (!HasEntProp(bot, Prop_Send, "m_humanSpectatorUserID"))
	{
		return 0;
	}

	int owner = GetClientOfUserId(GetEntProp(bot, Prop_Send, "m_humanSpectatorUserID"));
	return (owner != 0 && IsClientInGame(owner) && !IsFakeClient(owner)) ? owner : 0;
}

// The survivor bot this human is idle on, or 0.
int GetIdleBot(int client)
{
	if (GetClientTeam(client) != TEAM_SPECTATOR)
	{
		return 0;
	}

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && IsFakeClient(i) && GetClientTeam(i) == TEAM_SURVIVOR && GetIdleOwner(i) == client)
		{
			return i;
		}
	}

	return 0;
}

int CountHumans(int team)
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientTeam(i) == team)
		{
			count++;
		}
	}
	return count;
}

int CountIdleHumans()
{
	int count;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && IsFakeClient(i) && GetClientTeam(i) == TEAM_SURVIVOR && GetIdleOwner(i) != 0)
		{
			count++;
		}
	}
	return count;
}

int GetTeamCapacity(int team)
{
	switch (team)
	{
		case TEAM_SURVIVOR: return g_cvSurvivorLimit.IntValue;
		case TEAM_INFECTED: return HasInfectedTeam() ? g_cvMaxInfected.IntValue : 0;
	}
	return MaxClients;
}

bool HasInfectedTeam()
{
	int type = L4D_GetGameModeType();
	return type == GAMEMODE_VERSUS || type == GAMEMODE_SCAVENGE;
}

bool AreTeamsFlipped()
{
	return HasInfectedTeam() && GameRules_GetProp("m_bAreTeamsFlipped") != 0;
}

int SlotToTeam(int slot, bool flipped)
{
	switch (slot)
	{
		case SLOT_TEAM_A: return flipped ? TEAM_INFECTED : TEAM_SURVIVOR;
		case SLOT_TEAM_B: return flipped ? TEAM_SURVIVOR : TEAM_INFECTED;
	}
	return TEAM_SPECTATOR;
}

int FindClientByAuth(const char[] auth)
{
	char other[32];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i) && GetClientAuthId(i, AuthId_Steam2, other, sizeof(other)) && StrEqual(auth, other))
		{
			return i;
		}
	}
	return 0;
}

int ParseTeam(const char[] arg)
{
	if (StrEqual(arg, "1") || StrContains(arg, "spec", false) == 0)
	{
		return TEAM_SPECTATOR;
	}
	if (StrEqual(arg, "2") || StrContains(arg, "sur", false) == 0)
	{
		return TEAM_SURVIVOR;
	}
	if (StrEqual(arg, "3") || StrContains(arg, "inf", false) == 0)
	{
		return TEAM_INFECTED;
	}
	return TEAM_NONE;
}

int ClampClass(int zclass)
{
	return (zclass >= 0 && zclass < sizeof(g_sClassNames)) ? zclass : 0;
}

char[] AdminName(int admin)
{
	char name[MAX_NAME_LENGTH] = "Console";
	if (admin > 0 && IsClientInGame(admin))
	{
		GetClientName(admin, name, sizeof(name));
	}
	return name;
}

void GetPanelName(int client, char[] buffer, int maxlength)
{
	GetClientName(client, buffer, maxlength);
	TruncateUtf8(buffer, PANEL_NAME_LEN);
}

// Panels have a small size limit, so long names are cut — without splitting a multi-byte character.
void TruncateUtf8(char[] text, int maxBytes)
{
	if (strlen(text) <= maxBytes)
	{
		return;
	}

	int cut = maxBytes;
	while (cut > 0 && (text[cut] & 0xC0) == 0x80)
	{
		cut--;
	}
	text[cut] = '\0';
}

// Like CReplyToCommand, but works from menu callbacks too (where there is no command to reply to).
void ReplyToAdmin(int client, const char[] format, any...)
{
	char buffer[254];

	if (client == 0)
	{
		SetGlobalTransTarget(LANG_SERVER);
		VFormat(buffer, sizeof(buffer), format, 3);
		CRemoveTags(buffer, sizeof(buffer));
		PrintToServer("%s", buffer);
		return;
	}

	if (!IsClientInGame(client))
	{
		return;
	}

	SetGlobalTransTarget(client);
	VFormat(buffer, sizeof(buffer), format, 3);
	CPrintToChat(client, "%s", buffer);
}
