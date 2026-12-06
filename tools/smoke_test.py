#!/usr/bin/env python3
"""
Pre-game smoke test: starts the server for a minute and checks that everything loaded.

A plugin that fails to load (missing gamedata, an extension that is too old, a missing translation)
says so only in a log nobody reads until friends are already connected. This starts the real server
on a spare port, hidden from the server list, lets it load a map, and then reports:

  - every plugin file in addons/sourcemod/plugins/ that is NOT running, and why;
  - extensions that failed to load;
  - errors written to SourceMod's error log during the start.

    python3 tools/smoke_test.py                 the server found by itself
    python3 tools/smoke_test.py <server path>   the folder with srcds.exe / srcds_run, or the one above it
    python3 tools/smoke_test.py --map c5m1_waterfront --timeout 240

How: it compiles a tiny helper plugin (tools/smoke/lef_smoke_test.sp) into the server's plugins
folder; the helper writes the state of every plugin to a file; this tool reads it, waits a few
seconds for late errors, and stops the server (an empty L4D2 server can't run a timer to quit by
itself). The helper and its file are deleted again afterwards. It refuses to run while the server is
already running, which is also why it is safe for it to stop "the" server at the end.

What it can't see: errors that only happen once people play (those are what log_report.py is for).
The server is looked for in $LEF_SERVER, ../l4d2-server and the owner's F: drive.

Exit code 0 = all good, 1 = something did not load, 2 = the test itself could not run.
Windows, Linux, and WSL driving a Windows server.
"""
import argparse
import glob
import os
import shutil
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import log_report  # noqa: E402
from lefbuild import HERE, compile_plugin  # noqa: E402

HELPER_SP = os.path.join(HERE, "smoke", "lef_smoke_test.sp")
HELPER = "lef_smoke_test"
SKIP_FOLDERS = {"disabled", "optional"}   # SourceMod doesn't load these on its own
# SourceMod's own plugins that refuse to run on L4D2 by design; not a problem.
EXPECTED_FAILURES = {"nextmap"}
GAME_INSIDE = ["", "l4d2"]


def find_server(path=None):
    """(folder with the srcds launcher, launcher path) or (None, None)."""
    guesses = [path] if path else [g for g in log_report.SERVER_GUESSES if g]
    for base in guesses:
        for inside in GAME_INSIDE:
            folder = os.path.abspath(os.path.join(base, inside))
            for launcher in ("srcds.exe", "srcds_run"):
                if os.path.isfile(os.path.join(folder, launcher)):
                    return folder, os.path.join(folder, launcher)
    return None, None


def run_quiet(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, errors="replace").stdout
    except OSError:
        return ""


def server_running(windows_server):
    if windows_server:
        tasklist = shutil.which("tasklist") or shutil.which("tasklist.exe")
        return bool(tasklist) and "srcds.exe" in run_quiet([tasklist, "/FI", "IMAGENAME eq srcds.exe"]).lower()
    return bool(run_quiet(["pgrep", "-f", "srcds_linux"]).strip())


def force_stop(windows_server):
    """Only called when we checked no other server was running before we started ours."""
    if windows_server:
        taskkill = shutil.which("taskkill") or shutil.which("taskkill.exe")
        if taskkill:
            run_quiet([taskkill, "/F", "/IM", "srcds.exe"])
    else:
        run_quiet(["pkill", "-f", "srcds_linux"])


def windows_on_wsl(launcher):
    """A .exe started from Linux (WSL): our process handle says little about the real program."""
    return launcher.lower().endswith(".exe") and os.name != "nt"


