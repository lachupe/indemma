from __future__ import annotations

import argparse
import json
import math
import os
import subprocess
import tempfile
import time
import zlib
from contextlib import closing, nullcontext

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import cover_codecs as cc
from bake.surface import cover_field
from bake.far import far_geometry as geo
from bake.far import far_levels_file as flf
from bake.far.far_world import FILE_READS, LOADED_UNDRAWN, link_handed
from bake.surface import land_table
from bake.shared import keyed_table, piece_runner, pool_size, tile_pieces
from bake.shared.tile_pieces import digest_of

STEP = "far_levels"
DRIVER = "driver"
APRON = 4
LEVELS = (geo.level(2, 256, 3, APRON), geo.level(8, 256, 3, APRON), geo.level(32, 256, 3, APRON))
MARGIN_TEXELS = 2
HEIGHT_RING = 204.0
CLASS_WANDER = 9.5
CLASS_WANDER_STEP = 19.0
FACES_WOBBLE = 15.0
LAND_REACH = 27.0
OWNED_REACH = 8.0
FIELDS_REACH = 26.0
SEA_LOD_LEAST = 1
LOD_SLACK = 0.5
NOTES = ("cover_src",)
HARNESS = "bake/steps/far_tiles.gd"
HARNESS_DONE = "^bake step: done, its output and table parts written$"
HARNESS_BOOT_S = 300
HARNESS_TILE_S = 10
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
    along = (np.arange(geo.side_of(level)) - level["apron"] + 0.5) * level["texel"]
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
    side = geo.side_of(level)
    points = cover_field.at_points(cut, pe, ps, land_table.FAR_FADE).reshape(side, side, cover_field.BYTES)[..., :cover_field.DRAWN_BYTES]
    return np.ascontiguousarray(points.reshape(side, side, cover_field.DRAWN_LAYERS, 4).transpose(2, 0, 1, 3)).tobytes()


def footprint(level, x, s, units):
    span, pad = span_of(level), level["apron"] * level["texel"] + units + level["texel"]
    c0 = math.floor((x * span - pad) / CELL + 0.5) - 1
    c1 = math.floor(((x + 1) * span + pad) / CELL + 0.5) + 2
    r0 = math.floor((s * span - pad) / CELL + 0.5) - 1
    r1 = math.floor(((s + 1) * span + pad) / CELL + 0.5) + 2
    return c0, c1, r0, r1


def implicit_lod(unit, texel, wander_step=0.0):
    rho = math.hypot(texel + wander_step, wander_step) / unit
    return max(0, math.ceil(math.log2(rho) + LOD_SLACK)) if rho > 0 else 0


def mip_reach(unit, lod, size):
    drift = max(int(n) - (1 << lod) * (int(n) >> lod) for n in size)
    return ((1.5 * (1 << lod) - 0.5) + drift) * unit


def reaches(level, grids):
    t = float(level["texel"])
    out = {"height": max(1.5 * t + 8.0, HEIGHT_RING), "faces": FACES_WOBBLE + t}
    if "classes" in grids:
        g = grids["classes"]
        unit = CELL / g.per_cell
        out["classes"] = CLASS_WANDER + mip_reach(unit, implicit_lod(unit, t, CLASS_WANDER_STEP), g.array.shape[:2])
    if "sea" in grids:
        g = grids["sea"]
        unit = CELL / g.per_cell
        out["sea"] = mip_reach(unit, max(SEA_LOD_LEAST, implicit_lod(unit, t)), g.array.shape[:2])
    for name in grids:
        if name.startswith("land."):
            out[name] = max(LAND_REACH, OWNED_REACH + t)
        elif name.startswith("fields."):
            out[name] = FIELDS_REACH
    return out


def places(value):
    if isinstance(value, dict):
        tag = value.get("#")
        if tag == "r2":
            x, y, w, h = (float(n) for n in value["v"])
            yield math.floor(x), math.ceil(x + w), -math.ceil(y + h), -math.floor(y)
        elif tag in ("v2i", "v3i"):
            x, y = int(value["v"][0]), int(value["v"][1])
            yield x, x, -y, -y
        else:
            for item in value.values():
                yield from places(item)
    elif isinstance(value, list):
        for item in value:
            yield from places(item)


def bounds(value):
    found = list(places(value))
    if not found:
        return None
    return min(f[0] for f in found), max(f[1] for f in found), min(f[2] for f in found), max(f[3] for f in found)


