"""Transformer `rooms` (decision 3 of 2026-12-05, storage ROOM-FACTS-CONTRACT.md): every room's facts the game reads instead of asking the
deciders (indoor, sky, deathtrap, built, its kit, its exits' visibility and doors), one `room_fact` piece a room, and the one writer of
rooms.json.gz and its binary twin rooms.var, the only file the game reads (src/runtime/baked/baked_rooms.gd).

    python3 -m bake.transform_rooms --map=M --out=FILE [--people=FILE] [--overlay=FILE] [--store=P] [--readings=DIR] [--no-ingest]

The producer (bake/steps/bake_rooms.gd, Godot, no land, the story off) decides the whole map every run; the pieces are put read-on-write,
so only the rooms whose facts moved change. The step is skipped when no input kind changed and the code key is equal.
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import subprocess
import sys

from bake import godot_variant
from bake.common import PROJECT
from bake.transform import WHOLE_MAP

NAME = "rooms"
REACH = WHOLE_MAP
SKIPPABLE = True
INPUTS = ("room", "exit", "cell", "entry", "people")
OUTPUT = "room_fact"
PRODUCER = "bake/steps/bake_rooms.gd"
SCHEMA = 1
RUN = {"map": None, "people": None, "overlay": None}


class ProducerFailed(Exception):
    def __init__(self, code):
        super().__init__("the rooms producer exited %d" % code)
        self.code = code


def code(project=PROJECT):
    from bake import manifest, transform_edges
    parts = manifest.godot_sums(manifest.GODOT_CODE[NAME], skip=transform_edges.ingested_files(), project=project)
    parts["python"] = manifest.code_key("bake.transform_rooms", stop=manifest.CODE_STOP[NAME])
    return manifest.key(parts)


def _scratch(name):
    from bake import paths
    folder = os.path.join(paths.scratch(), "rooms_emit")
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, "%d.%s" % (os.getpid(), name))


def _no_land():
    from bake import paths
    folder = os.path.join(paths.scratch(), "rooms_no_land")
    os.makedirs(folder, exist_ok=True)
    if os.listdir(folder):
        raise ProducerFailed(2)
    return folder


def producer(map_path, emit):
    cmd = ["env", "MUME_WORLD_FINE=%s" % _no_land(), "INDEMMA_HEIGHTS=off",
           "tools/godot_slot.sh", "./run.sh", "--headless", "--script", PRODUCER, "--", "--map=%s" % map_path, "--emit=%s" % emit]
    for name in ("people", "overlay"):
        if RUN.get(name):
            cmd.append("--%s=%s" % (name, RUN[name]))
    return cmd


def produce(map_path, project=PROJECT, say=print):
    """{mmapper id: facts} of the whole map, as the producer decided them. Raises ProducerFailed."""
    emit = _scratch("json")
    if os.path.exists(emit):
        os.remove(emit)
    say("rooms: the producer on the whole map")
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
    return made["rooms"]


def all_calls(got):
    return set(got.keys.values())


def compute(calls, tx, got):
    rooms = produce(RUN["map"])
    out = {}
    for mm_id, facts in rooms.items():
        key = got.keys.get(mm_id)
        if key in calls:
            out[(OUTPUT, key)] = dict(facts, id=mm_id)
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
    parser.add_argument("--people", default=None)
    parser.add_argument("--overlay", default=None)
    a = parser.parse_args(argv)
    RUN.update(map=a.map or paths.map_path(), people=a.people, overlay=a.overlay)
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, RUN["map"], a.out, a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
