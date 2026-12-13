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
from bake.far import far_levels_file as flf
from bake.far import far_packed
from bake.surface import land_table
from bake.layout import room_rows
from bake.shared import tile_pieces
from bake.shared import world_io
from bake.shared.common import UnionFind
from bake.shared.tile_pieces import digest_of

STEP = "far_levels"
DRAWN_BY = "far_levels.drawn_by"
APRON = 4
LEVELS = (flf.level(2, 256, 3, APRON), flf.level(8, 256, 3, APRON), flf.level(32, 256, 3, APRON))
MARGIN_TEXELS = 2
READ_REACH = 2
VOLATILE = frozenset(("sha256", "sha1", "bytes", "owned_cells", "runs_count", "points", "falls", "reaches", "steps", "untagged_cuts",
                      "sea_texels", "classes_sha256", "tiles", "plates", "corridor_count", "steep_walks", "cuts_made"))
WATER_DRAWN = ("rooms", "waded", "decks")
WORLD_READ = ("schema", "box", "height", "height_fine", "classes", "surface")
HARNESS = "bake/steps/far_tiles.gd"
HARNESS_DONE = "^far_tiles: [0-9]+ tiles in "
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
    points = cover_field.at_points(cut, pe, ps, land_table.FAR_FADE).reshape(side, side, cover_field.BYTES)[..., :cover_field.DRAWN_BYTES]
    return np.ascontiguousarray(points.reshape(side, side, cover_field.DRAWN_LAYERS, 4).transpose(2, 0, 1, 3)).tobytes()


def read_reach(level):
    return READ_REACH + math.ceil(level["texel"] / CELL)


def plain(value):
    return value["v"] if isinstance(value, dict) and value.get("#") in ("i", "f", "n") else value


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
        rooms = section.get(room_rows.ROOMS) or {}
        self.rank = {room: int(plain(record.get("k", -1))) for room, record in rooms.items()}
        self.behind = {room: bool(plain(record.get("b", False))) for room, record in rooms.items()}
        drawn = []
        self.seen = {}
        for room, record in rooms.items():
            box = bounds(record.get("r"))
            if box is not None and int(plain(record.get("z", -1))) == 0:
                drawn.append((room, box, digest_of({k: v for k, v in record.items() if k != "k"})))
            self.seen[str(room)] = {"row": digest_of(record), "box": list(box) if box is not None else None}
        self.rooms = Located(drawn)
        feet = section.get(room_rows.FEET) or {}
        self.feet = Located([(space, box, digest_of({k: v for k, v in record.items() if k != "watch"}))
                             for space, record in feet.items() for box in [bounds(record)] if box is not None])
        paths = section.get(room_rows.PATHS) or {}
        self.paths = Located([(str(key), box, (str(plain(record.get("from", ""))), str(plain(record.get("to", ""))), digest_of(record)))
                              for key, record in (paths.items() if isinstance(paths, dict) else enumerate(paths))
                              for box in [bounds(record)] if box is not None])

    def digest(self, rect):
        rooms = self.rooms.meeting(rect)
        paths = self.paths.meeting(rect)
        ranked = {room for room, _ in rooms} | {end for _, (a, b, _) in paths for end in (a, b)}
        order = {room: n for n, room in enumerate(sorted(ranked, key=lambda room: (self.rank.get(room, -1), room)))}
        return digest_of(([(room, order[room], record) for room, record in rooms], self.feet.meeting(rect),
                          [(key, order[a], order[b], self.behind.get(a, False), self.behind.get(b, False), record)
                           for key, (a, b, record) in paths]))


class Runs:
    def __init__(self, runs, values, left, top, per_cell):
        self.runs = np.asarray(runs, np.int64).reshape(-1, 4)
        self.values = np.asarray(values)
        self.starts = np.concatenate([[0], np.cumsum(self.runs[:, 2])[:-1]]).astype(np.int64) if len(self.runs) else np.zeros(0, np.int64)
        self.left, self.top, self.per_cell = int(left), int(top), int(per_cell)

    def cut(self, rect):
        c0, c1, r0, r1 = rect
        f = self.per_cell
        j0, j1, i0, i1 = (r0 - self.top) * f, (r1 - self.top) * f, (c0 - self.left) * f, (c1 - self.left) * f
        row, first, length, reach = self.runs.T
        a, b = np.maximum(first, i0), np.minimum(first + length, i1)
        at = np.flatnonzero((row >= j0) & (row < j1) & (b > a))
        n = b[at] - a[at]
        offsets = np.repeat(self.starts[at] + a[at] - first[at] - (np.cumsum(n) - n), n) + np.arange(int(n.sum()))
        return row[at] - j0, a[at] - i0, n, reach[at], self.values[offsets]


