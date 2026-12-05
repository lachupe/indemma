#!/usr/bin/env python3
"""Every bake step's output in the piece store (FEAT.517, Fable's concept review, Wave 0/1): the wrapper around the old writers.
Runs as `python3 -m bake.bake_store_driver VERB` from the project (bake/release.sh), never as a script.

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." Each wrapped step of bake/release.sh runs as today; after it, every file it wrote (a stat listing taken before and
after: new or rewritten files) is split into pieces (bake/file_pieces.py) of the step's OWN kinds `<step>:<work|out>/<path>` (one owner
a kind: bake/store.py's guard), put read-on-write in ONE transaction, and the export from the pieces is checked against the file (check only: the file is
never written again; the next step reads the writer's bytes, which equal the pieces'). A file whose export is not its writer's bytes
goes on the debug list (`debug.jsonl` beside the store). The journal since `begin` is the change log (`end`).

    begin  --map MAP --work DIR --out DIR      the bake's one ingest (F3: inputs frozen at the start; a later step's own ingest that
                                               still changes a piece is reported by `end`), the bake's start seq
    before --title T --work DIR --out DIR      the stat listing before a step; exit 10 = skip it (STEP_SKIP: the step's input kinds did
                                               not change since its cursor, its code key is equal, its files are back from the pieces)
    after  --title T --work DIR --out DIR      split, put, export the step's files
    end    --work DIR [--label L]              the change log per kind since `begin` (changes-<label>.json beside the store)
    replay --from-store S --work W --out O     Proof 1: the bake's kept files into a fresh store (MUME_BAKE_STORE) == S's pieces
    roundtrip PATH...                          Proof 0: join(split(f)) == f for every file (folders: their files)
    compare A_WORK A_OUT B_WORK B_OUT          Proof 1: two bakes file by file, in bake order; the files that differ (heights.json:
                                               HOLDS when its heights differ within threshold + margin, bake/solver.py)

Not wrapped: the edge step (a transformer of its own, FEAT.516: its edge kinds own work/edges.json.gz); (Fable F11) found pass 1, the manifest written again, the verify, the store push. The step folders that are a step's private
scratch (runs/ snapshots, surface/ resume state, planes and surface tile keeps) are not pieces: hidden channels, listed in PRIVATE.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time

from bake import file_pieces
from bake.store import Store, canon, store_path

# release.sh step titles (prefix) -> the step's name, the owner of its kinds; None: not wrapped (a file tool, F11)
STEPS = (
    ("found pass 1", None),
    ("reading facts", "facts"),
    ("people", "people"),
    ("bake facts", "bake_facts"),
    ("edges", None),            # the edge step is a transformer (bake/transform_edges.py, FEAT.516): its kinds own edges.json.gz
    ("land bake", "land"),
    ("ledge courses", "ledges"),
    ("the cave shell's rooms", "shell_rooms"),
    ("way records", "ways"),
    ("world bake", "world"),
    ("found land", "found_land"),
    ("manifest again", None),
    ("verify", None),
    ("store push", None),
)
BAKE_ORDER = [name for _, name in STEPS if name]
# a step's private scratch, not pieces (hidden channels between steps, Fable F1/F4/F6): named so that the list is visible
PRIVATE = {"runs": "world_bake snapshots (stage 2 starts from stage 1's: a hidden channel)",
           "surface": "--surface-resume state (stage 1 -> stage 2: a hidden channel)",
           "planes1": "planes tile keep (a cache)", "planes2": "planes tile keep (a cache)", "tiles": "surface tile keep (a cache)",
           ".store": "this driver's listings"}
# Step skip (FEAT.517, worker D; the user: "Transformers shall be allowed to read inputs they need and write outputs they deem as changed"):
# a wrapped step that lists here is not run when none of its input KINDS changed since its cursor (bake/dirty.py) and its key (the code it
# runs, the data files it reads that are no piece) is equal; its files come back from the pieces. Only a step whose every input is a piece
# kind, a data file named here or its code may list: a step that keeps private scratch (runs/, surface/: PRIVATE) or reads a file no
# piece holds (the Godot steps read the map, the overlays and the land as files) must not, or it would skip on a change it cannot see.
# kinds: the pieces it reads; code: modules whose code key it runs under; data: files under the project that are no piece.
STEP_SKIP = {
    # bake/way_records.py shell_members(): the edge table's edges (their order piece too) and frames, the map's room names and
    # descriptions (`room`), the shell's pilot and waves tables, and the found layer's masonry answers (a file: found.json)
    "shell_rooms": {"kinds": ("edge", "edge_table", "frame", "room"), "code": ("bake.way_records",),
                    "data": ("data/overlays/found.json", "data/cave_shell_waves.json", "data/cave_shell_pilot.json")},
}
SKIP_EXIT = 10
SKIP_FILES = ("manifest.json", "verified.json", "stage1.began")
SKIP_SUFFIX = (".log", ".part", ".before", ".running")


def step_of(title):
    for prefix, name in STEPS:
        if title.startswith(prefix):
            return name
    raise SystemExit("bake_store_driver: no step for the title %r (STEPS)" % title)


def _listing(work, out):
    """{"work/<rel>" or "out/<rel>": (size, mtime_ns, inode)} of every file a step may write."""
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


def _listing_file(work, title):
    return os.path.join(work, ".store", "before-%s.json" % step_of(title))


def step_key(step):
    """The key a skippable step runs under: its code key and the bytes of its data files (a changed one runs the step again)."""
    import hashlib
    from bake import manifest
    from bake.common import PROJECT
    spec = STEP_SKIP[step]
    digest = hashlib.sha256(manifest.code_key(*spec["code"]).encode())
    for rel in spec["data"]:
        with open(os.path.join(PROJECT, rel), "rb") as f:
            digest.update(b"\0" + rel.encode() + b"\0" + f.read())
    return digest.hexdigest()


def _store():
    return Store(store_path())


def _side(name):
    return os.path.join(os.path.dirname(os.path.abspath(store_path())), name)


def _debug(entry):
    with open(_side("debug.jsonl"), "a") as f:
        f.write(json.dumps(entry, sort_keys=True) + "\n")
    print("store: DEBUG %s: %s" % (entry["file"], entry["why"]))


# ------------------------------------------------------------------------------------------------------------------------- commands
def begin(map_path, work, out, readings=None):
    from bake import ingest
    store = _store()
    try:
        with store.tx() as tx:
            ingest.ingest(tx, map_path, readings)
            tx.db.execute("INSERT OR REPLACE INTO meta VALUES ('bake_begin', ?)", (tx.seq,))
            seq = tx.seq
    finally:
        store.close()
    os.makedirs(os.path.join(work, ".store"), exist_ok=True)
    with open(os.path.join(work, ".store", "begin.json"), "w") as f:
        json.dump({"seq": seq, "map": map_path, "out": out}, f)
    print("store: bake begins at seq %d (%s)" % (seq, store_path()))
    return 0


def restore(step, work, out, say=print):
    """The files the step made last time, from its pieces (written only where missing or different). False where a file or its pieces are
    not there or the last run's export differed from its writer (`files:<step>` in the store's meta names the good ones)."""
    store = _store()
    try:
        row = store.db.execute("SELECT value FROM meta WHERE name=?", ("files:" + step,)).fetchone()
        if row is None:
            return False
        with store.tx() as tx:
            made = {}
            for rel in json.loads(row[0]):
                stored = tx.all_bytes("%s:%s" % (step, rel))
                if file_pieces.HEAD not in stored:
                    return False
                head = json.loads(stored.pop(file_pieces.HEAD))
                made[rel] = file_pieces.join(head, stored)
    finally:
        store.close()
    for rel, data in made.items():
        path = _path(rel, work, out)
        if os.path.exists(path):
            with open(path, "rb") as f:
                if f.read() == data:
                    continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path + ".store-export", "wb") as f:
            f.write(data)
        os.replace(path + ".store-export", path)
    say("store: %s: skipped, %d files back from the pieces" % (step, len(made)))
    return True


def before(title, work, out):
    step = step_of(title)
    if step is None:
        return 0
    os.makedirs(os.path.join(work, ".store"), exist_ok=True)
    with open(_listing_file(work, title), "w") as f:
        json.dump(_listing(work, out), f)
    if step in STEP_SKIP:
        from bake.dirty import Dirty
        store = _store()
        try:
            d = Dirty(step, STEP_SKIP[step]["kinds"], store, step_key(step))
            with open(os.path.join(work, ".store", "cursor-%s.json" % step), "w") as f:
                json.dump({"seen": d.read_seq, "code": d.code}, f)
            skip = d.skip
        finally:
            store.close()
        if skip and restore(step, work, out):
            return SKIP_EXIT
    return 0


def wrap(step, files, work, out, say=print, cursor=None):
    """Split, put and export `files` (["work/<rel>", ...]) of `step` in one transaction; `gone` files' kinds emptied. Returns counts."""
    t0 = time.time()
    store = _store()
    counts = {"files": 0, "pieces": 0, "changed": 0, "removed": 0, "debug": 0}
    exports = {}
    files_made = []
    try:
        with store.tx() as tx:
            for rel in sorted(files):
                kind = "%s:%s" % (step, rel)
                path = _path(rel, work, out)
                if not os.path.exists(path):
                    for key in tx.keys(kind):
                        tx.remove(kind, key, step)
                    continue
                with open(path, "rb") as f:
                    data = f.read()
                fmt, pieces = file_pieces.split(rel, data)
                pieces[file_pieces.HEAD] = canon(fmt)
                before = dict(tx.puts)
                for key in sorted(pieces):
                    tx.put_bytes(kind, key, pieces[key], step)
                for key in tx.keys(kind):
                    if key not in pieces:
                        tx.remove(kind, key, step)
                counts["files"] += 1
                files_made.append(rel)
                counts["pieces"] += len(pieces)
                counts["changed"] += tx.puts["changed"] - before["changed"]
                counts["removed"] += tx.puts["removed"] - before["removed"]
                stored = tx.all_bytes(kind)
                head = json.loads(stored.pop(file_pieces.HEAD))
                exports[rel] = (path, data, head, stored)
            counts["twice"] = tx.twice
            if cursor:      # a skippable step: its cursor is the seq `before` read, its code key what it ran under (bake/dirty.py)
                tx.db.execute("INSERT OR REPLACE INTO step VALUES (?,?,?)", (step, cursor["code"], cursor["seen"]))
                tx.db.execute("INSERT OR REPLACE INTO meta VALUES (?,?)", ("files:" + step, json.dumps(sorted(files_made))))
        for rel, (path, data, head, stored) in exports.items():
            try:
                made = file_pieces.join(head, stored)
            except Exception as why:  # noqa: BLE001  (a join fault is a debug line, never a stopped bake)
                made, fault = None, "join failed: %r" % why
            else:
                fault = None
            if made is not None and made != data:
                if file_pieces.content(rel, made) == file_pieces.content(rel, data):
                    say("store: NOTE %s: the container differs, the content is equal" % rel)
                else:
                    fault = "export differs: " + file_pieces.first_difference(rel, data, made)
            if fault:
                counts["debug"] += 1
                _debug({"file": rel, "step": step, "why": fault})
            # check only (Fable 12-05 progress review, 3.3): an export equal to the writer's bytes is not written again; the file stays
        if cursor and (counts["debug"] or not files_made):
            with store.tx() as tx:      # the pieces do not reproduce a file of this step (or it made none): never skip it on the pieces
                tx.db.execute("DELETE FROM step WHERE name=?", (step,))
                tx.db.execute("DELETE FROM meta WHERE name=?", ("files:" + step,))
    finally:
        store.close()
    say("store: %s: %d files, %d pieces, %d changed, %d removed, %d written twice, %d on the debug list (%.1fs)" % (
        step, counts["files"], counts["pieces"], counts["changed"], counts["removed"], counts.get("twice", 0), counts["debug"],
        time.time() - t0))
    return counts


