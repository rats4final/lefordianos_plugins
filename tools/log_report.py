#!/usr/bin/env python3
"""
Sums up the server's SourceMod error logs after a night of play.

The error logs (addons/sourcemod/logs/errors_YYYYMMDD.log) repeat the same error hundreds of times,
each with its call stack. This reads them and prints one line per distinct problem: which plugin,
what it said, where in the code, how many times, on which maps, and whether it is NEW (never seen in
an older log). It also lists plugins that failed to load, and what was logged right before the server
stopped without saying goodbye (a crash, or a closed window), which is where a crash leaves its clue.

    python3 tools/log_report.py                    the last night, from the server found by itself
    python3 tools/log_report.py --nights 3         the last three nights
    python3 tools/log_report.py --all              every log there is
    python3 tools/log_report.py --date 2026-11-13  one night
    python3 tools/log_report.py <path>             a logs folder, a left4dead2 folder, or the server folder

The server is looked for in $LEF_SERVER, ../l4d2-server and the owner's F: drive. Exit code: 0 when
the nights shown have nothing new, 1 when there is a new error or a plugin that failed to load.
Windows and Linux.
"""
import argparse
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import REPO  # noqa: E402

LINE = re.compile(r"^L (\d\d)/(\d\d)/(\d{4}) - (\d\d:\d\d:\d\d): (.*)$")
FRAME = re.compile(r"^\[SM\]\s+\[\d+\] (.*)$")
LOAD_FAIL = re.compile(r'^\[SM\] (?:Unable|Failed) to load plugin "([^"]+)": (.*)$')
PLUGIN_LOG = re.compile(r"^\[([^\]]+\.smx)\] (.*)$")
MAP = re.compile(r'^Info \(map "([^"]*)"\)')
FILE_DATE = re.compile(r"errors_(\d{4})(\d{2})(\d{2})\.log$")

SERVER_GUESSES = [
    os.environ.get("LEF_SERVER", ""),
    os.path.join(REPO, "..", "l4d2-server"),
    "/mnt/f/L4D2SERVER2026/l4d2-server",
    "F:\\L4D2SERVER2026\\l4d2-server",
]
LOGS_INSIDE = [
    "",
    os.path.join("addons", "sourcemod", "logs"),
    os.path.join("left4dead2", "addons", "sourcemod", "logs"),
    os.path.join("l4d2", "left4dead2", "addons", "sourcemod", "logs"),
]


def find_logs(path=None):
    """The logs folder inside path (or inside the first server guess that has error logs)."""
    for base in ([path] if path else [g for g in SERVER_GUESSES if g]):
        for inside in LOGS_INSIDE:
            folder = os.path.join(base, inside)
            if glob.glob(os.path.join(folder, "errors_*.log")):
                return os.path.abspath(folder)
    return None


def plugin_name(path):
    """'lefordianos\\fixes\\bequiet.smx' -> 'bequiet' (Windows and Linux write different slashes)."""
    name = path.replace("\\", "/").rsplit("/", 1)[-1]
    return name[:-4] if name.endswith(".smx") else name


def short_where(frame):
    """'Line 141, C:\\Users\\x\\include\\colors.inc::CPrintToChat' -> 'colors.inc::CPrintToChat, line 141'.
    The folder is wherever the author compiled the plugin; it changes between builds and means nothing."""
    m = re.match(r"^Line (\d+), (.*)::(\w+)$", frame)
    if not m:
        return frame
    return f'{m.group(2).replace(chr(92), "/").rsplit("/", 1)[-1]}::{m.group(3)}, line {m.group(1)}'


def signature(plugin, message, where):
    """What makes two errors 'the same problem': numbers, handles and quoted names don't count."""
    text = re.sub(r'"[^"]*"', '"..."', message)
    text = re.sub(r"\b[0-9a-fA-F]{6,}\b", "N", text)
    text = re.sub(r"\d+", "N", text)
    return (plugin, text, re.sub(r"\d+", "N", where))


def parse_log(lines):
    """
    Returns (events, cuts). An event is a dict: kind ('error' | 'load' | 'log'), plugin, message,
    where, time, map. SourceMod opens a new "session" in the log on every map change and closes the
    old one first; a session that starts while the last one was never closed means the server died
    (crash, or its window was closed). cuts lists those moments: (time, index of the first event after).
    """
    events, cuts, current_map, pending = [], [], "", None
    open_session = False

    def close():
        nonlocal pending
        if pending:
            events.append(pending)
            pending = None

    for raw in lines:
        m = LINE.match(raw.rstrip("\r\n"))
        if not m:
            continue
        clock, text = m.group(4), m.group(5)
        base = {"time": clock, "map": current_map, "where": ""}
        if text.startswith("SourceMod error session started"):
            close()
            if open_session:
                cuts.append((clock, len(events)))
            open_session = True
        elif text.startswith("Error log file session closed"):
            close()
            open_session = False
        elif MAP.match(text):
            current_map = MAP.match(text).group(1)
        elif text.startswith("[SM] Exception reported: "):
            close()
            pending = dict(base, kind="error", plugin="?", message=text[len("[SM] Exception reported: "):])
        elif text.startswith("[SM] Blaming: ") and pending:
            pending["plugin"] = plugin_name(text[len("[SM] Blaming: "):])
        elif FRAME.match(text) and pending:
            frame = FRAME.match(text).group(1)
            # The first frame with a line number is our code; frames above it are SourceMod natives.
            if not pending["where"] and frame.startswith("Line "):
                pending["where"] = short_where(frame)
        elif text.startswith("[SM] Call stack trace:"):
            continue
        elif LOAD_FAIL.match(text):
            close()
            who, why = LOAD_FAIL.match(text).groups()
            events.append(dict(base, kind="load", plugin=plugin_name(who), message=why))
        elif PLUGIN_LOG.match(text):
            close()
            who, what = PLUGIN_LOG.match(text).groups()
            events.append(dict(base, kind="log", plugin=plugin_name(who), message=what))
        elif text.startswith("[SM] "):
            close()
            events.append(dict(base, kind="log", plugin="SourceMod", message=text[5:]))
    close()
    return events, cuts


