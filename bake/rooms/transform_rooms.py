"""Transformer `rooms` (decision 3 of 2026-12-05, storage ROOM-FACTS-CONTRACT.md): every room's facts the game reads, decided in Python
(bake/room_rules/room_facts/), one `room_fact` piece a room, and the one writer of rooms.json.gz and its binary twin rooms.var, the only file the
game reads (src/shared/map/baked_rooms.gd).

    python3 -m bake.rooms.transform_rooms --map=SEED --out=FILE [--store=P] [--readings=DIR] [--no-ingest]

Inputs: the map seed, the shipped hand and reading layers (MapOverlay's stack: `entry` pieces are their change queue), the people
(`people` pieces, bake/people/transform_people.py) and the layout (`layout_room` pieces, bake/layout_rooms/transform_layout_rooms.py). Per edit: a room is
computed again when anything it read changed (its `room_fact_reads` piece lists every room and map cell its rules looked at), when a room
it leads to or from changed, or when a layer section that is no room's (terrain, regions, areas) changed; the rest keep their pieces.
The rooms woken run in chunks on the bake's fork pool (bake/shared/piece_runner.py), the parent alone puts.
"""
from __future__ import annotations

import json
import os
import sys

from bake.shared import game_rows
from bake.room_rules.room_facts.layout import WORLD
from bake.inputs import ingest
from bake.inputs.transform import PER_CALL
from bake.shared.gzip_io import gzip_writer
from bake.props import pieces

NAME = "rooms"
REACH = PER_CALL
PROPS = "props_room"
INPUTS = ("room", "exit", "cell", "entry", "people", "layout_room", PROPS)
OUTPUT = "room_fact"
READS = "room_fact_reads"
LAYOUT = "layout_room"
SCHEMA = 1
STEP = "rooms"
RUN = {"map": None, "out": None}


def all_calls(got):
    return set(got.keys.values())


def _room_key(token, ids):
    return token if token in ids else None


def reads_piece(kind, key):
    return not (kind == "entry" and ingest.is_found_fact(key))


def wakes(changed, tx, got):
    from bake.room_rules.room_facts.catalogue import Catalogue
    keys = set(got.keys.values())
    catalogue = Catalogue.read(RUN["map"])
    layouts = tx.all(LAYOUT)
    tokens, rooms = set(), set()
    for kind, key in changed:
        if kind == "exit":
            key = key.rsplit(":", 2)[0]
        if kind == "cell":
            tokens.add("cell:" + key)
            continue
        if kind == "entry":
            if ingest.is_found_fact(key):
                continue
            named = ingest.room_named(key)
            if named is not None:
                named = catalogue.keys.get(catalogue.room_of_key(named), named)
                rooms.add(named)
                tokens.add(named)
                continue
            space = ingest.space_named(key)
            if space is not None:
                members = ingest.space_entry_rooms(tx, key, layouts)
                if members is None:
                    return keys
                for member in members:
                    resolved = catalogue.keys.get(catalogue.room_of_key(member), member)
                    rooms.add(resolved)
                    tokens.add(resolved)
                continue
            return keys
        if kind == LAYOUT and key == "meta":
            return keys
        rooms.add(key)
        tokens.add(key)
    by_key = catalogue.ids
    for key in list(rooms):
        rid = by_key.get(key)
        if rid is None:
            continue
        for direction in catalogue.rooms[rid]["exits"]:
            rooms.update(catalogue.keys[t] for t in catalogue.targets(rid, direction))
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
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.room_rules.room_facts.layout import Layout
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.room_rules.room_facts.world import World
    catalogue = Catalogue.read(RUN["map"])
    ids = catalogue.ids
    views = tx.all(LAYOUT)
    meta = views.pop("meta", {}) or {}
    layout = Layout({ids[k]: v for k, v in views.items() if k in ids}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)))
    people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in tx.all("people").items() if k in ids})
    world = World(catalogue, Overlay.load(catalogue, got.project if project is None else project, props=pieces.rooms_of(tx)), people, layout)
    world.prepare()
    return world


def one(world, rid):
    from bake.room_rules.room_facts import facts, reads
    reads.begin()
    try:
        record = facts.room_of(world, rid)
    finally:
        found = reads.end()
    keys = world.catalogue.keys
    return record, sorted(keys.get(t, t) for t in found if t in keys or t.startswith("cell:"))


def compute(calls, tx, got):
    from bake.shared import piece_runner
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
    with gzip_writer(temp) as handle:
        handle.write(data)
    os.replace(temp, out)
    game_rows.write(out, doc)


def export(tx, got, say=print):
    out = RUN["out"]
    if not out:
        raise ValueError("rooms: RUN['out'] is not set")
    doc = document(tx.all(OUTPUT))
    write(doc, out)
    say("rooms: %d rooms' facts -> %s and its twin" % (len(doc["rooms"]), out))
    return len(doc["rooms"])


def main(argv=None):
    from bake.inputs import transform
    return transform.main(
        sys.modules[__name__],
        "Every room's facts the game reads (rooms.json.gz and rooms.var) on the piece store.",
        argv,
        extra=lambda p: p.add_argument("--out", required=True),
        configure=lambda a, map_path: RUN.update(map=map_path, out=a.out),
    )


if __name__ == "__main__":
    sys.exit(main())