def after(title, work, out):
    step = step_of(title)
    if step is None:
        return 0
    with open(_listing_file(work, title)) as f:
        old = {k: tuple(v) for k, v in json.load(f).items()}
    new = _listing(work, out)
    files = [rel for rel, st in new.items() if old.get(rel) != st] + [rel for rel in old if rel not in new]
    cursor = None
    if step in STEP_SKIP:
        try:
            with open(os.path.join(work, ".store", "cursor-%s.json" % step)) as f:
                cursor = json.load(f)
        except OSError:
            cursor = None
    wrap(step, files, work, out, cursor=cursor)
    return 0


def end(work, label=None):
    with open(os.path.join(work, ".store", "begin.json")) as f:
        seq = json.load(f)["seq"]
    store = _store()
    try:
        rows = store.db.execute("SELECT kind, by, old_hash IS NULL, new_hash IS NULL, COUNT(*) FROM journal WHERE seq>=? "
                                "GROUP BY kind, by, old_hash IS NULL, new_hash IS NULL", (seq,)).fetchall()
        live = dict(store.db.execute("SELECT kind, COUNT(*) FROM piece WHERE hash IS NOT NULL GROUP BY kind"))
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
    for kind, e in sorted(log.items(), key=lambda kv: (BAKE_ORDER.index(kv[1]["by"]) if kv[1]["by"] in BAKE_ORDER else -1, kv[0])):
        print("  %-60s %-12s +%d ~%d -%d of %d" % (kind, e["by"], e["added"], e["changed"], e["removed"], e["pieces"]))
    return 0


