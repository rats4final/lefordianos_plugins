#!/usr/bin/env python3
"""
Packs the built lite config into one zip, ready to download and copy onto a server.

    python3 tools/build_lite.py              first: build the package
    python3 tools/make_release.py 2026.12.05 then: build/lefordianos-lite-2026.12.05.zip

The zip holds left4dead2/ (what goes over the server's left4dead2 folder), the install guide and
plugin list in English and Spanish, the list of plugins inside, the license and the credits.
GitHub runs this by itself for every version tag (.github/workflows/release.yml) and attaches the
zip to the release, so nobody needs Python or the reference repos just to install.
Windows and Linux.
"""
import os
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import REPO  # noqa: E402

LITE = os.path.join(REPO, "build", "lite")
# (file in the repo, name inside the zip)
EXTRAS = [
    ("configs/lite/INSTALL.md", "INSTALL.md"),
    ("configs/lite/INSTALL.es.md", "INSTALL.es.md"),
    ("configs/lite/PLUGINS.md", "PLUGINS.md"),
    ("build/lite/CONTENTS.txt", "CONTENTS.txt"),
    ("LICENSE", "LICENSE"),
    ("CREDITS.md", "CREDITS.md"),
    ("CREDITS.es.md", "CREDITS.es.md"),
]


def make_zip(version, out_dir=None):
    package = os.path.join(LITE, "left4dead2")
    if not os.path.isdir(package):
        sys.exit("build/lite/left4dead2 not found. Run first: python3 tools/build_lite.py")
    out = os.path.join(out_dir or os.path.join(REPO, "build"), f"lefordianos-lite-{version}.zip")
    count = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for root, dirs, files in os.walk(package):
            dirs.sort()
            for name in sorted(files):
                path = os.path.join(root, name)
                z.write(path, os.path.relpath(path, LITE).replace(os.sep, "/"))
                count += 1
        for src, name in EXTRAS:
            path = os.path.join(REPO, *src.split("/"))
            if not os.path.isfile(path):
                sys.exit(f"{src} not found")
            z.write(path, name)
    return out, count


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    version = sys.argv[1].lstrip("v")
    out, count = make_zip(version)
    print(f"{out}: {count} package files, {os.path.getsize(out) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
