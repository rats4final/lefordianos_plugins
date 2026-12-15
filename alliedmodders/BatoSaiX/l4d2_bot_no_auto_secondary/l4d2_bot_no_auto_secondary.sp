#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

public Plugin myinfo =
{
    name        = "L4D2 Bot – No Auto Secondary Switch",
    author      = "BatoSaiX",
    description = "Blocks survivor bots from auto-drawing their secondary while primary reserve ammo remains",
    version     = "1.8.2",
    url         = ""
};

#define TEAM_SURVIVOR       2
#define SLOT_PRIMARY        0
#define SLOT_SECONDARY      1
#define CLASSNAME_CHAINSAW  "weapon_chainsaw"

public void OnPluginStart()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i))
            HookClient(i);
    }

    // Both events can refill a bot's primary reserve, so they share one handler
    HookEvent("item_pickup", Event_Pickup);
    HookEvent("ammo_pickup", Event_Pickup);
}

public void OnClientPutInServer(int client)
{
    HookClient(client);
}

void HookClient(int client)
{
    SDKHook(client, SDKHook_WeaponSwitch, OnWeaponSwitch);
}

bool IsIncapacitated(int client)
{
    return view_as<bool>(GetEntProp(client, Prop_Send, "m_isIncapacitated"));
}

bool IsChainsaw(int weapon)
{
    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, CLASSNAME_CHAINSAW);
}

bool HasReserveAmmo(int client, int weapon)
{
    // Validate both entities before reading properties
    if (!IsValidEntity(client) || !IsValidEntity(weapon))
        return false;

    int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
    if (ammoType < 1)
        return false;

    int reserve = GetEntProp(client, Prop_Send, "m_iAmmo", 4, ammoType);
    return (reserve > 0);
}

/**
 * Attempts to switch a bot back to their primary weapon if:
 *   1. They are a survivor bot
 *   2. They are currently holding their secondary
 *   3. Their primary has reserve ammo
 *   4. They are not incapacitated
 */
void TrySwitchBotToPrimary(int client)
{
    // Only act on survivor bots
    if (!IsFakeClient(client) || GetClientTeam(client) != TEAM_SURVIVOR)
        return;

    // Never switch while incapacitated: a downed bot can't use its primary at all.
    // Covers a pistol/magnum (keep it to shoot back) and a chainsaw (nothing
    // usable to switch to, so leave the bot as is).
    if (IsIncapacitated(client))
        return;

    // Nothing to switch away from without a secondary
    int secondaryWeapon = GetPlayerWeaponSlot(client, SLOT_SECONDARY);
    if (secondaryWeapon == -1)
        return;

    int primaryWeapon = GetPlayerWeaponSlot(client, SLOT_PRIMARY);
    if (primaryWeapon == -1)
        return;

    // Check if bot is currently holding secondary
    if (GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != secondaryWeapon)
        return;  // Not holding secondary, nothing to do

    // If primary has reserve ammo, switch to it
    if (HasReserveAmmo(client, primaryWeapon))
    {
        char classname[64];
        GetEntityClassname(primaryWeapon, classname, sizeof(classname));
        FakeClientCommand(client, "use %s", classname);
    }
}

/**
 * RequestFrame callback. Receives a userid (not a client index) because the
 * bot can be kicked or replaced between the event and the next frame.
 */
public void Frame_TrySwitchBotToPrimary(int userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    TrySwitchBotToPrimary(client);
}

/**
 * Events: item_pickup (ammo, dual pistols, melee, etc.) and
 *         ammo_pickup (loose ammo on the ground)
 */
public void Event_Pickup(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));

    // Skip humans here so no frame callback is queued for them
    if (client < 1 || !IsFakeClient(client))
        return;

    // Delay slightly to allow the engine to update weapon state
    RequestFrame(Frame_TrySwitchBotToPrimary, GetClientUserId(client));
}

public Action OnWeaponSwitch(int client, int weapon)
{
    // Guard: only act on survivor bots
    if (!IsFakeClient(client) || GetClientTeam(client) != TEAM_SURVIVOR)
        return Plugin_Continue;

    // Guard: validate weapon entity
    if (!IsValidEntity(weapon))
        return Plugin_Continue;

    // Guard: incapacitated bots may only switch to pistol/magnum
    if (IsIncapacitated(client))
    {
        return IsChainsaw(weapon) ? Plugin_Handled : Plugin_Continue;
    }

    // Guard: bot must have a primary weapon
    int primaryWeapon = GetPlayerWeaponSlot(client, SLOT_PRIMARY);
    if (primaryWeapon == -1 || !IsValidEntity(primaryWeapon))
        return Plugin_Continue;

    // Guard: bot must currently be holding their primary
    int activeWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (activeWeapon != primaryWeapon)
        return Plugin_Continue;

    // Guard: the switch target must be the secondary slot
    int secondaryWeapon = GetPlayerWeaponSlot(client, SLOT_SECONDARY);
    if (secondaryWeapon == -1 || weapon != secondaryWeapon)
        return Plugin_Continue;

    // Decision: block if reserve ammo still exists
    return HasReserveAmmo(client, primaryWeapon) ? Plugin_Handled : Plugin_Continue;
}