class Water:
    def __init__(self, doc):
        reaches = {int(r["id"]): r for r in doc.get("reaches") or []}
        steps = list(doc.get("steps") or []) + list(doc.get("falls") or [])
        sets = UnionFind()
        touching = {}
        for step in steps:
            ends = [int(step[k]) for k in ("upper", "lower") if k in step]
            for end in ends:
                touching.setdefault(end, []).append(step)
            if len(ends) == 2 and ends[0] in reaches and ends[1] in reaches:
                sets.join(ends[0], ends[1])
        groups = {}
        for r in reaches:
            groups.setdefault(sets.find(r), []).append(r)
        group_sums = {g: digest_of([reaches[r] for r in sorted(members)]) for g, members in groups.items()}
        self.per = {r: digest_of((reaches[r], touching.get(r, []), group_sums[sets.find(r)])) for r in reaches}

    def digest(self, ids):
        return digest_of([(int(r), self.per.get(int(r))) for r in sorted(set(int(i) for i in ids) - {0})])


def shape_of(value):
    if isinstance(value, dict):
        return {k: shape_of(v) for k, v in value.items() if k not in VOLATILE}
    if isinstance(value, list):
        return [shape_of(v) for v in value]
    return value


class Reads:
    def __init__(self, land, cover, grids, sheet=None, rows=None, water=None, shared=None):
        self.land, self.cover, self.grids, self.sheet, self.rows, self.water = land, cover, grids, sheet, rows, water
        self.shared = dict(shared or {})

    def ctx(self):
        return {"levels": digest_of([sorted(level.items()) for level in LEVELS]), "fade": land_table.FAR_FADE, "method": land_table.FAR_METHOD,
                "field": digest_of((cover_field.VERSION, cover_field.BYTES, cover_field.REACH)), "reach": READ_REACH, **self.shared}

    def tile(self, key):
        level = LEVELS[key[0]]
        cover = cover_window(self.cover, cell_rect(level, key[1], key[2], cover_field.REACH))
        reads = {"cover": digest_of((cover.base, cover.accent, cover.region))}
        rect = cell_rect(level, key[1], key[2], read_reach(level))
        cuts = {name: grid.cut(rect) for name, grid in sorted(self.grids.items())}
        reads.update({name: digest_of(cut) for name, cut in cuts.items()})
        reach_ids = [np.unique(cuts["water"])] if "water" in cuts else []
        if self.sheet is not None:
            sheet = self.sheet.cut(rect)
            reads["sheet"] = digest_of(sheet)
            reach_ids.append(np.unique(np.abs(sheet[3])))
        if self.rows is not None:
            reads["rows"] = self.rows.digest(rect)
        if self.water is not None:
            reads["reaches"] = self.water.digest(np.concatenate(reach_ids) if reach_ids else [])
        return reads


def drawn_bytes(level):
    return flf.side_of(level) * flf.side_of(level) * 4 * level["passes"]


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
    rooms = moved_rooms(record)
    for k in dirty:
        level = LEVELS[k[0]]
        near = sorted({room for room, _ in rooms.meeting(cell_rect(level, k[1], k[2], read_reach(level)))})
        say("  %s texel %d: %s%s" % (names[k], level["texel"], "; ".join(record.why.get(names[k], [])),
                                    "; rooms changed here: " + " ".join(near) if near else ""))
    return dirty


