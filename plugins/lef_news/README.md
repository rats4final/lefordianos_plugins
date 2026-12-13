[Español](README.es.md)

# lef_news — Lefordianos News

After a server update, each player sees what's new once, in chat, a few seconds after joining: the
same news posted to Discord, for whoever doesn't read Discord. `!novedades` / `!news` / `!cambios`
shows them again, with the full text in the console. Left 4 Dead 2.

## How it works

- The news are written once, in [docs/NEWS.es.md](../../docs/NEWS.es.md) and `NEWS.md`.
  `tools/build_lite.py` turns the newest section into `addons/sourcemod/configs/lef_news.cfg`; Discord
  gets the same section from `tools/discord_news.py`.
- In chat each line shows whole when it fits, or only its bold lead when it's long.
- Who already saw which news is saved per player (a clientprefs cookie), so nobody is told twice,
  even after reconnecting. A new section (a new date) shows again to everyone.
- Players with Steam in Spanish (Spain or Latin America) get the Spanish text, everyone else English.

## Settings

| Cvar | Default | What |
|---|---|---|
| `lef_news_enabled` | 1 | Show the news once after joining |
| `lef_news_delay` | 20 | Seconds after joining |
| `lef_news_max_lines` | 8 | Most lines shown in chat |

Admin (root): `sm_news_reload`.

## Not yet tested in game

Compiles. To check: the news show once after joining, not after a reconnect, and again after the next
update; `!novedades` in Spanish and English.