def replay(from_store, work, out):
    """Proof 1 (Fable 12-05, 3.2): the wrapped files of a bake (work, out) put again into the store store_path() (a fresh one); its
    wrapper pieces must equal `from_store`'s, the store that bake ran on. Prints the kinds that differ."""
    import sqlite3
    a = sqlite3.connect(from_store)
    wrapped = sorted(set(a.execute("SELECT DISTINCT kind, by FROM piece WHERE instr(kind, ':') > 0 AND by IN (%s)" % ",".join("?" * len(BAKE_ORDER)),
                                   BAKE_ORDER)))
    by_step = {}
    for kind, by in wrapped:
        by_step.setdefault(by, []).append(kind.split(":", 1)[1])
    for step in BAKE_ORDER:
        if step in by_step:
            wrap(step, by_step[step], work, out)
    b = sqlite3.connect(store_path())

    def live(db):
        return {(k, key): h for k, key, h in db.execute("SELECT kind, key, hash FROM piece WHERE hash IS NOT NULL AND instr(kind, ':') > 0")}
    pa, pb = live(a), live(b)
    differ = {}
    for pk in set(pa) | set(pb):
        if pa.get(pk) != pb.get(pk):
            differ[pk[0]] = differ.get(pk[0], 0) + 1
    for kind, n in sorted(differ.items()):
        print("DIFFERS  %s: %d pieces" % (kind, n))
    print("replay: %d of %d wrapper kinds differ (%d pieces in the bake's store, %d replayed)" % (
        len(differ), len({k for k, _ in pa}), len(pa), len(pb)))
    return 1 if differ else 0


