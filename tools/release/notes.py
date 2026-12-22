#!/usr/bin/env python3
"""The release's "What's new" text for players (ADR 0296): one file per release, data/release-notes/X.Y.Z.md.

    python3 tools/release/notes.py draft X.Y.Z [--since vA.B.C] [--ref REF]   write the skeleton from the CHANGELOG lines
                                                                              and the tickets closed since the tag
    python3 tools/release/notes.py check X.Y.Z                                exit 1 unless the file is written for players
    python3 tools/release/notes.py bake X.Y.Z OUT                             write the text the manifest carries to OUT

The draft is input for a person, never shipped as it is: it carries the marker below, and `check` (which build.sh runs
for every named release) refuses a file that still has the marker, a TODO, a missing section or a ticket number in the
text players read. HTML comments are for the person writing (sources, ticket numbers) and are cut when the text is baked
into the signed manifest, which the launcher shows on the update screen.
"""
import argparse
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared import paths  # noqa: E402

ROOT = paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))
import task_index  # noqa: E402
import ticket_ids  # noqa: E402

DIRECTORY = os.path.join("data", "release-notes")
DRAFT_MARKER = "<!-- DRAFT -->"
SECTIONS = ("## The main changes", "## In more detail", "## Thank you")
SMALL_LINE = "small changes and bug fixes"
MAX_BYTES = 16 * 1024
VERSION = re.compile(r"^\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?$")
COMMENT = re.compile(r"<!--.*?-->", re.S)
ANONYMOUS = "a player"


def path_of(version, root=ROOT):
    return os.path.join(root, DIRECTORY, f"{version}.md")


def shipped(text):
    body = text.split("---", 2)[2] if text.startswith("---\n") else text
    body = COMMENT.sub("", body)
    return re.sub(r"\n{3,}", "\n\n", body).strip() + "\n"


def problems(version, text):
    found = []
    if not VERSION.match(version):
        found.append(f"{version} is not a version like 0.2.0")
    if not text.startswith("---\n") or f'release: "{version}"' not in text.split("---", 2)[1]:
        found.append(f'the file must start with a front matter holding release: "{version}"')
    if DRAFT_MARKER in text:
        found.append(f"it still holds {DRAFT_MARKER}: rewrite the draft for players, then delete the marker")
    visible = COMMENT.sub("", text)
    if "TODO" in visible:
        found.append("it still holds a TODO")
    for section in SECTIONS:
        if section not in visible:
            found.append(f"no section {section!r}")
    if SMALL_LINE not in visible:
        found.append(f"the main changes end with a line about {SMALL_LINE!r}")
    for number in sorted(set(ticket_ids.TICKET.findall(visible))):
        found.append(f"{number} is in the text players read (keep ticket numbers in <!-- comments -->)")
    if len(shipped(text).encode()) > MAX_BYTES:
        found.append(f"the text is over {MAX_BYTES} bytes")
    return found


def git(*args, root=ROOT):
    done = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"notes.py: git {' '.join(args)}: {done.stderr.strip()}")
    return done.stdout


def latest_tag(root=ROOT):
    tags = [t for t in git("tag", "--list", "v*", "--sort=-v:refname", root=root).split() if re.match(r"^v\d+\.\d+\.\d+$", t)]
    if not tags:
        raise SystemExit("notes.py: no release tag to start from; give --since")
    return tags[0]


def changelog_titles(since, ref, root=ROOT):
    added = git("diff", f"{since}..{ref}", "--", "CHANGELOG.md", root=root).splitlines()
    seen, titles = set(), []
    for line in added:
        if not line.startswith("+## "):
            continue
        title = line[4:].split(" — ", 1)[-1].strip()
        if title not in seen:
            seen.add(title)
            titles.append(title)
    return titles


def record_at(ref, relative, root=ROOT):
    done = subprocess.run(["git", "show", f"{ref}:{relative}"], cwd=root, capture_output=True, text=True)
    return done.stdout if done.returncode == 0 else None


def front_of(text):
    row = {}
    for line in text.split("---", 2)[1].strip().splitlines():
        key, value = line.split(":", 1)
        row[key] = json.loads(value)
    row["title"] = re.sub(r"^[A-Z]+\.\d+\s*—\s*", "", re.search(r"^# (.+)$", text, re.M)[1])
    return row


