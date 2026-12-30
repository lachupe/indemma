#!/usr/bin/env python3
"""The bake's frame in the piece store: `begin` (the one ingest, the start seq), `end` (the change log since begin) and `compare` (two
bakes' files, content by content). Runs as `python3 -m bake.bake_store_driver VERB` from the project (bake/release.sh).

    begin  --map MAP --work DIR --out DIR      the bake's one ingest, its start seq
    end    --work DIR [--label L]              the change log per kind since `begin` (changes-<label>.json beside the store)
    compare A_WORK A_OUT B_WORK B_OUT          two bakes file by file; a heights.json whose heights differ within the solver's
                                               margin HOLDS
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import uuid
import zlib

from bake.far import far_levels_file as flf
from bake.shared import paths
from bake.shared.store import Store, store_path

SKIP_FILES = ("manifest.json", "verified.json", "stage1.began")
SKIP_SUFFIX = (".log", ".part", ".before", ".running")
PRIVATE = ("runs", "surface", ".store")


def _listing(work, out):
    """{"work/<rel>" or "out/<rel>": (size, mtime_ns, inode)} of every file of a bake's two folders."""
    files = {}
    for root_name, root in (("work", work), ("out", out)):
        if not root or not os.path.isdir(root):
            continue
        for folder, dirs, names in os.walk(root):
            rel_folder = os.path.relpath(folder, root)
            if rel_folder == ".":
                dirs[:] = sorted(d for d in dirs if d not in PRIVATE)
            for name in names:
                if name in SKIP_FILES or name.endswith(SKIP_SUFFIX) or name.startswith("."):
                    continue
                path = os.path.join(folder, name)
                rel = os.path.normpath(os.path.join(rel_folder, name))
                if root_name == "work" and out and os.path.realpath(path).startswith(os.path.realpath(out) + os.sep):
                    continue
                st = os.stat(path)
                files["%s/%s" % (root_name, rel)] = (st.st_size, st.st_mtime_ns, st.st_ino)
    return files


def _path(rel, work, out):
    root, _, rest = rel.partition("/")
    return os.path.join(work if root == "work" else out, rest)


def _store():
    return Store(store_path())


def _side(name):
    return os.path.join(os.path.dirname(os.path.abspath(store_path())), name)


def content(name, data):
    """What equality of a file is judged on: a .gz's decompressed bytes, else the bytes."""
    if name.endswith(".gz"):
        try:
            return zlib.decompress(data, 31)
        except zlib.error:
            return data
    return data


def first_difference(name, a, b):
    ra, rb = content(name, a), content(name, b)
    at = next((i for i, (x, y) in enumerate(zip(ra, rb)) if x != y), min(len(ra), len(rb)))
    return "byte %d of %d/%d" % (at, len(ra), len(rb))


def recipe_writer(by):
    """Whether a piece's writer is a step of the recipe: the ingest or a store name with a row in the step manifest
    (manifest.code_row(): planes.land.join.banks is planes, land.land.trial-a is land)."""
    from bake.inputs import ingest
    from bake.shared import manifest
    if by == ingest.BY:
        return True
    try:
        manifest.code_row(by)
    except manifest.UnknownStep:
        return False
    return True


def begin(map_path, work, out, readings=None):
    from bake.inputs import ingest
    from bake import step_folders
    fresh = not os.path.isfile(step_folders.begin_record(work))
    store = _store()
    try:
        with store.tx() as tx:
            tx.db.execute("INSERT OR IGNORE INTO meta VALUES ('store_id', ?)", (uuid.uuid4().hex,))
            meta = dict(tx.db.execute("SELECT name, value FROM meta WHERE name IN ('store_id','last_good')"))
            dropped = tx.drop_orphan_kinds(recipe_writer)
            ingest.ingest(tx, map_path, readings)
            tx.db.execute("INSERT OR REPLACE INTO meta VALUES ('bake_begin', ?)", (tx.seq,))
            seq = tx.seq
    finally:
        store.close()
    if fresh and meta.get("last_good"):
        step_folders.inherit(work, meta["last_good"], meta["store_id"])
    os.makedirs(os.path.join(work, ".store"), exist_ok=True)
    paths.write_json(step_folders.begin_record(work), {"seq": seq, "map": map_path, "out": out, "store": meta["store_id"]})
    print("store: bake begins at seq %d (%s)" % (seq, store_path()))
    if dropped:
        print("store: dropped %d kinds no recipe step writes: %s" % (len(dropped), ", ".join(dropped)))
    return 0


def end(work, label=None):
    with open(os.path.join(work, ".store", "begin.json")) as f:
        seq = json.load(f)["seq"]
    store = Store(store_path(), create=False)
    try:
        rows = store.db.execute("SELECT kind, by, old_hash IS NULL, new_hash IS NULL, COUNT(*) FROM journal WHERE seq>=? "
                                "GROUP BY kind, by, old_hash IS NULL, new_hash IS NULL", (seq,)).fetchall()
        live = store.reader().live_counts(row[0] for row in rows)
        late_ingest = store.db.execute("SELECT COUNT(*) FROM journal WHERE seq>? AND by='ingest'", (seq,)).fetchone()[0]
    finally:
        store.close()
    log = {}
    for kind, by, added, removed, n in rows:
        e = log.setdefault(kind, {"by": by, "added": 0, "changed": 0, "removed": 0, "pieces": live.get(kind, 0)})
        e["added" if added else "removed" if removed else "changed"] += n
    report = {"begin_seq": seq, "late_ingest_changes": late_ingest, "kinds": log}
    path = _side("changes-%s.json" % (label or os.path.basename(os.path.normpath(work))))
    with open(path, "w") as f:
        json.dump(report, f, indent=1, sort_keys=True)
    print("store: change log since seq %d -> %s" % (seq, path))
    if late_ingest:
        print("store: WARNING an input changed during the bake: %d ingest changes after its start (F3)" % late_ingest)
    for kind, e in sorted(log.items(), key=lambda kv: (kv[1]["by"], kv[0])):
        print("  %-60s %-12s +%d ~%d -%d of %d" % (kind, e["by"], e["added"], e["changed"], e["removed"], e["pieces"]))
    return 0


