"""Transformer `rooms` (decision 3 of 2026-12-05, storage ROOM-FACTS-CONTRACT.md): every room's facts the game reads, decided in Python
(bake/room_rules/room_facts/), one `room_fact` piece a room, and the one writer of rooms.json.gz and its binary twin rooms.var, the only file the
game reads (src/shared/map/baked_rooms.gd).

    python3 -m bake.rooms.transform_rooms --map=SEED --out=FILE [--store=P] [--readings=DIR] [--no-ingest]

Inputs: the map seed, the shipped hand and reading layers (MapOverlay's stack: `entry` pieces are their change queue), the people
(`people` pieces, bake/people/transform_people.py) and the layout (`layout_room` and `layout_space` pieces, bake/layout_rooms/transform_layout_rooms.py), and the sides a framed way leaves by (`side_row` pieces, bake/edges/transform_edges.py).
Per edit: a room is
computed again when anything it read changed (its `room_fact_reads` piece lists every room and map cell its rules looked at), when a room
it leads to or from changed, or when a layer section that is no room's (terrain, regions, areas) changed, or when a part of a keyed table it
read moved (the pieces list the parts too; transform.moved_parts()); the rest keep their pieces.
The rooms woken run in chunks on the bake's fork pool (bake/shared/piece_runner.py), the parent alone puts.
"""
from __future__ import annotations

import json
import os
import sys

from bake.shared import game_file, game_rows, godot_variant
from bake.shared.store import Encoded
from bake.room_rules.room_facts.layout import SPACE, WORLD
from bake.inputs import input_view, layout_members
from bake.inputs.transform import Step, PER_CALL, PART
from bake.shared.data_sums import parted
from bake.shared.gzip_io import gzip_writer
from bake.edges import edge_pieces
from bake.props import pieces

NAME = "rooms"
REACH = PER_CALL
PROPS = "props_room"
INPUTS = ("room", "exit", "cell", "entry", "people", "layout_room", "layout_space", PROPS, edge_pieces.SIDE_ROW)
OUTPUT = "room_fact"
READS = "room_fact_reads"
ROW = "room_encoded"
INDEXES = {READS: iter, edge_pieces.SIDE_ROW: edge_pieces.framed_rooms}
LAYOUT, LAYOUT_SPACE = "layout_room", "layout_space"
SCHEMA = 1
RUN = {"map": None, "out": None}


def all_calls(got):
    return set(got.keys.values())


def _room_key(token, ids):
    return token if token in ids else None


reads_piece = input_view.reads_non_fact


def wakes(changed, tx, got):
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.room_rules.room_facts.reads import room_token
    catalogue = got.notes[NAME] = Catalogue.read(RUN["map"])
    keys = catalogue.ids
    tx.refresh_index(LAYOUT, layout_members.tokens)
    tokens, rooms = set(), set()
    for kind, key in changed:
        if kind == "exit":
            key = key.rsplit(":", 2)[0]
        if kind == "cell":
            tokens.add("cell:" + key)
            continue
        if kind == PART:
            tokens.add(key)
            continue
        if kind == edge_pieces.SIDE_ROW:
            faces = edge_pieces.rooms_of_key(key)
            rooms.update(faces)
            tokens.update(faces)
            continue
        if kind == LAYOUT_SPACE:
            tokens.add(room_token(SPACE, key))
            continue
        if kind == "entry":
            entry_rooms, _space = input_view.entry_targets(tx, key, catalogue)
            if entry_rooms is None:
                return None
            rooms.update(entry_rooms)
            tokens.update(entry_rooms)
            continue
        if kind == LAYOUT and key == "meta":
            return None
        rooms.add(key)
        tokens.add(key)
    by_key = catalogue.ids
    for key in list(rooms):
        rid = by_key.get(key)
        if rid is None:
            continue
        for direction in catalogue.rooms[rid]["exits"]:
            rooms.update(catalogue.keys[t] for t in catalogue.targets(rid, direction))
    spaces = {space for key in rooms for space in input_view.spaces_of(tx.get(LAYOUT, key)) if space != WORLD}
    rooms.update(tx.readers(LAYOUT, spaces))
    rooms.update(tx.readers(READS, tokens))
    return {k for k in rooms if k in keys or tx.made(NAME, k)}


class StoredFramed:
    def __init__(self, tx):
        tx.refresh_index(edge_pieces.SIDE_ROW, edge_pieces.framed_rooms)
        self.tx = tx

    def get(self, rid, default=0):
        keys = self.tx.readers(edge_pieces.SIDE_ROW, (rid,))
        return edge_pieces.framed_sides(self.tx.get(edge_pieces.SIDE_ROW, key) for key in keys).get(rid, default)


