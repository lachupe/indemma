#!/usr/bin/env python3
"""The real-map proof of the edge step on the piece store (FEAT.516, ADR 0257; per change FEAT.517 C). Not a unit test: the layout
step's Godot producer runs once a map (through the slot), the edge step is the Python per-room run. Prints PROOF lines; exit 1 on any
difference.

    python3 -m bake.tools.edges_proof [--work=DIR] [--proofs=2,3,5] [--map=MAP]

The base: people, the layout and the edges into an empty store. For each edit, two exports of the edited map:
  cold             the steps into an empty store;
  incremental      the steps on a copy of the base store: the per-room run decides again what read the edit, the pieces joined.
incremental == cold, byte for byte on the JSON; the journal is reported, never asserted.
2. moved room: room 11998 one cell north (coord y + 1).
3. words edit: the first door whose growth comes from its room's words; that sentence removed from the room's description.
5. incremental: three real edits on one copy of the seed (room 11998 one cell north, an exit added toward an occupied cell beside a room,
   a door made hidden).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sys

from bake.layout_rooms import transform_layout_rooms
from bake.edges import transform_edges
from bake.edges import edge_pieces
from bake.people import transform_people
from bake.inputs import transform
from bake.shared import paths
from bake.shared.store import Store

MOVED = "11998"
STEPS = (transform_people, transform_layout_rooms, transform_edges)
failures = []


def say(line):
    print(line, flush=True)


def proof(name, ok, detail=""):
    say("PROOF %s: %s%s" % (name, "EQUAL" if ok else "DIFFERENT", (" (%s)" % detail) if detail else ""))
    if not ok:
        failures.append(name)


def copy_store(src, dst):
    for suffix in ("", "-wal", "-shm"):
        if os.path.exists(dst + suffix):
            os.remove(dst + suffix)
        if os.path.exists(src + suffix):
            shutil.copy(src + suffix, dst + suffix)


def steps(store_path, map_path, work_dir, label):
    saved_people = dict(transform_people.RUN)
    saved_layout = dict(transform_layout_rooms.RUN)
    saved_edges = dict(transform_edges.RUN)
    transform_people.RUN["out"] = os.path.join(work_dir, "%s.%s.out" % (label, transform_people.NAME))
    transform_layout_rooms.RUN.update(map=map_path, overlay=None, people=None,
                                      front_stairs=os.path.join(work_dir, "%s.%s.out" % (label, transform_layout_rooms.NAME)))
    transform_edges.RUN.update(map=map_path)
    store = Store(store_path)
    try:
        for T in STEPS:
            counts = transform.run(T, store, map_path, say=lambda line: None)
            say("  %s %s: %s" % (label, T.NAME, json.dumps({k: v for k, v in counts.items() if k != "export"}, sort_keys=True)))
        seq = int(store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()[0])
        return store.db.execute("SELECT kind, key, new_hash IS NULL FROM journal WHERE seq=? AND by='edges' ORDER BY kind, key", (seq,)).fetchall()
    finally:
        transform_people.RUN.clear()
        transform_people.RUN.update(saved_people)
        transform_layout_rooms.RUN.clear()
        transform_layout_rooms.RUN.update(saved_layout)
        transform_edges.RUN.clear()
        transform_edges.RUN.update(saved_edges)
        store.close()


def compare(name, map_path, store_a, store_b, what):
    da = edge_pieces.text(edge_pieces.load_table(map_path, store_file=store_a))
    db = edge_pieces.text(edge_pieces.load_table(map_path, store_file=store_b))
    proof(name, da == db, "%s, %d bytes" % (what, len(da)))


def report(moved, limit=40):
    say("  journal: %d pieces changed (%d removed)" % (len(moved), sum(1 for m in moved if m[2])))
    for kind, key, gone in moved[:limit]:
        say("    %s %s%s" % (kind, key, " (removed)" if gone else ""))


def edited_map(src, dst, edit):
    from bake.shared import map_seed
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


def add_exit(seed):
    from bake.shared import map_seed
    rooms = seed.by_id()
    at = {}
    for i, room in rooms.items():
        at.setdefault(tuple(int(v) for v in room.first("coord").split(" ")), []).append(i)
    for i in sorted(rooms):
        room = rooms[i]
        x, y, z = (int(v) for v in room.first("coord").split(" "))
        have = {e.dir for e in room.exits}
        for d, (dx, dy) in sorted({"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}.items()):
            there = at.get((x + dx, y + dy, z)) or []
            if d not in have and len(there) == 1 and str(i) != MOVED and str(there[0]) != MOVED:
                room.items.append(("exit", map_seed.Exit(d, [("to", str(there[0]))])))
                say("  exit added: %d %s to %d" % (i, d, there[0]))
                return True
    return False


def hide_door(seed):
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
    for face, door in sorted(table["doors"].items(), key=lambda kv: kv[0]):
        growth = door.get("growth") or {}
        found = re.match(r'(\d+)\'s words "(.+)"$', str(growth.get("evidence", "")))
        if growth.get("origin") == "words" and found:
            yield face, found.group(1), found.group(2)


def drop_sentence(room, sentence):
    def edit(seed):
        return _set(seed.by_id()[int(room)], "description", lambda text: text.replace(sentence, "", 1))
    return edit


def edit_proof(work, base_store, name, map_path, what):
    folder = os.path.join(work, name)
    os.makedirs(folder, exist_ok=True)
    cold_store, inc_store = os.path.join(folder, "cold.sqlite"), os.path.join(folder, "inc.sqlite")
    copy_store(os.path.join(work, "none"), cold_store)
    steps(cold_store, map_path, folder, "cold " + name)
    copy_store(base_store, inc_store)
    moved = steps(inc_store, map_path, folder, "incremental " + name)
    compare("%s: incremental == cold" % name, map_path, inc_store, cold_store, what)
    report(moved)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--work", default=os.path.join(paths.storage(), "bake-model", "edges-proof"))
    parser.add_argument("--proofs", default="2,3")
    parser.add_argument("--map", default=None)
    a = parser.parse_args(argv)
    wanted = set(a.proofs.split(","))
    work = a.work
    os.makedirs(work, exist_ok=True)
    base_map = a.map or paths.map_path()
    base_store = os.path.join(work, "cold.sqlite")
    copy_store(os.path.join(work, "none"), base_store)
    steps(base_store, base_map, work, "cold base")
    if "2" in wanted:
        edit_proof(work, base_store, "2 moved", edited_map(base_map, os.path.join(work, "moved"), move_north), "room %s 1N" % MOVED)
    if "3" in wanted:
        found = next(word_doors(edge_pieces.load_table(base_map, store_file=base_store)), None)
        if found is None:
            proof("3 words: a door read from words", False, "none found")
        else:
            face, room, sentence = found
            say("  words edit: door %s, room %s, sentence removed: %r" % (face, room, sentence[:80]))
            edit_proof(work, base_store, "3 words", edited_map(base_map, os.path.join(work, "words"), drop_sentence(room, sentence)), face)
    if "5" in wanted:
        edit_proof(work, base_store, "5 incremental", edited_map(base_map, os.path.join(work, "three"), three_edits),
                   "a room moved, an exit added, a door hidden")
    say("PROOF: %s" % ("all EQUAL" if not failures else "DIFFERENT: " + "; ".join(failures)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
