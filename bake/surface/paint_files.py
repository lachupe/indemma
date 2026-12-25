import hashlib
import json
import zlib

import numpy as np

from bake.shared.world_io import as_folder
from bake.surface.paint_classes import PAINT_MARGIN


def write_paint(folder, paint):
    """The paint's files it is given (surface_bake.paint_classes_layer(): paint_classes.bin, before the planes stage; paint_layers(): paint.bin and
    paint_ways.bin, after it, bake/paint/paint_stage.py), deflated; docs/current/bake-pipeline.md, "Outputs and their readers". `folder`: a path or a
    WorldFolder. Returns world.json's `surface.paint` entry (with each file's sha256, which --verify reads back): `written` only once paint.bin
    is, or {"written": False} when the bake made none."""
    if not paint:
        return {"file": "paint.bin", "written": False}
    world = as_folder(folder)
    entry = {"written": False, "cells": paint["cells"]}
    if paint.get("stats") is not None:
        entry["stats"] = paint["stats"]
    for key, name, array, per, fmt in (
            ("points", "paint.bin", paint.get("paint"), 8, "RGBA8 a fine point, deflated: R the plate (the room's floor share), G the walked path's distance from its centre "
             "line over its half width / 4 (0.25 its edge, 1 four half widths and more), B the path's kind and wear (a trail 0..0.5, a road 0.65, cobbles 0.9), A wet ground"),
            ("classes", "paint_classes.bin", paint.get("classes"), 2, "RGBA8, deflated: the rooms' terrains as weights, blurred over a cell with a noise warp: R forest, G marsh, "
             "B stony (hills half, mountains and rock rooms whole), A brush; grass is what is left"),
            ("ways", "paint_ways.bin", paint.get("ways"), 8, "RGBA8 a fine point, deflated, the same points as paint.bin: RG the offset from the point to the nearest walked "
             "route's centre line in units (east, south; 128 + 16 a unit), B that route's half width (32 a unit), A 255 where a route is that near (0: none)")):
        if array is None:
            continue
        data = zlib.compress(np.ascontiguousarray(array).tobytes(), 9)
        world.write_bytes(name, data)
        entry[key] = {"file": name, "width": int(array.shape[1]), "height": int(array.shape[0]), "per_cell": per, "format": fmt,
                      "sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data)}
    entry["written"] = "points" in entry
    entry["file"] = "paint.bin"
    entry["what"] = ("Both over the cells `cells` [west, south, east, north] (inclusive), rows north to south: the surface's area and %d cells round it. "
                     "Snow is the shader's (height, slope, aspect); rock is rock.bin's and the cuts'." % PAINT_MARGIN)
    return entry


ENTRY = "paint.%s.entry"
ENTRY_KEY = "surface.paint"


def merge_entry(meta, fields):
    """world.json `meta` with the paint's fields after the planes stage (bake/paint/paint_stage.py run()'s `entry`) in its `surface.paint`: the
    one place they go in."""
    meta["surface"]["paint"].update(fields)
    return meta


def site_roads(meta, fields):
    """The roads into the sites the paint drew (bake/paint/site_roads.py worn()): of its `fields` where they are not merged yet, else world.json `meta`'s."""
    return (meta["surface"]["paint"] if fields is None else fields)["site_roads"]


def put_entry(store, stage, fields):
    """The paint's world.json fields of world bake stage `stage` as one piece, raw JSON in the paint's order (world.json keeps it), the paint
    step's (release step 7p); the cover step (7c), world.json's writer, merges them."""
    with store.tx() as tx:
        tx.put_bytes(ENTRY % stage, ENTRY_KEY, json.dumps(fields, ensure_ascii=False).encode("utf-8"), "paint." + stage)


def entry_of(reader, stage):
    data = reader.get_bytes(ENTRY % stage, ENTRY_KEY)
    if data is None:
        raise LookupError("no %s piece in the store: the paint step has not run" % (ENTRY % stage))
    return json.loads(data)
