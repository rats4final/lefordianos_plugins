[Español](README.es.md)

# l4d2_bot_medkit_threat_blocker (patched)

**Prevent Survivor Bots from switching to their Medkits** 1.4.0 by BatoSaiX
([AlliedModders p=2846697](https://forums.alliedmods.net/showthread.php?p=2846697)). A survivor bot
doesn't take out its first aid kit while infected it can see are near (commons 500 units, specials 900,
tank 1500), and stops a heal it already started (itself or a teammate) if one shows up. The kit isn't
used up when a heal is stopped. The original is kept unchanged in
[`alliedmodders/BatoSaiX/`](../../alliedmodders/BatoSaiX/).

## Our changes (1.4.0-lef1)

- Infected players still in **ghost mode** (not spawned yet) don't count. In versus they float around the
  survivors all the time, so with the original the bots would almost never heal.

## Settings (plugin defaults, `cfg/sourcemod/l4d2_bot_medkit_threat_blocker.cfg`)

| Cvar | Default | What |
|---|---|---|
| `l4d2_bot_medkit_block_common_radius` | `500` | A visible common this close blocks the kit (0 = commons ignored) |
| `l4d2_bot_medkit_block_special_radius` | `900` | Same for a special infected |
| `l4d2_bot_medkit_block_tank_radius` | `1500` | Same for a tank |
| `l4d2_bot_medkit_cancel_teammate_heal` | `1` | Also stop a bot healing a teammate (a human too) |

## Not tested in-game yet

Compiles. To check with `test_bots.cfg`: hurt a bot below 30 health (`l4d_bot_healing_first`) with
commons around: it waits; once they're gone, it heals.