def draw_step(reads, keys, draw, store=None, say=print, plan_only=False):
    names = {key: far_packed.tile_name(key) for key in keys}
    record = tile_pieces.TileRecords(STEP, store=store)
    try:
        dirty = record.plan([names[k] for k in keys], rooms=reads.rows.seen if reads.rows is not None else {}, ctx=reads.ctx(),
                            tile_in={names[k]: reads.tile(k) for k in keys}, rooms_decide=False)
        if plan_only:
            return plan_report(record, keys, names, say)
        kept = record.kept_bytes([names[k] for k in keys if names[k] not in dirty])
        todo = [k for k in keys if names[k] not in kept]
        started = time.monotonic()
        got, driver, failure = draw(reads.cover, todo) if todo else ({}, "", "")
        drawn = {k: got[k] for k in todo if k in got and len(got[k]) == drawn_bytes(LEVELS[k[0]])}
        missing = [k for k in todo if k not in drawn]
        replayed = [k for k in keys if k not in todo]
        say("  far levels (pieces, %s): %s, %.1f s drawing" % (STEP, tile_pieces.summary(record, {names[k] for k in todo}, replayed),
                                                               time.monotonic() - started))
        outcomes = {names[k]: zlib.compress(drawn[k], 6) for k in drawn}
        outcomes.update({names[k]: None if record.source == STEP else kept[names[k]] for k in replayed})
        for k in drawn:
            record.d.put(DRAWN_BY, names[k], driver)
        for k in missing:
            record.d.remove(DRAWN_BY, names[k])
        record.finish(outcomes)
        if missing:
            raise RuntimeError("far levels: the harness drew %d of %d tiles and stopped (%s); the %d drawn are kept, a rerun draws the %d left"
                               % (len(drawn), len(todo), failure or "no reason given", len(drawn), len(missing)))
        out = {k: zlib.decompress(kept[names[k]]) for k in replayed}
        out.update(drawn)
        return out
    finally:
        record.close()


def build(reads, draw, store=None, say=print, plan_only=False):
    drawn = draw_step(reads, tiles_of(reads.land), draw, store, say, plan_only)
    if plan_only:
        return drawn
    return far_packed.pack_step(LEVELS, drawn, store, say)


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


class Pieces:
    def __init__(self, input_dir, store, map_path=None):
        from bake.land_inputs import land_inputs
        from bake.shared import paths
        from bake.shared.store import Store, store_path
        source = closing(Store(store_path(), create=False)) if store is None else nullcontext(store)
        with source as handle:
            state = room_rows.read(handle.reader())
            self.land, images = land_inputs.from_pieces(input_dir, handle, map_path or paths.map_path())
        self.rows = state[room_rows.SECTION]
        box = self.land.box
        self.grids = {"land." + name: Grid(image, box.west, -box.north) for name, image in images.items()}
        self.files = {room_rows.OUT: room_rows.file_of(state), land_inputs.FILE: land_inputs.file_bytes(self.land, images)}

    def shared(self):
        from bake.land_inputs import land_inputs
        return {"land.format": digest_of((land_inputs.FORMAT, land_inputs.VERSION, self.land.box.key(), self.land.said)),
                "land.palette": digest_of(sorted(self.land.palette.items())), "land.plate_cuts": digest_of(self.land.partial),
                "rows.paths_drawn": bool(plain(self.rows.get("paths_drawn", False)))}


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


def link_handed(input_dir, jobs):
    for name in sorted(FILE_READS):
        os.symlink(os.path.join(os.path.abspath(input_dir), name), os.path.join(jobs, name))
    for name in sorted(LOADED_UNDRAWN):
        path = os.path.join(os.path.abspath(input_dir), name)
        if os.path.exists(path):
            os.symlink(path, os.path.join(jobs, name))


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


def godot_draw(input_dir, inputs, say=print):
    def draw(window, todo):
        refusal = machine_refusal(len(todo))
        if refusal:
            raise SystemExit(refusal)
        from bake.shared import paths
        with tempfile.TemporaryDirectory(dir=paths.scratch()) as jobs:
            link_handed(input_dir, jobs)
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
            limit = harness_seconds(len(todo))
            run_out = os.path.join(jobs, "run")
            command = ["tools/headless_gpu_run.sh", "--gpu=auto", "--method=" + land_table.FAR_METHOD, "--out=" + run_out, "--data=" + data,
                       "--timeout=%d" % limit, "--done=" + HARNESS_DONE, "--",
                       "--script", "res://" + HARNESS, "--", "--jobs=" + jobs]
            env = dict(os.environ, GODOT_SLOT_TIMEOUT=str(limit), GODOT_SLOT_UNCAPPED="1")
            try:
                status = subprocess.call(["tools/godot_slot.sh"] + command, cwd=PROJECT, env=env)
                failure = "" if status == 0 else "the harness exited %d" % status
            except KeyboardInterrupt:
                failure = "interrupted"
            if failure:
                say(harness_tail(run_out))
            driver = ""
            if os.path.exists(os.path.join(jobs, "driver.json")):
                with open(os.path.join(jobs, "driver.json")) as handle:
                    driver = json.load(handle).get("driver", "")
            drawn = {}
            for key in todo:
                path = os.path.join(jobs, "drawn_%s.bin" % far_packed.tile_name(key))
                if os.path.exists(path):
                    with open(path, "rb") as handle:
                        drawn[key] = handle.read()
            return drawn, driver, failure
    return draw