def world_of(tx, got, project=None, local=False):
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.room_rules.room_facts.layout import Layout
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.room_rules.room_facts.world import World
    catalogue = got.notes.get(NAME) or Catalogue.read(RUN["map"])
    ids = catalogue.ids
    if local:
        from bake.room_rules.room_facts.stored_layout import StoredLayout
        layout = StoredLayout(tx, catalogue, tx.get(LAYOUT, "meta") or {}, tx.all(LAYOUT_SPACE))
        layout.framed_sides = StoredFramed(tx)
    else:
        views = tx.all(LAYOUT)
        meta = views.pop("meta", {}) or {}
        layout = Layout({ids[k]: v for k, v in views.items() if k in ids}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)), tx.all(LAYOUT_SPACE))
        layout.framed_sides = edge_pieces.framed_sides(tx.all(edge_pieces.SIDE_ROW).values())
    people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in tx.all("people").items() if k in ids})
    world = World(catalogue, Overlay.load(catalogue, got.project if project is None else project, props=pieces.rooms_of(tx)), people, layout)
    world.prepare()
    return world


def one(world, rid):
    from bake.room_rules.room_facts import facts, reads
    from bake.room_rules.room_facts.reads import room_token
    reads.begin()
    try:
        record = facts.room_of(world, rid)
    finally:
        found = reads.end()
    keys = world.catalogue.keys
    return record, sorted(keys.get(t, t) for t in found if t in keys or t.startswith(("cell:", room_token(SPACE, ""))) or parted(t))


def _row_spec():
    _, defaults, templates = game_rows.rooms_rows({"rooms": {}})
    return game_file.json_parsed(defaults), templates[game_rows.ROOMS]


def compute(calls, tx, got):
    from bake.shared import piece_runner, pool_size
    catalogue = got.notes.get(NAME)
    local = catalogue is not None and len(calls) * pool_size.jobs() < len(catalogue.ids)
    world = world_of(tx, got, local=local)
    ids = world.catalogue.ids
    order = sorted((ids[k] for k in calls if k in ids), key=int)
    defaults, table = _row_spec()

    def build(rid):
        record, read = one(world, rid)
        return record, read, encode_room(dict(record, id=rid), defaults, table)

    made = piece_runner.compute(NAME, order, build, workers=1 if local else None)
    out = {}
    for rid in order:
        record, read, row = made.pop(rid)
        key = world.catalogue.keys[rid]
        record["id"] = rid
        out[(OUTPUT, key)] = record
        out[(READS, key)] = read
        out[(ROW, key)] = Encoded(row)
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


def encode_room(record, defaults, table):
    rid = record.pop("id")
    raw = json.dumps(record, ensure_ascii=False, separators=(",", ":"), sort_keys=True).encode("utf-8")
    parsed = game_file.json_parsed(json.loads(raw))
    packed = game_file.encoded_row(parsed, defaults[table["defaults"]], table["nested"], defaults, table["packed"])
    return b"\0".join((rid.encode(), raw, packed))


def export(tx, got, say=print):
    out = RUN["out"]
    if not out:
        raise ValueError("rooms: RUN['out'] is not set")
    defaults, _ = _row_spec()
    if got.rebuild:
        live = set(tx.keys(OUTPUT))
        for key in set(tx.keys(ROW)) - live:
            tx.remove(ROW, key, NAME)
    changed = len(tx.moved(ROW, tx.step(NAME)["seen"], tx.seq))
    rows = {}
    for value in tx.all_bytes(ROW).values():
        rid, raw, packed = value.split(b"\0", 2)
        rows[rid.decode()] = raw, packed
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with gzip_writer(out + ".tmp") as handle:
        handle.write(b'{"rooms":{')
        for index, key in enumerate(sorted(rows)):
            handle.write((b',' if index else b'') + json.dumps(key).encode() + b':' + rows[key][0])
        handle.write(b'},"schema":%d}' % SCHEMA)
    os.replace(out + ".tmp", out)
    head, _, tables = game_rows.rooms_rows({"schema": SCHEMA, "rooms": {rid: pair[1] for rid, pair in rows.items()}})
    tables[game_rows.ROOMS]["encoded"] = True
    game_file.write_file(godot_variant.twin_path(out), game_file.rows_file(game_file.json_parsed(head), defaults, tables))
    say("rooms: %d rows updated of %d -> %s and its twin" % (changed, len(rows), out))
    return len(rows)


STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export,
            wakes=wakes, reads_piece=reads_piece, INDEXES=INDEXES, field_outputs=(OUTPUT,), PARTS=(READS,))


def main(argv=None):
    from bake.inputs import transform
    return transform.main(
        STEP,
        "Every room's facts the game reads (rooms.json.gz and rooms.var) on the piece store.",
        argv,
        extra=lambda p: p.add_argument("--out", required=True),
        configure=lambda a, map_path: RUN.update(map=map_path, out=a.out),
    )


if __name__ == "__main__":
    sys.exit(main())
