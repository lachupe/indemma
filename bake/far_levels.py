from __future__ import annotations

import argparse
import json
import math
import os
import subprocess
import tempfile
import time
import zlib

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

from bake import cover_codecs as cc
from bake import cover_field
from bake import far_levels_file as flf
from bake import far_packed
from bake import land_table
from bake import room_rows
from bake import tile_pieces
from bake import world_io
from bake.tile_pieces import digest_of

STEP = "far_levels"
DRAWN_BY = "far_levels.drawn_by"
APRON = 4
LEVELS = (flf.level(2, 256, 3, APRON), flf.level(8, 256, 3, APRON), flf.level(32, 256, 3, APRON))
MARGIN_TEXELS = 2
HARNESS = "bake/steps/far_tiles.gd"
MACHINE_KEY = "FAR_TILES"
CELL = cover_field.CELL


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
    parts = flf.write(None, LEVELS, blobs, write_bytes=world.write_bytes)
    say("  far levels: %d tiles in %s" % (len(blobs), ", ".join("%s %.1f MB" % (p["file"], p["bytes"] / 1e6) for p in parts)))


def machine_allows():
    from bake import paths
    return paths.machine(MACHINE_KEY, "off") == "on"


def piece_inputs(release, store, map_path=None):
    from bake import land_inputs, paths
    from bake.store import Store, store_path
    store = store or Store(store_path())
    with store.tx() as tx:
        rows = room_rows.file_of(room_rows.read(tx))
    return {room_rows.OUT: rows, land_inputs.FILE: land_inputs.from_pieces(release, store, map_path or paths.map_path())}


def picture_sums(project=PROJECT):
    out = {}
    for rel in land_table.GROUND_MAPS.values():
        for name in (rel, rel + ".import"):
            path = os.path.join(project, name)
            if not os.path.exists(path):
                raise SystemExit("far levels: the ground picture %s is missing; the far tiles draw with it" % name)
            with open(path, "rb") as handle:
                out["asset." + name] = digest_of(handle.read())
    return out


def link_handed(release, jobs):
    for name in sorted(FILE_READS):
        os.symlink(os.path.join(os.path.abspath(release), name), os.path.join(jobs, name))