class Located:
    def __init__(self, items):
        self.keys = [key for key, box, _ in items]
        self.values = [value for _, _, value in items]
        held = np.array([box for _, box, _ in items], np.int64).reshape(-1, 4)
        self.c_lo, self.c_hi, self.r_lo, self.r_hi = held.T if len(held) else (np.zeros(0, np.int64),) * 4

    def meeting(self, rect):
        c0, c1, r0, r1 = rect
        hits = (self.c_lo < c1) & (self.c_hi >= c0) & (self.r_lo < r1) & (self.r_hi >= r0)
        return [(self.keys[n], self.values[n]) for n in np.flatnonzero(hits)]


class Rows:
    def __init__(self, section):
        from bake.layout import room_rows
        rooms = section.get(room_rows.ROOMS) or {}
        self.seen = {}
        for room, record in rooms.items():
            box = bounds(record.get("r"))
            self.seen[str(room)] = {"row": digest_of(record), "box": list(box) if box is not None else None}


class Reads:
    def __init__(self, land, cover, grids, rows=None, shared=None):
        self.land, self.cover, self.grids, self.rows = land, cover, grids, rows
        self.shared = dict(shared or {})

    def ctx(self):
        return {"levels": digest_of([sorted(level.items()) for level in LEVELS]), "fade": land_table.FAR_FADE, "method": land_table.FAR_METHOD,
                "field": digest_of((cover_field.VERSION, cover_field.BYTES, cover_field.REACH)),
                "bound": digest_of(sorted((name, grid.array.dtype.str, grid.array.shape, grid.left, grid.top, grid.per_cell)
                                          for name, grid in self.grids.items())), **self.shared}

    def window(self, key):
        level = LEVELS[key[0]]
        cover = cover_window(self.cover, cell_rect(level, key[1], key[2], cover_field.REACH))
        return digest_of((cover.base, cover.accent, cover.region))

    def tile(self, key):
        level = LEVELS[key[0]]
        reach = reaches(level, self.grids)
        reads = {"cover_src": self.window(key)}
        for name, grid in sorted(self.grids.items()):
            reads[name] = digest_of(grid.cut(footprint(level, key[1], key[2], reach[name])))
        return reads


def drawn_bytes(level):
    return geo.side_of(level) * geo.side_of(level) * 4 * level["passes"]


def moved_rooms(record):
    held = []
    for room in getattr(record, "moved", {}).get("rooms", ()):
        boxes = [r["box"] for r in (record.prev["room"].get(room), record.new["room"].get(room)) if r and r.get("box")]
        held.extend((room, box, None) for box in boxes)
    return Located(held)


def plan_report(record, keys, names, say=print):
    dirty = [k for k in keys if names[k] in record.dirty]
    counts = tile_pieces.reason_counts(record)
    moved = getattr(record, "moved", {"ctx": [], "rooms": []})
    say("far levels plan: %d of %d tiles to draw; reasons (tiles each): %s" % (
        len(dirty), len(keys), "; ".join("%s %d" % kv for kv in sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))) or "none"))
    say("far levels plan: changed: ctx %s; %d rooms %s" % (",".join(moved["ctx"]) or "same", len(moved["rooms"]),
                                                         " ".join(moved["rooms"][:40]) + (" ..." if len(moved["rooms"]) > 40 else "")))
    say("far levels plan: this run draws on %s; the kept tiles were drawn on %s" % (
        record.new["ctx"][DRIVER], record.prev["ctx"].get(DRIVER) or "no recorded driver"))
    rooms = moved_rooms(record)
    for k in dirty:
        level = LEVELS[k[0]]
        near = sorted({room for room, _ in rooms.meeting(footprint(level, k[1], k[2], FIELDS_REACH))})
        say("  %s texel %d: %s%s" % (names[k], level["texel"], "; ".join(record.why.get(names[k], [])),
                                    "; rooms changed here: " + " ".join(near) if near else ""))
    return dirty


class TileFiles:
    def __init__(self, reads, folder, say=print):
        self.reads, self.folder, self.say = reads, folder, say
        self.digests = {}
        os.makedirs(folder)

    def cover(self, key):
        return os.path.join(self.folder, "cover_%s.bin" % geo.tile_name(key))

    def drawn(self, key):
        return os.path.join(self.folder, "drawn_%s.bin" % geo.tile_name(key))

    def write_cover(self, key):
        made = cover_pictures(self.reads.cover, key)
        with open(self.cover(key), "wb") as handle:
            handle.write(made)
        return digest_of(made)

    def work_out(self, keys):
        todo = [key for key in keys if key not in self.digests]
        if not todo:
            return
        started = time.monotonic()
        piece_runner.as_done(self.write_cover, todo, pool_size.workers_for(STEP, len(todo)), self.digests.__setitem__, step=STEP, min_items=2)
        self.say("  far levels: %d cover fields worked out in %.1f s on %d workers" % (len(todo), time.monotonic() - started, piece_runner.RUNS[-1][2]))

    def compressed(self, key):
        with open(self.drawn(key), "rb") as handle:
            raw = handle.read()
        return zlib.compress(raw, 6) if len(raw) == drawn_bytes(LEVELS[key[0]]) else None


