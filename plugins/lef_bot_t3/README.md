[Español](README.es.md)

# lef_bot_t3 — Lefordianos Bot T3

Survivor bots pick up the **M60**. The **grenade launcher** can be turned on too, but is off by default
(owner, 2026-12-15: bots firing grenades next to the team). Left 4 Dead 2.

## Why

Bots only pick up guns the game marks as tier 1 or tier 2, and those two guns are marked as something
else, so bots walk right past them. This marks them as tier 2. It is the trick from Silvers' Weapons
Info Editor (`"Tier" "2"`), done with Left4DHooks, which we already ship, so no extra plugin is needed.

Nothing else about the guns changes: clip, damage and reload stay vanilla for everyone, humans
included. (The config suggested on the forum also gave the grenade launcher 5 shots per clip and
changed its damage: we left that out.)

Bots that prefer shotguns or snipers (Ellis, Zoey, Francis, Coach) may still drop it for their
favourite gun. That is the game's own choice.

## Settings

| Cvar | Default | What it does |
|---|---|---|
| `lef_bot_t3_weapons` | `1` | Which guns bots pick up: 1 = M60, 2 = grenade launcher, 3 = both, 0 = none (vanilla) |

The tier is kept in the game's weapon list, which stays loaded across maps, so the original value is
put back when a gun is turned off here or when the plugin is unloaded.

## Not tested in-game yet

Compiles. To check with `test_bots.cfg`: on a map with an M60 (e.g. The Parish 5 bridge), a bot with a
tier 1 gun walks over and takes it. If the grenade launcher is ever turned on (`3`), watch whether a bot
with it hurts itself or the team at close range.

Credit: the idea and the setting come from Silvers' Weapons Info Editor and a forum reply in
DeathChaos25's "Bots Pickup T3s" thread (that 2015 plugin is not used: it scans every entity every
5 seconds and has bugs).