def closed_since(since, ref, root=ROOT):
    names = git("diff", "--name-only", f"{since}..{ref}", "--", "docs/tasks/backlog", root=root).split()
    closed = []
    for name in sorted(names):
        text = record_at(ref, name, root)
        if not text or not text.startswith("---\n"):
            continue
        row = front_of(text)
        if row.get("status") not in task_index.FINAL or row.get("status") == "superseded":
            continue
        before = record_at(since, name, root)
        if before and before.startswith("---\n") and front_of(before).get("status") in task_index.FINAL:
            continue
        closed.append(row)
    return closed


def credit(row):
    return str(row.get("credit_name") or ANONYMOUS)


def draft(version, titles, closed):
    fixes = [r for r in closed if r["kind"] in ("fix", "perf")]
    features = [r for r in closed if r["kind"] == "feature"]
    bake = [r for r in closed if r["kind"] == "bake"]
    edits = [r for r in closed if r["kind"] == "mapedit"]
    out = ["---", f'release: "{version}"', "---", DRAFT_MARKER,
           "<!-- Rewrite everything below once, in plain words for players of any background. Comments are not shipped. -->",
           "", SECTIONS[0], "", "- TODO: one plain line per main topic (3 to 6)",
           f"- and some {SMALL_LINE}", "", SECTIONS[1], "",
           "<!-- Landed changes since the last release (developer wording; do not copy it): -->"]
    out += [f"<!-- - {title} -->" for title in titles]
    out += ["", "### TODO: first main topic", "", "TODO: what changed and why a player cares, in two or three sentences.", "",
            "### Everything that was fixed", "", "TODO: one plain sentence per fix a player could notice.",
            "<!-- Tickets closed as fixes or performance work: -->"]
    out += [f"<!-- - {r['id']}: {r['title']} -->" for r in fixes]
    out += ["<!-- Tickets closed as features: -->"]
    out += [f"<!-- - {r['id']}: {r['title']} -->" for r in features]
    out += ["<!-- Tickets closed in the bake (name one only when a player notices it): -->"]
    out += [f"<!-- - {r['id']}: {r['title']} -->" for r in bake]
    out += ["", SECTIONS[2], "", "TODO: thank the people who reported what was closed, and the main contributors.",
            "<!-- A reporter is named only when the ticket has a credit_name (the player opted in); else \"" + ANONYMOUS + "\". -->",
            "<!-- Map edits closed, with who asked: -->"]
    out += [f"<!-- - {r['id']}: {r['title']} (thanks: {credit(r)}) -->" for r in edits]
    out += ["<!-- Other closed tickets a player reported: -->"]
    out += [f"<!-- - {r['id']}: {r['title']} (thanks: {credit(r)}) -->" for r in fixes + features + bake if r.get("request_id") or r.get("credit_name")]
    return "\n".join(out) + "\n"


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    made = sub.add_parser("draft")
    made.add_argument("version")
    made.add_argument("--since")
    made.add_argument("--ref", default="HEAD")
    made.add_argument("--force", action="store_true")
    for name in ("check", "bake"):
        item = sub.add_parser(name)
        item.add_argument("version")
        if name == "bake":
            item.add_argument("out")
    args = parser.parse_args(argv)
    target = path_of(args.version)
    if args.command == "draft":
        if os.path.exists(target) and not args.force:
            print(f"notes.py: {target} exists; --force replaces it", file=sys.stderr)
            return 2
        since = args.since or latest_tag()
        text = draft(args.version, changelog_titles(since, args.ref), closed_since(since, args.ref))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "w") as handle:
            handle.write(text)
        print(f"notes.py: draft for {args.version} since {since} in {target}; rewrite it, delete {DRAFT_MARKER}, then run check")
        return 0
    if not os.path.isfile(target):
        print(f"notes.py: no notes for {args.version}: write {DIRECTORY}/{args.version}.md (python3 tools/release/notes.py draft {args.version})", file=sys.stderr)
        return 1
    with open(target) as handle:
        text = handle.read()
    found = problems(args.version, text)
    if found:
        print(f"notes.py: {target}:\n  " + "\n  ".join(found), file=sys.stderr)
        return 1
    if args.command == "bake":
        with open(args.out, "w") as handle:
            handle.write(shipped(text))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
