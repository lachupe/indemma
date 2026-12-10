from __future__ import annotations

import argparse
import json
import math
import os
import subprocess
import sys
import tempfile
import time
import zlib

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)

from bake import cover_codecs as cc  # noqa: E402
from bake import cover_field  # noqa: E402
from bake import far_levels_file as flf  # noqa: E402
from bake import far_packed  # noqa: E402
from bake import land_table  # noqa: E402
from bake import tile_pieces  # noqa: E402
from bake import world_io  # noqa: E402
from bake.tile_pieces import digest_of  # noqa: E402

STEP = "far_levels"
DRAWN_BY = "far_levels.drawn_by"
APRON = 4
LEVELS = (flf.level(2, 256, 3, APRON), flf.level(8, 256, 3, APRON), flf.level(32, 256, 3, APRON))
MARGIN_TEXELS = 2
HARNESS = "bake/steps/far_tiles.gd"
MACHINE_KEY = "FAR_TILES"
CELL = cover_field.CELL
SEA_MASK = "sea_mask.json"


class Grid:
    def __init__(self, array, left, top, per_cell=1):
        self.array = array
        self.left = int(left)
        self.top = int(top)
        self.per_cell = int(per_cell)

    def cut(self, rect):
        c0, c1, r0, r1 = rect
        f = self.per_cell
        rows, cols = self.array.shape[:2]
        j0, j1 = min(max((r0 - self.top) * f, 0), rows), min(max((r1 - self.top) * f, 0), rows)
        i0, i1 = min(max((c0 - self.left) * f, 0), cols), min(max((c1 - self.left) * f, 0), cols)
        return self.array[j0:j1, i0:i1]


def span_of(level):
    return level["texel"] * level["tile"]


def tiles_of(land):
    rows, cols = land.array.shape[:2]
    e0, e1 = CELL * land.left - CELL / 2, CELL * (land.left + cols) - CELL / 2
    s0, s1 = CELL * land.top - CELL / 2, CELL * (land.top + rows) - CELL / 2
    keys = []
    for index, level in enumerate(LEVELS):
        span = span_of(level)
        for s in range(math.floor(s0 / span), math.ceil(s1 / span)):
            for x in range(math.floor(e0 / span), math.ceil(e1 / span)):
                if land.cut(cell_rect(level, x, s, 1)).any():
                    keys.append((index, x, s))
    return keys


def texel_points(level, x, s):
    along = (np.arange(flf.side_of(level)) - level["apron"] + 0.5) * level["texel"]
    return np.meshgrid(x * span_of(level) + along, s * span_of(level) + along)


def cell_rect(level, x, s, reach):
    span, pad = span_of(level), (MARGIN_TEXELS + level["apron"]) * level["texel"]
    c0 = math.floor((x * span - pad) / CELL + 0.5) - reach
    c1 = math.floor(((x + 1) * span + pad) / CELL + 0.5) + reach + 1
    r0 = math.floor((s * span - pad) / CELL + 0.5) - reach
    r1 = math.floor(((s + 1) * span + pad) / CELL + 0.5) + reach + 1
    return c0, c1, r0, r1


def cover_window(window, rect):
    c0, c1, r0, r1 = rect
    return window.cut(c0, r0, c1 - c0, r1 - r0)


def cover_pictures(window, key):
    level = LEVELS[key[0]]
    pe, ps = texel_points(level, key[1], key[2])
    cut = cover_window(window, cell_rect(level, key[1], key[2], cover_field.REACH))
    side = flf.side_of(level)
    points = cover_field.at_points(cut, pe, ps, land_table.FAR_FADE).reshape(side, side, cover_field.BYTES)
    return np.ascontiguousarray(points.reshape(side, side, cover_field.LAYERS, 4).transpose(2, 0, 1, 3)).tobytes()


