[Español](README.es.md)

# lef_reports — Lefordianos Reports

Players report a bug or suggest an idea without leaving the game: `!bug <what happened>` or
`!idea <what you'd change>`. Each one becomes a thread in the Discord reports forum. Left 4 Dead 2,
needs REST in Pawn (in the package).

## Why

Randoms who hit a bug leave without telling anyone, and friends forget by the next day. Typed in
the moment, the report also carries what the admin needs to find it, which nobody remembers to add.

## What a report carries

The text, plus: the official map name and file (`No Mercy 1: Apartments (c8m1_apartment)`), the mode
and round half, how far the survivors were, **the server's date and time** (to find it in the error
log with `tools/log_report.py`), and the player's name, team and SteamID. Mentions in the text never
ping anyone.

Every report is also written to `addons/sourcemod/logs/lef_reports.log`, so nothing is lost when
Discord is down or no webhook is set.

Commands: `!bug`, `!reporte`, `!reportar` (bugs); `!idea`, `!sugerencia` (ideas). Without text they
explain how to use them.

## Settings

| Cvar | Default | What |
|---|---|---|
| `lef_reports_webhook` | empty | Webhook of the Discord forum channel. **A password**: set it in the server's ignored `cfg/secrets_server.cfg`. Empty = log file only |
| `lef_reports_cooldown` | 60 | Seconds between two reports from one player |
| `lef_reports_min_length` | 8 | Shortest text accepted |
| `lef_reports_tag_bug` / `_idea` | empty | Forum tag IDs to put on the threads (optional) |

If the forum has "require tags" on and no tag ID is set, Discord refuses the thread (the error log
says so): turn that rule off, or set the tag IDs. Setup: [docs/DISCORD.md](../../docs/DISCORD.md).

## Not yet tested in game

Compiles. To check: `!bug` with and without a webhook, a long text with accents, a 400 answer from a
forum that requires tags.
