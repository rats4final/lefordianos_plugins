#!/usr/bin/env python3
"""
Safe update of the live server: pull the new version, test it, and go back if it's broken.

The live server is a git clone of the server repo. Updating it by hand is "stop, git pull, start,
and hope". This does the pull, runs the smoke test (tools/smoke_test.py: start the server for half
a minute, check every plugin and extension loaded), and if something did not load it puts the
folder back exactly as it was before the pull, so a bad update never reaches game night.

    python3 tools/update_server.py                 the server found by itself
    python3 tools/update_server.py <server path>   the clone to update (the folder with start-server.bat)
    python3 tools/update_server.py --no-rollback   keep the new version even if the test fails
    python3 tools/update_server.py --no-discord    don't post the update news to Discord

What it does, in order:
  1. refuses if the server is running (stop it first);
  2. git pull (fast-forward only: it never merges or rewrites anything);
  3. smoke test;
  4. test failed -> back to the commit it was on (git reset --keep: your own uncommitted changes to
     cfg files stay untouched), and it tells you what failed;
  5. test passed -> posts the new player news (docs/NEWS.es.md) to Discord, if the server clone has a
     webhook set (tools/discord_news.py). A Discord problem never undoes a good update.
It does not start the server afterwards: do that yourself, as always.

The server is looked for in $LEF_SERVER, ../l4d2-server and the owner's F: drive, and only a folder
that has the game installed counts. Exit code 0 = updated (or already up to date) and healthy,
1 = the new version failed the test (rolled back unless --no-rollback), 2 = could not update.
Windows, Linux, and WSL driving a Windows server.
"""
import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import discord_news  # noqa: E402
import smoke_test  # noqa: E402
from lefbuild import HERE  # noqa: E402


def git(root, *args):
    r = subprocess.run(["git", "-C", root, *args], capture_output=True, text=True, errors="replace")
    return r.returncode, (r.stdout + r.stderr).strip()


def repo_root(game_folder):
    """The git clone a game folder lives in (the folder itself or the one above it), or None."""
    for candidate in (game_folder, os.path.dirname(game_folder)):
        if os.path.exists(os.path.join(candidate, ".git")):
            return candidate
    return None


def run_smoke(game_folder):
    """Runs the smoke test as its own program, so its output shows as it goes. Returns its exit code."""
    return subprocess.run([sys.executable, os.path.join(HERE, "smoke_test.py"), game_folder]).returncode


def say_now(text):
    print(text, flush=True)


def update(root, smoke, rollback=True, say=say_now, announce=None):
    """
    Pulls `root`, runs smoke() (a function returning the smoke test's exit code) and rolls back when
    it fails; after a good update it calls announce() (Discord news), if given. Returns the exit code
    described at the top of this file.
    """
    code, before = git(root, "rev-parse", "HEAD")
    if code != 0:
        say(f"{root} is not a git clone: {before}")
        return 2
    code, out = git(root, "pull", "--ff-only")
    if code != 0:
        say("git pull failed; nothing was changed:\n" + out)
        say("\nUsual causes: no internet, or a file you changed by hand on the server is also changed in the "
            "update (git names it above: save your copy, undo it with 'git checkout -- <file>', run this again).")
        return 2
    _, after = git(root, "rev-parse", "HEAD")
    if after == before:
        say(f"Already up to date ({before[:9]}). Testing it anyway.")
    else:
        _, log = git(root, "log", "--format=%h %s", f"{before}..{after}")
        say(f"Updated {before[:9]} -> {after[:9]}:\n" + "\n".join("  " + l for l in log.splitlines()))

    result = smoke()
    if result == 0:
        say("\nUpdate OK: the server is on the new version and everything loads. Start it when you want.")
        if announce:
            try:
                announce()
            except Exception as e:  # the update is good either way
                say(f"Discord: posting the news failed ({e}). Run tools/discord_news.py later.")
        return 0

    reason = "failed the smoke test" if result == 1 else "could not be tested"
    if after == before:
        say(f"\nThe version on the server {reason}, and there was nothing new to undo. See the list above.")
        return 1
    if not rollback:
        say(f"\nThe new version {reason}. Kept anyway (--no-rollback). To go back: git reset --keep {before[:9]}")
        return 1
    code, out = git(root, "reset", "--keep", before)
    if code != 0:
        say(f"\nThe new version {reason}, and going back did NOT work:\n{out}\n"
            f"The server is still on {after[:9]}. To go back by hand: git reset --keep {before[:9]}")
        return 1
    say(f"\nThe new version {reason}: went back to {before[:9]}, the server is as it was before.\n"
        "Fix what the list above says (in lefordianos_plugins: rebuild, sync, commit, push) and run this again.")
    return 1


def main():
    ap = argparse.ArgumentParser(description="Pull the server's new version, test it, go back if it's broken.")
    ap.add_argument("path", nargs="?", help="the server clone (folder with start-server.bat), or its game folder")
    ap.add_argument("--no-rollback", action="store_true", help="keep the new version even if the test fails")
    ap.add_argument("--no-discord", action="store_true", help="don't post the update news to Discord")
    args = ap.parse_args()

    folder, launcher = smoke_test.find_server(args.path)
    if not folder:
        print("No server with the game installed found. Pass its folder, or set LEF_SERVER.")
        return 2
    root = repo_root(folder)
    if not root:
        print(f"{folder} is not inside a git clone, so there is nothing to pull.")
        return 2
    if smoke_test.server_running(launcher.lower().endswith(".exe")):
        print("The server is running. Stop it first (quit in its console, then Q), and run this again.")
        return 2

    # Our lines and the smoke test's lines come out in the order they happen.
    sys.stdout.reconfigure(line_buffering=True)
    print(f"Server: {root}")
    announce = None if args.no_discord else (lambda: discord_news.announce(root))
    return update(root, lambda: run_smoke(folder), rollback=not args.no_rollback, announce=announce)


if __name__ == "__main__":
    sys.exit(main())