def tile_inputs(reads, keys, names, record, files):
    out, moved = {}, []
    for k in keys:
        now = out[names[k]] = reads.tile(k)
        prev = record.prev["tile_in"].get(names[k])
        if prev is not None and prev.get("cover_src") == now["cover_src"] and "field" in prev:
            now["field"] = prev["field"]
        elif prev is not None and names[k] in record.has_tile:
            moved.append(k)
    files.work_out(moved)
    for k in moved:
        out[names[k]]["field"] = files.digests[k]
    return out


def drawn_tiles(draw, files, todo, driver, say):
    started = time.monotonic()
    drew, failure = draw(files, todo)
    made = [k for k in todo if os.path.exists(files.drawn(k))]
    say("  far levels: Godot and the card drew %d of %d tiles in %.1f s on %s" % (len(made), len(todo), time.monotonic() - started, drew or "no driver"))
    if drew != driver:
        return {}, "it drew on %s, the run was planned on %s, so none of its tiles is kept" % (drew or "no driver", driver)
    started = time.monotonic()
    held = piece_runner.compute(STEP, made, files.compressed)
    say("  far levels: %d drawn tiles compressed in %.1f s on %d workers" % (len(made), time.monotonic() - started, piece_runner.RUNS[-1][2]))
    return {k: data for k, data in held.items() if data is not None}, failure


def draw_step(reads, keys, draw, folder, store=None, say=print, plan_only=False):
    names = {key: geo.tile_name(key) for key in keys}
    started = time.monotonic()
    driver = draw.driver(folder)
    say("  far levels: Godot named the driver in %.1f s: %s" % (time.monotonic() - started, driver))
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        files = TileFiles(reads, os.path.join(folder, "tiles"), say)
        record.plan([names[k] for k in keys], rooms=reads.rows.seen if reads.rows is not None else {}, ctx=dict(reads.ctx(), **{DRIVER: driver}),
                    tile_in=tile_inputs(reads, keys, names, record, files), rooms_decide=False, notes=NOTES)
        dirty = record.dirty
        if plan_only:
            return plan_report(record, keys, names, say)
        kept = record.kept_bytes([names[k] for k in keys if names[k] not in dirty])
        todo = [k for k in keys if names[k] not in kept]
        files.work_out(todo)
        drawn, failure = drawn_tiles(draw, files, todo, driver, say) if todo else ({}, "")
        missing = [k for k in todo if k not in drawn]
        replayed = [k for k in keys if k not in todo]
        say("  far levels (pieces, %s): %s" % (STEP, tile_pieces.summary(record, {names[k] for k in todo}, replayed)))
        outcomes = {names[k]: data for k, data in drawn.items()}
        outcomes.update({names[k]: None if record.source == STEP else kept[names[k]] for k in replayed})
        for k in drawn:
            record.new["tile_in"][names[k]]["field"] = files.digests[k]
        started = time.monotonic()
        record.finish(outcomes)
        say("  far levels: %d drawn tiles kept in the store in %.1f s" % (len(drawn), time.monotonic() - started))
        if failure or missing:
            raise RuntimeError("far levels: the harness drew %d of %d tiles and failed (%s); the %d drawn on %s are kept, a rerun draws the %d left"
                               % (len(drawn), len(todo), failure or "no reason given", len(drawn), driver, len(missing)))
        drawn.update({k: kept[names[k]] for k in replayed})
        return drawn
    finally:
        record.close()


def pack(drawn, store=None, say=print):
    from bake.far import far_packed
    return far_packed.pack_step(LEVELS, drawn, store, say)


def build(reads, draw, store=None, say=print, plan_only=False):
    from bake.shared import paths
    with tempfile.TemporaryDirectory(dir=paths.scratch()) as folder:
        drawn = draw_step(reads, tiles_of(reads.land), draw, folder, store, say, plan_only)
    if plan_only:
        return drawn
    return pack(drawn, store, say)


