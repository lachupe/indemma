"""Arda prepared for a bake, made once and kept by what each part reads (docs/tasks/optimize/PLAN.md B7, BAKE.21).

What the bake makes of Arda before the rooms' heights are solved depends only on Arda's files, the recipe and where the rooms
stand, not on the story's floor shifts: the heightmap read and the ground and the classes drawn from ME-GIS on the ME-DEM grid, the
warp (fit_warp(), WarpGrid), the heightmap bent to the land's texels, and the ground and the classes bent to theirs. A release bake makes
them in each of its three story passes, and every bake makes them again: about 8 s a pass. prepared() makes them once per key and keeps them

- in this process (the story passes of one bake: world_bake.main() runs them in process), and
- on disk under store_paths.cache("bake-arda") (MUME_CACHE moves it; MUME_BAKE_ARDA_CACHE=off keeps nothing, made every time),
  the KEEP entries of each level made last. An entry is written once, when it is made, and never touched after: a read of it
  (bake/shared/reads.py) sees the same file for as long as it is kept.

Two levels, each keyed by what it reads and nothing more:

- the pictures (key_pictures()): arda_dem(), rasterise(), the ground and the classes on the ME-DEM grid. They read the ME-DEM file's
  bytes, every file under the ME-GIS folder and the recipe's palette, no room and no other part of the recipe.
- the warp and what is bent through it (key_of()): the pictures' key, the recipe's `box`, `fit`, `named`, `rivers`, `roads`, `coast`,
  `river_skip` and `heights.texels_per_room`, and the rooms as fit_warp() reads them (warp.fit_reads(): the named places' cells, the rooms
  it pulls onto a river or a road, the rooms of the coast). A tuning of `heights.*` or `facts.*`, or a hand move of a room the fit does not
  read, leaves both keys alone; a moved named place or river room makes the warp again from the kept pictures.

Each key also names the Python, Pillow and numpy versions. An entry keeps what made it (bake/shared/surface_resume.py making(): the code that ran
and the files its making used, in memory beside the pickle and on disk in `<entry>.code.json`), checked on every hit, which hands both to the
records running; an entry without one of them is made again. A file of the checkout, of the ME-DEM or of the ME-GIS goes by its place under it,
so another checkout reads an entry against its own files. The bytes a bake writes are the same with the cache and without it: every
entry is a pickle of exact values (PIL images' bytes, floats) and every caller gets a fresh copy (land_stage paints the masks). On disk the
pickle ends with a SHA-256 digest of its name, code record and bytes."""
from __future__ import annotations

import glob
import hashlib
import json
import os
import pickle
import sys

import numpy as np
import PIL
from PIL import Image, ImageFilter

from bake.shared import code_ran, reads, surface_resume
from bake.land.arda_rivers import far_rivers, grade_class, paint_river, room_distance, room_ramp
from bake.land.arda import arda_classes, arda_dem, arda_pictures, rasterise, to_mume
from bake.shared.common import PROJECT, log
from bake.shared.common import env
from bake.land.warp import WarpGrid, fit_reads, fit_warp

KEEP = {"pictures": 2, "warp": 8}
VERSION = b"arda-cache 6"
CHECKOUT, DEM, GIS = "checkout", "arda-dem", "arda-gis"
# the parts of the recipe the warp level reads (make_warp())
RECIPE_PARTS = ("box", "fit", "named", "rivers", "roads", "coast", "river_skip")
_MEMORY = {}


def cache_dir():
    """The disk cache's folder, or None when MUME_BAKE_ARDA_CACHE=off."""
    if env("MUME_BAKE_ARDA_CACHE", "on") == "off":
        return None
    from bake.shared import paths as store_paths
    return store_paths.cache("bake-arda")


def _digest(version):
    digest = hashlib.sha256(version)

    def add(label, data):
        digest.update(b"\0" + label.encode() + b"\0" + str(len(data)).encode() + b"\0")
        digest.update(data)

    add("versions", ("%s %s %s" % (sys.version, PIL.__version__, np.__version__)).encode())
    return digest, add


