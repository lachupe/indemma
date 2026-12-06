"""Transformer `rooms` (decision 3 of 2026-12-05, storage ROOM-FACTS-CONTRACT.md): every room's facts the game reads, decided in Python
(bake/room_facts/), one `room_fact` piece a room, and the one writer of rooms.json.gz and its binary twin rooms.var, the only file the
game reads (src/runtime/baked/baked_rooms.gd).

    python3 -m bake.transform_rooms --map=SEED --out=FILE [--store=P] [--readings=DIR] [--no-ingest]

Inputs: the map seed, the shipped hand and reading layers (MapOverlay's stack: `entry` pieces are their change queue), the people
(`people` pieces, bake/transform_people.py) and the layout (`layout_room` pieces, bake/transform_layout_rooms.py). Per edit: a room is
computed again when anything it read changed (its `room_fact_reads` piece lists every room and map cell its rules looked at), when a room
it leads to or from changed, or when a layer section that is no room's (terrain, regions, areas) changed; the rest keep their pieces.
The rooms woken run in chunks on the bake's fork pool (bake/piece_runner.py), the parent alone puts.
"""
from __future__ import annotations

import gzip
import json
import os
import sys

from bake import godot_variant
from bake.common import PROJECT
from bake.room_facts.layout import WORLD
from bake.transform import PER_CALL

NAME = "rooms"
REACH = PER_CALL
INPUTS = ("room", "exit", "cell", "entry", "people", "layout_room")
OUTPUT = "room_fact"
READS = "room_fact_reads"
LAYOUT = "layout_room"
SCHEMA = 1
STEP = "rooms"
DATA = ("data/vocab/room_words.json", "data/world/rule_settings.json", "data/props/rules.json", "data/world/map_lineage.json",
        "data/props/ways.json", "data/props/imported_pieces.json", "data/props/wall_kits.json")
RUN = {"map": None}


def code(project=PROJECT):
    import hashlib
    from bake import manifest
    digest = hashlib.sha256(manifest.code_key("bake.transform_rooms", "bake.room_facts", "bake.sides", stop=manifest.CODE_STOP[NAME]).encode())
    for rel in DATA:
        with open(os.path.join(project, rel), "rb") as handle:
            digest.update(rel.encode() + b"\0" + handle.read())
    return digest.hexdigest()


def all_calls(got):
    return set(got.keys.values())


def _room_key(token, ids):
    return token if token in ids else None


def wakes(changed, tx, got):
    from bake.room_facts.catalogue import Catalogue
    keys = set(got.keys.values())
    tokens, rooms = set(), set()
    for kind, key in changed:
        if kind == "exit":
            key = key.rsplit(":", 2)[0]
        if kind == "cell":
            tokens.add("cell:" + key)
            continue
        if kind == "entry":
            parts = key.split("#")
            if len(parts) >= 3 and parts[1] == "rooms":
                rooms.add(parts[2])
                tokens.add(parts[2])
                continue
            if len(parts) >= 3 and parts[1] == "spaces":
                continue
            return keys
        if kind == LAYOUT and key == "meta":
            return keys
        rooms.add(key)
        tokens.add(key)
    catalogue = Catalogue.read(RUN["map"])
    by_key = catalogue.ids
    for key in list(rooms):
        rid = by_key.get(key)
        if rid is None:
            continue
        for direction in catalogue.rooms[rid]["exits"]:
            rooms.update(catalogue.keys[t] for t in catalogue.targets(rid, direction))
    layouts = tx.all(LAYOUT)
    spaces = {}
    for key, view in layouts.items():
        if isinstance(view, dict) and "space" in view:
            spaces.setdefault(view["space"], set()).add(key)
    for key in list(rooms):
        view = layouts.get(key)
        if isinstance(view, dict) and view.get("space", WORLD) != WORLD:
            rooms.update(spaces.get(view["space"], ()))
    for key, read in tx.all(READS).items():
        if tokens.intersection(read):
            rooms.add(key)
    return {k for k in rooms if k in keys or tx.made(NAME, k)}


def world_of(tx, got, project=None):
    from bake.room_facts.catalogue import Catalogue
    from bake.room_facts.layout import Layout
    from bake.room_facts.overlay import Overlay
    from bake.room_facts.people import People
    from bake.room_facts.world import World
    catalogue = Catalogue.read(RUN["map"])
    ids = catalogue.ids
    views = tx.all(LAYOUT)
    meta = views.pop("meta", {}) or {}
    layout = Layout({ids[k]: v for k, v in views.items() if k in ids}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)))
    people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in tx.all("people").items() if k in ids})
    world = World(catalogue, Overlay.load(catalogue, got.project if project is None else project), people, layout)
    world.prepare()
    return world


def one(world, rid):
    from bake.room_facts import facts, reads
    reads.begin()
    try:
        record = facts.room_of(world, rid)
    finally:
        found = reads.end()
    keys = world.catalogue.keys
    return record, sorted(keys.get(t, t) for t in found if t in keys or t.startswith("cell:"))


def compute(calls, tx, got):
    from bake import piece_runner
    world = world_of(tx, got)
    ids = world.catalogue.ids
    order = sorted((ids[k] for k in calls if k in ids), key=int)
    made = piece_runner.compute(STEP, order, lambda rid: one(world, rid))
    out = {}
    for rid in order:
        record, read = made[rid]
        key = world.catalogue.keys[rid]
        out[(OUTPUT, key)] = dict(record, id=rid)
        out[(READS, key)] = read
    return out


def makers(kind, key, value):
    return (key,)


def document(pieces):
    return {"schema": SCHEMA, "rooms": {v["id"]: {k: x for k, x in v.items() if k != "id"} for _, v in sorted(pieces.items())}}


def write(doc, out):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    data = json.dumps(doc, ensure_ascii=False, separators=(",", ":"), sort_keys=True).encode("utf-8")
    temp = out + ".tmp"
    with open(temp, "wb") as handle:
        handle.write(gzip.compress(data, mtime=0))
    os.replace(temp, out)
    godot_variant.write_twin(out, doc)


def export(tx, got, out, say=print):
    doc = document(tx.all(OUTPUT))
    write(doc, out)
    say("rooms: %d rooms' facts -> %s and its twin" % (len(doc["rooms"]), out))
    return len(doc["rooms"])


def main(argv=None):
    from bake import paths, transform
    from bake.store import Store, store_path
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    parser = transform.arguments("Every room's facts the game reads (rooms.json.gz and rooms.var) on the piece store.",
                                 os.path.join(PROJECT, "data", "world", "rooms.json.gz"))
    a = parser.parse_args(argv)
    RUN.update(map=a.map or paths.map_path())
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, RUN["map"], a.out, a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
