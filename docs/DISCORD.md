# Discord: news and reports

Two things for the Discord server, with no bot to keep running:

1. **Automatic news**: when you update the server and the update passes the test, a post with
   what's new for the players goes to a channel.
2. **Reports (tickets)**: a forum channel where each bug or idea is its own thread.

## Automatic news

### Set it up (once)

1. In Discord, create a text channel, e.g. `#novedades`. If only you should post there: Edit
   channel > Permissions > `@everyone` > turn off "Send Messages".
2. Edit channel > **Integrations** > **Webhooks** > **New Webhook**. Give it a name (e.g.
   "Servidor Lefordianos") and a picture if you like. **Copy Webhook URL**.
3. In the server clone (`F:\L4D2SERVER2026\l4d2-server`), copy `secrets_discord.cfg.example` to
   `secrets_discord.cfg` and paste the URL:

   ```
   webhook "https://discord.com/api/webhooks/..."
   mention "@everyone"
   ```

   That file is never pushed to GitHub (it's in `.gitignore`, like `secrets_server.cfg`). **The URL
   is a password**: whoever has it can post in that channel. If it leaks, delete it in Discord and
   make a new one.
4. Try it without posting: `python3 tools/discord_news.py --dry-run`.

### Every update

1. Write the player news in [NEWS.es.md](NEWS.es.md): a new section on top with the date, a few
   plain lines (Claude can write it along with the changelog).
2. Update as always with `tools/update_server.py`. If the update passes the test, it posts the
   sections not posted yet. If it fails and rolls back, nothing is posted.

The first time it posts only the newest section, not the whole history. It remembers the last date
posted in `discord_news_last.txt` (in the server clone). If Discord doesn't answer, the update stays
good anyway and it tries again next time.

| Command | What it does |
|---|---|
| `python3 tools/discord_news.py` | Posts whatever is missing |
| `python3 tools/discord_news.py --dry-run` | Shows what it would post, posts nothing |
| `python3 tools/discord_news.py --date 2026-12-13` | Posts that date again |
| `python3 tools/update_server.py --no-discord` | Updates without posting |

`mention` can be `"@everyone"` (pings everyone), `"<@&role ID>"` (one role only; copy the ID with
Discord's developer mode, right click on the role) or `""` (no ping).

## Bug reports and ideas (forum)

A Discord **Forum** channel works as a ticket system: each report is a thread with a title, tags
and its own conversation, and it's closed when solved.

1. Create channel > **Forum** > name `#reportes`.
2. In the forum settings, **Tags**: `Error`, `Idea`, `Mapa`, `Tank`, `Resuelto`, `No se hará`. Turn
   on "Require tags when posting", so every report says whether it's a bug or an idea.
3. The forum's **Post Guidelines** (shown when someone starts a thread):

   ```
   Un reporte por hilo. Para errores, cuenta:
   - mapa (nombre o capítulo) y modo (versus, Taaannnk!!)
   - qué pasó y qué esperabas que pasara
   - más o menos a qué hora, para buscarlo en los registros del servidor
   - captura o clip si tienes
   Para ideas: qué cambiarías y por qué.
   ```

4. When something is fixed: tag `Resuelto`, a message "fixed in the DD/MM update", and **Close** the
   thread. Dropped ones: `No se hará` with the reason.
5. To have Claude work on one: paste the thread (or its title and the key parts) into the
   conversation. The time helps find it with `tools/log_report.py`.

## Reports from the game (`!bug`)

With `lef_reports`, a player types `!bug the tank got stuck on the fence` (or `!idea ...`) in chat and a
thread is created in `#reportes`, with the map, mode, progress, server time and who sent it.

1. In the `#reportes` forum: Edit channel > Integrations > Webhooks > New Webhook (a different one from
   the news one) > Copy URL.
2. On the server, in `l4d2/left4dead2/cfg/secrets_server.cfg` (not in git), add:

   ```
   sm_cvar lef_reports_webhook "https://discord.com/api/webhooks/..."
   ```

3. If the forum has "Require tags when posting" on, Discord refuses webhook threads without a tag. The
   simplest: turn that rule off and tag by hand when reviewing. (Automatic tags need their ID:
   `lef_reports_tag_bug` / `lef_reports_tag_idea`.)
4. Without a webhook, or when Discord doesn't answer, reports still land in
   `addons/sourcemod/logs/lef_reports.log`.

If the forum falls short later (e.g. private reports about a cheating player), a ticket bot can be
added. That needs a program running all the time.
