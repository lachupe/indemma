#!/usr/bin/env python3
"""Writes the landing's CHANGELOG.md entries (AGT.2, FEAT.135): land.sh calls this at the landing, on the merge result,
so two branches never edit the same lines and a failed gate leaves nothing behind.

    tools/changelog_add.py [--file FILE]... [--text TEXT]... [--trailers-from RANGE] [--changelog PATH] [--archive PATH] [--today DATE] [--dry]

An entry comes from a file (`--file`: a complete entry, `## YYYY-MM-DD title (ids)` heading and body), from text, or from the
`Changelog:` trailers of the commits in RANGE (a git revision range, oldest first; a trailer's first line is the title,
indented lines after it the body, git's folding). A text or trailer entry without a `## ` heading gets
`## TODAY — TITLE`. Each entry goes on top of the entries (above the first `## `), a blank line after it; an entry whose
heading is already in the file's top 40 lines is skipped, and so is one whose first line is `none`, `none (reason)` or
`none: reason` (a commit that changes nothing a player sees). Then tools/changelog_roll.py rolls the old entries off. Prints
one line per entry written, `title` (without the `## date — `), for the commit message. Exit 0 (even when nothing was
found), 1 for a missing file or bad range."""
import argparse
import datetime
import re
import subprocess
import sys
import textwrap
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HEADING = re.compile(r"^## (?:\d{4}-\d{2}-\d{2} [—-] )?(.*)$")


def trailers(rng: str) -> list[str]:
    done = subprocess.run(["git", "log", "--reverse", "--no-merges", "--format=%(trailers:key=Changelog,valueonly,unfold=false)%x00", rng],
                          capture_output=True, text=True, cwd=ROOT)
    if done.returncode != 0:
        sys.exit(f"changelog_add: git log {rng} failed: {done.stderr.strip()}")
    return [block.strip("\n") for block in done.stdout.split("\0") if block.strip()]


def entry_from(raw: str, today: str) -> str:
    raw = raw.strip("\n")
    if raw.startswith("## "):
        return raw
    first, _, rest = raw.partition("\n")
    body = textwrap.dedent(rest).strip("\n")
    return f"## {today} — {first.strip()}" + (f"\n\n{body}" if body else "")


def is_none(raw: str) -> bool:
    """A "Changelog: none (reason)" trailer says the commit has no entry (741bd785b wrote four such lines as entries)."""
    first = raw.strip().partition("\n")[0].strip().lower()
    return first == "none" or first.startswith(("none (", "none:"))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--file", action="append", default=[])
    parser.add_argument("--text", action="append", default=[])
    parser.add_argument("--trailers-from")
    parser.add_argument("--changelog", default=str(ROOT / "CHANGELOG.md"))
    parser.add_argument("--archive", help="tools/changelog_roll.py's archive file (default: its own)")
    parser.add_argument("--today", default=datetime.date.today().isoformat())
    parser.add_argument("--dry", action="store_true")
    args = parser.parse_args()
    raws = []
    for name in args.file:
        try:
            raws.append(Path(name).read_text())
        except OSError as error:
            sys.exit(f"changelog_add: cannot read {name}: {error}")
    raws += args.text
    if args.trailers_from:
        raws += trailers(args.trailers_from)
    entries = [entry_from(raw, args.today) for raw in raws if raw.strip() and not is_none(raw)]
    path = Path(args.changelog)
    text = path.read_text()
    index = text.index("\n## ") + 1 if "\n## " in text else len(text)
    top = "\n".join(text[index:].splitlines()[:40])
    fresh = [e for e in entries if e.splitlines()[0] not in top]
    if not fresh:
        return 0
    # Entries from several commits: the first (oldest) ends up lowest, so the last commit's entry is on top.
    block = "\n\n".join(reversed(fresh)) + "\n\n"
    if not args.dry:
        path.write_text(text[:index] + block + text[index:])
        roll = [sys.executable, str(ROOT / "tools/changelog_roll.py"), "--changelog", str(path)]
        roll += ["--archive", args.archive] if args.archive else []
        roll += ["--today", args.today] if args.today else []   # the same day the entries were dated with
        subprocess.run(roll, cwd=ROOT, capture_output=True)
    for entry in reversed(fresh):
        print(HEADING.match(entry.splitlines()[0]).group(1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
