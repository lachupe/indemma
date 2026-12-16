import json
import os
import zlib

import numpy as np

from bake.shared.world_io import as_folder, read_runs, runs_labels, runs_mask


def water_levels(world, shape):
    """Float over the fine grid: the level of the water's reach (water.json) on water.bin's runs, NaN where the bake wrote no water."""
    world = as_folder(world)
    out = np.full(shape, np.nan, np.float32)
    if os.environ.get("SHAPE_LAND_ONLY") or not world.exists("water.json") or not world.exists("water.bin"):
        return out
    doc = world.load("water.json")
    levels = np.full(len(doc["reaches"]) + 1, np.nan, np.float32)
    for r in doc["reaches"]:
        levels[r["id"]] = r["level"]
    runs = read_runs(world)
    wet, reach = runs_mask(runs, shape), runs_labels(runs, shape)
    out[wet] = levels[reach[wet]]
    return out


def water_surface(world, fine):
    """The surface a walker is on: the land, and over the bake's water (water.json, water.bin) the water's level where it stands over the
    bed (a room of water is swum at its reach's level). The land itself where the bake wrote no water."""
    world = as_folder(world)
    if os.environ.get("SHAPE_LAND_ONLY") or not world.exists("water.json") or not world.exists("water.bin"):
        return fine
    doc = world.load("water.json")
    levels = np.zeros(len(doc["reaches"]) + 1, np.float32)
    for r in doc["reaches"]:
        levels[r["id"]] = r["level"]
    runs = read_runs(world)
    out = fine.astype(np.float32).copy()
    wet, reach = runs_mask(runs, out.shape), runs_labels(runs, out.shape)
    out[wet] = np.maximum(out[wet], levels[reach[wet]])
    return out


def surface_of(world):
    world = as_folder(world)
    if not world.exists("surface.json"):
        return None
    doc = world.load("surface.json")
    doc["corridor_rows"] = json.loads(zlib.decompress(world.read_bytes("corridors.bin"))) if world.exists("corridors.bin") else []
    return doc
