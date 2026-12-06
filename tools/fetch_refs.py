#!/usr/bin/env python3
"""
Clones the reference repos listed in tools/refs.txt next to this repo (or into $REFS), checked
out at the pinned commits, so the build tools and docs find them. Needs git. Windows and Linux.

    python3 tools/fetch_refs.py            clone missing repos at the pinned commits
    python3 tools/fetch_refs.py --update   also move existing ones to the pinned commits
    python3 tools/fetch_refs.py --shallow  download only the pinned commit of each missing repo, without
                                           its history: much smaller and faster. Enough to build (the
                                           GitHub build check uses it), but tools/upstream_diff.py needs
                                           the history, so don't use it on your own machine.

    python3 tools/fetch_refs.py --build    only the repos the build needs (the ones named in
                                           configs/lite/manifest.txt plus the shared include folders),
                                           not the ones kept just for reading

Exit code 1 if a repo could not be fetched.
"""
import os
import shlex
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import HERE, REFS, REPO  # noqa: E402

# Repos every compile needs for their include files (see lefbuild.base_includes).
INCLUDE_REPOS = {"Left4DHooks", "L4D2-Competitive-Rework", "Multi-Colors"}


def build_repos():
    """Names of the reference repos the lite package is built from."""
    names = set(INCLUDE_REPOS)
    with open(os.path.join(REPO, "configs", "lite", "manifest.txt"), encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            for arg in shlex.split(line)[1:]:
                arg = arg.replace("\\", "/")
                if arg.startswith("./"):   # folders starting with "-" are written "./-name/..."
                    arg = arg[2:]
                if "/" in arg and not arg.startswith("@repo/"):
                    names.add(arg.split("/")[0])
    return names


def git(*args, cwd=None):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True)


def main():
    update = "--update" in sys.argv
    shallow = "--shallow" in sys.argv
    with open(os.path.join(HERE, "refs.txt")) as f:
        entries = [l.split() for l in f if l.strip() and not l.lstrip().startswith("#")]

    if "--build" in sys.argv:
        wanted = build_repos()
        entries = [e for e in entries if e[0] in wanted]

    failed = []
    for name, url, commit in entries:
        target = os.path.join(REFS, name)
        if not os.path.isdir(os.path.join(target, ".git")):
            print(f"==> cloning {name}")
            if shallow:
                os.makedirs(target, exist_ok=True)
                git("init", "-q", cwd=target)
                r = git("remote", "add", "origin", url, cwd=target)
            else:
                r = git("clone", "-q", url, target)
            if r.returncode != 0:
                print(r.stderr.strip())
                failed.append(name)
                continue
        elif not update:
            print(f"==> {name} already there (use --update to move it to the pinned commit)")
            continue
        depth = ["--depth", "1"] if shallow else []
        if git("fetch", "-q", *depth, "origin", commit, cwd=target).returncode != 0:
            git("fetch", "-q", "origin", cwd=target)
        r = git("-c", "advice.detachedHead=false", "checkout", "-q", commit, cwd=target)
        if r.returncode == 0:
            print(f"    {name} @ {commit[:9]}")
        else:
            print(f"    {name}: {r.stderr.strip()}")
            failed.append(name)
    if failed:
        sys.exit(f"Could not fetch: {', '.join(failed)}")

if __name__ == "__main__":
    main()
