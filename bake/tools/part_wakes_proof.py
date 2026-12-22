"""The proof of BAKE.117 without a bake: an edit of a table file (bake/shared/keyed_table.py) replayed through the release's step records
(bake/needs.py, bake/step_folders.py ran_moved()) and the store's reads indexes, printing the steps it wakes and the rooms each partial step
makes again.

    python3 -m bake.tools.part_wakes_proof [--table REL] [--rev SHA] --record data/world/manifest.json [--store P]

The file is read at the commit's parent and at the commit. Its change set is every part that moved: `*` (the section names), a section whole,
and in a section of rows `*` (the row names), `k?` and `k` of a row that came, went or changed, `k.f` of each changed value, `*.f` of each changed
column and `*.f:v` of each list value that came or went. A step whose record holds the whole file wakes whole; a step whose record holds parts
wakes when one of them moved, and a step that keeps who read each part (transform.Step PARTS) makes again only the readers its indexes list
for the moved parts it read.
"""
from __future__ import annotations

import argparse
import json
import os
import sqlite3
import subprocess
import sys

from bake.shared import keyed_table
from bake.shared.common import PROJECT
from bake.shared.data_sums import PART, parted

STEP_PARTS = {"3": ("edges", ("edge_reads", "edge_fact")), "3r": ("rooms", ("room_fact_reads",))}


def document_at(rev, rel):
    return keyed_table.document(rel, subprocess.run(["git", "-C", PROJECT, "show", "%s:%s" % (rev, rel)], capture_output=True, check=True).stdout)


def leaves(value, path=()):
    if isinstance(value, dict) and value:
        for field, inner in value.items():
            yield from leaves(inner, path + (field,))
    yield path, value


def row_selectors(section, old, new):
    """The selectors of the rows, values, columns and list values that differ between the rows `old` and `new` of a section."""
    every = keyed_table.selector_of(section, keyed_table.EACH)
    found, columns = {every}, set()
    for key in set(old) | set(new):
        if old.get(key) == new.get(key):
            continue
        row = keyed_table.selector_of(section, key)
        found.update({row, row + keyed_table.PRESENT})
        for path, value in (leaf for held in (old, new) for leaf in leaves(held.get(key, {})) if leaf[0]):
            columns.add(path)
            found.add(keyed_table.selector_of(section, key, path))
            if isinstance(value, list):
                found.update(keyed_table.selector_of(section, keyed_table.EACH, path) + keyed_table.HOLDING + keyed_table.escape(v)
                             for v in value if isinstance(v, str))
    return found | {keyed_table.selector_of(section, keyed_table.EACH, path) for path in columns}


def change_set(old, new, rel):
    """The parts of table file `rel` whose sums differ between its Documents `old` and `new`, by the sums a step's record keeps."""
    found = {keyed_table.NAMES} | {keyed_table.escape(section) for section in set(old) | set(new)}
    for section in keyed_table.TABLES[rel]:
        found |= row_selectors(section, keyed_table.whole(old[section]), keyed_table.whole(new[section]))
    return [name for name in sorted(rel + PART + selector for selector in found) if moved(old, new, name)]


def moved(old, new, name):
    """Whether part `name` differs between Documents `old` and `new`; a name of an older form always has."""
    selector = parted(name)[1]
    return not keyed_table.is_part(name) or old.sum_of(selector) != new.sum_of(selector)


def file_moved(rev, rel):
    names = subprocess.run(["git", "-C", PROJECT, "diff", "--name-only", "%s^" % rev, rev, "--", rel], capture_output=True, text=True, check=True)
    return bool(names.stdout.strip())


def step_wakes(record, old, new, rev, rel):
    """{step: (whole, moved parts it read)} of the steps of `record` (a manifest's `code`) the edit wakes."""
    out = {}
    for tag, held in sorted((record.get("code") or {}).items()):
        names = [name for name in (held.get("data") or {}) if name == rel or (parted(name) or ("",))[0] == rel]
        if rel in names and file_moved(rev, rel):
            out[tag] = (True, [])
            continue
        hit = sorted(name for name in names if name != rel and moved(old, new, name))
        if hit:
            out[tag] = (False, hit)
    return out


def readers(db, kinds, parts):
    query = ("SELECT r.name FROM label s JOIN membership m ON s.id=m.source JOIN label r ON r.id=m.reader WHERE s.kind=? AND s.name=?")
    return {key for kind in kinds for part in parts for key, in db.execute(query, (kind, part))}


def part_tokens(db, kinds, rel):
    query = "SELECT DISTINCT name FROM label WHERE kind=? AND name LIKE ?"
    return sorted({name for kind in kinds for name, in db.execute(query, (kind, rel + PART + "%"))})


def loose_of(db, name):
    row = db.execute("SELECT value FROM meta WHERE name=?", ("loose:" + name,)).fetchone()
    return None if row is None else set(json.loads(row[0]))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--table", default=keyed_table.PIECES, choices=sorted(keyed_table.TABLES))
    parser.add_argument("--rev", default="6cc0c80734")
    parser.add_argument("--record", required=True, help="the release record to replay, a manifest.json a bake wrote")
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    old, new = document_at(a.rev + "^", a.table), document_at(a.rev, a.table)
    parts = change_set(old, new, a.table)
    print("PROOF change set of %s at %s (%d parts):" % (a.table, a.rev, len(parts)))
    for part in parts:
        print("  " + part)
    with open(a.record) as handle:
        record = json.load(handle)
    woken = step_wakes(record, old, new, a.rev, a.table)
    print("PROOF steps woken by the record %s: %d of %d" % (os.path.relpath(a.record, PROJECT), len(woken), len(record.get("code") or {})))
    for tag, (whole, hit) in woken.items():
        print("  %-4s %s" % (tag, "whole: its record holds the whole file" if whole else "parts: " + ", ".join(p.partition(PART)[2] for p in hit)))
    from bake.shared.paths import bake_store
    path = a.store or bake_store()
    if not os.path.exists(path):
        print("PROOF no store at %s: rooms not counted" % path)
        return 0
    db = sqlite3.connect("file:%s?mode=ro" % path, uri=True)
    for tag, (name, kinds) in STEP_PARTS.items():
        held = part_tokens(db, kinds, a.table)
        if not held:
            print("PROOF %s (%s): the store's reads hold no part of it: rooms not known until one run records them" % (tag, name))
            continue
        loose = loose_of(db, name)
        rooms = readers(db, kinds, [part for part in held if moved(old, new, part)])
        woke = sorted(part for part in loose or () if (parted(part) or ("",))[0] == a.table and moved(old, new, part))
        whole = "whole: no loose reads kept" if loose is None else "whole: read loose " + ", ".join(woke) if woke else ""
        print("PROOF %s (%s): %s" % (tag, name, whole or "%d readers made again: %s" % (len(rooms), ", ".join(sorted(rooms)[:20]))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
