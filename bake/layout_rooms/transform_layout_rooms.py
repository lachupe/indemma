"""Transformer `layout_rooms`: the layout facts a room rule reads, one `layout_room` piece a room key (bake/room_rules/room_facts/layout.py says the
fields), one `layout_space` piece a frame's space (its record, as the frames rules read it), the `layout_room` piece `meta` (what holds
for the whole map) and one `layout_stair` piece a room with a front stair (fact way.front_stair: the placed ways of every space's front room
and entrance entered up or down, decided on the producer's load), exported as front_stairs.json with its binary twin where
--front-stairs names it. A frame's record that moves changes its own piece only. The format is the contract the Python ports read; the producer behind it is interim: one Godot layout writer
(bake/steps/layout_rooms.gd), story off and no land, as the rooms step laid the map out before (the layout study decides the real one).

    python3 -m bake.layout_rooms.transform_layout_rooms --map=M [--front-stairs=FILE] [--people=FILE] [--store=P] [--readings=DIR] [--no-ingest]

The producer lays out the whole map every run; the pieces are put read-on-write, so only the rooms whose layout moved change, and the
rooms step (bake/rooms/transform_rooms.py) wakes on those."""
from __future__ import annotations

import json
import os
import subprocess
import sys

from bake.shared import godot_variant
from bake.shared.common import PROJECT
from bake.inputs.transform import WHOLE_MAP

NAME = "layout_rooms"
REACH = WHOLE_MAP
SKIPPABLE = True
INPUTS = ("room", "exit", "cell", "entry", "people", "props_room")
OUTPUT = "layout_room"
SPACE = "layout_space"
STAIR = "layout_stair"
STOREY = "layout_storey"
LAND = "layout_land"
ELEVATION = "layout_elevation"
PRODUCER = "bake/steps/layout_rooms.gd"
SCHEMA = 14
STAIRS_SCHEMA = 1
META = "meta"
RUN = {"map": None, "overlay": None, "people": None}


class ProducerFailed(Exception):
    def __init__(self, code):
        super().__init__("the layout_rooms producer exited %d" % code)
        self.code = code


class NotTheEmit(ValueError):
    pass


def _scratch(name):
    from bake.shared import paths
    folder = os.path.join(paths.scratch(), "layout_rooms")
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, name)


def producer(map_path, emit, looks=None):
    empty = _scratch("no_land")
    os.makedirs(empty, exist_ok=True)
    if os.listdir(empty):
        raise ProducerFailed(2)
    cmd = ["env", "MUME_WORLD_FINE=%s" % empty, "INDEMMA_HEIGHTS=off", "tools/godot_slot.sh", "./run.sh", "--headless", "--script", PRODUCER,
           "--", "--map=%s" % map_path, "--emit=%s" % emit]
    cmd.append("--people=%s" % RUN["people"])
    if RUN.get("overlay"):
        cmd.append("--overlay=%s" % RUN["overlay"])
    if looks:
        cmd.append("--looks=%s" % looks)
    return cmd


def produce(map_path, project=PROJECT, say=print):
    emit = _scratch("%d.json" % os.getpid())
    if os.path.exists(emit):
        os.remove(emit)
    say("layout_rooms: the producer on the whole map")
    status = subprocess.call(producer(map_path, emit), cwd=project)
    try:
        if status != 0 or not os.path.isfile(emit):
            raise ProducerFailed(status or 1)
        with open(emit, encoding="utf-8") as handle:
            made = json.load(handle)
    finally:
        if os.path.exists(emit):
            os.remove(emit)
    if made.get("schema") != SCHEMA:
        raise ProducerFailed(1)
    return made


def pieces(made, keys):
    out = {(OUTPUT, keys[mm_id]): view for mm_id, view in made["rooms"].items() if mm_id in keys}
    out[(OUTPUT, META)] = {"schema": SCHEMA, "paths_drawn": bool(made.get("paths_drawn", True)), "has_elevation": bool(made.get("has_elevation", False))}
    for space, record in made.get("spaces", {}).items():
        out[(SPACE, space)] = record
    stairs = made["front_stairs"]
    if stairs["schema"] != STAIRS_SCHEMA:
        raise NotTheEmit("layout_rooms: front stairs of schema %r, expected %d" % (stairs["schema"], STAIRS_SCHEMA))
    for mm_id, ends in stairs["rooms"].items():
        out[(STAIR, keys[mm_id])] = ends
    settle = made.get("settle")
    if not isinstance(settle, dict) or not isinstance(settle.get("storeys"), dict) or not isinstance(settle.get("land"), dict):
        raise NotTheEmit("layout_rooms: missing settle sections (storeys, land)")
    for section, value in settle["storeys"].items():
        out[(STOREY, section)] = value
    for section, value in settle["land"].items():
        out[(LAND, section)] = value
    elev = made.get("elevation")
    if not isinstance(elev, list):
        raise NotTheEmit("layout_rooms: missing elevation records")
    for rec in elev:
        out[(ELEVATION, "%s|%s" % (rec["lower"], rec["upper"]))] = rec
    return out


def spaces_of(tx):
    return dict(tx.all(SPACE))


def all_calls(got):
    return set(got.keys.values()) | {META}


def compute(calls, tx, got):
    made = produce(RUN["map"])
    keys = {str(i): k for i, k in got.keys.items()}
    return {piece: value for piece, value in pieces(made, keys).items() if calls.intersection(makers(piece[0], piece[1], value))}


def makers(kind, key, value):
    return (META,) if kind in (SPACE, STAIR, STOREY, LAND, ELEVATION) else (key,)


def stairs_text(stairs, keys):
    ids = {key: str(mm_id) for mm_id, key in keys.items()}
    rooms = {ids[key]: ends for key, ends in stairs.items()}
    return json.dumps({"schema": STAIRS_SCHEMA, "rooms": rooms}, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def write_stairs(data, out):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, out)
    godot_variant.write_twin(out)


def export(tx, got, out, say=print):
    stairs = dict(tx.all(STAIR))
    count = len(tx.keys(OUTPUT)) + len(tx.keys(SPACE)) + len(stairs) + len(tx.keys(STOREY)) + len(tx.keys(LAND)) + len(tx.keys(ELEVATION))
    if out:
        write_stairs(stairs_text(stairs, got.keys), out)
    say("layout_rooms: %d pieces, the front stairs of %d rooms -> %s" % (count, len(stairs), out))
    return count


def words(argv=None):
    from bake.inputs import transform
    parser = transform.arguments("The layout facts the room rules read, one layout_room piece a room.", "")
    parser.add_argument("--overlay", default=None)
    parser.add_argument("--people", default=None, help="the people step's record: the step's in/people.json (required)")
    parser.add_argument("--front-stairs", default=None, help="where front_stairs.json and its twin are written: the step's out/front_stairs.json (required)")
    taken = parser.parse_args(argv)
    if not taken.people or not taken.front_stairs:
        parser.error("--people=FILE and --front-stairs=FILE are required: the step reads its in/ and writes its out/")
    return taken


def main(argv=None):
    from bake.inputs import transform
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    a = words(argv)
    if not os.path.isfile(a.people):
        raise SystemExit("layout_rooms: --people=%s is not a file: the people step's record is this step's input" % a.people)
    RUN.update(map=a.map or paths.map_path(), overlay=a.overlay, people=a.people)
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, RUN["map"], a.front_stairs or "", a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
