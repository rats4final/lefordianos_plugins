#!/usr/bin/env python3
"""
Posts the server's update news to a Discord channel, in plain Spanish for the players.

The news are written by hand in docs/NEWS.es.md (one "## YYYY-MM-DD" section per update, short and
for players; the English twin docs/NEWS.md is for the repo). This posts every section newer than the
last one it posted, oldest first, through a Discord webhook. tools/update_server.py runs it by itself
after an update that passed the smoke test, so the news come out when friends can actually play them.

    python3 tools/discord_news.py                  post what's new (server found by itself)
    python3 tools/discord_news.py <server path>    the server clone (folder with start-server.bat)
    python3 tools/discord_news.py --dry-run        show what would be posted, post nothing
    python3 tools/discord_news.py --date 2026-12-13  post that date's news again

Settings live in the server clone, never in a repo:
  secrets_discord.cfg   (ignored by git; copy secrets_discord.cfg.example)
      webhook "https://discord.com/api/webhooks/..."   Discord: channel > Edit > Integrations > Webhooks
      mention "@everyone"                               or "<@&role id>", or "" for no ping
  discord_news_last.txt the date of the last news posted (written by this tool; ignored by git)
The webhook can also come from the LEF_DISCORD_WEBHOOK environment variable.

The first time (no discord_news_last.txt) only the newest section is posted, not the whole history.
Exit code 0 = posted or nothing new, 1 = Discord refused or couldn't be reached, 2 = not set up.
Windows and Linux, Python's standard library only.
"""
import argparse
import datetime
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import REPO  # noqa: E402

NEWS_FILE = os.path.join(REPO, "docs", "NEWS.es.md")
SECRETS = "secrets_discord.cfg"
STATE = "discord_news_last.txt"
CHANGELOG_URL = "https://github.com/rats4final/lefordianos_plugins/blob/main/CHANGELOG.es.md"
EMBED_LIMIT = 4000          # Discord allows 4096 characters in an embed description
COLOR = 0xC0392B
# "## 2026-12-13", or "## 2026-12-13 (2)" for a second update the same day.
DATE_HEADING = re.compile(r"^##\s+(\d{4}-\d{2}-\d{2}(?: \(\d+\))?)\s*$")


def parse_news(text):
    """[(date, body)] in file order. Only "## YYYY-MM-DD" sections count; anything above them is the intro."""
    entries, date, lines = [], None, []
    for line in text.splitlines():
        m = DATE_HEADING.match(line)
        if m:
            if date:
                entries.append((date, "\n".join(lines).strip()))
            date, lines = m.group(1), []
        elif line.startswith("## ") and date:
            entries.append((date, "\n".join(lines).strip()))
            date, lines = None, []
        elif date:
            lines.append(line)
    if date:
        entries.append((date, "\n".join(lines).strip()))
    return [(d, b) for d, b in entries if b]


def pending(entries, last):
    """The entries to post, oldest first: newer than `last`, or only the newest when nothing was posted yet."""
    ordered = sorted(entries)
    if not ordered:
        return []
    if not last:
        return ordered[-1:]
    return [e for e in ordered if e[0] > last]


def split_text(text, limit=EMBED_LIMIT):
    """Pieces of at most `limit` characters, cut between lines (a single huge line is cut hard)."""
    pieces, current = [], ""
    for line in text.splitlines():
        while len(line) > limit:
            if current:
                pieces.append(current)
                current = ""
            pieces.append(line[:limit])
            line = line[limit:]
        candidate = current + "\n" + line if current else line
        if len(candidate) > limit:
            pieces.append(current)
            current = line
        else:
            current = candidate
    if current:
        pieces.append(current)
    return pieces


def nice_date(date):
    y, m, d = date[:10].split("-")
    return f"{d}/{m}/{y}"


def payloads(date, body, mention, now=None):
    """The webhook messages for one date: the first one pings, the last one links the full changelog and
    carries the time it was posted (Discord shows it in each reader's own time zone)."""
    pieces = split_text(body + f"\n\n[Todos los detalles (registro de cambios)]({CHANGELOG_URL})")
    stamp = (now or datetime.datetime.now(datetime.timezone.utc)).isoformat()
    out = []
    for i, piece in enumerate(pieces):
        embed = {"description": piece, "color": COLOR}
        if i == 0:
            embed["title"] = f"Novedades del servidor ({nice_date(date)})"
            embed["url"] = CHANGELOG_URL
        if i == len(pieces) - 1:
            embed["timestamp"] = stamp
            embed["footer"] = {"text": "Servidor Lefordianos"}
        message = {"embeds": [embed], "allowed_mentions": {"parse": []}}
        if i == 0 and mention:
            message["content"] = mention
            message["allowed_mentions"] = {"parse": ["everyone"] if "@everyone" in mention or "@here" in mention else [],
                                           "roles": re.findall(r"<@&(\d+)>", mention)}
        out.append(message)
    return out


