#!/usr/bin/env python3
"""Builds data/ui/skill_help.json: MUME's book values for each skill and spell, from MUME's help files.

The skills window's tooltips (src/runtime/hud/skills_window.gd; the user, 2026-10-18: "Name and then book values from the
help files") read this file. The source is a local copy of https://mume.org/help (keep/mume-help beside the checkouts: one
.txt per topic and index.tsv with topic, title, url, category, first line, file). These are MUME's static help
pages, not game output, so nothing here is MMapper's to read; the character's own current figures come from the
`prac` table (MMapper.Char.Skills).

A topic is kept when its index category names a skill or a spell, its file starts with a spell's
`Syntax : cast '...'`, or data/ui/skills.json knows its name (ride, awareness: no category in the index). Each name (lower case, as `prac` writes it) gets the title, the kind, the index category,
the header fields as the help file gives them (Type, Casting, Level, Class, Min. Mana ...; a skill's
`(Warrior Skill) [Delayed Command]` goes to the category), the first paragraph of the text, trimmed, and the url.
Topics that share a file (BOB, BREATH OF BRISKNESS) each get the entry.

    python3 tools/skill_help_build.py [--help-dir <keep>/mume-help] [--out data/ui/skill_help.json]
"""
import argparse
import csv
import json
import os
import re

import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths

FIELDS = ["Type", "Accumulative", "Duration", "Casting", "Position", "Level", "Class", "Min. Mana", "Essence"]
FIELD_RE = re.compile(r"^(%s)\s*:\s*(.*)$" % "|".join(re.escape(f) for f in FIELDS + ["Syntax"]))
SUMMARY_CHARS = 260


def summary_of(lines: list) -> str:
    """The first paragraph of prose: lines up to the first blank after some text, joined and trimmed."""
    words: list = []
    for line in lines:
        text = line.strip()
        if not text:
            if words:
                break
            continue
        if text.lower().startswith("usage:") and not words:
            continue
        if text.startswith(">") or text.lower().startswith(("example", "see also")):
            break
        words.append(text)
    out = re.sub(r"\s+", " ", " ".join(words)).strip()
    if len(out) > SUMMARY_CHARS:
        cut = out[:SUMMARY_CHARS]
        end = cut.rfind(". ")
        out = cut[: end + 1] if end > 80 else cut.rsplit(" ", 1)[0] + "…"
    return out


def read_topic(path: str) -> dict:
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.read().split("\n")
    fields: list = []
    syntax = ""
    head_kind = ""
    rest_at = 0
    i = 0
    # A skill's head: "(Warrior Skill) [Delayed" + "Command]", wrapped anywhere.
    while i < len(lines) and not lines[i].strip():
        i += 1
    if i < len(lines) and lines[i].strip().startswith("("):
        head = lines[i].strip()
        while head.count("[") > head.count("]") and i + 1 < len(lines):
            i += 1
            head += " " + lines[i].strip()
        head_kind = re.sub(r"\s+", " ", head)
        rest_at = i + 1
    else:
        for j, line in enumerate(lines):
            m = FIELD_RE.match(line.strip())
            if m:
                if m.group(1) == "Syntax":
                    syntax = m.group(2).strip()
                else:
                    fields.append([m.group(1), m.group(2).strip()])
                rest_at = j + 1
            elif line.strip() and rest_at:
                break
    return {"fields": fields, "syntax": syntax, "head": head_kind, "summary": summary_of(lines[rest_at:])}


def kind_of(category: str, syntax: str, head: str) -> str:
    text = " ".join([category, head]).lower()
    if "spell" in text or syntax.lower().startswith("cast "):
        return "spell"
    if "skill" in text:
        return "skill"
    return ""


def main() -> None:
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--help-dir", default=os.path.join(store_paths.keep(), "mume-help"))
    parser.add_argument("--out", default=os.path.join(here, "data", "ui", "skill_help.json"))
    args = parser.parse_args()
    entries: dict = {}
    # The names the slot buttons know (data/ui/skills.json): a help page with no skill or spell category ("ride",
    # "awareness") is still kept for them, with that file's kind.
    with open(os.path.join(here, "data", "ui", "skills.json"), encoding="utf-8") as f:
        known = json.load(f).get("entries", {})
    with open(os.path.join(args.help_dir, "index.tsv"), encoding="utf-8") as f:
        rows = list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))
    for row in rows:
        path = os.path.join(args.help_dir, row["file"])
        if not row["file"] or not os.path.isfile(path):
            continue
        category = row["category"].strip()
        name = row["title"].strip().lower()
        if not re.search(r"skill|spell", category, re.I) and not row["first_line"].startswith("cast '") \
                and name not in known:
            continue
        topic = read_topic(path)
        kind = kind_of(category, topic["syntax"], topic["head"]) or str(known.get(name, {}).get("kind", ""))
        if not kind:
            continue
        entry = {"title": row["title"].strip().capitalize(), "kind": kind,
                 "category": category or topic["head"].strip("()"), "fields": topic["fields"],
                 "summary": topic["summary"], "url": row["url"], "file": row["file"]}
        if topic["syntax"]:
            entry["syntax"] = topic["syntax"]
        entries[name] = entry
    out = {
        "schema": 1,
        "about": {
            "what": "MUME's book values for each skill and spell, from MUME's help files, for the skills window's tooltips (src/runtime/hud/skills_window.gd). Generated by tools/skill_help_build.py; rebuild, do not edit by hand.",
            "source": "A local copy of https://mume.org/help (index.tsv and one .txt per topic).",
            "fields": "By the help title in lower case: title, kind (skill | spell), category (the index's, e.g. 'Mage Spell (Offensive, physical) [Casting: Short]', or a skill's head), fields ([label, value] as the help file's header gives them: Type, Casting, Level, Class, Min. Mana ...), summary (the text's first paragraph, trimmed), url, file, syntax (spells).",
            "not": "The character's own figures (knowledge, the mana a cast costs him now, the casting time) are not here: they are the `prac` table's (MMapper.Char.Skills).",
        },
        "entries": dict(sorted(entries.items())),
    }
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("%d entries -> %s" % (len(entries), args.out))


if __name__ == "__main__":
    main()
