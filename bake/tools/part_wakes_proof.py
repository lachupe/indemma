"""The proof of PERF.146 without a bake: an edit of a keyed table (bake/shared/keyed_table.py) replayed through the release's step records
(bake/needs.py, bake/step_folders.py ran_moved()) and the store's reads indexes, printing the steps it wakes and the rooms each partial step
makes again.

    python3 -m bake.tools.part_wakes_proof [--rev SHA] --record data/world/manifest.json [--store P]

The table is read at the commit's parent and at the commit. Its change set is every part that moved: `*` (the row names), `k?` and `k` of a
row that came, went or changed, `k.f` of each changed value, `*.f` of each changed column and `*.f:v` of each list value that came or went.
A step whose record holds the whole file wakes whole; a step whose record holds parts wakes when one of them is in the change set, and a
step that keeps who read each part (transform.Step PARTS) makes again only the readers its indexes list for the moved parts it read.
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

TABLE = keyed_table.PIECES
STEP_PARTS = {"3": ("edges", ("edge_reads", "edge_fact")), "3r": ("rooms", ("room_fact_reads",))}


def rows_at(rev, rel=TABLE):
    text = subprocess.run(["git", "-C", PROJECT, "show", "%s:%s" % (rev, rel)], capture_output=True, text=True, check=True).stdout
    return json.loads(text)[keyed_table.TABLES[rel]]


def leaves(value, path=()):
    if isinstance(value, dict) and value:
        for field, inner in value.items():
            yield from leaves(inner, path + (field,))
    yield path, value


def change_set(old, new, rel=TABLE):
    """The parts of table `rel` whose sums differ between rows `old` and `new`, by the same _part() and _digest() a step's record keeps."""
    found = {keyed_table.NAMES}
    paths = set()
    for key in set(old) | set(new):
        if old.get(key) == new.get(key):
            continue
        found.update({keyed_table.selector_of(key) + keyed_table.PRESENT, keyed_table.selector_of(key)})
        for row in (old.get(key, {}), new.get(key, {})):
            for path, value in leaves(row):
                if path:
                    paths.add(path)
                    found.add(keyed_table.selector_of(key, path))
                    if isinstance(value, list):
                        found.update(keyed_table.EVERY + keyed_table.selector_of(path[0], path[1:]) + keyed_table.HOLDING + keyed_table.escape(str(v))
                                     for v in value if isinstance(v, str))
    found.update(keyed_table.EVERY + keyed_table.selector_of(path[0], path[1:]) for path in paths)
    return sorted("%s%s%s" % (rel, PART, s) for s in found if moved(old, new, s))


def moved(old, new, selector):
    return keyed_table._digest(keyed_table._part(old, selector)) != keyed_table._digest(keyed_table._part(new, selector))


def file_moved(rev, rel=TABLE):
    names = subprocess.run(["git", "-C", PROJECT, "diff", "--name-only", "%s^" % rev, rev, "--", rel], capture_output=True, text=True, check=True)
    return bool(names.stdout.strip())


def step_wakes(record, old, new, rev, rel=TABLE):
    """{step: (whole, moved parts it read)} of the steps of `record` (a manifest's `code`) the edit wakes."""
    out = {}
    for tag, held in sorted((record.get("code") or {}).items()):
        names = [name for name in (held.get("data") or {}) if name == rel or (parted(name) or ("",))[0] == rel]
        if rel in names and file_moved(rev, rel):
            out[tag] = (True, [])
            continue
        hit = sorted(name for name in names if name != rel and moved(old, new, parted(name)[1]))
        if hit:
            out[tag] = (False, hit)
    return out


def readers(db, kinds, parts):
    query = ("SELECT r.name FROM label s JOIN membership m ON s.id=m.source JOIN label r ON r.id=m.reader WHERE s.kind=? AND s.name=?")
    return {key for kind in kinds for part in parts for key, in db.execute(query, (kind, part))}


def part_tokens(db, kinds):
    marks = "%" + PART + "%"
    return sum(db.execute("SELECT count(*) FROM label WHERE kind=? AND name LIKE ?", (kind, marks)).fetchone()[0] for kind in kinds)


def loose_of(db, name):
    row = db.execute("SELECT value FROM meta WHERE name=?", ("loose:" + name,)).fetchone()
    return None if row is None else set(json.loads(row[0]))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--rev", default="6cc0c80734")
    parser.add_argument("--record", required=True, help="the release record to replay, a manifest.json a bake wrote")
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    old, new = rows_at(a.rev + "^"), rows_at(a.rev)
    parts = change_set(old, new)
    print("PROOF change set of %s at %s (%d parts):" % (TABLE, a.rev, len(parts)))
    for part in parts:
        print("  " + part)
    with open(a.record) as handle:
        record = json.load(handle)
    woken = step_wakes(record, old, new, a.rev)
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
        held = part_tokens(db, kinds)
        if not held:
            print("PROOF %s (%s): the store's reads hold no part (kept before PERF.146): rooms not known until one run records them" % (tag, name))
            continue
        loose = loose_of(db, name)
        rooms = readers(db, kinds, parts)
        whole = "whole: no loose reads kept" if loose is None else "whole: read loose " + ", ".join(sorted(loose & set(parts))) if loose & set(parts) else ""
        print("PROOF %s (%s): %s" % (tag, name, whole or "%d readers made again: %s" % (len(rooms), ", ".join(sorted(rooms)[:20]))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
