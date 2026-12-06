#!/usr/bin/env python3
"""
Checks our patched copies of other people's plugins against the originals.

Some plugins in plugins/ are someone else's plugin plus a small fix of ours (pause, playstats...).
When a reference repo's pin moves, upstream may have changed the original, and our copy has to be
ported by hand. tools/patched.txt records which upstream version each copy was made from; this tool
tells you which copies fell behind, and shows the two diffs you need to port them.

    python3 tools/upstream_diff.py                  status of every copy (exit 1 if one fell behind)
    python3 tools/upstream_diff.py --ours pause     what WE changed: upstream at the base commit -> our copy
    python3 tools/upstream_diff.py --theirs pause   what UPSTREAM changed since: base commit -> pinned version
    python3 tools/upstream_diff.py --ported pause   after porting: record the pinned version as the new base

Needs git and the reference repos (tools/fetch_refs.py). Windows and Linux.
"""
import difflib
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import HERE, REFS, REPO  # noqa: E402

LIST = os.path.join(HERE, "patched.txt")


def read_list(path=LIST):
    """[(plugin folder, upstream path relative to REFS, base commit)]"""
    entries = []
    with open(path, encoding="utf-8") as f:
        for number, raw in enumerate(f, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) != 3:
                sys.exit(f"{path}:{number}: expected '<plugin> <upstream file> <base commit>'")
            entries.append(tuple(parts))
    return entries


def split_upstream(upstream):
    """'Repo/a/b.sp' -> (path of the repo, 'a/b.sp')"""
    repo, _, inner = upstream.replace("\\", "/").partition("/")
    return os.path.join(REFS, repo), inner


def git(repo, *args):
    r = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True,
                       encoding="utf-8", errors="replace")
    return r.returncode, r.stdout


def our_file(plugin, inner):
    return os.path.join(REPO, "plugins", plugin, "scripting", os.path.basename(inner))


def clean(text):
    """Line endings differ between repos and say nothing about the code."""
    return [l.rstrip("\r\n") for l in text.splitlines()]


def changed_lines(old, new):
    """How many lines a diff from old to new adds or removes."""
    return sum(1 for l in difflib.unified_diff(old, new, lineterm="", n=0)
               if l[:1] in "+-" and l[:3] not in ("+++", "---"))


def latest_commit(repo, inner):
    code, out = git(repo, "log", "-1", "--format=%H", "--", inner)
    return out.strip() if code == 0 else ""


def status(entries):
    behind = 0
    for plugin, upstream, base in entries:
        repo, inner = split_upstream(upstream)
        ours = our_file(plugin, inner)
        if not os.path.isdir(os.path.join(repo, ".git")):
            print(f"{plugin}: reference repo missing ({repo}); run tools/fetch_refs.py")
            behind += 1
            continue
        if not os.path.isfile(ours):
            print(f"{plugin}: our copy is missing ({ours})")
            behind += 1
            continue
        code, base_text = git(repo, "show", f"{base}:{inner}")
        if code != 0:
            print(f"{plugin}: base commit {base[:9]} not found in {os.path.basename(repo)}")
            behind += 1
            continue
        with open(ours, encoding="utf-8", errors="replace") as f:
            mine = changed_lines(clean(base_text), clean(f.read()))
        latest = latest_commit(repo, inner)
        if latest == base:
            print(f"{plugin}: up to date with upstream {base[:9]} ({mine} lines are ours)")
            continue
        behind += 1
        _, log = git(repo, "log", "--format=    %h %ad %s", "--date=short", f"{base}..HEAD", "--", inner)
        print(f"{plugin}: UPSTREAM CHANGED since {base[:9]} ({mine} lines are ours). New upstream commits:")
        print(log.rstrip() or "    (none listed: was the reference repo moved to an older commit?)")
        print(f"    port with: --theirs {plugin} (what to bring in), --ours {plugin} (what to keep),"
              f" then --ported {plugin}")
    return behind


def pick(entries, name):
    for entry in entries:
        if entry[0] == name:
            return entry
    sys.exit(f"'{name}' is not in tools/patched.txt (known: {', '.join(e[0] for e in entries)})")


def show_ours(entry):
    plugin, upstream, base = entry
    repo, inner = split_upstream(upstream)
    code, base_text = git(repo, "show", f"{base}:{inner}")
    if code != 0:
        sys.exit(f"base commit {base[:9]} not found in {repo}")
    with open(our_file(plugin, inner), encoding="utf-8", errors="replace") as f:
        mine = clean(f.read())
    print("\n".join(difflib.unified_diff(clean(base_text), mine, f"upstream@{base[:9]}/{inner}",
                                         f"ours/{plugin}", lineterm="")))


def show_theirs(entry):
    _, upstream, base = entry
    repo, inner = split_upstream(upstream)
    _, out = git(repo, "diff", f"{base}..HEAD", "--", inner)
    print(out.rstrip() or "Upstream has not changed this file since the base commit.")


def mark_ported(entry):
    plugin, upstream, base = entry
    repo, inner = split_upstream(upstream)
    latest = latest_commit(repo, inner)
    if not latest:
        sys.exit(f"could not read the history of {inner} in {repo}")
    with open(LIST, encoding="utf-8") as f:
        lines = f.readlines()
    with open(LIST, "w", encoding="utf-8", newline="\n") as f:
        for line in lines:
            if line.split()[:2] == [plugin, upstream]:
                line = f"{plugin} {upstream} {latest}\n"
            f.write(line)
    print(f"{plugin}: base {base[:9]} -> {latest[:9]}")


def main():
    entries = read_list()
    args = sys.argv[1:]
    if not args:
        sys.exit(1 if status(entries) else 0)
    actions = {"--ours": show_ours, "--theirs": show_theirs, "--ported": mark_ported}
    if len(args) != 2 or args[0] not in actions:
        sys.exit(__doc__)
    actions[args[0]](pick(entries, args[1]))


if __name__ == "__main__":
    main()