def group(events):
    """{signature: summary} in first-seen order."""
    groups = {}
    for e in events:
        key = (e["kind"],) + signature(e["plugin"], e["message"], e["where"])
        g = groups.setdefault(key, {"kind": e["kind"], "plugin": e["plugin"], "message": e["message"],
                                    "where": e["where"], "count": 0, "first": e["time"], "maps": []})
        g["count"] += 1
        g["last"] = e["time"]
        if e["map"] and e["map"] not in g["maps"]:
            g["maps"].append(e["map"])
    return groups


def before_cuts(events, cuts, last=3):
    """For each time the server died: the last few distinct problems logged before it, newest first."""
    out, start = [], 0
    for clock, index in cuts:
        seen, tail = set(), []
        for e in reversed(events[start:index]):
            key = signature(e["plugin"], e["message"], e["where"])
            if key not in seen:
                seen.add(key)
                tail.append(e)
            if len(tail) == last:
                break
        out.append((clock, tail))
        start = index
    return out


def read_file(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return parse_log(f)


def file_date(path):
    m = FILE_DATE.search(os.path.basename(path))
    return "-".join(m.groups()) if m else os.path.basename(path)


def describe(g, new):
    times = g["first"] if g["count"] == 1 else f'{g["first"]}-{g["last"]}'
    lines = [f'  {"NEW " if new else "    "}{g["count"]:>5}x  {g["plugin"]}: {g["message"]}']
    detail = [d for d in (g["where"], times, ", ".join(g["maps"][:6]) + (" ..." if len(g["maps"]) > 6 else "")) if d]
    lines.append("               " + "  |  ".join(detail))
    return lines


def report(files, shown):
    """Prints the report for the files in `shown`; older files only decide what counts as new."""
    known, found_new, found_load = set(), False, False
    for path in files:
        events, cuts = read_file(path)
        groups = group(events)
        if path in shown:
            print(f"\n=== {file_date(path)}: {len(events)} log entries, {len(groups)} distinct"
                  + (f", server died {len(cuts)} time(s)" if cuts else "") + " ===")
            if not groups:
                print("  Nothing logged. A clean night.")
            for kind, title in (("load", "Plugins that did not load"), ("error", "Errors"),
                                ("log", "Messages plugins wrote to the error log")):
                rows = sorted(((k, g) for k, g in groups.items() if g["kind"] == kind),
                              key=lambda kg: (kg[0] in known, -kg[1]["count"]))
                if rows:
                    print(f"\n {title}:")
                for key, g in rows:
                    new = key not in known
                    found_new = found_new or new
                    found_load = found_load or kind == "load"
                    print("\n".join(describe(g, new)))
            if cuts:
                print("\n The server stopped without closing its log (crash, or the window was closed).")
                print(" Last things logged before each time:")
                for clock, tail in before_cuts(events, cuts):
                    print(f"  back up at {clock}:" + ("" if tail else "  nothing logged before it"))
                    for e in tail:
                        print(f'      {e["time"]}  {e["plugin"]}: {e["message"]}'
                              + (f'  ({e["map"]})' if e["map"] else ""))
        known.update(groups)
    return found_new, found_load


def main():
    ap = argparse.ArgumentParser(description="Sums up the server's SourceMod error logs.")
    ap.add_argument("path", nargs="?", help="logs folder, left4dead2 folder or server folder")
    ap.add_argument("--nights", type=int, default=1, help="how many of the latest logs to show (default 1)")
    ap.add_argument("--date", help="show only this night, YYYY-MM-DD")
    ap.add_argument("--all", action="store_true", help="show every log")
    args = ap.parse_args()

    logs = find_logs(args.path)
    if not logs:
        sys.exit("No errors_*.log found. Pass the server folder, or set LEF_SERVER.\n"
                 "(No error logs at all can also mean SourceMod never logged an error.)")
    files = sorted(glob.glob(os.path.join(logs, "errors_*.log")))
    if args.all:
        shown = set(files)
    elif args.date:
        shown = {f for f in files if file_date(f) == args.date}
        if not shown:
            sys.exit(f"No log for {args.date}. There are: {', '.join(file_date(f) for f in files)}")
    else:
        shown = set(files[-max(1, args.nights):])
    print(f"Logs: {logs}")
    found_new, found_load = report(files, shown)
    print("\nNEW = not seen in any older log. Numbers and quoted names are ignored when comparing.")
    sys.exit(1 if (found_new or found_load) else 0)


if __name__ == "__main__":
    main()