HEIGHT_FIELDS = ("floor", "level")


def heights_hold(rel, da, db):
    """(holds, line) of two heights.json: every field but the rooms' solved heights (HEIGHT_FIELDS) equal, and those holding by
    bake/shared/solver.py same_holding() (the user: "same holding given threshold and deviations margin": no room's height differs by more than
    DEVIATION_MARGIN, the same rooms). None for a file this rule does not judge."""
    if os.path.basename(rel) != "heights.json":
        return None
    from bake.shared import solver
    try:
        a, b = json.loads(da), json.loads(db)
    except ValueError:
        return None
    ra, rb = a.get("rooms") or {}, b.get("rooms") or {}
    if ra.keys() != rb.keys():
        return False, "rooms differ: %d only in A, %d only in B" % (len(ra.keys() - rb.keys()), len(rb.keys() - ra.keys()))
    worst = (True, "")
    for field in HEIGHT_FIELDS:
        va = {k: float(r[field]) for k, r in ra.items() if isinstance(r.get(field), (int, float))}
        vb = {k: float(r[field]) for k, r in rb.items() if isinstance(r.get(field), (int, float))}
        holds, drift = solver.same_holding(va, vb)
        line = "%s: %d of %d rooms differ, max %.6f, %d at the threshold, %d over the margin %.6f%s" % (
            field, drift["differ"], drift["rooms"], drift["max"], drift["at_threshold"], drift["over_margin"], drift["margin"],
            ("; worst " + ", ".join("%s %.4f" % kv for kv in drift["worst"][:4])) if drift["differ"] else "")
        worst = (worst[0] and holds, (worst[1] + "; " if worst[1] else "") + line)
    for doc in (a, b):
        for r in (doc.get("rooms") or {}).values():
            for field in HEIGHT_FIELDS:
                r.pop(field, None)
    if a != b:
        return False, "fields other than the heights differ; " + worst[1]
    return worst


def steady_manifest(da, db):
    try:
        return flf.without_drawn(json.loads(da)) == flf.without_drawn(json.loads(db))
    except ValueError:
        return False


def compare(a_work, a_out, b_work, b_out, exclude=()):
    """Proof 1: the files of two bakes (work + out), in bake order of the steps that own them; content (a .gz decompressed). A heights.json
    whose rooms' heights differ but hold (heights_hold(): threshold and margin) is HOLDS, not a difference."""
    a, b = _listing(a_work, a_out), _listing(b_work, b_out)
    differ = 0
    drawn = None
    for rel in sorted(set(a) | set(b)):
        if rel in exclude:
            print("EXCLUDED %s" % rel)
            continue
        if rel not in a or rel not in b:
            print("MISSING  %s (only in %s)" % (rel, "A" if rel in a else "B"))
            differ += 1
            continue
        with open(_path(rel, a_work, a_out), "rb") as f:
            da = f.read()
        with open(_path(rel, b_work, b_out), "rb") as f:
            db = f.read()
        if content(rel, da) == content(rel, db):
            print("EQUAL    %s%s" % (rel, "" if da == db else " (container differs)"))
            continue
        if flf.is_drawn(rel):
            if drawn is None:
                drawn = flf.hold(os.path.dirname(_path(rel, a_work, a_out)), os.path.dirname(_path(rel, b_work, b_out)))
            if drawn[0]:
                print("HOLDS    %s: %s" % (rel, drawn[1]))
                continue
        if os.path.basename(rel) == "manifest.json" and steady_manifest(da, db):
            print("HOLDS    %s: equal but for the drawn far files' sums" % rel)
            continue
        held = heights_hold(rel, content(rel, da), content(rel, db))
        if held is not None and held[0]:
            print("HOLDS    %s: %s" % (rel, held[1]))
            continue
        differ += 1
        print("DIFFERS  %s: %s%s" % (rel, first_difference(rel, da, db), "" if held is None else " (" + held[1] + ")"))
    print("compare: %d files differ" % differ)
    return 1 if differ else 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    b = sub.add_parser("begin")
    for name in ("map", "work", "out", "readings"):
        b.add_argument("--" + name)
    e = sub.add_parser("end")
    e.add_argument("--work")
    e.add_argument("--label")
    c = sub.add_parser("compare")
    c.add_argument("dirs", nargs=4)
    c.add_argument("--exclude", action="append", default=[])
    a = parser.parse_args(argv)
    if a.what == "begin":
        return begin(a.map, a.work, a.out, a.readings)
    if a.what == "end":
        return end(a.work, a.label)
    return compare(*a.dirs, exclude=set(a.exclude))


if __name__ == "__main__":
    sys.exit(main())
