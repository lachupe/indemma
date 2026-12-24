from __future__ import annotations

import argparse
import hashlib
import os
import sys
import time

from bake.floor_pictures import floor_numbers, kinds, materials, picture
from bake.shared import paths, piece_runner
from bake.shared.store import Store, canon, store_path

STEP = "floor_pictures"
WORKERS_MOST = 4
SEA_BOTTOM = 7
THREAD_LIMITS = ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "NUMEXPR_NUM_THREADS", "VECLIB_MAXIMUM_THREADS")
LEAST_BORDER_AREA = 0.005
CELLS = 9
RECTS = 16


def ground_kinds(p):
    out = set()
    terrain = int(p["terrain_type"])
    if terrain < 4:
        out.add(terrain)
    elif terrain < SEA_BOTTOM:
        out.add(materials.MARSH_KIND if terrain == 5 else materials.BED_KIND)
    by_rects = p.get("rect_count", 0) > 0
    held = p.get("rect_grounds", [])[:RECTS * 4] if by_rects else p.get("cell_grounds", [])[:CELLS * 4]
    for share in held[3::4]:
        if share >= 0.5:
            kind = int(share + 0.5) - 1
            if kind not in (4, 6, 7):
                out.add(kind)
    return out


def road_styles(p):
    used = {int(x) for x, w in zip(p.get("road_styles", []), p.get("road_widths", [])) if w > 0}
    return used | {int(x) for x in p.get("road_partner_styles", []) if x >= 0}


def stamp_of(p, table, code, mesa):
    return hashlib.sha256(canon([code, mesa, table.key(ground_kinds(p), road_styles(p))])).hexdigest()


def wanted(tx):
    out = {}
    for room in tx.keys(kinds.NUMBERS):
        row = tx.get(kinds.NUMBERS, room)
        if row is None:
            continue
        for entry in (row, *row.get("others", ())):
            out.setdefault(entry["digest"], entry)
    return out


def parameters(entry):
    return floor_numbers.params_of(floor_numbers.held_of(entry))


def needs_a_picture(p, q):
    if p["terrain_type"] >= 4 or any(w > 0 for w in p.get("road_widths", [])):
        return True
    return len(q["ids"]) > 1 and bool((q["area"][1:] > LEAST_BORDER_AREA).any())


_PICTURES = None


def limit_threads():
    for name in THREAD_LIMITS:
        os.environ[name] = "1"


def pictures():
    global _PICTURES
    if _PICTURES is None:
        limit_threads()
        from bake.floor_pictures.room import Pictures
        _PICTURES = Pictures()
    return _PICTURES


def draw(task):
    digest, p, stamp = task
    drawer = pictures()
    q = drawer.slots(p)
    mesa = drawer.mesa
    if not needs_a_picture(p, q):
        return digest, picture.none_needed(mesa, stamp)
    where, shade, q, land = drawer.room(p, quality=q)
    return digest, picture.pack(where, shade, q, land, mesa, stamp)


def learn_mesa(_):
    return pictures().mesa


def mesa_version():
    found = []
    piece_runner.as_done(learn_mesa, [0], 1, lambda item, value: found.append(value), step=STEP, isolate=True)
    return found[0]


def workers_default():
    return max(1, min(WORKERS_MOST, int(paths.machine("GODOT_SLOTS", "1") or 1)))


def run(store, workers=1, say=print, limit=None):
    began = time.time()
    mesa = mesa_version()
    code = kinds.code_key(kinds.code_stamp())
    table = materials.table()
    tx = store.reader()
    entries = wanted(tx)
    held = {}
    for digest in tx.keys(kinds.PICTURE):
        raw = tx.get_bytes(kinds.PICTURE, digest)
        held[digest] = picture.unpack(raw)[0].get("stamp") if raw is not None else None
    todo, stamps, skipped = [], {}, 0
    for digest, entry in sorted(entries.items()):
        p = parameters(entry)
        if int(p["terrain_type"]) == SEA_BOTTOM:
            skipped += 1
            continue
        stamps[digest] = stamp_of(p, table, code, mesa)
        if kinds.forced() or held.get(digest) != stamps[digest]:
            todo.append((digest, p, stamps[digest]))
    if limit is not None:
        todo = todo[:limit]
    say("floor pictures: %d digests wanted, %d to draw, %d sea bottoms need none" % (len(stamps), len(todo), skipped))
    kept, saved = 0, 0
    def take(task, result):
        nonlocal kept, saved
        digest, piece = result
        with store.tx() as tx:
            old = tx.get_bytes(kinds.PICTURE, digest)
            if old is not None and picture.same_within_a_step(old, piece):
                meta = picture.unpack(piece)[0]
                piece = picture.with_stamp(old, meta["mesa"], meta["stamp"])
                kept += 1
            tx.put_bytes(kinds.PICTURE, digest, piece, STEP)
        saved += 1

    if todo:
        piece_runner.as_done(draw, todo, workers, take, step=STEP, isolate=True)
    with store.tx() as tx:
        gone = [digest for digest in tx.keys(kinds.PICTURE) if digest not in stamps]
        for digest in gone:
            tx.remove(kinds.PICTURE, digest, STEP)
        tx.set_step(STEP, code)
    say("floor pictures: %d drawn (%d kept their old bytes), %d rows gone, in %.0f s with %d workers, Mesa %s" % (
        saved, kept, len(gone), time.time() - began, workers, mesa))
    return saved


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.floor_pictures.produce",
                                     description="One small picture per room floor that has a road, a border of grounds or a shore, drawn offline (8u).")
    parser.add_argument("--store", default=None)
    parser.add_argument("--workers", type=int, default=0)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store, args.workers or workers_default())
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
