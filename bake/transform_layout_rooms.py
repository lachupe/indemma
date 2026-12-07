"""Transformer `layout_rooms`: the layout facts a room rule reads, one `layout_room` piece a room key (bake/room_facts/layout.py says the
fields), one `layout_space` piece a frame's space (its record, as the frames rules read it) and the `layout_room` piece `meta` (what holds
for the whole map). A frame's record that moves changes its own piece only. The format is the contract the Python ports read; the producer behind it is interim: one Godot layout writer
(bake/steps/layout_rooms.gd), story off and no land, as the rooms step laid the map out before (the layout study decides the real one).

    python3 -m bake.transform_layout_rooms --map=M [--store=P] [--readings=DIR] [--no-ingest]

The producer lays out the whole map every run; the pieces are put read-on-write, so only the rooms whose layout moved change, and the
rooms step (bake/transform_rooms.py) wakes on those."""
from __future__ import annotations

import json
import os
import subprocess
import sys

from bake.common import PROJECT
from bake.transform import WHOLE_MAP

NAME = "layout_rooms"
REACH = WHOLE_MAP
SKIPPABLE = True
INPUTS = ("room", "exit", "cell", "entry", "people")
OUTPUT = "layout_room"
SPACE = "layout_space"
PRODUCER = "bake/steps/layout_rooms.gd"
SCHEMA = 8
META = "meta"
RUN = {"map": None, "overlay": None}


class ProducerFailed(Exception):
    def __init__(self, code):
        super().__init__("the layout_rooms producer exited %d" % code)
        self.code = code


def code(project=PROJECT):
    from bake import manifest
    parts = manifest.godot_sums((PRODUCER,), project=project)
    parts["python"] = manifest.code_key("bake.transform_layout_rooms", stop=manifest.CODE_STOP["rooms"])
    return manifest.key(parts)


def _scratch(name):
    from bake import paths
    folder = os.path.join(paths.scratch(), "layout_rooms")
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, name)


def producer(map_path, emit):
    empty = _scratch("no_land")
    os.makedirs(empty, exist_ok=True)
    if os.listdir(empty):
        raise ProducerFailed(2)
    cmd = ["env", "MUME_WORLD_FINE=%s" % empty, "INDEMMA_HEIGHTS=off", "tools/godot_slot.sh", "./run.sh", "--headless", "--script", PRODUCER,
           "--", "--map=%s" % map_path, "--emit=%s" % emit]
    if RUN.get("overlay"):
        cmd.append("--overlay=%s" % RUN["overlay"])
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
    out[(OUTPUT, META)] = {"paths_drawn": bool(made.get("paths_drawn", True)), "has_elevation": bool(made.get("has_elevation", False))}
    for space, record in made.get("spaces", {}).items():
        out[(SPACE, space)] = record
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
    return (META,) if kind == SPACE else (key,)


def export(tx, got, out, say=print):
    count = len(tx.keys(OUTPUT)) + len(tx.keys(SPACE))
    say("layout_rooms: %d pieces" % count)
    return count


def main(argv=None):
    from bake import paths, transform
    from bake.store import Store, store_path
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    parser = transform.arguments("The layout facts the room rules read, one layout_room piece a room.", "")
    parser.add_argument("--overlay", default=None)
    a = parser.parse_args(argv)
    RUN.update(map=a.map or paths.map_path(), overlay=a.overlay)
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, RUN["map"], a.out, a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