FILE_READS = {
    "world.json": "tools/world_bake.py and the stages that write their entries: the box and the six files' specs",
    "height.bin": "tools/world_bake.py",
    "classes.bin": "tools/world_bake.py",
    "sea_mask.json": "bake/land/sea.py",
    "sea_mask.bin": "bake/land/sea.py",
    "faces.bin": "bake/planes/face_kinds.py",
    "water.bin": "bake/planes/planes_faces.py",
    "water_sheet.bin": "bake/water/water_verdict.py",
    "cover.bin": "bake/surface/cover_stage.py",
    "surface_mask.bin": "bake/surface/surface_io.py",
    "height_fine.bin": "the height step (tools/world_bake.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "world.var": "world.json's twin (bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "sea_mask.var": "sea_mask.json's twin (bake/land/sea.py, bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.var": "water.json's twin (bake/water/water_model.py, bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.json": "bake/water/water_model.py (the water spec); WorldSurface.load_file opens its twin; dies in FEAT.586",
}


LOADED_UNDRAWN = {
    "land_cells.bin": "WorldSurface.load_land_cells; load_file refuses without it",
    "side_banks.var": "WorldSurface.load_side_banks; load_file refuses without it",
    "side_banks.json": "side_banks.var's twin",
    "cuts.bin": "bake/surface_io.py; WorldSurface.load_cuts",
    "ledges.json": "WorldSurface.load_ledges",
    "ledges.var": "ledges.json's twin",
    "heights.json": "WorldSurface.load_fine (BakeFolder.heights_path)",
    "heights.var": "heights.json's twin",
    "massifs.json": "WorldSurface.load_massifs",
    "massifs.var": "massifs.json's twin",
    "surface.json": "WorldSurface.load_ownership",
    "surface.var": "surface.json's twin",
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
        self.named(meta["height_fine"]["file"])
        self.named(surface["mask"]["file"])
        self.named(surface["water"]["runs"])
        fine = meta["height_fine"]["points_per_cell"]
        return {
            "height": Grid(world_io.read_coarse(self.world, meta), self.left, self.top, meta["height"]["texels_per_room"]),
            "fine": Grid(self.world.fine, self.left, self.top, fine),
            "classes": Grid(self.raster(meta["classes"], 4), self.left, self.top, per),
            "sea": Grid(self.sea(), self.left, self.top, per),
            "faces": Grid(self.raster(surface["faces"], 2), self.left, self.top, surface["faces"]["per_cell"]),
            "owned": Grid(world_io.read_mask(self.world, surface["mask"]), self.left, self.top),
            "water": Grid(self.world.labels, self.left, self.top, fine),
        }

    def sheet(self):
        spec = self.meta["surface"]["water_sheet"]
        raw = zlib.decompress(self.world.read_bytes(self.named(spec["file"])))
        count = int(spec["runs_count"])
        runs = np.frombuffer(raw, "<i4", count * 4)
        values = np.frombuffer(raw, "<f2", int(spec["points"]), count * 16)
        return Runs(runs, values, self.left, self.top, self.meta["height_fine"]["points_per_cell"])

    def water(self):
        return self.spec(self.meta["surface"]["water"]["file"])

    def shared(self):
        water = self.water()
        return {"spec.world": digest_of(shape_of({k: self.meta[k] for k in WORLD_READ if k in self.meta})),
                "spec.sea": digest_of(shape_of(self.spec("sea_mask.json"))),
                "water.drawn": digest_of({k: water.get(k) for k in WATER_DRAWN})}


def reads_of(handed, pieces, pictures):
    return Reads(handed.land(), handed.cover(), dict(handed.grids(), **pieces.grids), handed.sheet(), Rows(pieces.rows),
                 Water(handed.water()), dict(handed.shared(), **pieces.shared(), **pictures))


def run(input_dir, out_dir, store=None, map_path=None, say=print, plan_only=False):
    handed = Handed(world_io.WorldFolder(input_dir))
    pieces = Pieces(input_dir, store, map_path)
    blobs = build(reads_of(handed, pieces, picture_sums()), godot_draw(input_dir, pieces.files, say), store=store, say=say, plan_only=plan_only)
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