def read_secrets(root):
    """{"webhook": ..., "mention": ...} from secrets_discord.cfg (lines: key "value", // comments)."""
    found = {}
    path = os.path.join(root, SECRETS)
    if os.path.isfile(path):
        with open(path, encoding="utf-8-sig") as f:
            for line in f:
                m = re.match(r'\s*(\w+)\s+"(.*)"\s*$', line)
                if m:
                    found[m.group(1).lower()] = m.group(2)
    if os.environ.get("LEF_DISCORD_WEBHOOK"):
        found["webhook"] = os.environ["LEF_DISCORD_WEBHOOK"]
    found.setdefault("mention", "")
    return found


def read_state(root):
    path = os.path.join(root, STATE)
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            return f.read().strip() or None
    return None


def write_state(root, date):
    with open(os.path.join(root, STATE), "w", encoding="utf-8") as f:
        f.write(date + "\n")


def post(webhook, message):
    """Sends one message; waits and retries once if Discord says "too many requests". Returns (ok, error)."""
    data = json.dumps(message).encode("utf-8")
    for attempt in range(2):
        req = urllib.request.Request(webhook, data=data, method="POST", headers={
            "Content-Type": "application/json",
            # Discord's firewall rejects Python's default user agent.
            "User-Agent": "DiscordBot (server-news, 1.0)",
        })
        try:
            with urllib.request.urlopen(req, timeout=20):
                return True, ""
        except urllib.error.HTTPError as e:
            if e.code == 429 and attempt == 0:
                try:
                    wait = float(json.loads(e.read().decode("utf-8", "replace")).get("retry_after", 2))
                except (ValueError, AttributeError):
                    wait = 2.0
                time.sleep(min(wait, 30.0))
                continue
            return False, f"Discord answered {e.code} {e.reason}"
        except (urllib.error.URLError, OSError) as e:
            return False, f"could not reach Discord ({e})"
    return False, "Discord kept saying too many requests"


def announce(root, say=print, dry_run=False, only_date=None, news_file=NEWS_FILE, send=post):
    """Posts the pending news for the server clone at `root`. Returns the exit code described above."""
    if not os.path.isfile(news_file):
        say(f"Discord: {news_file} not found, no news posted.")
        return 2
    with open(news_file, encoding="utf-8") as f:
        entries = parse_news(f.read())

    if only_date:
        todo = [e for e in entries if e[0] == only_date]
        if not todo:
            say(f"Discord: no news for {only_date} in {os.path.basename(news_file)}.")
            return 2
    else:
        todo = pending(entries, read_state(root))
    if not todo:
        say("Discord: nothing new to announce.")
        return 0

    secrets = read_secrets(root)
    if dry_run:
        for date, body in todo:
            for message in payloads(date, body, secrets["mention"]):
                say(json.dumps(message, ensure_ascii=False, indent=2))
        say(f"Discord: dry run, {len(todo)} news would be posted ({', '.join(d for d, _ in todo)}).")
        return 0
    if not secrets.get("webhook"):
        say(f"Discord: no webhook set ({SECRETS} in {root}), no news posted.")
        return 2

    for date, body in todo:
        for message in payloads(date, body, secrets["mention"]):
            ok, error = send(secrets["webhook"], message)
            if not ok:
                say(f"Discord: the news of {date} were not posted: {error}. Run tools/discord_news.py again later.")
                return 1
        if not only_date:
            write_state(root, date)
        say(f"Discord: posted the news of {date}.")
    return 0


def main():
    ap = argparse.ArgumentParser(description="Post the server's update news to Discord.")
    ap.add_argument("path", nargs="?", help="the server clone (folder with start-server.bat), or its game folder")
    ap.add_argument("--dry-run", action="store_true", help="show what would be posted, post nothing")
    ap.add_argument("--date", help="post this date's news again (YYYY-MM-DD)")
    args = ap.parse_args()

    import smoke_test
    import update_server
    folder, _ = smoke_test.find_server(args.path)
    root = update_server.repo_root(folder) if folder else None
    if not root:
        print("No server clone found. Pass its folder, or set LEF_SERVER.")
        return 2
    return announce(root, dry_run=args.dry_run, only_date=args.date)


if __name__ == "__main__":
    sys.exit(main())
