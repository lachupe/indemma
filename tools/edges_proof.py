#!/usr/bin/env python3
"""The real-map proof of the edge step on the piece store (FEAT.516, ADR 0257; per change FEAT.517 C). Not a unit test: Godot runs of
the map (one at a time, through the slot) and real data. Prints PROOF lines; exit 1 on any difference.

    python3 tools/edges_proof.py [--work=DIR] [--proofs=2,3] [--reuse] [--map=MAP]

The base: the step into an empty store (the producer on the whole map). For each edit, three tables of the edited map:
  the whole emit   the producer on the whole map (Godot), its own encoding;
  cold             the step into an empty store from that emit (no second Godot: the step's prepare() cache);
  incremental      the step on a copy of the base store: its dirty rooms, the producer with --only (Godot), the pieces joined.
incremental == cold == the whole emit, byte for byte on the JSON; the woken and decided rooms and the journal are reported, never asserted.
2. moved room: room 11998 one cell north (coord y + 1).
3. words edit: the first door whose growth comes from its room's words; that sentence removed from the room's description. The whole emit
   must differ from the base's in that door (else the next door, two tries).
4. run orders: people, facts, edges in three orders on the moved map from one base store: the same three exports (the --only emit of the
   first order is reused by the others when they wake the same rooms).
5. incremental: three real edits on one copy of the seed (room 11998 one cell north, an exit added toward an occupied cell beside a room,
   a door made hidden): incremental (--only) == cold == the whole emit of the edited seed.
`--reuse` takes WORK's emits of an earlier run (the cache files emit-*.json.gz with their views) instead of starting Godot again.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
from bake import edge_pieces, paths, transform, transform_edges, transform_people  # noqa: E402
from bake.store import Store  # noqa: E402

MOVED = "11998"
failures = []


def say(line):
    print(line, flush=True)


def proof(name, ok, detail=""):
    say("PROOF %s: %s%s" % (name, "EQUAL" if ok else "DIFFERENT", (" (%s)" % detail) if detail else ""))
    if not ok:
        failures.append(name)


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


def copy_store(src, dst):
    for suffix in ("", "-wal", "-shm"):
        if os.path.exists(dst + suffix):
            os.remove(dst + suffix)
        if os.path.exists(src + suffix):
            shutil.copy(src + suffix, dst + suffix)


def step(T, store_path, map_path, out):
    store = Store(store_path)
    try:
        return transform.run(T, store, map_path, out, say=lambda line: None)
    finally:
        store.close()


def cache_of(folder, reuse):
    """The step's emit cache in `folder` (transform_edges.prepare()): with --reuse, the whole emit kept there from an earlier run."""
    os.makedirs(folder, exist_ok=True)
    cache = {}
    whole = (os.path.join(folder, "emit-whole.json.gz"), os.path.join(folder, "emit-whole.view.json"))
    if reuse and all(os.path.isfile(p) for p in whole):
        cache[None] = whole
    return {"emits": cache, "emit_dir": folder}


def stairs_of(out):
    return out[:-len(".json.gz")] + "." + transform_edges.STAIRS


def edges_run(store_path, map_path, out, options, label):
    options = dict(options, front_stairs=stairs_of(out))
    store = Store(store_path)
    t0 = time.time()
    try:
        counts = transform_edges.run_step(store, map_path, out, options=options, say=lambda line: say("  " + line))
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
        moved = store.db.execute("SELECT kind, key, new_hash IS NULL FROM journal WHERE seq=? AND by='edges' ORDER BY kind, key",
                                 (seq,)).fetchall()
    finally:
        store.close()
    say("  %s: %s (%.0f s)" % (label, json.dumps(counts, sort_keys=True), time.time() - t0))
    return counts, moved


def whole_emit(work, name, map_path, reuse):
    """The edited map's whole emit (Godot unless --reuse finds it) and the cold run from it: (emit path, cold export)."""
    folder = os.path.join(work, name)
    options = cache_of(folder, reuse)
    cold = os.path.join(work, "cold-%s.json.gz" % name)
    copy_store(os.path.join(work, "none"), os.path.join(work, "cold-%s.sqlite" % name))
    edges_run(os.path.join(work, "cold-%s.sqlite" % name), map_path, cold, options, "cold " + name)
    return options["emits"][None][0], cold


