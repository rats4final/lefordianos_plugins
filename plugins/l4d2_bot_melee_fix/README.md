[Español](README.es.md)

# l4d2_bot_melee_fix (patched)

**Survivor Bot Melee Fix** 1.0 by MoRanYue ([AlliedModders p=2845505](https://forums.alliedmods.net/showthread.php?p=2845505)),
the melee part of Emana202's `l4d2_sb_ai_improver`. A survivor bot carrying a melee weapon takes it out
when a horde (3+ commons) or a special infected gets close, walks up to it, aims and swings, sometimes
shoves. The original is kept unchanged in [`alliedmodders/MoRanYue/`](../../alliedmodders/MoRanYue/).

It also sets the game's `sb_max_team_melee_weapons` to 1 (`l4d2_bot_melee_fix_max_team`), so one bot on
the team may pick up a melee weapon (vanilla: none do).

## Our changes (1.0-lef1)

- **Distances were wrong.** It compared squared distances with plain numbers, so a bot only "saw" infected
  about 63 units away and the horde count (500 units) was almost always 0: it barely did anything. Fixed.
- Only living common infected count, and the target must be in the bot's line of sight (it used to aim
  and walk at infected behind walls).
- Never takes the melee weapon out for a **Tank** or a **Boomer** (walking up to them is a death or a vomit).
- The "walk to the target" order (a VScript `CommandABot`) went out every tick for every bot; now at most
  every 0.3 s, and it is cancelled when the bot stops approaching (it used to keep walking to an old spot).

## Settings (plugin defaults, `cfg/sourcemod/l4d2_bot_melee_fix.cfg`)

| Cvar | Default | What |
|---|---|---|
| `l4d2_bot_melee_fix_enabled` | `1` | On/off |
| `l4d2_bot_melee_fix_max_team` | `1` | Melee weapons allowed on the team (sets `sb_max_team_melee_weapons`) |
| `l4d2_bot_melee_fix_switch_count` | `3` | Commons within 500 units needed to take the melee weapon out |
| `l4d2_bot_melee_fix_switch_range` | `250` | The target must be this close to switch |
| `l4d2_bot_melee_fix_approach_range` | `400` | Walk up to targets this close |

## Not tested in-game yet

Compiles. Works with `l4d2_bot_no_auto_secondary`: that one blocks the game's own switch to the
secondary, while this one equips the melee weapon directly. To check with `test_bots.cfg`: give a bot a
melee weapon; near a horde it should swing, and it should never run at a tank with it.