def export(out_dir, blobs, say=print):
    os.makedirs(out_dir, exist_ok=True)
    parts = flf.write(out_dir, LEVELS, blobs)
    say("  far levels: %d tiles in %s" % (len(blobs), ", ".join("%s %.1f MB" % (p["file"], p["bytes"] / 1e6) for p in parts)))


def machine_allows():
    from bake.shared import paths
    return paths.machine(MACHINE_KEY, "off") == "on"


def machine_refusal(todo=None):
    if machine_allows():
        return ""
    what = "%d tiles to draw and this machine draws none" % todo if todo is not None else "this machine draws no far tiles"
    return "far levels: %s (machine.conf %s=on, a capture-class GPU; tools/machine.sh --show)" % (what, MACHINE_KEY)


def raster_grids(meta, raw):
    from bake.far import far_rasters
    width, height = int(meta["width"]), int(meta["height"])
    left, top = int(meta["west"]), -int(meta["north"])
    out = {"fields." + name: Grid(np.frombuffer(raw[name], np.uint8).reshape(height, width, far_rasters.DEPTH), left, top)
           for name in far_rasters.FIELDS}
    return out


class Pieces:
    def __init__(self, input_dir, store, map_path=None):
        from bake.far import far_rasters
        from bake.land_inputs import land_inputs
        from bake.layout import room_rows
        from bake.shared import paths
        from bake.shared.store import Store, store_path
        source = closing(Store(store_path(), create=False)) if store is None else nullcontext(store)
        with source as handle:
            state = room_rows.read(handle.reader())
            self.land, images = land_inputs.from_pieces(input_dir, handle, map_path or paths.map_path())
            meta, raw = far_rasters.read(handle)
        self.rows = state[room_rows.SECTION]
        box = self.land.box
        held = tuple(int(meta[k]) for k in ("west", "north", "width", "height"))
        if held != (box.west, box.north, box.wide, box.deep):
            raise RuntimeError("far levels: the far rasters are of the box %s, the land's is %s: step 8g runs again"
                               % (held, (box.west, box.north, box.wide, box.deep)))
        self.grids = {"land." + name: Grid(image, box.west, -box.north) for name, image in images.items()}
        self.grids.update(raster_grids(meta, raw))
        self.files = dict(far_rasters.files(meta, raw), **{land_inputs.FILE: land_inputs.file_bytes(self.land, images)})

    def shared(self):
        from bake.land_inputs import land_inputs
        return {"land.format": digest_of((land_inputs.FORMAT, land_inputs.VERSION, self.land.box.key(), self.land.said)),
                "land.palette": digest_of(sorted(self.land.palette.items()))}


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


def harness_seconds(tiles):
    return HARNESS_BOOT_S + tiles * HARNESS_TILE_S


def harness_tail(run_out, lines=25):
    said = []
    for name in ("meta.txt", "godot.log"):
        path = os.path.join(run_out, name)
        if os.path.exists(path):
            with open(path, errors="replace") as handle:
                said.append("far levels: the end of the harness's %s:\n%s" % (name, "".join(handle.readlines()[-lines:])))
    return "\n".join(said) if said else "far levels: the harness left no log in %s" % run_out