def tile_reads(window, grids, key):
    level = LEVELS[key[0]]
    cover = cover_window(window, cell_rect(level, key[1], key[2], cover_field.REACH))
    reads = {"cover": digest_of((cover.base, cover.accent, cover.region))}
    rect = cell_rect(level, key[1], key[2], 0)
    reads.update({name: digest_of(grid.cut(rect)) for name, grid in sorted(grids.items())})
    return reads


def drawn_bytes(level):
    return flf.side_of(level) * flf.side_of(level) * 4 * level["passes"]


def draw_step(window, grids, keys, draw, ctx, store=None, say=print):
    names = {key: far_packed.tile_name(key) for key in keys}
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        dirty = record.plan([names[k] for k in keys], ctx=ctx, tile_in={names[k]: tile_reads(window, grids, k) for k in keys})
        kept = record.kept_bytes([names[k] for k in keys if names[k] not in dirty])
        todo = [k for k in keys if names[k] not in kept]
        started = time.monotonic()
        drawn, driver = (draw(window, todo) if todo else ({}, ""))
        missing = [k for k in todo if k not in drawn or len(drawn[k]) != drawn_bytes(LEVELS[k[0]])]
        if missing:
            raise RuntimeError("far levels: the harness drew %d of %d tiles (first missing %s)" % (len(todo) - len(missing), len(todo), names[missing[0]]))
        replayed = [k for k in keys if k not in drawn]
        say("  far levels (pieces, %s): %s, %.1f s drawing" % (STEP, tile_pieces.summary(record, {names[k] for k in todo}, replayed),
                                                               time.monotonic() - started))
        outcomes = {names[k]: zlib.compress(drawn[k], 6) for k in todo}
        outcomes.update({names[k]: None if record.source == STEP else kept[names[k]] for k in replayed})
        for k in todo:
            record.d.put(DRAWN_BY, names[k], driver)
        record.finish(outcomes)
        out = {k: zlib.decompress(kept[names[k]]) for k in replayed}
        out.update(drawn)
        return out
    finally:
        record.close()


def build(window, grids, land, draw, pictures=None, store=None, say=print):
    keys = tiles_of(land)
    ctx = {"levels": digest_of([sorted(level.items()) for level in LEVELS]), "fade": land_table.FAR_FADE,
           "field": digest_of((cover_field.VERSION, cover_field.BYTES, cover_field.REACH)), **(pictures or {})}
    drawn = draw_step(window, grids, keys, draw, ctx, store, say)
    return far_packed.pack_step(LEVELS, drawn, store, say)


def export(world, blobs, say=print):
    spec = flf.write(None, LEVELS, blobs, write_bytes=world.write_bytes)
    say("  far levels: %d tiles in %s" % (len(blobs), ", ".join("%s %.1f MB" % (p["file"], p["bytes"] / 1e6) for p in spec["parts"])))
    return spec


def machine_allows():
    from bake import paths
    return paths.machine(MACHINE_KEY, "off") == "on"


