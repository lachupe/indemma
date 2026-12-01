#!/usr/bin/env python3
"""Writes data/items/faine_order.json: the rows of Faine's weapon, armour and shield lists in his own order.

FEAT.24's loot icons show the most prominent things lying in a room first, and the user's rule for prominence was
the lists' own order: "the first 5 rows of armour and weapons lists, first 5 slashing, 5 concussion weapons etc."
Faine sorts each list best first (a weapon table by relative damage, a body part's armour by its absorption, the
shields by PB), and item_stats.json keeps the items but not where they stood, so this keeps that order beside it:

    {"about": ..., "lists": {"Slashing Weapons": ["the black sword", "the great black scimitar", ...],
                             "Head": ["dragonhelm", "silver morion", ...], "Shields": [...], "Bucklers": [...]}}

Each name is the item's key in item_stats.json (MobDatabase.key_of: lower case, no article); an item listed under
two headings (a sword for one hand or two) is in both. The rows are read by import_item_stats.py's own parser of the
saved files, so the two never read them differently. misc.txt is not a ranked list and is left out.

    python3 tools/faine_order.py           # write the file
    python3 tools/faine_order.py --check   # exit 1 when the file is not what the saved lists give
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_item_stats as iis  # noqa: E402

OUTPUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "items", "faine_order.json")
RANKED = [("weapons.txt", "weapon"), ("armours.txt", "armour"), ("shields.txt", "shield")]
ABOUT = ("The rows of Faine's weapon, armour and shield lists (data/items/faine) in his own order, best first, by "
         "heading; each name is the item's key in item_stats.json. Written by tools/faine_order.py from the saved files; "
         "read by src/hud/loot_rows.gd for FEAT.24's prominence rule.")


def heading_of(item: dict) -> str:
    """The heading a parsed row stood under: a weapon's table (`type`) or an armour's body part or shields' (`slot`)."""
    return str(item.get("type") or item.get("slot") or "")


def lists(folder: str = iis.FAINE_DIR) -> dict[str, list[str]]:
    found: dict[str, list[str]] = {}
    for filename, kind in RANKED:
        path = os.path.join(folder, filename)
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8", errors="replace", newline="") as f:
            text = f.read()
        # The parser files its rows one by one, in the file's order, through add_item(); a name listed again under
        # another heading becomes a variant of the first, so the order is taken from those calls, not the result.
        rows: list[dict] = []
        original = iis.add_item
        iis.add_item = lambda items, item: (rows.append(item), original(items, item))[-1]
        try:
            iis.parse_faine_text(text, kind)
        finally:
            iis.add_item = original
        for row in rows:
            heading = heading_of(row)
            key = iis.key_of(row["name"])
            if heading and key not in found.setdefault(heading, []):
                found[heading].append(key)
    return found


def document(folder: str = iis.FAINE_DIR) -> dict:
    return {"about": ABOUT, "saved": iis.FAINE_SAVED, "lists": lists(folder)}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="exit 1 when the file is out of date")
    args = parser.parse_args()
    text = json.dumps(document(), indent=1, ensure_ascii=False) + "\n"
    if args.check:
        try:
            with open(OUTPUT, encoding="utf-8") as f:
                same = f.read() == text
        except OSError:
            same = False
        print("faine_order.json is up to date" if same else "faine_order.json is out of date: run tools/faine_order.py")
        return 0 if same else 1
    with open(OUTPUT, "w", encoding="utf-8") as f:
        f.write(text)
    print("wrote %s: %d lists" % (os.path.relpath(OUTPUT), len(document()["lists"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