def incremental(work, name, map_path, cold_store):
    inc_store = os.path.join(work, "inc-%s.sqlite" % name)
    copy_store(cold_store, inc_store)
    out = os.path.join(work, "inc-%s.json.gz" % name)
    counts, moved = edges_run(inc_store, map_path, out, cache_of(os.path.join(work, name + "-inc"), False), "incremental " + name)
    return out, moved


def compare(name, a, b, what):
    """Equal on the decompressed bytes (the proof); the .gz compared and reported (D9: a container difference alone is a NOTE)."""
    da, db = edge_pieces.ungz(read(a)), edge_pieces.ungz(read(b))
    proof(name, da == db, "%s, %d bytes" % (what, len(da)))
    if os.path.exists(stairs_of(a)) and os.path.exists(stairs_of(b)):
        proof(name + " (front stairs)", read(stairs_of(a)) == read(stairs_of(b)), "%d bytes" % len(read(stairs_of(a))))
    if da == db and read(a) != read(b):
        say("NOTE %s: the .gz bytes differ, the JSON is equal (D9: the zlib build)" % name)


def report(moved, limit=40):
    say("  journal: %d pieces changed (%d removed)" % (len(moved), sum(1 for m in moved if m[2])))
    for kind, key, gone in moved[:limit]:
        say("    %s %s%s" % (kind, key, " (removed)" if gone else ""))


def edited_map(src, dst, edit):
    from bake import map_seed
    seed = map_seed.read(src)
    if not edit(seed):
        raise SystemExit("edges_proof: the edit changed nothing in %s" % src)
    map_seed.write(dst, seed)
    return dst


def _set(room, tag, fn):
    for n, (t, v) in enumerate(room.items):
        if t == tag:
            new = fn(v)
            room.items[n] = (t, new)
            return new != v
    return False


def move_north(seed):
    room = seed.by_id()[int(MOVED)]
    return _set(room, "coord", lambda c: "%s %d %s" % (c.split(" ")[0], int(c.split(" ")[1]) + 1, c.split(" ")[2]))