def _files(paths):
    for p in paths:
        if os.path.isdir(p):
            for folder, dirs, names in os.walk(p):
                dirs[:] = sorted(d for d in dirs if d not in PRIVATE)
                for name in sorted(names):
                    yield os.path.join(folder, name)
        else:
            yield p


def roundtrip(paths):
    """Proof 0: join(split(f)) == f for every file; prints one line a file and the faults."""
    bad = 0
    for path in _files(paths):
        with open(path, "rb") as f:
            data = f.read()
        t0 = time.time()
        fmt, pieces = file_pieces.split(path, data)
        pieces[file_pieces.HEAD] = canon(fmt)
        head = json.loads(pieces.pop(file_pieces.HEAD))
        made = file_pieces.join(head, pieces)
        same = made == data
        content = same or file_pieces.content(path, made) == file_pieces.content(path, data)
        verdict = "EQUAL" if same else "CONTENT EQUAL (container differs)" if content else "DIFFERS"
        bad += not content
        why = json.loads(pieces[file_pieces.piece_formats.FORMAT]).get("why", "")
        print("%-9s %-70s %10d bytes %7d pieces %-8s %s (%.1fs)" % (
            verdict.split()[0], path, len(data), len(pieces), head["format"], why, time.time() - t0))
    print("roundtrip: %d files differ" % bad)
    return 1 if bad else 0


