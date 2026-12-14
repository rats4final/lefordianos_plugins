[Español](README.es.md)

# lef_weapon_spawns — Lefordianos Weapon Spawns

The guns lying around the maps: the same for both teams, and gentler odds between guns of the same kind.
Left 4 Dead 2, versus (the odds work in every mode).

## The problems it fixes

- **Different guns for each team.** A spot that picks its gun at random ("any rifle", "any tier 2") rolls
  again in the second half, so one team could find an AK where the other found a hunting rifle.
- **The same few guns every game.** Our server's logs (403 games, 2026-12-14) count kills per gun: AK-47
  6440, SPAS 5962, auto shotgun 5759, military sniper 2864... and SG552 518, MP5 146, AWP 30, Scout 25.

## What it does

- **Second half = first half.** Every random spot remembers what it had in the first half and gives the
  same gun in the second. (From Sir's `l4d2_weapon_spawn_variety`, which ZoneMod uses.)
- **Weights inside each kind of gun.** In the first half, each random spot is re-rolled with the weights
  below, **keeping the kind the game chose**: a rifle spot stays a rifle, only which rifle changes. So the
  number of rifles, shotguns and snipers on a map stays vanilla.
- On "any tier 2" spots, **25% of the tier 2 shotguns** (SPAS, auto shotgun) become a rifle
  (`lef_weapons_shotgun_to_rifle`), because those two are the only shotguns of their tier and weights alone
  can't make them rarer.
- Fixed Uzi / silenced SMG spots become "any SMG" and fixed pump / chrome spots "any tier 1 shotgun"
  (`lef_weapons_t1_pools`, as ZoneMod does), so the MP5 can show up there too.
- Never touched: fixed tier 2 guns, guns placed by Stripper, melee, pistols, special guns.
- The Counter-Strike guns (MP5, SG552, Scout, AWP) are loaded on every map start, so a spot can become one
  safely (a gun the map didn't load can crash the server).

With the default weights, inside each kind:

| Kind | Odds |
|---|---|
| SMG | Uzi 43%, silenced 43%, MP5 13% |
| Rifle | M16 32%, AK-47 24%, combat rifle 32%, SG552 13% |
| Sniper | Hunting rifle 42%, military 31%, Scout 17%, AWP 10% |
| Tier 1 shotgun / tier 2 shotgun | half and half |

## Settings (`cfg/sourcemod/lef_weapon_spawns.cfg`)

Weights are relative numbers in the order given (`100 50` = the first twice as likely as the second).

| Cvar | Default | What |
|---|---|---|
| `lef_weapons_mirror` | `1` | Second half gets the first half's random guns. |
| `lef_weapons_weights` | `1` | Use the weights below. `0` = the game's own odds (mirror still works). |
| `lef_weapons_t1_pools` | `1` | Fixed Uzi / silenced and pump / chrome spots become random among their kind. |
| `lef_weapons_smgs` | `100 100 30` | Uzi, silenced SMG, MP5. |
| `lef_weapons_shotguns_t1` | `100 100` | Pump, chrome. |
| `lef_weapons_rifles` | `100 75 100 40` | M16, AK-47, combat rifle (SCAR), SG552. |
| `lef_weapons_shotguns_t2` | `100 100` | Auto shotgun, SPAS. |
| `lef_weapons_snipers` | `100 75 40 25` | Hunting rifle, military sniper, Scout, AWP. |
| `lef_weapons_shotgun_to_rifle` | `25` | Percent of tier 2 shotguns on "any tier 2" spots that become a rifle. |

This is a balance change chosen on purpose (owner, 2026-12-14). To go back to vanilla odds:
`sm_cvar lef_weapons_weights 0` and `sm_cvar lef_weapons_t1_pools 0` in `cfg/lefordianos/custom.cfg`.