def launch(cmd, folder, launcher):
    """
    Starts the server with a console of its own. A Windows server started without one (no keyboard
    attached) shows an "Engine Error: CTextConsoleWin32::GetLine" box the moment it reads its console.
    """
    quiet = {"stdin": subprocess.DEVNULL, "stdout": subprocess.DEVNULL, "stderr": subprocess.DEVNULL}
    if windows_on_wsl(launcher):
        # "start" opens a normal (minimized) console window for it and returns at once.
        shell = shutil.which("cmd.exe") or "/mnt/c/Windows/System32/cmd.exe"
        return subprocess.Popen([shell, "/c", "start", "Lefordianos smoke test", "/min",
                                 os.path.basename(launcher)] + cmd[1:], cwd=folder, **quiet)
    if os.name == "nt":
        return subprocess.Popen(cmd, cwd=folder, creationflags=subprocess.CREATE_NEW_CONSOLE)
    return subprocess.Popen(cmd, cwd=folder, **quiet)


def norm(path):
    """Plugin paths compare the same with either slash and any letter case."""
    path = path.replace("\\", "/").lower()
    return path[:-4] if path.endswith(".smx") else path


def plugins_on_disk(plugins_dir):
    """Relative names (normalised) of every plugin SourceMod should load by itself."""
    found = set()
    for root, dirs, files in os.walk(plugins_dir):
        dirs[:] = [d for d in dirs if d.lower() not in SKIP_FOLDERS]
        for name in files:
            if name.lower().endswith(".smx"):
                found.add(norm(os.path.relpath(os.path.join(root, name), plugins_dir)))
    return found


def read_report(text):
    """{'map', 'plugins': {name: (status, title)}, 'exts': [lines], 'done': 'map'|'loaded'|None}"""
    report = {"map": "", "plugins": {}, "exts": [], "done": None}
    in_exts = False
    for line in text.splitlines():
        if line == "exts-begin":
            in_exts = True
        elif line == "exts-end":
            in_exts = False
        elif in_exts:
            if line.strip():
                report["exts"].append(line.strip())
        else:
            parts = line.split("\t")
            if parts[0] == "map" and len(parts) > 1:
                report["map"] = parts[1]
            elif parts[0] == "plugin" and len(parts) >= 3:
                report["plugins"][norm(parts[1])] = (parts[2], parts[3] if len(parts) > 3 else "")
            elif parts[0] == "done" and len(parts) > 1:
                report["done"] = parts[1]
    return report


def judge(on_disk, report, events):
    """Returns the list of problems (strings). Empty = the server is fine."""
    problems = []
    reasons = {}
    for e in events:
        if e["kind"] == "load":
            reasons[e["plugin"].lower()] = e["message"]
    for name in sorted(on_disk):
        short = name.rsplit("/", 1)[-1]
        if short == HELPER or short in EXPECTED_FAILURES:
            continue
        status = report["plugins"].get(name, (None, ""))[0]
        if status == "running":
            continue
        why = reasons.get(short, "")
        state = "did not load" if status is None else f"is '{status}', not running"
        problems.append(f"plugin {name}.smx {state}" + (f": {why}" if why else ""))
    for line in report["exts"]:
        if "<failed>" in line.lower():
            problems.append(f"extension: {line}")
    for g in log_report.group([e for e in events if e["kind"] != "load"]).values():
        if g["plugin"].lower() in EXPECTED_FAILURES or g["plugin"] == HELPER:
            continue
        where = f' ({g["where"]})' if g["where"] else ""
        problems.append(f'error log, {g["count"]}x {g["plugin"]}: {g["message"]}{where}')
    return problems


def log_sizes(logs_dir):
    return {p: os.path.getsize(p) for p in glob.glob(os.path.join(logs_dir, "errors_*.log"))}


def new_log_events(logs_dir, before):
    """Events written to the error logs since `before` was taken."""
    events = []
    for path in sorted(glob.glob(os.path.join(logs_dir, "errors_*.log"))):
        with open(path, "rb") as f:
            f.seek(before.get(path, 0))
            text = f.read().decode("utf-8", errors="replace")
        events += log_report.parse_log(text.splitlines())[0]
    return events