class GodotDraw:
    def __init__(self, input_dir, inputs, say=print):
        self.input_dir, self.inputs, self.say = input_dir, inputs, say

    def driver(self, folder):
        refusal = machine_refusal()
        if refusal:
            raise SystemExit(refusal)
        driver, failure = self.run(os.path.join(folder, "driver"), [])
        if failure or not driver:
            raise RuntimeError("far levels: the harness named no GPU driver (%s); the tiles are keyed by the driver that draws them"
                               % (failure or "no driver.json"))
        return driver

    def __call__(self, files, todo):
        refusal = machine_refusal(len(todo))
        if refusal:
            raise SystemExit(refusal)
        return self.run(files.folder, todo)

    def run(self, jobs, todo):
        os.makedirs(jobs, exist_ok=True)
        if todo:
            link_handed(self.input_dir, jobs)
            for name, data in self.inputs.items():
                with open(os.path.join(jobs, name), "wb") as handle:
                    handle.write(data)
        rows = [{"name": geo.tile_name(key), "level": key[0], "x": key[1], "s": key[2], **LEVELS[key[0]]} for key in todo]
        with open(os.path.join(jobs, "jobs.json"), "w") as handle:
            json.dump({"tiles": rows}, handle)
        data = os.path.join(jobs, "data")
        os.makedirs(data)
        limit = harness_seconds(len(todo))
        run_out = os.path.join(jobs, "run")
        command = ["tools/headless_gpu_run.sh", "--gpu=auto", "--method=" + land_table.FAR_METHOD, "--out=" + run_out, "--data=" + data,
                   "--timeout=%d" % limit, "--done=" + HARNESS_DONE, "--",
                   "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
        parts = os.path.join(jobs, "parts")
        env = keyed_table.godot_env(parts, dict(os.environ, GODOT_SLOT_TIMEOUT=str(limit), GODOT_SLOT_UNCAPPED="1"))
        try:
            status = subprocess.call(["tools/godot_slot.sh"] + command, cwd=PROJECT, env=env)
            failure = "" if status == 0 else "the harness exited %d" % status
        except KeyboardInterrupt:
            failure = "interrupted"
        if not failure:
            try:
                keyed_table.hand(keyed_table.godot_parts(parts, 1))
            except keyed_table.PartsLost as lost:
                failure = str(lost)
        if failure:
            self.say(harness_tail(run_out))
        driver = ""
        if os.path.exists(os.path.join(jobs, "driver.json")):
            with open(os.path.join(jobs, "driver.json")) as handle:
                driver = json.load(handle).get("driver", "")
        return driver, failure


class Handed:
    def __init__(self, world):
        self.world = world
        self.meta = self.spec("world.json")
        self.box = self.meta["box"]
        self.left, self.top = self.box["west"], -self.box["north"]

    def spec(self, name):
        return self.world.json(self.named(name))

    def raster(self, spec, depth=None, dtype=np.uint8):
        from bake.shared import world_io
        self.named(spec["file"])
        return world_io.read_raster(self.world, spec, dtype, depth)

    def named(self, name):
        if name not in FILE_READS:
            raise KeyError("far levels: %s is no file the far step may read (FILE_READS)" % name)
        return name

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
        from bake.shared import world_io
        meta, surface = self.meta, self.meta["surface"]
        per = meta["classes"]["texels_per_room"]
        self.named(meta["height"]["file"])
        classes = self.raster(meta["classes"], 4)
        sea = self.sea()
        out = {
            "height": Grid(world_io.read_coarse(self.world, meta), self.left, self.top, meta["height"]["texels_per_room"]),
            "classes": Grid(classes, self.left, self.top, per),
            "faces": Grid(self.raster(surface["faces"], 2), self.left, self.top, surface["faces"]["per_cell"]),
        }
        if sea.shape == classes.shape[:2]:
            out["sea"] = Grid(sea, self.left, self.top, per)
        return out

    def shared(self):
        return {"box": digest_of(sorted(self.box.items())), "detail_baked": bool(self.meta["height"].get("detail_baked", False))}


def reads_of(handed, pieces, pictures):
    return Reads(handed.land(), handed.cover(), dict(handed.grids(), **pieces.grids), Rows(pieces.rows),
                 dict(handed.shared(), **pieces.shared(), **pictures))


def run(input_dir, out_dir, store=None, map_path=None, say=print, plan_only=False):
    from bake.shared import world_io
    started = time.monotonic()
    handed = Handed(world_io.WorldFolder(input_dir))
    pieces = Pieces(input_dir, store, map_path)
    reads = reads_of(handed, pieces, picture_sums())
    say("  far levels: the land, its rasters and the room rows read in %.1f s" % (time.monotonic() - started))
    blobs = build(reads, GodotDraw(input_dir, pieces.files, say), store=store, say=say, plan_only=plan_only)
    if plan_only:
        return blobs
    export(out_dir, blobs, say)


def main(argv=None):
    parser = argparse.ArgumentParser(description="python3 -m bake.far.far_levels --in=DIR --out=DIR: draw the far levels of the land in DIR and write far_levels.<n>.bin into the out folder")
    parser.add_argument("--in", dest="input_dir", default=None)
    parser.add_argument("--out", default=None)
    parser.add_argument("--map", default=None)
    parser.add_argument("--machine", action="store_true", help="draw nothing: exit 1 with one line where this machine draws no far tiles")
    parser.add_argument("--plan", action="store_true", help="draw and write nothing: list the tiles a run would draw, each with the parts and rooms that changed")
    args = parser.parse_args(argv)
    if args.machine:
        refusal = machine_refusal()
        if refusal:
            raise SystemExit(refusal)
        return
    if args.plan:
        if not args.input_dir:
            parser.error("--in is required")
        run(args.input_dir, None, map_path=args.map, plan_only=True)
        return
    if not args.input_dir or not args.out:
        parser.error("--in and --out are required")
    run(args.input_dir, args.out, map_path=args.map)


if __name__ == "__main__":
    main()
