[Español](README.es.md)

# lef_crash_slots — Lefordianos Crash Slots

When a regular's game crashes, their spot on the server is kept for a few minutes, so a stranger can't
take it while they restart the game. Regulars are the players in `configs/lef_roster.cfg` (the same list the
balanced shuffle of `lef_teams_panel` uses) and the admins in `admins.cfg`. Left 4 Dead 2, any mode.

## The problem it fixes

A friend's game closes (a crash, a freeze, or Steam's "No Steam logon"). Their spot is free, and if
someone else joins in those minutes and the server reaches 8/8, the friend can't come back.

## What it does

- **Only for regulars.** Someone not in the roster or `admins.cfg` keeps nothing when they crash: a stranger
  can't hold a spot. A friend who should count goes in the roster (their SteamID: `sm_roster` while they're
  on, or `status` in the console); the list is read again on every map change.
- **It tells a crash from leaving on purpose.** The game says why each player left. A crash or freeze
  ("timed out"), Steam dropping the player ("No Steam logon", "auth ticket has been canceled") or a map
  script removing them by mistake (`InputKill`) keep the spot for `lef_crashslots_minutes` (5). Leaving on
  purpose ("Disconnect by user.") or being kicked keeps nothing.
- Everyone reads in chat: "A Juan se le cerró el juego: su lugar queda guardado 5 minutos." Players see
  names only, never a SteamID.
- **Someone else joins** while a spot is kept: they get in if a spot is still free after the kept ones.
  If they would take the last one, they are turned away with "Servidor lleno: hay 1 lugar guardado para
  jugadores a los que se les cerró el juego. Prueba de nuevo en unos minutos." That shows up in the server log.
- **The friend comes back**: they get in, the kept spot is used up, and chat says they're back. The game
  puts them on their team by itself, since only their team has a bot in their place. Their damage in the
  round summary comes back too (`l4d_survivordamagerestore`).
- If the server isn't close to full, nothing changes for anyone: only the chat notice.

## Settings (`cfg/sourcemod/lef_crash_slots.cfg`)

| Cvar | Default | What |
|---|---|---|
| `lef_crashslots_minutes` | `5` | Minutes a crashed player's spot is kept. `0` = off. |
| `lef_crashslots_regulars_only` | `1` | `1` = only regulars (roster and admins) get a kept spot. `0` = everyone. |
| `lef_crashslots_slots` | `0` | Player spots on the server. `0` = ask the game (`sv_maxplayers` if l4dtoolz sets it, otherwise the game's own limit). The server log says once per start which number it used, and how many regulars the roster has. |

Admins (`!admin` flag `b`): `sm_crashslots` / `sm_lugares` lists the kept spots and minutes left;
`sm_crashslots clear` lets them all go (for example, the friend said they're not coming back).

## Why ours and not `crash_slots`

steeg's **Crash Reserved Slots** gave the idea and the list of crash reasons (credited). It counts the
free spots as `sv_maxplayers` minus the kept ones, and our server sets its limit with `-maxplayers 8`,
which leaves `sv_maxplayers` at -1: while one spot was kept it would turn away **everyone**. Its messages
are English only and show the crasher's SteamID to all players. Fixing those three is most of the plugin,
so this is a small one of our own (no gamedata, works on Windows and Linux).

Kept spots live only in memory: a server restart or a plugin reload forgets them. Times are checked when
someone joins, not with timers, because an empty L4D2 server doesn't tick.

## How to test it

With one friend (both of you in the roster or admins): set `sm_cvar lef_crashslots_slots 2` (so two people fill the server). Both join; you close
the game from the Task Manager. After the timeout (~30 s), chat should say your spot is kept. Your friend
asks someone else to join, or rejoins from a second account: they're turned away. You come back: you get in.
Then set `lef_crashslots_slots` back to `0`.