def compass_steps():
    return {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def add_exit(seed):
    """The first room (by id) with one room on the cell beside it toward a compass side it has no exit to: an exit there, to that room."""
    from bake import map_seed
    rooms = seed.by_id()
    at = {}
    for i, room in rooms.items():
        at.setdefault(tuple(int(v) for v in room.first("coord").split(" ")), []).append(i)
    for i in sorted(rooms):
        room = rooms[i]
        x, y, z = (int(v) for v in room.first("coord").split(" "))
        have = {e.dir for e in room.exits}
        for d, (dx, dy) in sorted(compass_steps().items()):
            there = at.get((x + dx, y + dy, z)) or []
            if d not in have and len(there) == 1 and str(i) != MOVED and str(there[0]) != MOVED:
                room.items.append(("exit", map_seed.Exit(d, [("to", str(there[0]))])))
                say("  exit added: %d %s to %d" % (i, d, there[0]))
                return True
    return False


def hide_door(seed):
    """The first door (by room id) that is not hidden: made hidden."""
    rooms = seed.by_id()
    for i in sorted(rooms):
        for e in rooms[i].exits:
            if "DOOR" in e.flags and "HIDDEN" not in e.door_flags and str(i) != MOVED:
                e.items.append(("doorflag", "HIDDEN"))
                say("  door hidden: %d %s" % (i, e.dir))
                return True
    return False


def three_edits(seed):
    return move_north(seed) and add_exit(seed) and hide_door(seed)


def word_doors(table):
    """(face, room, sentence) of the doors whose growth was read from their room's words, in the table's order."""
    for face, door in sorted(table["doors"].items(), key=lambda kv: kv[0]):
        growth = door.get("growth") or {}
        found = re.match(r'(\d+)\'s words "(.+)"$', str(growth.get("evidence", "")))
        if growth.get("origin") == "words" and found:
            yield face, found.group(1), found.group(2)


def drop_sentence(room, sentence):
    def edit(seed):
        return _set(seed.by_id()[int(room)], "description", lambda text: text.replace(sentence, "", 1))
    return edit


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--work", default=os.path.join(paths.storage(), "bake-model", "edges-proof"))
    parser.add_argument("--proofs", default="2,3")
    parser.add_argument("--reuse", action="store_true")
    parser.add_argument("--map", default=None)
    a = parser.parse_args(argv)
    wanted = set(a.proofs.split(","))
    work = a.work
    os.makedirs(work, exist_ok=True)
    base_map = a.map or paths.map_path()
    cold_store = os.path.join(work, "cold.sqlite")

    # the base: the step into an empty store, the producer on the whole map (kept in WORK/base for --reuse)
    base_export = os.path.join(work, "cold-base.json.gz")
    if not (a.reuse and os.path.isfile(base_export) and os.path.isfile(cold_store)):
        copy_store(os.path.join(work, "none"), cold_store)
        edges_run(cold_store, base_map, base_export, cache_of(os.path.join(work, "base"), a.reuse), "cold base")

    moved_map = edited_map(base_map, os.path.join(work, "moved"), move_north) if wanted & {"2", "4"} else None
    if "2" in wanted:
        moved_emit, cold = whole_emit(work, "moved", moved_map, a.reuse)
        inc, moved = incremental(work, "moved", moved_map, cold_store)
        compare("2 moved: incremental == cold", inc, cold, "room %s 1N" % MOVED)
        compare("2 moved: cold == the whole emit", cold, moved_emit, "the edited map's own emit")
        report(moved)

    if "3" in wanted:
        base_table = json.loads(edge_pieces.ungz(read(base_export)))
        tries = 0
        for face, room, sentence in word_doors(base_table):
            words_map = edited_map(base_map, os.path.join(work, "words"), drop_sentence(room, sentence))
            words_emit, cold = whole_emit(work, "words", words_map, a.reuse and tries == 0)
            new_door = json.loads(edge_pieces.ungz(read(words_emit)))["doors"].get(face)
            if new_door != base_table["doors"][face]:
                say("  words edit: door %s, room %s, sentence removed: %r" % (face, room, sentence[:80]))
                break
            say("  words edit: door %s did not change; next" % face)
            for path in glob.glob(os.path.join(work, "words", "emit-*")):
                os.remove(path)
            tries += 1
            if tries == 2:
                proof("3 words: the edit shows in its door", False, "two doors tried")
                break
        else:
            proof("3 words: a door read from words", False, "none found")
        if tries < 2:
            inc, moved = incremental(work, "words", words_map, cold_store)
            compare("3 words: incremental == cold", inc, cold, face)
            compare("3 words: cold == the whole emit", cold, words_emit, "the edited map's own emit")
            report(moved)

    if "4" in wanted:
        import transform_facts
        moved_emit = os.path.join(work, "moved", "emit-whole.json.gz")
        edge_cache = cache_of(os.path.join(work, "orders-inc"), False)
        base_store = os.path.join(work, "orders-base.sqlite")
        copy_store(cold_store, base_store)
        steps = {"facts": (transform_facts, "reading_facts.json"), "people": (transform_people, "people.json")}
        for name in ("facts", "people"):
            T, file = steps[name]
            step(T, base_store, base_map, os.path.join(work, "orders-base-" + file))
        orders = (("facts", "people", "edges"), ("edges", "facts", "people"), ("people", "edges", "facts"))
        outs = []
        for n, order in enumerate(orders):
            folder = os.path.join(work, "order%d" % n)
            os.makedirs(folder, exist_ok=True)
            store_file = os.path.join(folder, "s.sqlite")
            copy_store(base_store, store_file)
            for name in order:
                if name == "edges":
                    edges_run(store_file, moved_map, os.path.join(folder, "edges.json.gz"), edge_cache, "order %d edges" % n)
                else:
                    T, file = steps[name]
                    step(T, store_file, moved_map, os.path.join(folder, file))
            outs.append(folder)
        for file in ("reading_facts.json", "people.json", "edges.json.gz"):
            same = all(read(os.path.join(o, file)) == read(os.path.join(outs[0], file)) for o in outs[1:])
            proof("4 orders: %s" % file, same, " / ".join(",".join(o) for o in orders))
        compare("4 orders: edges == the moved emit", os.path.join(outs[0], "edges.json.gz"), moved_emit, "the edited map's own emit")

    if "5" in wanted:
        edited = edited_map(base_map, os.path.join(work, "three"), three_edits)
        edited_emit, cold = whole_emit(work, "three", edited, a.reuse)
        inc, moved = incremental(work, "three", edited, cold_store)
        compare("5 incremental: incremental == cold", inc, cold, "a room moved, an exit added, a door hidden")
        compare("5 incremental: cold == the whole emit", cold, edited_emit, "the edited map's own emit")
        report(moved)

    say("PROOF: %s" % ("all EQUAL" if not failures else "DIFFERENT: " + "; ".join(failures)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
