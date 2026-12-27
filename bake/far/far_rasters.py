from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import time
import zlib
from contextlib import closing

STEP = "far_rasters"
LAYER = "far_rasters.layer"
META = "far_rasters.meta"
HARNESS = "bake/steps/far_rasters.gd"
FIELDS = ("grounds", "roads", "offsets", "cover_base", "cover_region")
MASK = "mask"
LAYERS = FIELDS + (MASK,)
META_FILE = "far_rasters.json"
DEPTH = 4


def file_of(name):
    return "%s.bin" % name


def mask_bytes(width, height, texels):
    if any(type(value) is not int or value <= 0 for value in (width, height, texels)):
        raise ValueError("far rasters: expected positive dimensions")
    w, h = width * texels, height * texels
    size = 0
    while True:
        size += w * h
        if w == h == 1:
            return size
        w, h = max(1, w // 2), max(1, h // 2)


def checked(meta, raw):
    width, height, texels = meta.get("width"), meta.get("height"), meta.get("mask_texels")
    expected = mask_bytes(width, height, texels)
    for name in FIELDS:
        if len(raw[name]) != width * height * DEPTH:
            raise ValueError("far rasters: %s is %d bytes, not %d x %d x %d" % (name, len(raw[name]), width, height, DEPTH))
    if len(raw[MASK]) != expected:
        raise ValueError("far rasters: the mask chain is %d bytes, expected %d" % (len(raw[MASK]), expected))
    return raw


def put(store, meta, raw, say=print):
    checked(meta, raw)
    with store.tx() as tx:
        for name in LAYERS:
            tx.put_bytes(LAYER, name, zlib.compress(raw[name], 6), STEP)
        for name in sorted(set(tx.keys(LAYER)) - set(LAYERS)):
            tx.remove(LAYER, name, STEP)
        tx.put(META, "map", meta, STEP)
        counts = dict(tx.puts)
    say("far rasters: %d layers of %d x %d cells into the store (%s)" % (
        len(LAYERS), meta["width"], meta["height"], ", ".join("%s %d" % kv for kv in sorted(counts.items())) or "nothing"))
    return counts


def read(store):
    reader = store.reader()
    meta = reader.get(META, "map")
    if meta is None:
        raise RuntimeError("far rasters: no %s piece in the store: step 8g (python3 -m bake.far.far_rasters) runs first" % META)
    raw = {}
    for name in LAYERS:
        data = reader.get_bytes(LAYER, name)
        if data is None:
            raise RuntimeError("far rasters: no %s piece %s in the store: step 8g runs first" % (LAYER, name))
        raw[name] = zlib.decompress(data)
    return meta, checked(meta, raw)


def files(meta, raw):
    out = {file_of(name): raw[name] for name in LAYERS}
    out[META_FILE] = json.dumps(meta, sort_keys=True).encode()
    return out


def harness(jobs, say=print):
    command = ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
    from bake.shared import keyed_table
    from bake.shared.common import PROJECT
    parts = os.path.join(jobs, "parts")
    with open(os.path.join(jobs, "godot.log"), "w") as log:
        status = subprocess.call(command, cwd=PROJECT, env=keyed_table.godot_env(parts), stdout=log, stderr=subprocess.STDOUT)
    with open(os.path.join(jobs, "godot.log"), errors="replace") as handle:
        lines = handle.read().splitlines()
    said = [line for line in lines if line.startswith("far_rasters: ")]
    if status != 0 or not os.path.exists(os.path.join(jobs, META_FILE)):
        raise SystemExit("far rasters: the harness exited %d:\n  %s" % (status, "\n  ".join(lines[-25:])))
    try:
        keyed_table.hand(keyed_table.godot_parts(parts, 1))
    except keyed_table.PartsLost as lost:
        raise SystemExit("far rasters: %s" % lost)
    say(said[-1] if said else "far rasters: the harness said nothing")


def produce(input_dir, store, say=print):
    from bake.far.far_world import link_handed
    from bake.layout import room_rows
    from bake.shared import paths
    began = time.time()
    state = room_rows.read(store.reader())
    with tempfile.TemporaryDirectory(dir=paths.scratch()) as jobs:
        link_handed(input_dir, jobs)
        with open(os.path.join(jobs, room_rows.OUT), "wb") as handle:
            handle.write(room_rows.file_of(state))
        harness(jobs, say)
        with open(os.path.join(jobs, META_FILE)) as handle:
            meta = json.load(handle)
        raw = {}
        for name in LAYERS:
            with open(os.path.join(jobs, file_of(name)), "rb") as handle:
                raw[name] = handle.read()
    counts = put(store, meta, raw, say)
    say("far rasters: %.0f s" % (time.time() - began))
    return counts


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.far.far_rasters",
                                     description="The far land's shader-ready ground rasters (the game's GroundRaster and cover cells, one Godot run) into the piece store (8g).")
    parser.add_argument("--in", dest="input_dir", required=True)
    args = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    with closing(Store(store_path())) as store:
        produce(args.input_dir, store)
    return 0


if __name__ == "__main__":
    sys.exit(main())