def key_pictures(recipe, dem_path, gis_root):
    """The sha256 of everything the pictures read (the module's docstring)."""
    digest, add = _digest(VERSION + b" pictures")
    with open(dem_path, "rb") as handle:
        add("dem", handle.read())
    for path in sorted(glob.glob(os.path.join(gis_root, "**", "*"), recursive=True)):
        if os.path.isfile(path):
            with open(path, "rb") as handle:
                add("gis " + os.path.relpath(path, gis_root), handle.read())
    add("palette", json.dumps(recipe["palette"], sort_keys=True).encode())
    return digest.hexdigest()


def room_cells(rooms):
    """The (x, y) of every room, sorted: the cells the far rivers keep off (make())."""
    return sorted({(int(room["x"]), int(room["y"])) for room in rooms.values()})


def key_of(rooms, recipe, dem_path, gis_root, margin=24):
    """The sha256 of everything the warp level reads (the module's docstring)."""
    digest, add = _digest(VERSION + b" warp")
    add("pictures", key_pictures(recipe, dem_path, gis_root).encode())
    add("recipe", json.dumps({**{part: recipe.get(part) for part in RECIPE_PARTS},
                              "texels_per_room": recipe["heights"]["texels_per_room"], "margin": margin}, sort_keys=True).encode())
    add("rooms", json.dumps(fit_reads(rooms, recipe), sort_keys=True).encode())
    add("room cells", json.dumps(room_cells(rooms)).encode())
    return digest.hexdigest()


def make_pictures(recipe, dem_path, gis_root):
    """The pictures an entry holds: the heightmap, the ground, the classes (forest, marsh, water, roads) on the ME-DEM grid, and the heightmap small."""
    dem = arda_dem(dem_path)
    rasters = rasterise(dem, gis_root)
    return {"dem": dem, "ground": arda_pictures(dem, rasters, recipe["palette"]), "classes": arda_classes(rasters),
            "small": dem.resize((2000, 2000), Image.BOX)}


def make(rooms, recipe, dem_path, gis_root, margin, pictures):
    """Everything an entry of the warp level holds: the warp, and the pictures bent through it, as the bake's stages made them before B7."""
    box = recipe["box"]
    dem = pictures["dem"]
    warp, fit_report = fit_warp(rooms, recipe, gis_root, dem)
    grid = WarpGrid(warp, box["west"] - margin, box["east"] + margin, box["south"] - margin, box["north"] + margin)
    level = to_mume(dem.filter(ImageFilter.GaussianBlur(0.8)).convert("F"), grid, box, recipe["heights"]["texels_per_room"], Image.BILINEAR)
    per_room = box["ground_texels_per_room"]
    ground = pictures["ground"]
    ground_mume = to_mume(ground, grid, box, per_room, Image.BILINEAR, fill=ground.getpixel((0, 0)))
    masks = [to_mume(mask, grid, box, per_room, Image.BILINEAR, fill=fill)
             for mask, fill in zip(pictures["classes"], (0, 0, 255, 0))]
    # the far rivers, drawn in the warped frame on the box's texels (arda_rivers.py): the ground's river colour by coverage, the water class 200
    cover, river_report = far_rivers(grid, gis_root, recipe, box, per_room)
    fit_report["far_rivers"] = river_report
    # only where the mapped rooms do not own the land: none within 2.5 cells of a room's cell, whole from 4 (the hand courses and the rooms' own water lead there)
    cover = cover * room_ramp(room_distance(room_cells(rooms), box, per_room))
    ground_mume = paint_river(ground_mume, cover, recipe["palette"]["river"])
    masks[2] = grade_class(masks[2], cover)
    return {"fit_report": fit_report, "grid": grid, "small": pictures["small"], "level": level, "ground_mume": ground_mume, "masks": masks}


def _checksum(path, metadata, blob):
    digest = hashlib.sha256(os.path.basename(path).encode())
    digest.update(len(metadata).to_bytes(8, "big"))
    digest.update(metadata)
    digest.update(blob)
    return digest.digest()


def _holds(code, made, paths):
    """Whether every file of an entry's making is what it was and its code too; then both are handed to the records running."""
    if not (reads.unchanged(made, paths) and code_ran.hit(code)):
        return False
    reads.hand_on(made, paths)
    return True