def main():
    ap = argparse.ArgumentParser(description="Starts the server briefly and checks everything loaded.")
    ap.add_argument("path", nargs="?", help="server folder (with srcds.exe / srcds_run, or the one above it)")
    ap.add_argument("--map", default="c2m1_highway")
    ap.add_argument("--port", default="27099", help="a spare port, so it never collides with the real one")
    ap.add_argument("--timeout", type=int, default=180, help="seconds to wait for the server to load")
    ap.add_argument("--settle", type=int, default=10,
                    help="seconds to keep it up after the map started, so cfg errors reach the log")
    args = ap.parse_args()

    folder, launcher = find_server(args.path)
    if not folder:
        print("No server found (srcds.exe / srcds_run). Pass its folder, or set LEF_SERVER.")
        return 2
    windows_server = launcher.lower().endswith(".exe")
    sm = os.path.join(folder, "left4dead2", "addons", "sourcemod")
    plugins_dir, logs_dir = os.path.join(sm, "plugins"), os.path.join(sm, "logs")
    report_path = os.path.join(sm, "data", "lef_smoke_test.txt")
    helper_smx = os.path.join(plugins_dir, HELPER + ".smx")
    if not os.path.isdir(plugins_dir):
        print(f"{plugins_dir} does not exist: is SourceMod installed there?")
        return 2
    if server_running(windows_server):
        print("The server is running. Stop it first: the test starts its own copy from the same folder.")
        return 2

    print(f"Server: {folder}")
    ok, output = compile_plugin(HELPER_SP, helper_smx)
    if not ok:
        print("Could not compile the helper plugin:\n" + output)
        return 2
    os.makedirs(os.path.dirname(report_path), exist_ok=True)
    if os.path.exists(report_path):
        os.remove(report_path)
    on_disk = plugins_on_disk(plugins_dir)
    before = log_sizes(logs_dir)

    cmd = [launcher, "-console", "-game", "left4dead2", "-port", str(args.port), "-nomaster",
           "-maxplayers", "8", "+sv_lan", "1", "+mp_gamemode", "versus", "+map", args.map]
    print(f"Starting it on port {args.port}, map {args.map} (up to {args.timeout} s)...")
    started = time.time()
    proc = None
    try:
        proc = launch(cmd, folder, launcher)
        text = ""
        while time.time() - started < args.timeout:
            time.sleep(2)
            if os.path.exists(report_path):
                with open(report_path, encoding="utf-8", errors="replace") as f:
                    text = f.read()
                if "done\tmap" in text:
                    time.sleep(args.settle)
                    break
            if proc.poll() is not None and not windows_on_wsl(launcher):
                break   # it quit or crashed by itself
    finally:
        if proc is not None and proc.poll() is None:
            proc.kill()
        time.sleep(1)
        # From WSL, killing our handle doesn't stop the Windows program; and on any system the
        # launcher may have started the real server as a child. Nothing else was running (checked).
        if server_running(windows_server):
            force_stop(windows_server)
            time.sleep(2)
        for leftover in (helper_smx, report_path):
            if os.path.exists(leftover):
                os.remove(leftover)

    took = int(time.time() - started)
    report = read_report(text)
    events = new_log_events(logs_dir, before) if os.path.isdir(logs_dir) else []
    if not report["plugins"]:
        print(f"\nFAILED: the server never got as far as loading a map and its plugins ({took} s).")
        print("Start it by hand and read its console: it may have crashed on startup or be missing files.")
        for e in events[:10]:
            print(f'  error log: {e["plugin"]}: {e["message"]}')
        return 1

    problems = judge(on_disk, report, events)
    if report["done"] != "map":
        problems.append(f"plugins loaded, but the map ({args.map}) never started within {args.timeout} s")
    running = sum(1 for status, _ in report["plugins"].values() if status == "running")
    print(f"\nLoaded map {report['map'] or args.map} in {took} s: {running} plugins running, "
          f"{len(on_disk) - 1} plugin files on disk, {len(report['exts'])} lines of extensions.")
    if problems:
        print(f"\nFAILED: {len(problems)} problem(s):")
        for p in problems:
            print("  - " + p)
        return 1
    print("\nOK: every plugin is running, no extension failed, nothing in the error log.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
