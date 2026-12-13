[Español](README.es.md)

# discord_server_status (patched)

**Discord Server Status** 1.0 by Haze_of_dream (original in
[`alliedmodders/Haze_of_dream/discord_server_status`](../../alliedmodders/Haze_of_dream/discord_server_status/)).
It keeps **one** message in a Discord channel up to date: the map, who is playing on each team and the
campaign score. Friends can look at Discord to see whether the server is on and who's in.

It only works while the server is on: when the owner's PC is off, the message stays as it was, and
"Actualizado hace 3 horas" shows it's old.

## Our changes (1.0-lef1)

- The webhook (a password) and the address are never written to the plugin's cfg: the server keeps
  `cfg/sourcemod/` in git. Set them in the server's ignored `cfg/secrets_server.cfg`. The message's ID
  goes in `addons/sourcemod/data/discord_server_status.txt` (also ignored), not in the cfg.
- Spanish text, official map names, the versus campaign score instead of frags (they mean nothing in L4D2).
- "Actualizado hace X" (Discord's relative time) instead of the embed time, which came out hours off on
  Windows (`FormatTime("%z")` gives the time zone's name there, not its offset).
- Also updated when a player joins or leaves (10 s later, one edit for a burst), and right away when the
  last one leaves: an empty server stops ticking, so a delayed edit would never run. Every 5 minutes
  while people play (`sm_discordstatus_interval`).
- No address line unless `sm_discordstatus_address` is set (at home, the server's own address is a LAN one).

## Setup

1. In Discord: a channel (e.g. `#estado-servidor`), *Edit channel > Integrations > Webhooks > New webhook*,
   copy its URL.
2. In the server's `cfg/secrets_server.cfg`:
   ```
   sm_cvar sm_discordstatus_webhook "https://discord.com/api/webhooks/..."
   sm_cvar sm_discordstatus_address "your.public.ip:27015"
   ```
3. Start the server and join: 30 s after the map loads the message appears. Later it is edited, not
   re-posted. If you delete it, the next update posts a new one.

| Setting | Default | What it does |
|---|---|---|
| `sm_discordstatus_interval` | `5` | Minutes between updates while people play (0 = only on map start and join/leave) |
| `sm_discordstatus_mapstart` | `1` | Update 30 s after each map starts |
| `sm_discordstatus_bots` | `0` | List bots too |
| `sm_discordstatus_color` | `12597547` | Embed color (decimal) |

`sm_discordstatus` (admins) updates it now.