def _read(path, paths):
    """Check the disk pickle before admitting it to the process cache."""
    try:
        with open(path[:-len(".pkl")] + ".code.json", "rb") as handle:
            metadata = handle.read()
        recorded = json.loads(metadata)
        code, made = recorded["code"], recorded["reads"]
        if not isinstance(code, dict) or not all(isinstance(v, str) for v in code.values()) or not isinstance(made, list):
            return None
        with open(path, "rb") as handle:
            data = handle.read()
        blob = memoryview(data)[:-32]
        if _checksum(path, metadata, blob) != data[-32:] or not _holds(code, made, paths):
            return None
        entry = pickle.loads(blob)
    except (OSError, KeyError, ValueError, TypeError, EOFError, pickle.UnpicklingError, AttributeError, ImportError, IndexError, OverflowError):
        return None
    return (entry, blob, code, made) if isinstance(entry, dict) else None


def _fetch(level, key, folder, build, places=None):
    """The entry of `level` for `key` as a fresh copy and "memory" | "disk" | "made". `places` {name: path}: the folders and files the making was
    handed, beside the checkout; the entry names a file under one by that name."""
    paths = dict(places or {}, **{CHECKOUT: PROJECT})
    name = ("pictures-" if level == "pictures" else "") + key + ".pkl"
    path = os.path.join(folder, name) if folder else None
    held = _MEMORY.get((level, key))
    if held is not None and _holds(held[1], held[2], paths):
        return pickle.loads(held[0]), "memory"
    cached = _read(path, paths) if path else None
    if cached is not None:
        entry, blob, code, made = cached
        source = "disk"
    else:
        with surface_resume.making("arda " + level, callers=False) as (recording, record):
            blob, source = pickle.dumps(build(), protocol=pickle.HIGHEST_PROTOCOL), "made"
            code = record.code()
        entry = pickle.loads(blob)
        made = recording.fingerprint(dict(reads.step_names(), **{at: name for name, at in paths.items()}))
        if path and code:
            try:
                listed = path[:-len(".pkl")] + ".code.json"
                if os.path.exists(listed):
                    os.remove(listed)
                metadata = json.dumps({"code": code, "reads": made}, sort_keys=True).encode()
                for target, data in ((path, blob), (listed, metadata)):
                    partial = "%s.%d.part" % (target, os.getpid())
                    with open(partial, "wb") as handle:
                        handle.write(data)
                        if target == path:
                            handle.write(_checksum(path, metadata, data))
                    os.replace(partial, target)
                prune(folder, level)
            except OSError as error:
                log("  ! the Arda cache was not written: %s" % error)
    if folder is not None:
        for held in [held for held in _MEMORY if held[0] == level]:
            del _MEMORY[held]
        if code:
            _MEMORY[(level, key)] = (blob, code, made)
    return entry, source


def prepared(rooms, recipe, dem_path, gis_root, margin):
    """The entry for these inputs (make()'s dict, a fresh copy) and where it came from: "memory", "disk" or "made"."""
    key = key_of(rooms, recipe, dem_path, gis_root, margin)
    folder = cache_dir()
    places = {name: at for name, at in ((DEM, dem_path), (GIS, gis_root)) if at}

    def build():
        def pictures():
            return make_pictures(recipe, dem_path, gis_root)
        entry, _ = _fetch("pictures", key_pictures(recipe, dem_path, gis_root), folder, pictures, places)
        return make(rooms, recipe, dem_path, gis_root, margin, entry)

    entry, source = _fetch("warp", key, folder, build, places)
    entry["key"] = key
    return entry, source


def prune(folder, level="warp"):
    """Only the KEEP[level] entries of the level made last stay."""
    entries = glob.glob(os.path.join(folder, "pictures-*.pkl" if level == "pictures" else "*.pkl"))
    if level != "pictures":
        entries = [path for path in entries if not os.path.basename(path).startswith("pictures-")]
    entries.sort(key=os.path.getmtime, reverse=True)
    for old in entries[KEEP[level]:]:
        for name in (old, old[:-len(".pkl")] + ".code.json"):
            try:
                os.remove(name)
            except OSError:
                pass
