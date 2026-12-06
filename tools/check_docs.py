#!/usr/bin/env python3
"""
Checks that the English and Spanish sides of the repo didn't drift apart.

    python3 tools/check_docs.py

- Every doc has a Spanish twin (X.md <-> X.es.md) with the same outline: the same number of
  headings at the same levels, in the same order. A section added to one language and forgotten
  in the other shows up here.
- Every translation file of our plugins has a Spanish file (translations/es/) with the same phrases.

Files written for tools or in both languages at once are skipped (see ONE_FILE). Exit code 1 if
anything is off. Windows and Linux; uses git to list files when it can.
"""
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lefbuild import REPO  # noqa: E402

# No twin on purpose: for AI tools (English only), or one bilingual file, or someone else's text.
ONE_FILE = {"AGENTS.md", "CLAUDE.md", "docs/HISTORY.md", "configs/lite/PLUGINS.md"}
SKIP_DIRS = ("build/", "tools/sourcemod/", "tools/extensions/", "alliedmodders/")

HEADING = re.compile(r"^(#{1,6})\s+\S")
FENCE = re.compile(r"^\s*(```|~~~)")


def repo_files():
    r = subprocess.run(["git", "-C", REPO, "ls-files", "--cached", "--others", "--exclude-standard"],
                       capture_output=True, text=True, encoding="utf-8")
    if r.returncode == 0:
        return [f for f in r.stdout.splitlines() if os.path.isfile(os.path.join(REPO, f))]
    found = []
    for root, dirs, files in os.walk(REPO):
        dirs[:] = [d for d in dirs if d != ".git"]
        found += [os.path.relpath(os.path.join(root, f), REPO).replace(os.sep, "/") for f in files]
    return found


def outline(text):
    """Heading levels in order, ignoring '#' lines inside code blocks: [1, 2, 2, 3, ...]"""
    levels, in_code = [], False
    for line in text.splitlines():
        if FENCE.match(line):
            in_code = not in_code
        elif not in_code:
            m = HEADING.match(line)
            if m:
                levels.append(len(m.group(1)))
    return levels


def first_difference(a, b):
    """1-based position of the first heading where two outlines differ."""
    for i, (x, y) in enumerate(zip(a, b), 1):
        if x != y:
            return i
    return min(len(a), len(b)) + 1


def phrase_names(text):
    """Names of the phrases in a SourceMod translation file (the keys one level inside "Phrases")."""
    names, depth = set(), 0
    for line in text.splitlines():
        s = line.split("//")[0].strip()
        if s == "{":
            depth += 1
        elif s == "}":
            depth -= 1
        elif depth == 1:
            m = re.match(r'^"((?:[^"\\]|\\.)*)"$', s)
            if m:
                names.add(m.group(1))
    return names


def read(rel):
    with open(os.path.join(REPO, rel), encoding="utf-8", errors="replace") as f:
        return f.read()


def check_docs(files):
    problems = []
    docs = {f for f in files if f.endswith(".md") and not f.startswith(SKIP_DIRS)}
    for doc in sorted(docs):
        if doc in ONE_FILE:
            continue
        if doc.endswith(".es.md"):
            if doc[:-len(".es.md")] + ".md" not in docs:
                problems.append(f"{doc}: no English twin")
            continue
        twin = doc[:-len(".md")] + ".es.md"
        if twin not in docs:
            problems.append(f"{doc}: no Spanish twin ({twin})")
            continue
        en, es = outline(read(doc)), outline(read(twin))
        if en != es:
            problems.append(f"{doc}: outline differs from {os.path.basename(twin)} "
                            f"({len(en)} headings vs {len(es)}, first difference at heading {first_difference(en, es)})")
    return problems


def check_translations(files):
    problems = []
    marker = "/translations/"
    english = [f for f in files if f.startswith("plugins/") and f.endswith(".txt")
               and marker in f and f.rsplit(marker, 1)[1].count("/") == 0]
    for en in sorted(english):
        folder, name = en.rsplit("/", 1)
        es = f"{folder}/es/{name}"
        en_text = read(en)
        if es not in files:
            if '"es"' not in en_text:   # single-file translations carry "es" lines inside
                problems.append(f"{en}: no Spanish file ({es})")
            continue
        en_names, es_names = phrase_names(en_text), phrase_names(read(es))
        for missing in sorted(en_names - es_names):
            problems.append(f"{es}: phrase \"{missing}\" is missing")
        for extra in sorted(es_names - en_names):
            problems.append(f"{es}: phrase \"{extra}\" is not in the English file")
    return problems


def main():
    files = repo_files()
    problems = check_docs(files) + check_translations(set(files))
    for p in problems:
        print(p)
    if problems:
        sys.exit(f"\n{len(problems)} problem(s): English and Spanish are out of step.")
    print("Docs and translations: English and Spanish match.")


if __name__ == "__main__":
    main()
