[Español](README.es.md)

# lef_net_warn — Lefordianos Net Warn

Tells a player, privately, when their connection keeps going bad, in plain words and with a link to the
server's guide. Left 4 Dead 2, any mode.

## The problem it fixes

Most players never open `net_graph`. When their Wi-Fi drops packets they blame the game ("I shot him!"),
and the admin has to ask them for screenshots to find out.

## What it does

- Every 10 seconds the server looks at each player's connection, the same numbers `net_graph` shows:
  **packet loss**, **choke** (the server can't send them everything) and **ping**.
- If one of them is bad for most of a minute (4 of the last 6 checks), that player alone reads what's wrong
  and what usually fixes it: loss is almost always Wi-Fi (a cable or getting closer to the router); choke
  is fixed with `rate 30000` or the settings file from the guide; a high ping, by closing downloads and
  streams. At most once every 10 minutes, and never in the first minute and a half after joining or a map
  change, when the numbers are always noisy.
- The link to the guide is found by itself: the MOTD banner file (`hostfile`, `myhost.txt`) holds the web
  server's address, and the guide is `/rendimiento` there.
- **`!conexion`** (`!red`, `sm_net`): anyone can see their own ping, loss and choke at any time.
- **`sm_net_all`** (admins): everyone's numbers in the console, to check a friend without asking for
  `net_graph` screenshots.
- Each warning goes to the SourceMod log with the numbers.

## Settings (`cfg/sourcemod/lef_net_warn.cfg`)

| Cvar | Default | What |
|---|---|---|
| `lef_netwarn_enable` | `1` | Warn players. `0` = off (`!conexion` still works). |
| `lef_netwarn_loss` | `3` | Packet loss, in percent, that counts as bad. |
| `lef_netwarn_choke` | `10` | Choke, in percent, that counts as bad. |
| `lef_netwarn_ping` | `180` | Ping, in milliseconds, that counts as bad. |
| `lef_netwarn_cooldown` | `600` | Seconds before the same player is warned again. |
| `lef_netwarn_url` | `auto` | Link to the guide. `auto` = `/rendimiento` on the MOTD web server; empty = no link. |