HEIGHT_FIELDS = ("floor", "level")     # the solved heights of a room in heights.json (ADR 0260: on the 1/1024 grid)


def heights_hold(rel, da, db):
    """(holds, line) of two heights.json: every field but the rooms' solved heights (HEIGHT_FIELDS) equal, and those holding by
    bake/solver.py same_holding() (the user: "same holding given threshold and deviations margin": no room's height differs by more than
    DEVIATION_MARGIN, the same rooms). None for a file this rule does not judge."""
    if os.path.basename(rel) != "heights.json":
        return None
    from bake import solver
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


def compare(a_work, a_out, b_work, b_out, exclude=()):
    """Proof 1: the files of two bakes (work + out), in bake order of the steps that own them; content (a .gz decompressed). A heights.json
    whose rooms' heights differ but hold (heights_hold(): threshold and margin) is HOLDS, not a difference."""
    a, b = _listing(a_work, a_out), _listing(b_work, b_out)
    differ = 0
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
        if file_pieces.content(rel, da) == file_pieces.content(rel, db):
            print("EQUAL    %s%s" % (rel, "" if da == db else " (container differs)"))
            continue
        held = heights_hold(rel, file_pieces.content(rel, da), file_pieces.content(rel, db))
        if held is not None and held[0]:
            print("HOLDS    %s: %s" % (rel, held[1]))
            continue
        differ += 1
        print("DIFFERS  %s: %s%s" % (rel, file_pieces.first_difference(rel, da, db), "" if held is None else " (" + held[1] + ")"))
    print("compare: %d files differ" % differ)
    return 1 if differ else 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    b = sub.add_parser("begin")
    for name in ("map", "work", "out", "readings"):
        b.add_argument("--" + name)
    for verb in ("before", "after"):
        s = sub.add_parser(verb)
        for name in ("title", "work", "out"):
            s.add_argument("--" + name)
    e = sub.add_parser("end")
    e.add_argument("--work")
    e.add_argument("--label")
    r = sub.add_parser("roundtrip")
    r.add_argument("paths", nargs="+")
    p = sub.add_parser("replay")
    for name in ("from-store", "work", "out"):
        p.add_argument("--" + name)
    c = sub.add_parser("compare")
    c.add_argument("dirs", nargs=4)
    c.add_argument("--exclude", action="append", default=[])
    a = parser.parse_args(argv)
    if a.what == "begin":
        return begin(a.map, a.work, a.out, a.readings)
    if a.what == "before":
        return before(a.title, a.work, a.out)
    if a.what == "after":
        return after(a.title, a.work, a.out)
    if a.what == "end":
        return end(a.work, a.label)
    if a.what == "replay":
        return replay(a.from_store, a.work, a.out)
    if a.what == "roundtrip":
        return roundtrip(a.paths)
    return compare(*a.dirs, exclude=set(a.exclude))


if __name__ == "__main__":
    sys.exit(main())