def godot_draw(release, say=print):
    def draw(window, todo):
        if not machine_allows():
            raise SystemExit("far levels: this machine does not draw far tiles (machine.conf %s=on on a capture-class GPU)" % MACHINE_KEY)
        from bake import paths
        with tempfile.TemporaryDirectory(dir=paths.machine("SCRATCH") or None) as jobs:
            rows = []
            for key in todo:
                name = far_packed.tile_name(key)
                with open(os.path.join(jobs, "cover_%s.bin" % name), "wb") as handle:
                    handle.write(cover_pictures(window, key))
                rows.append({"name": name, "level": key[0], "x": key[1], "s": key[2], **LEVELS[key[0]]})
            with open(os.path.join(jobs, "jobs.json"), "w") as handle:
                json.dump({"world": os.path.abspath(release), "fade": land_table.FAR_FADE, "tiles": rows}, handle)
            data = os.path.join(jobs, "data")
            os.makedirs(data)
            command = ["tools/headless_gpu_run.sh", "--gpu=auto", "--out=" + os.path.join(jobs, "run"), "--data=" + data, "--",
                       "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
            status = subprocess.call(["tools/godot_slot.sh"] + command, cwd=PROJECT)
            if status != 0:
                raise RuntimeError("far levels: the harness exited %d" % status)
            with open(os.path.join(jobs, "done.json")) as handle:
                driver = json.load(handle).get("driver", "")
            drawn = {}
            for key in todo:
                path = os.path.join(jobs, "drawn_%s.bin" % far_packed.tile_name(key))
                if os.path.exists(path):
                    with open(path, "rb") as handle:
                        drawn[key] = handle.read()
            return drawn, driver
    return draw


def cover_of(world):
    meta = world.meta()
    tex = world_io.read_raster(world, meta["surface"]["cover"], depth=4)
    T = cc.TEXELS_PER_CELL
    box = meta["box"]
    return cover_field.Window(tex[:, 0::T], tex[:, 1::T], tex[:, cc.REGION_TEXEL::T], box["west"], -box["north"])


def land_of(world):
    box = world.meta()["box"]
    sea = world_io.read_raster(world, world.json(SEA_MASK))
    rows, cols = box["north"] - box["south"] + 1, box["east"] - box["west"] + 1
    per = sea.shape[0] // rows
    land = (sea.reshape(rows, per, cols, per) < 255).any(axis=(1, 3))
    return Grid(land, box["west"], -box["north"])


def grids_of(world):
    meta = world.meta()
    box, surface = meta["box"], meta["surface"]
    left, top = box["west"], -box["north"]
    paint = surface["paint"]
    paint_left, paint_top = paint["cells"][0], -paint["cells"][3]
    grids = {
        "height": Grid(world_io.read_coarse(world, meta), left, top, meta["height"]["texels_per_room"]),
        "classes": Grid(world.raster("classes", depth=4), left, top, meta["classes"]["texels_per_room"]),
        "sea": Grid(world_io.read_raster(world, world.json(SEA_MASK)), left, top, meta["classes"]["texels_per_room"]),
        "faces": Grid(world.raster(surface["faces"], depth=2), left, top, surface["faces"]["per_cell"]),
        "owned": Grid(world_io.read_mask(world, surface["mask"]), left, top),
        "water": Grid(world.labels, left, top, meta["height_fine"]["points_per_cell"]),
        "paint_classes": Grid(world.raster(paint["classes"], depth=4), paint_left, paint_top, paint["classes"]["per_cell"]),
        "paint_points": Grid(world.raster(paint["points"], depth=4), paint_left, paint_top, paint["points"]["per_cell"]),
        "paint_ways": Grid(world.raster(paint["ways"], depth=4), paint_left, paint_top, paint["ways"]["per_cell"]),
    }
    return grids


def pictures_of(world):
    meta = world.meta()
    surface = meta["surface"]
    named = {"height": meta["height"], "classes": meta["classes"], "sea": world.json(SEA_MASK), "faces": surface["faces"],
             "owned": surface["mask"], "water": surface["water"], "water_sheet": surface["water_sheet"],
             "paint_classes": surface["paint"]["classes"], "paint_points": surface["paint"]["points"],
             "paint_ways": surface["paint"]["ways"], "cover": surface["cover"]}
    return {"picture." + name: digest_of(world.read_bytes(spec.get("runs") or spec["file"])) for name, spec in sorted(named.items())}


def run(release, store=None, say=print):
    world = world_io.WorldFolder(release)
    blobs = build(cover_of(world), grids_of(world), land_of(world), godot_draw(release, say), pictures_of(world), store=store, say=say)
    meta = world.load("world.json")
    meta["surface"]["far_levels"] = export(world, blobs, say)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    world.flush()


def main(argv=None):
    parser = argparse.ArgumentParser(description="draw the far levels of a release folder and write far_levels.<n>.bin")
    parser.add_argument("release")
    args = parser.parse_args(argv)
    run(args.release)


if __name__ == "__main__":
    main()