def godot_draw(release, inputs, say=print):
    def draw(window, todo):
        if not machine_allows():
            raise SystemExit("far levels: %d tiles to draw and this machine draws none (machine.conf %s=on, a capture-class GPU)" % (len(todo), MACHINE_KEY))
        from bake import paths
        with tempfile.TemporaryDirectory(dir=paths.machine("SCRATCH") or None) as jobs:
            link_handed(release, jobs)
            for name, data in inputs.items():
                with open(os.path.join(jobs, name), "wb") as handle:
                    handle.write(data)
            rows = []
            for key in todo:
                name = far_packed.tile_name(key)
                with open(os.path.join(jobs, "cover_%s.bin" % name), "wb") as handle:
                    handle.write(cover_pictures(window, key))
                rows.append({"name": name, "level": key[0], "x": key[1], "s": key[2], **LEVELS[key[0]]})
            with open(os.path.join(jobs, "jobs.json"), "w") as handle:
                json.dump({"tiles": rows}, handle)
            data = os.path.join(jobs, "data")
            os.makedirs(data)
            command = ["tools/headless_gpu_run.sh", "--gpu=auto", "--out=" + os.path.join(jobs, "run"), "--data=" + data, "--",
                       "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
            status = subprocess.call(["tools/godot_slot.sh"] + command, cwd=PROJECT)
            if status != 0:
                raise RuntimeError("far levels: the harness exited %d" % status)
            with open(os.path.join(jobs, "driver.json")) as handle:
                driver = json.load(handle).get("driver", "")
            drawn = {}
            for key in todo:
                path = os.path.join(jobs, "drawn_%s.bin" % far_packed.tile_name(key))
                if os.path.exists(path):
                    with open(path, "rb") as handle:
                        drawn[key] = handle.read()
            return drawn, driver
    return draw


FILE_READS = {
    "world.json": "tools/world_bake.py and the stages that write their entries: the box and the six files' specs",
    "height.bin": "tools/world_bake.py",
    "classes.bin": "tools/world_bake.py",
    "sea_mask.json": "bake/sea.py",
    "sea_mask.bin": "bake/sea.py",
    "faces.bin": "bake/face_kinds.py",
    "water.bin": "bake/planes_faces.py",
    "water_sheet.bin": "bake/water_verdict.py",
    "cover.bin": "bake/cover_stage.py",
    "surface_mask.bin": "bake/surface_io.py",
    "height_fine.bin": "the height step (tools/world_bake.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "world.var": "world.json's twin (bake/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "sea_mask.var": "sea_mask.json's twin (bake/sea.py, bake/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.var": "water.json's twin (bake/water_model.py, bake/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.json": "bake/water_model.py (the water spec); WorldSurface.load_file opens its twin; dies in FEAT.586",
}


class Handed:
    def __init__(self, world):
        self.world = world
        self.meta = self.spec("world.json")
        self.box = self.meta["box"]
        self.left, self.top = self.box["west"], -self.box["north"]

    def spec(self, name):
        return self.world.json(self.named(name))

    def raster(self, spec, depth=None, dtype=np.uint8):
        self.named(spec["file"])
        return world_io.read_raster(self.world, spec, dtype, depth)

    def named(self, name):
        if name not in FILE_READS:
            raise KeyError("far levels: %s is no file the far step may read (FILE_READS)" % name)
        return name

    def sums(self):
        return {"file." + name: digest_of(self.world.read_bytes(name)) for name in sorted(FILE_READS)}

    def cover(self):
        tex = self.raster(self.meta["surface"]["cover"], 4)
        T = cc.TEXELS_PER_CELL
        return cover_field.Window(tex[:, 0::T], tex[:, 1::T], tex[:, cc.REGION_TEXEL::T], self.left, self.top)

    def sea(self):
        return self.raster(self.spec("sea_mask.json"))

    def land(self):
        rows, cols = self.box["north"] - self.box["south"] + 1, self.box["east"] - self.box["west"] + 1
        sea = self.sea()
        per = sea.shape[0] // rows
        return Grid((sea.reshape(rows, per, cols, per) < 255).any(axis=(1, 3)), self.left, self.top)

    def grids(self):
        meta, surface = self.meta, self.meta["surface"]
        per = meta["classes"]["texels_per_room"]
        self.named(meta["height"]["file"])
        self.named(surface["mask"]["file"])
        self.named(surface["water"]["runs"])
        return {
            "height": Grid(world_io.read_coarse(self.world, meta), self.left, self.top, meta["height"]["texels_per_room"]),
            "classes": Grid(self.raster(meta["classes"], 4), self.left, self.top, per),
            "sea": Grid(self.sea(), self.left, self.top, per),
            "faces": Grid(self.raster(surface["faces"], 2), self.left, self.top, surface["faces"]["per_cell"]),
            "owned": Grid(world_io.read_mask(self.world, surface["mask"]), self.left, self.top),
            "water": Grid(self.world.labels, self.left, self.top, meta["height_fine"]["points_per_cell"]),
        }


def run(release, store=None, map_path=None, say=print):
    world = world_io.WorldFolder(release)
    handed = Handed(world)
    inputs = piece_inputs(release, store, map_path)
    sums = dict(handed.sums(), **{"piece." + name: digest_of(data) for name, data in inputs.items()}, **picture_sums())
    blobs = build(handed.cover(), handed.grids(), handed.land(), godot_draw(release, inputs, say), sums, store=store, say=say)
    export(world, blobs, say)
    world.flush()


def main(argv=None):
    parser = argparse.ArgumentParser(description="python3 -m bake.far_levels RELEASE: draw the far levels of a release folder and write far_levels.<n>.bin")
    parser.add_argument("release")
    parser.add_argument("--map", default=None)
    args = parser.parse_args(argv)
    run(args.release, map_path=args.map)


if __name__ == "__main__":
    main()
