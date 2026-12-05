#!/usr/bin/env python3
"""The land between the rooms as one solved surface (docs/current/bake-pipeline.md, "The surface"; design: storage/height-field/design/surface.md,
prototype: storage/height-field/proto/).

world_bake.py calls build() after the old stamping (fine_field) has told it the floors; this module throws the old flat squares away
and solves a smooth surface that passes through the plates (blobs at the rooms' floors), the walked corridors, the cuts (cliffs that
wander off the cell lines), the hand's summits, ridges and water. Two modes over the same constraints, numpy only (no scipy):

  quick    the plates, corridors and cut top/foot stamped as fixed values, then a few red-black SOR sweeps of the membrane that do not cross a cut
  release  the spline in tension per tile with overlaps: (1-T) |Lap r|^2 + T |grad r|^2 + soft terms + eps r^2, cuts removed from both
           stencil terms, conjugate gradients from the quick solution (fixed iteration cap), the constraints projected back, drainage

Units: a cell is 16 world units, a fine point every 2; (i, j) are points of the whole box (i east, j south). Radii and widths are in
units unless a name ends in _pt. Everything is deterministic: fixed tile order, float64 solves, the noise from the hashed lattice.

    python3 tools/surface_bake.py --inputs DUMP.npz-dir --mode release --save DIR     # re-run from the bake's dump (world_bake --surface-dump)
"""
from __future__ import annotations

import collections
import hashlib
import json
import math
import os
import sys
import time

# One thread for OpenMP before numpy loads it: a forked child's large sort would wait on its parent's OpenMP team (world_bake.py).
os.environ.setdefault("OMP_NUM_THREADS", "1")

import numpy as np  # noqa: E402

from bake.common import CpuLaps, log, durations_line  # noqa: E402,F401
from bake.common import env  # noqa: E402
from bake.grid import FINE  # noqa: E402,F401
# the bake's lattice noise, same arithmetic as world_bake's (one copy, bake/noise.py)
from bake.noise import _lattice, smoothstep, value_noise  # noqa: E402,F401
from bake.surface_recipe import (BLADE_DROP, BLADE_WIDTH, BRIDGE_HALF, BRIDGE_REACH, CG_ITERATIONS, CG_TOL, CLASS_OF, LAND_BLOCK_CELLS, COVER_OVER_COR,  # noqa: E402,F401
                                 COVER_RISE, COVER_RISE_COR, CUT_GRADE, CUT_OFF_LINE, EPS,
                                 FACE_DEEP, FACE_ICONS, FACE_SAMPLE, FACE_TOP, G, GORGE_DEPTH, GORGE_HALF, GORGE_REACH_CELLS,
                                 G_CLIMB, G_WALK, HALF, MARSH_WORDS, MOB_RING, OVERLAP_CELLS, PLATE_CLEAR,
                                 PORTAL_ROOM, R0, ROCK_NAMES, ROCK_STAND, R_MIN, SADDLE_BLUR, SADDLE_REACH, SADDLE_T, SADDLE_W,
                                 SEED, SOR_OMEGA, SOR_SWEEPS, SQUEEZE_SHARE, STAIR_RECT, STEEP_CUT, SUMMIT_TOP, TILE_CELLS,
                                 TILT_MAX, T_OF, UNIT, WATERY_WORDS, WIDTH)
from bake.surface_math import (Upsampler, _shift2, ang_dir, bilinear, blur, box_blur, circle_extreme, detail_of, east_units,  # noqa: E402,F401
                               inpaint, nearest_value, north_units)
from bake.grid import rects_meet, rects_overlap  # noqa: E402,F401
from bake import ctx  # noqa: E402
from bake.ridge_lips import lip_cuts, why_text as lip_why_text  # noqa: E402
from bake import surface_resume  # noqa: E402
from bake.constraints_cache import constraints  # noqa: E402,F401  (the one way to take the whole map's constraints)
from bake import open_sides as OS  # noqa: E402
from bake.ctx import CORE, SurfaceContext, OVERLAP, _pool, point_cell, chunks, pmap, pt_of, tiles_of  # noqa: E402,F401
from bake.surface_plates import (BRIDGE_UNDER, FLOOR_OVER, PLATE_TERRAINS, RectIndex, TERRACE_WANDER, base_at, base_points,  # noqa: E402,F401
                                 bridge_plate, class_of, make_rooms, miniature_terraces, plate_plane, plate_rule, plate_sd,
                                 radius_at, rim_of, wet_at)
from bake.surface_corridors import bezier, corridor, plate_outside, walked_pairs  # noqa: E402,F401
from bake.surface_cuts import (DOOR_DEEP, DOOR_HALF, DOOR_LEAN, DOOR_WANDER, SIDE_BEARINGS, SIDE_NAME, SIDE_VEC, clearance,  # noqa: E402,F401
                               cut_fractions, door_area, door_point, edge_fractions, face_area, lattice_edges, make_area,
                               make_cut, portal_face, room_cuts, side_line)
from bake.surface_features import (drop_kind, open_sides_sets, open_water_areas, re_search, ridge_areas,  # noqa: E402,F401
                                   summit_features, water_areas)
from bake import canyon_gorge  # noqa: E402
from bake import house_pads, socket_bed, socket_fit  # noqa: E402
from bake.surface_window import (BAND_OFF_WALK, COVER_LOOK, JOIN_FLOORS, JOIN_REACH, bilinear_pts, cut_cover, cut_joins,  # noqa: E402,F401
                                 objects_for_window, raster_areas, raster_corridors, raster_cuts, raster_plates, raster_summits,
                                 river_distance, strip_coords, tension_window, tile_weight, window_B, window_of)
from bake.surface_window import block_of  # noqa: E402,F401
from bake.surface_solve import lap, quick_solve, release_solve  # noqa: E402,F401
from bake.surface_blades import (BLADE_BANK, BLADE_PLATE_SKIRT, BLADE_WALK_SKIRT, BLADE_WAYS, CRAG_CLEAR, CRAG_HIGH,  # noqa: E402,F401
                                 CRAG_HIGH_MOST, CRAG_MOST, CRAG_SCALES, CRAG_STEEP, FIN_WAYS, GLOBAL_BLADE_DROP,
                                 GLOBAL_BLADE_WIDTH, NOTCH_BACK, NOTCH_FLAT, NOTCH_OUT, NOTCH_SIDE, NOTCH_UNDER,
                                 NOTCH_WALL, WATER_FIN_DROP, _keep_job, blade_skirt, crag_all, held_points, notch_ledges, unblade,
                                 unblade_all)
from bake.surface_tile import VERSION, encode_tile, tile_digest, tile_job, tile_key  # noqa: E402,F401
from bake import surface_pieces  # noqa: E402
from bake import constraint_pieces  # noqa: E402
from bake.solver import GRID, on_grid  # noqa: E402  (the one owner of the height grid, ADR 0260)
from bake.surface_rivers import _drain_bump, drain_flows, finish_rivers, held_skirt  # noqa: E402,F401
from bake.surface_borders import (BORDER_BED, BORDER_CLEAR, BORDER_CODES, BORDER_HW_MAX, BORDER_HW_MIN, BORDER_KIND,  # noqa: E402,F401
                                  BORDER_OFF_LINE, BORDER_RAMP, BORDER_RANK, BORDER_WANDER, BORDER_WATER_BERTH, BORDER_WET,
                                  WET_NAMES, _border_chunk, _border_corridors, border_class, border_kind, border_relief,
                                  border_side, on_cells, EDGE_FIELDS, edge_keys, edge_records)
from bake.surface_paint import (CELL_HOLD, PAINT_CLASS_TEXELS, PAINT_MARGIN, PATH_BEARING, PATH_CLAIM, PATH_CLAIM_KIND, PATH_HALF,  # noqa: E402,F401
                                PATH_JOIN_REACH, PATH_KIND_FADE, PATH_MEANDER, PATH_MEANDER_HOLD, PATH_NOISE, PATH_RANGE,
                                PATH_RUN_OUT_SAMPLES, PATH_SHARE, PATH_SMOOTH, PATH_STRAIGHT, PATH_UNMARKED, PATH_WIDTH_FLOOR,
                                PATH_WIDTH_VARY, PLATE_NOISE, PLATE_SOFT, WAY_REACH, WAY_SCALE, WET_FAR, WET_NEAR, WET_NOISE,
                                _edge_lines, _end_bearing, _gauss_smooth, _meander, _run_out, paint_area, paint_classes,
                                paint_classes_cells, paint_classes_layer, paint_layers, paint_paths, paint_stats, paint_tile, path_half, path_kind_of,
                                way_of, way_routes, wet_room)
from bake.surface_outputs import owned_cells, rock_channels, surface_documents  # noqa: E402,F401


# =============================================================================================================================
# The whole build
# =============================================================================================================================
def pin_hash_seed():
    """A deterministic bake (the coordinator, 2026-10-18: two runs of the same code gave different grids): Python hashes strings with a seed
    of its own each run, so a set or dict of room ids iterates in another order and the water's reaches (water_bake) came out otherwise in
    two runs of the same inputs. A bake run as a script starts itself again with PYTHONHASHSEED=0 when it was not set so; the forked
    workers inherit it. Checked by baking twice and comparing the grid's sha (MUME_BAKE_TRACE=1 prints it after each stage)."""
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.argv)


def trace(say, stage, h):
    """MUME_BAKE_TRACE=1: the grid's sha256 after each stage of build(), to find where two runs part (a deterministic bake)."""
    if env("MUME_BAKE_TRACE"):
        say("  trace %s %s" % (stage, hashlib.sha256(np.ascontiguousarray(h).tobytes()).hexdigest()[:16]))


def _plate_chunk(ids):
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    return [plate_rule(C, C.rooms[i], C.index) for i in ids]


def _corridor_chunk(items):
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    return [corridor(key, info, C.plate_by_id, None) for key, info in items]


def _cut_chunk(ids):
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    return [room_cuts(C, C.rooms[i], C.rooms, C.plate_by_id, C.index, C.all_index) for i in ids]


def by_piece(pieces, kind, keys, stamp_of, build, reach=None):
    """[object a key] in the order of `keys`: an object whose stamp (constraint_pieces.Reach) equals its piece's is read back, the others are
    built by `build(keys)` (a list in the same order) and put. Without pieces every object is built (the same objects)."""
    if pieces is None:
        return build(keys)
    if reach is not None:
        reach.begin()                       # (the plates as they stand now)
    stamps = {k: stamp_of(k) for k in keys}
    skey = {k: k if isinstance(k, str) else "/".join(k) for k in keys}
    got = constraint_pieces.take(pieces, kind, {skey[k]: stamps[k] for k in keys})
    todo = [k for k in keys if skey[k] not in got]
    for k, obj in zip(todo, build(todo) if todo else []):
        constraint_pieces.put(pieces, kind, skey[k], stamps[k], obj)
        got[skey[k]] = obj
    pieces.built[kind] = len(todo)
    return [got[skey[k]] for k in keys]


def setup_context(C, inputs):
    C.box = inputs["box"]
    C.texels = inputs["texels"]
    C.columns, C.rows = (C.box["east"] - C.box["west"] + 1) * FINE, (C.box["north"] - C.box["south"] + 1) * FINE
    C.detail = float(inputs.get("detail", 1.0))
    C.open_sides = {str(k): v for k, v in (inputs.get("open_sides") or {}).items()}
    C.canyon_members = frozenset(str(i) for i in inputs.get("canyon_members") or ())     # (FEAT.227: their water a canyon's, carve_and_fill())
    # The sea (FIX.271): the hand's rooms of the sea (sea_sides_hand.json open_sea), the sea's level, and the rooms of water the floor stage
    # stood at the sea's level with them (water_bake.sea_reaches(), the hand's rooms always among them): the land across their open sides
    # lies under the sea (open_water_areas()), the water stage finds the same reaches
    C.sea_rooms = {str(k) for k in inputs.get("sea_rooms") or ()}
    C.deck_fronts = dict(inputs["deck_fronts"])      # FIX.807: every room the client stands over water as a deck (water.json `deck_fronts`); inputs before it stop here
    C.under_water = dict(inputs.get("under_water") or {})        # {room: {rect, host, lift}}: the rooms under the water (water_reaches()' bed)
    C.sea_level = float(inputs.get("sea_level", OS.SEA_LEVEL))
    C.sea_water = {str(k) for k in inputs.get("sea_water") or ()} | C.sea_rooms
    C.sea_cliffs = {(str(r), str(sd)) for r, sd in inputs.get("sea_cliffs") or ()}     # FIX.617: the cliff tops' sides onto the sea (water_bake.cliff_feet())
    # the hand's floors among the rooms of water: no reach takes them down (water_bake.room_reaches(), as the floor stage did)
    C.water_held = {str(k) for k in inputs.get("water_held") or ()}
    # Every way into a space from a room of the world (world_bake.surface_entrances()); None for inputs made before them, where every compass
    # exit off the grid is a portal's door, as it was.
    C.entrances = inputs.get("entrances")
    C.portal_sides = {}
    C.plain_sides = set()
    for e in C.entrances or []:
        letter = {"north": "n", "east": "e", "south": "s", "west": "w"}.get(e.get("side"))
        if letter is None:
            continue
        if e.get("display") == "portal":
            C.portal_sides[(str(e["room"]), letter)] = e
        else:
            C.plain_sides.add((str(e["room"]), letter))
    C.lakes = {l["id"]: l for l in inputs.get("lakes") or []}
    C.realised_over_cellars = list(inputs.get("realised_over_cellars") or [])
    C.land_cells = [tuple(c) for c in inputs.get("land_cells") or ()]      # FIX.662: the miniatures' footprint cells no room takes: the land's
    # the hand's waterfalls between two rooms of water ([{"top", "foot", "side"}], world_bake.hand_falls()): water_bake keeps their fall
    C.falls = list(inputs.get("falls") or [])
    C.room_cells = [tuple(c) for c in inputs.get("room_cells") or []]       # (every room's cell, a space's too: surface_io.surface_stage())
    C.rivers = []
    for rv in inputs.get("rivers") or []:
        pts = np.array([pt_of(x, y) for x, y in rv["points"]], np.float64)
        dense = [pts[:1]]
        for a, b in zip(pts[:-1], pts[1:]):
            n = max(int(np.hypot(*(b - a)) * 3), 1)
            dense.append(a + (b - a) * np.linspace(0, 1, n + 1)[1:, None])
        rec = dict(rv)
        rec["pts"] = pts
        rec["dense"] = np.concatenate(dense)
        rec["bbox"] = (float(pts[:, 0].min()) - 6, float(pts[:, 1].min()) - 6, float(pts[:, 0].max()) + 6, float(pts[:, 1].max()) + 6)
        C.rivers.append(rec)


FILL_MARGIN = 6                 # texels of land round a hole its fill reads (3 cells): a hole's stated reach (fill_coarse())


def coarse_holes(known):
    """[(first texel (j, i), [(j, i) ...])] of the connected holes (4 ways) of `known`, in row order of their first texel."""
    unknown = ~known
    seen = np.zeros(known.shape, bool)
    H, W = known.shape
    out = []
    for j0, i0 in zip(*np.nonzero(unknown)):
        if seen[j0, i0]:
            continue
        seen[j0, i0] = True
        stack, hole = [(int(j0), int(i0))], []
        while stack:
            j, i = stack.pop()
            hole.append((j, i))
            for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                y, x = j + dj, i + di
                if 0 <= y < H and 0 <= x < W and unknown[y, x] and not seen[y, x]:
                    seen[y, x] = True
                    stack.append((y, x))
        out.append(((int(j0), int(i0)), sorted(hole)))
    return out


def hole_window(hole, shape):
    js = [p[0] for p in hole]
    is_ = [p[1] for p in hole]
    return (max(min(js) - FILL_MARGIN, 0), min(max(js) + FILL_MARGIN + 1, shape[0]),
            max(min(is_) - FILL_MARGIN, 0), min(max(is_) + FILL_MARGIN + 1, shape[1]))


def fill_coarse(C, inputs, covers_rooms, pieces=None):
    """The coarse land with the texels the old blocks mostly cover filled in from their surroundings (pull-push + Laplace): B under the rooms.
    Each hole (the connected covered texels) is filled on its own window, the hole and FILL_MARGIN texels round it, from what is known
    there (ADR 0261): a cover's edit changes the holes it meets and no other. With `pieces` each hole is a piece (kind surface_fill_hole,
    key its first texel) stamped with its window's land and mask, read back when they are the same."""
    k = FINE // C.texels
    mask = np.zeros((C.rows, C.columns), np.uint8)
    for (i0, i1, j0, j1) in covers_rooms:
        mask[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = 1
    cov = mask.reshape(C.rows // k, k, C.columns // k, k).sum(axis=(1, 3), dtype=np.int32) / float(k * k)
    del mask
    known = cov < 0.5
    coarse = inputs["coarse"].astype(np.float64)
    filled = coarse.copy()
    holes = coarse_holes(known) if known.any() else []
    stamps = {}
    for first, hole in holes:
        y0, y1, x0, x1 = hole_window(hole, known.shape)
        sub_known = known[y0:y1, x0:x1]
        key = "%d/%d" % first
        stamps[key] = hashlib.sha256(repr((VERSION, "fill", FILL_MARGIN, (y0, y1, x0, x1))).encode() + sub_known.tobytes()
                                     + np.where(sub_known, coarse[y0:y1, x0:x1], 0.0).tobytes()).hexdigest()
    got = constraint_pieces.take(pieces, constraint_pieces.FILL, stamps)
    for first, hole in holes:
        key = "%d/%d" % first
        hj = np.array([p[0] for p in hole])
        hi = np.array([p[1] for p in hole])
        if key in got:
            filled[hj, hi] = got[key]
            continue
        y0, y1, x0, x1 = hole_window(hole, known.shape)
        sub = inpaint(coarse[y0:y1, x0:x1], known[y0:y1, x0:x1])
        vals = sub[hj - y0, hi - x0]
        filled[hj, hi] = vals
        constraint_pieces.put(pieces, constraint_pieces.FILL, key, stamps[key], vals)
    return filled.astype(np.float32), int((~known).sum())


def t_cells(C, rooms):
    rows, cols = C.box["north"] - C.box["south"] + 1, C.box["east"] - C.box["west"] + 1
    val = np.zeros((rows, cols), np.float32)
    for r in rooms.values():
        cx, cy = int(math.floor(r["cx"] + 0.5)) - C.box["west"], C.box["north"] - int(math.floor(r["cy"] + 0.5))
        if 0 <= cx < cols and 0 <= cy < rows:
            val[cy, cx] = T_OF[r["cls"]]
    known = val > 0
    for _ in range(12):
        if known.all():
            break
        p = np.pad(val, 1)
        pk = np.pad(known, 1).astype(np.float32)
        num = sum(p[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] * pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        den = sum(pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        new = (~known) & (den > 0)
        val = np.where(new, num / np.maximum(den, 1), val)
        known = known | new
    return np.where(known, val, 0.4).astype(np.float32)


def tile_lists():
    """A tile's empty index (C.reg's default; a function, not a lambda, so that the context pickles: bake/surface_resume.py)."""
    return {"plates": [], "corridors": [], "cuts": [], "areas": [], "summits": [], "covers": []}


def lip_memo(pieces, reach):
    """ridge_lips.lip_cuts()'s memo: each lip line a piece keyed by its id ("ridge/room"); None without pieces."""
    if pieces is None:
        return None

    def memo(lines, build):
        by_id = {ln["id"]: ln for ln in lines}
        if len(by_id) != len(lines):
            return build(lines)                  # (two lines of one id: no key to keep them by)
        return by_piece(pieces, constraint_pieces.LIP, list(by_id), lambda k: reach.lip_stamp(by_id[k], reach.C.plate_by_id),
                        lambda keys: build([by_id[k] for k in keys]), reach)
    return memo


def build_constraints(inputs, workers, say, caller=None, pieces=None):
    """Everything vector: plates, corridors, cuts, areas, summits, rivers; indexed by tile. Fills the context. `caller` (surface, land_features,
    room_planes, paint_stage): names the call in its one clock line (FEAT.223 J0: the stage runs this four times); None (a tile's window): no line."""
    timing = {}
    laps = CpuLaps()                # the parts' CPU (their cores in the clock line; FEAT.223 measure)
    t = began = time.time()
    C = ctx.fork_context()
    C.install({})                           # (a build starts from nothing: no state of an earlier build or pass is carried into this one)
    setup_context(C, inputs)
    rooms, traps, bridges = make_rooms(inputs)
    C.rooms, C.traps, C.bridges = rooms, traps, bridges
    C.beds = {}                             # FEAT.349: the AWAY gems' own beds, pseudo rooms beside the bridges (socket_bed.lay(), bed_room())
    # FEAT.349: a side named in a fitting gem's exit table is the gem's way in, no portal's: out of the portal sides before the plates read them
    C.gem_sides = set(socket_bed.entered_sides(inputs.get("sockets") or [], rooms, [rv["points"] for rv in inputs.get("rivers") or []]))
    for side in C.gem_sides:
        C.portal_sides.pop(side, None)
    C.index = RectIndex(rooms)
    C.all_index = RectIndex({**rooms, **traps, **bridges})
    covers = [block_of(inputs["info"][i]) for i in list(rooms) + list(traps) if i in inputs["info"] and inputs["info"][i].get("core")]
    C.covers = covers
    # the floor of each cover's room (a deathtrap's own floor means nothing: none): the fin clamp never digs under the floors of a point's rooms
    C.cover_floor = [float(inputs["info"][i]["floor"]) if i in rooms else -np.inf
                     for i in list(rooms) + list(traps) if i in inputs["info"] and inputs["info"][i].get("core")]
    filled, n_unknown = fill_coarse(C, inputs, covers, pieces)
    C.up_land = Upsampler(C.box, filled, C.texels)
    C.up_water = Upsampler(C.box, inputs["water"].astype(np.float32), C.texels)
    # the mountains' field (bake/mountain.py), made by the fine stage; None for inputs made before it (the old crests)
    from bake.mountain import MountainField
    C.mountain = MountainField.from_state(inputs.get("mountain"))
    C.bearings, C.open_side_letters, sides_of = open_sides_sets(C, rooms)
    C.open_water = C.bearings
    # (the water stage runs its water across these sides and raises no bank there: bake/open_sides.py)
    C.open_sides_of = sides_of
    C.Tcell = t_cells(C, rooms)
    timing["context"] = round(time.time() - t, 1)
    laps.lap("context")
    say("  surface: %d rooms, %d deathtraps, %d bridges; %d texels filled under the old blocks (%.1fs)" % (len(rooms), len(traps), len(bridges), n_unknown, timing["context"]))
    # plates
    t = time.time()
    ids = sorted(rooms, key=int)
    reach = constraint_pieces.Reach(C, surface_pieces.code_of("bake.surface_bake")) if pieces is not None else None
    plates_list = by_piece(pieces, constraint_pieces.PLATE, ids, lambda i: reach.plate_stamp(rooms[i]), lambda keys: pmap(_plate_chunk, keys, workers), reach)
    plate_by_id = dict(zip(ids, plates_list))
    C.plate_by_id = plate_by_id
    C.terraces = miniature_terraces(rooms, plate_by_id, C.water_held)        # (water_held: every room a hand states, fine_stage)
    # FEAT.287: the special places' beds (gems_hand.json, surface_io.surface_stage() resolves them), after the terraces, before the corridors
    # (the fit check's geometry first, bake/socket_fit.py pre(): a gem that fails it lays no bed)
    socket_undo = {}
    C.sockets = socket_bed.lay(rooms, plate_by_id, inputs.get("sockets") or [], [rv["points"] for rv in inputs.get("rivers") or []], socket_undo,
                               C.beds, pt_of)
    # FIX.668: a house model's pad, the land levelled under its drawn footprint in the land's own surface (bake/house_pads.py)
    C.house_pads = house_pads.lay(rooms, plate_by_id, {i: m["house_model"] for i, m in inputs["map"].items() if m.get("house_model")})
    timing["plates"] = round(time.time() - t, 1)
    laps.lap("plates")
    # the gorges under the bridges first (the canyon bodies with no members, bake/canyon_gorge.py: the bridge plates leave them free,
    # the water runs on their bed, the planes draw their walls), then the bridge plates
    t = time.time()
    C.gorges, g_report = canyon_gorge.place_all(C, bridges, inputs.get("canyon_gorges"))
    g_areas = [canyon_gorge.bed_area(g) for _, g in sorted(C.gorges.items(), key=lambda kv: int(kv[0]))]
    for bid in sorted(bridges, key=int):
        plate_by_id[bid] = bridge_plate(C, bridges[bid])
    w_areas, w_report = open_water_areas(rooms, plate_by_id, sides_of, C.sea_water, C.sea_level)
    timing["features"] = round(time.time() - t, 1)
    laps.lap("features")
    # corridors
    t = time.time()
    pairs = walked_pairs(rooms, {**bridges, **C.beds})
    # the hand's walks (land_hand.json `walks`): a named way walked softer than its rooms' class (bake/hand.py walk_grades())
    from bake.hand import read_land_extras, walk_grades
    from bake.surface_corridors import apply_walks
    apply_walks(pairs, walk_grades(read_land_extras()["walks"]))
    # FEAT.349: each way into an AWAY gem's bed ends at its door point on the bed's edge (socket_bed.approaches(); corridor() `ends`, points)
    for row in C.sockets:
        for w in row.get("approaches") or () if row.get("laid") else ():
            key = tuple(sorted((row["bed"], w["room"]), key=int))
            if key in pairs:
                pairs[key]["ends"] = {row["bed"]: (pt_of(*w["at"]), (w["out"][0], -w["out"][1]))}
    items = sorted(pairs.items(), key=lambda kv: (int(kv[0][0]), int(kv[0][1])))
    info_of = dict(items)
    recs = [r for r in by_piece(pieces, constraint_pieces.CORRIDOR, [k for k, _ in items], lambda k: reach.corridor_stamp(k, info_of[k], C.plate_by_id),
                                lambda keys: pmap(_corridor_chunk, [(k, info_of[k]) for k in keys], workers), reach) if r is not None]
    # FEAT.287 R6: a socket's way in too steep for its walk gets a stair on it (bake/socket_fit.py stairs()); one no stair fits fails the gem
    recs = socket_fit.stairs(C.sockets, pairs, recs, lambda key, info: corridor(key, info, C.plate_by_id, None))
    # a gem that failed there keeps the place's old drawing (socket_fit.FAILED_KEEPS_OLD): its bed out again, its rooms' corridors laid again
    back = socket_bed.unlay(C.sockets, rooms, plate_by_id, socket_undo, C.beds, pairs)
    recs = [r for r in recs if (r["a"], r["b"]) in pairs]           # (an AWAY gem's bed taken out: its pairs went with it)
    if back:
        again = {}
        for key, info in pairs.items():
            if key[0] in back or key[1] in back:
                info.pop("stair", None)
                again[key] = corridor(key, info, C.plate_by_id, None)
        recs = [again.get((r["a"], r["b"]), r) for r in recs if (r["a"], r["b"]) not in again or again[(r["a"], r["b"])] is not None]
    for row in C.sockets:
        say("  " + socket_fit.line(row))
    timing["corridors"] = round(time.time() - t, 1)
    laps.lap("corridors")
    # cuts
    t = time.time()
    side_cuts = by_piece(pieces, constraint_pieces.CUTS, ids, lambda i: reach.cuts_stamp(rooms[i], C.plate_by_id), lambda keys: pmap(_cut_chunk, keys, workers), reach)
    cuts = [c for room in side_cuts for c in room]
    timing["cuts: side cuts"] = round(time.time() - t, 1)
    laps.lap("cuts: side cuts")
    # a pair seen from both rooms: the first room (by id order) keeps it
    keep, seen = [], {}
    for c in cuts:
        k = c["key"]
        if k[0] == "pair":
            first = seen.setdefault(k, c["room"])
            if first != c["room"]:
                continue
        keep.append(c)
    face_areas = [c["face"] for c in keep if c.get("face") is not None]
    face_areas += [door_area(C, C.rooms[c["room"]], c["side"], c["f_lo"]) for c in keep if c.get("face") is not None]
    cuts = keep
    t_part = time.time()
    covered = cut_cover(cuts, plate_by_id)
    timing["cuts: cut_cover"] = round(time.time() - t_part, 1)
    laps.lap("cuts: cut_cover")
    t_part = time.time()
    joins = cut_joins(cuts, plate_by_id, C.index)
    cuts = cuts + joins
    timing["cuts: cut_joins"] = round(time.time() - t_part, 1)
    laps.lap("cuts: cut_joins")
    t_part = time.time()
    lip_why = {}
    lip_cuts_, C.lips = lip_cuts(C, inputs.get("ridges") or [], plate_by_id, lip_why, workers,
                                  memo=lip_memo(pieces, reach))       # FEAT.67: the step under a ridge's or cliff's crest (bake/ridge_lips.py)
    cuts = cuts + lip_cuts_
    say("  lips: %s" % lip_why_text(lip_why))
    say("  cuts (M1): %d top points left past their high plate, %d joins where two cuts' ends meet" % (covered, len(joins)))
    timing["cuts: lip_cuts"] = round(time.time() - t_part, 1)
    laps.lap("cuts: lip_cuts")
    timing["cuts"] = round(time.time() - t, 1)
    laps.cpu["cuts"] = sum(laps.cpu[k] for k in ("cuts: side cuts", "cuts: cut_cover", "cuts: cut_joins", "cuts: lip_cuts"))
    C.plates = [plate_by_id[i] for i in ids] + [plate_by_id[i] for i in sorted(bridges, key=int)] + [plate_by_id[i] for i in sorted(C.beds, key=int)]
    C.plate_index = {p["id"]: k for k, p in enumerate(C.plates)}
    C.corridors = [r for r in recs if not r.get("touching")]
    C.corridor_records = recs
    C.cuts = cuts
    C.areas = g_areas + w_areas + ridge_areas(inputs.get("ridges") or [], plate_by_id) + water_areas(rooms, plate_by_id) + face_areas
    C.summits = summit_features(inputs.get("summits") or [])
    C.reports = {"gorges": g_report, "open_water": w_report,
                 "entrances": {"known": C.entrances is not None, "portal_sides": len(C.portal_sides), "plain_sides": len(C.plain_sides),
                               "portal_cuts": sum(1 for c in keep if c.get("why") == "portal"), "faces_raised": sum(1 for c in keep if c.get("face") is not None),
                               "faces": sorted("%s %s" % (c["room"], SIDE_NAME[c["side"]]) for c in keep if c.get("face") is not None),
                               "portal_cut_list": sorted("%s %s f %.2f across %.2f%s" % (c["room"], SIDE_NAME[c["side"]], c["f_lo"] if c["room_side_low"] else c["f_hi"],
                                                         c.get("sample") if c.get("sample") is not None else (c["f_hi"] if c["room_side_low"] else c["f_lo"]),
                                                         " face" if c.get("face") is not None else "") for c in keep if c.get("why") == "portal")}}
    # the tile index
    t = time.time()
    reg = collections.defaultdict(tile_lists)
    active = set()

    def put(kind, k, bbox):
        # every tile whose window (its core and OVERLAP round it, where its weight ramps) holds the object sees it and is solved: a tile
        # left out would leave its share of the blend to the old grid over the object's own points (FIX.316 SS-4; the margin was 24)
        a, b, c, d = tiles_of(bbox, ctx.OVERLAP)
        for ty in range(c, d + 1):
            for tx in range(a, b + 1):
                reg[(ty, tx)][kind].append(k)
                active.add((ty, tx))
    for k, p in enumerate(C.plates):
        r = p["reach"] / UNIT + 2
        put("plates", k, (p["ci"] - r, p["cj"] - r, p["ci"] + r, p["cj"] + r))
    for k, rec in enumerate(C.corridors):
        put("corridors", k, rec["bbox"])
    for k, c in enumerate(C.cuts):
        put("cuts", k, c["bbox"])
    for k, a in enumerate(C.areas):
        put("areas", k, a["bbox"])
    for k, s in enumerate(C.summits):
        put("summits", k, s["bbox"])
    for k, (i0, i1, j0, j1) in enumerate(C.covers):
        put("covers", k, (i0, j0, i1, j1))
    C.reg = reg
    C.active = sorted(t for t in active if 0 <= t[0] * ctx.CORE < C.rows and 0 <= t[1] * ctx.CORE < C.columns)
    timing["tile_index"] = round(time.time() - t, 1)
    laps.lap("tile_index")
    C.timing = timing
    C.cpu = laps.cpu
    if caller:
        shown = {k: v for k, v in timing.items() if k != "cuts"}         # (the cuts' four parts are shown, not their sum)
        log(durations_line("build_constraints (%s)" % caller, shown, round(time.time() - began, 1), laps.cpu, sum(v for k, v in laps.cpu.items() if k != "cuts")))
    say("  surface: %d plates, %d corridors (%d bent, %d steep walks), %d cuts, %d areas, %d summits; %d tiles to solve" % (
        len(C.plates), len(recs), sum(1 for r in recs if r.get("bend")), sum(1 for r in recs if r.get("steep")), len(C.cuts), len(C.areas),
        len(C.summits), len(C.active)))
    C.pairs = pairs
    return C


def solve_all(C, inputs, mode, workers, say, tiles=None, pieces=None):
    """Runs the tiles and blends them; returns (h float32 rows x columns, cut bits uint8, stats). `pieces` (surface_pieces.Pieces, release):
    a tile whose inputs hash is its piece's is read back, every other is solved and put (FEAT.517 B1)."""
    old = inputs["fine_old"]
    results = {}                            # {(ty, tx): (window, h, its inputs hash or None)}, in the jobs' order
    cutbits = np.zeros((C.rows, C.columns), np.uint8)
    jobs = []
    for (ty, tx) in (tiles if tiles is not None else C.active):
        win = window_of(C, ty, tx)
        idx = C.reg[(ty, tx)] if (ty, tx) in C.reg else {"plates": [], "corridors": [], "cuts": [], "areas": [], "summits": [], "covers": []}
        jobs.append((ty, tx, win, idx, mode))
    stats = []
    t = time.time()
    done = 0
    C.kept_tiles = pieces.kept(surface_pieces.TILE) if pieces is not None and mode == "release" else None    # (read before the pool forks)
    C.tile_held = {}                        # {(ty, tx): its core's held points}: surface_blades.held_points() takes them
    solved = 0
    capped = []
    with _pool(workers) as pool:
        for ty, tx, win, h, ch, cv, st, held in pool.imap(tile_job, jobs, chunksize=1):
            digest = st.pop("digest", None)
            if C.kept_tiles is not None and digest is not None:
                solved += 0 if st.get("cached") else 1
                pieces.put(surface_pieces.TILE, tile_key(ty, tx), surface_pieces.wrap(digest, encode_tile(win, h, ch, cv, held)))
            C.tile_held[(ty, tx)] = held
            results[(ty, tx)] = (win, h, digest)
            y0, y1, x0, x1 = win
            cy0, cy1 = max(ty * ctx.CORE, y0), min((ty + 1) * ctx.CORE, y1)
            cx0, cx1 = max(tx * ctx.CORE, x0), min((tx + 1) * ctx.CORE, x1)
            sub = cutbits[cy0:cy1, cx0:cx1]
            e = ch[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
            sub[:, :e.shape[1]] |= e.astype(np.uint8)
            e = cv[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0]
            sub[:e.shape[0], :] |= e.astype(np.uint8) << 1
            if st.get("cg", 0) >= CG_ITERATIONS:
                capped.append((ty, tx, st.get("residual")))
            stats.append(st)
            done += 1
            if done % 200 == 0:
                say("    %d of %d tiles (%.0fs)" % (done, len(jobs), time.time() - t))
    for ty, tx, rel in capped:
        say("  WARN surface: tile %d/%d met the solver's cap of %d iterations (residual %.2e, the stop is %.0e)" % (ty, tx, CG_ITERATIONS, rel or 0.0, CG_TOL))
    out = blend_blocks(C, results, old, pieces if mode == "release" else None, say)
    cut_fractions(C, cutbits)
    if C.kept_tiles is not None:
        say("  surface: %d of %d tiles solved, %d read back as pieces" % (solved, len(jobs), len(jobs) - solved))
    vars(C).pop("kept_tiles", None)         # (the run's pieces stay off the context: its snapshot and the next build are the run's own)
    return out.astype(np.float32), cutbits, stats


def land_block_key(by, bx):
    return "%d/%d" % (by, bx)


def encode_block(block):
    """A land block's bytes: its shape, then its heights as int32 steps of the grid, little-endian, zlib-packed (the same land, the same bytes)."""
    import zlib
    steps = np.ascontiguousarray((block * np.float32(GRID)).astype("<i4"))     # (exact: the block is on the grid, a power of two scales it)
    return zlib.compress(np.array(steps.shape, "<i4").tobytes() + steps.tobytes(), 1)


def decode_block(data):
    import zlib
    raw = zlib.decompress(data)
    H, W = (int(v) for v in np.frombuffer(raw, "<i4", 2))
    return (np.frombuffer(raw, "<i4", H * W, 8).reshape(H, W) / np.float32(GRID)).astype(np.float32)


def land_block_bounds(rows, columns):
    """[(key, j0, j1, i0, i1)] of the land's blocks of LAND_BLOCK_CELLS x LAND_BLOCK_CELLS cells (the blocks at the box's far edges smaller)."""
    n = LAND_BLOCK_CELLS * FINE
    return [(land_block_key(j0 // n, i0 // n), j0, min(j0 + n, rows), i0, min(i0 + n, columns))
            for j0 in range(0, rows, n) for i0 in range(0, columns, n)]


def land_blocks(h):
    """{key: encode_block()} of the land `h` (on the grid) by blocks."""
    return {key: encode_block(h[j0:j1, i0:i1]) for key, j0, j1, i0, i1 in land_block_bounds(*h.shape)}


def land_from_blocks(blocks, rows, columns):
    """The land (float32) of land_blocks()'s pieces: their inverse, for the readers after the tiles and the tests."""
    h = np.zeros((rows, columns), np.float32)
    for key, j0, j1, i0, i1 in land_block_bounds(rows, columns):
        if key in blocks:
            h[j0:j1, i0:i1] = decode_block(blocks[key])
    return h


def blend_blocks(C, results, old, pieces, say):
    """The tiles blended, block by block, on the grid (ADR 0261): in a block the tiles over it, weighted by tile_weight() (the one owner of
    the weights), added in the jobs' order; where their weights make 1 their mean, where they fall short the old grid fills the rest, and
    the old grid where no tile reaches. With `pieces` (release) each block is the one writer of a `land_block` piece stamped with the hash of
    its tiles' inputs hashes and its old grid: a block whose stamp is its piece's is read back, not blended again; a block is put only when
    its bytes change, so the readers after the tiles wake on the blocks whose land moved by a step of the grid."""
    t = time.time()
    out = np.empty((C.rows, C.columns), np.float32)
    order = {k: n for n, k in enumerate(results)}
    kept = pieces.kept(surface_pieces.LAND_BLOCK) if pieces is not None else {}
    stamps = pieces.kept(surface_pieces.LAND_STAMP) if pieces is not None else {}
    weights = {}
    blended = changed = 0
    for key, j0, j1, i0, i1 in land_block_bounds(C.rows, C.columns):
        over = sorted((k for k in ((ty, tx) for ty in range(max(j0 - ctx.OVERLAP, 0) // ctx.CORE, (j1 - 1 + ctx.OVERLAP) // ctx.CORE + 1)
                                   for tx in range(max(i0 - ctx.OVERLAP, 0) // ctx.CORE, (i1 - 1 + ctx.OVERLAP) // ctx.CORE + 1)) if k in results),
                      key=order.get)
        ob = old[j0:j1, i0:i1].astype(np.float32)
        stamp = None
        if pieces is not None:
            stamp = hashlib.sha256(repr((VERSION, "land_block", ctx.CORE, ctx.OVERLAP, GRID, (j0, j1, i0, i1),
                                         [(k, results[k][2]) for k in over])).encode() + ob.tobytes()).hexdigest()
            if key in kept and stamps.get(key) == stamp.encode() and all(results[k][2] for k in over):
                out[j0:j1, i0:i1] = decode_block(kept[key])
                pieces.live_key(surface_pieces.LAND_BLOCK, key)
                pieces.live_key(surface_pieces.LAND_STAMP, key)
                continue
        acc = np.zeros((j1 - j0, i1 - i0), np.float32)
        wsum = np.zeros((j1 - j0, i1 - i0), np.float32)
        for k in over:
            (y0, y1, x0, x1), h, _ = results[k]
            if k not in weights:
                weights[k] = tile_weight(C, (y0, y1, x0, x1), *k).astype(np.float32)
            a, b, c, d = max(j0, y0), min(j1, y1), max(i0, x0), min(i1, x1)
            if a >= b or c >= d:
                continue
            w = weights[k][a - y0:b - y0, c - x0:d - x0]
            acc[a - j0:b - j0, c - i0:d - i0] += w * h[a - y0:b - y0, c - x0:d - x0]
            wsum[a - j0:b - j0, c - i0:d - i0] += w
        blk = np.where(wsum >= 1.0 - 1e-6, acc / np.maximum(wsum, 1e-9), acc + (1.0 - wsum) * ob)
        blk = on_grid(np.where(wsum > 0, blk, ob).astype(np.float32))
        out[j0:j1, i0:i1] = blk
        blended += 1
        if pieces is not None:
            data = encode_block(blk)
            changed += kept.get(key) != data
            pieces.put(surface_pieces.LAND_BLOCK, key, data)            # (the land alone: a reader wakes only when it moved)
            pieces.put(surface_pieces.LAND_STAMP, key, stamp.encode())
    if pieces is not None:
        say("  surface: land blocks: %d blended again, %d of them changed, of %d (%.1fs)" % (blended, changed, len(land_block_bounds(C.rows, C.columns)),
                                                                                          time.time() - t))
    return out


def keep_tiles(C, inputs, keep, say):
    """FEAT.163 step 3: `keep` = {"dir": where this bake's rooms.json is kept, "from": the previous bake's (or None), "bake": the previous
    bake folder (heights.json, water.json), "touched"}. Writes the area the hand's height edit touched (bake/touched.py) for the planes stage.
    Which surface tiles are solved is no longer this area's: each tile is a piece read back when its inputs hash the same (surface_pieces)."""
    import json
    # the rooms as this surface reads them (floor, core: the room-heights solve's, before the planes stage moves them), kept for the next
    # bake to tell the touched rooms by: like against like, never against the planes' final floors (heights.json)
    now = {str(i): {"floor": e["floor"], "core": e["core"]} for i, e in inputs["info"].items()}
    old = None
    if keep.get("from") and keep.get("bake"):
        try:
            with open(os.path.join(keep["from"], "rooms.json")) as handle:
                old = {"rooms": json.load(handle)}
        except (OSError, ValueError):
            say("  surface: the previous bake kept no rooms.json; every tile is solved")
    os.makedirs(keep["dir"], exist_ok=True)
    with open(os.path.join(keep["dir"], "rooms.json"), "w") as handle:
        json.dump(now, handle)
    if old is None:
        return
    from bake import touched
    folder = keep["bake"]
    try:
        water = None
        if os.path.exists(os.path.join(folder, "water.json")):
            with open(os.path.join(folder, "water.json")) as handle:
                water = json.load(handle)
    except (OSError, ValueError):
        say("  surface: no previous bake to read the touched area from; every tile is solved")
        return
    reach_rooms, reach_rects = touched.reach_extra(keep.get("reach"), C.box)      # bake-speed 4a: what a layout edit reaches (bake/reach.py)
    rooms, rects = touched.touched_rects(old, {"rooms": now}, water, extra=reach_rooms)
    rects = rects + reach_rects
    only = touched.surface_tiles(rects, C.rows, C.columns)
    if keep.get("touched"):
        # the area, for the planes stage of this bake and of stage 2 (world_bake.py --touched, bake/planes_keep.py)
        with open(keep["touched"], "w") as handle:
            json.dump({"rooms": sorted(rooms), "rects": [list(r) for r in rects]}, handle)
    say("  surface: %d rooms moved by 1 mm or more or reached by the edit (%d reached); the touched area meets %d of %d tiles" % (
        len(rooms), len(reach_rooms), len(only & set(C.active)), len(C.active)))


def reach_touched(C, inputs, keep, say):
    """The touched area when the surface's state was read back (its inputs, the floors among them, the kept run's): only what the edit
    reaches (bake/reach.py's rooms with their whole water reaches, its rectangles), written for the planes stage (bake-speed 4a)."""
    import json
    from bake import touched
    reach_rooms, reach_rects = touched.reach_extra(keep.get("reach"), C.box)
    water = None
    path = os.path.join(keep.get("bake") or "", "water.json")
    if os.path.exists(path):
        with open(path) as handle:
            water = json.load(handle)
    now = {"rooms": {str(i): {"floor": e["floor"], "core": e["core"]} for i, e in inputs["info"].items()}}
    rooms, rects = touched.touched_rects(now, now, water, extra=reach_rooms)
    with open(keep["touched"], "w") as handle:
        json.dump({"rooms": sorted(rooms), "rects": [list(r) for r in rects + reach_rects]}, handle)
    say("  surface: %d rooms reached by the edit, %d rectangles: the touched area of the planes tiles" % (len(rooms), len(rects + reach_rects)))


def before_notch(inputs, mode, workers, say, tiles, cache, keep=None):
    """build() up to the ledges' notch, which nothing before it reads: the state the rest of build() goes on from (FEAT.107)."""
    pieces = surface_pieces.Pieces(keep.get("store")) if keep and mode == "release" else None     # (a test names its store; a bake the checkout's)
    C = constraints(inputs, workers, say, "surface", pieces)
    pairs = C.pairs
    C.cache_dir = cache
    laps = CpuLaps(getattr(C, "cpu", None))
    t_keep = time.time()
    if keep:
        keep_tiles(C, inputs, keep, say)
    timing = dict(C.timing)
    timing["keep_tiles"] = round(time.time() - t_keep, 1)
    laps.lap("keep_tiles")
    t = time.time()
    h, cutbits, stats = solve_all(C, inputs, mode, workers, say, tiles, pieces)
    timing["solve"] = round(time.time() - t, 1)
    laps.lap("solve")
    trace(say, "solve", h)
    held = held_points(C, workers)          # (the plates and walks the masked writes keep: bake/land_mask.py)
    borders = border_relief(C, h, cutbits, pairs, workers, say, pieces, keep=held > 0)
    trace(say, "borders", h)
    timing["borders"] = borders["seconds"]
    laps.lap("borders")
    t = time.time()
    rivers_report = finish_rivers(C, h, pieces)
    trace(say, "rivers", h)
    drained = drain_flows(C, h, say, pieces)
    trace(say, "drained", h)
    say("  surface: %d FLOW exits, %d cells let down so that no water rises downstream (residual %.2f)" % (drained["pairs"], drained["lowered_cells"], drained["residual"]))
    rivers_report.append({"id": "FLOW", **drained})
    timing["rivers"] = round(time.time() - t, 1)
    laps.lap("rivers")
    # The water (render step R4, the user's rule of 2026-10-18): flat reaches, their beds and banks, the steps between them (bake/water_bake.py).
    t = time.time()
    from bake import water_bake
    water = water_bake.water_reaches(C, h, say)
    C.water_label = water.get("label")
    timing["water"] = round(time.time() - t, 1)
    laps.lap("water")
    trace(say, "water", h)
    t = time.time()
    levels_arr = None
    if water.get("label") is not None:
        doc_w = water.get("document", {})
        levels_arr = np.zeros(len(doc_w.get("reaches", [])) + 1, np.float32)
        for r_ in doc_w.get("reaches", []):
            levels_arr[r_["id"]] = r_["level"]
    crag_all(C, h, water.get("label"), cutbits, held, say, pieces)
    trace(say, "crags", h)
    unblade_all(C, h, water.get("label"), levels_arr, workers, say, keep=held, pieces=pieces)
    if pieces is not None:
        pieces.done(say)
    timing["crags, unblade"] = round(time.time() - t, 1)
    laps.lap("crags, unblade")
    return {"cpu": laps.cpu, "h": h, "cutbits": cutbits, "stats": stats, "pairs": pairs, "borders": borders, "rivers_report": rivers_report,
            "timing": timing, "water": water, "held": held, "t": t}


def build(inputs, mode="release", workers=None, say=log, tiles=None, cache=None, resume=None, keep=None):
    """The surface of the whole map. inputs: see world_bake.surface_inputs(). Returns {"fine" (float16), "cuts" (uint8 bits: 1 cut to the east,
    2 cut to the south), "rock" (rows_t x cols_t x 2 uint8), "owned" (bool cells), "document" (surface.json), "corridors", "timing", "tiles"}.
    resume: a folder where the state before the ledges' notch is kept by its inputs' hash and read back (bake/surface_resume.py,
    world_bake.py --surface-resume: a release's stage 2 solves only the notch and what follows it)."""
    C = ctx.fork_context()                  # build_constraints() fills it, the forked workers inherit it
    if mode not in ("quick", "release"):
        raise ValueError("mode quick or release")
    workers = workers or ctx.machine_workers()
    t0 = time.time()
    say("the solved surface (%s), %d workers" % (mode, workers))
    parts = surface_resume.parts_of(inputs, mode, tiles) if resume else None
    key = surface_resume.key_of_parts(parts) if resume else None
    state = surface_resume.load(resume, key, parts, say) if resume else None
    read_back = state is not None
    if state is None:
        state = before_notch(inputs, mode, workers, say, tiles, cache, keep)
        if resume:
            t = time.time()
            surface_resume.save(resume, key, dict(state, C=C.snapshot()), parts)
            say("  surface: the state before the notch kept for stage 2 (%s, %.1fs)" % (key[:12], time.time() - t))
    else:
        C.install(state.pop("C"))
        state["t"] = time.time()
        say("  surface: the state before the notch read back (%s, made by the same code from the same inputs but the ledges)" % key[:12])
        if keep and keep.get("from") and keep.get("touched"):
            reach_touched(C, inputs, keep, say)
    h, cutbits, stats, pairs, borders, rivers_report, timing, water, held, t = (state[k] for k in (
        "h", "cutbits", "stats", "pairs", "borders", "rivers_report", "timing", "water", "held", "t"))
    if read_back:           # the kept state's seconds are the run that made it: this run's line shows the read back and what follows only
        timing = dict(timing, read_back=round(time.time() - t0, 1))
        for name in ("context", "plates", "features", "corridors", "cuts", "keep_tiles", "solve", "borders", "rivers", "water", "crags, unblade"):
            timing.pop(name, None)
    laps = CpuLaps({} if read_back else state.get("cpu"))
    t_notch = time.time()
    notch_ledges(C, h, inputs.get("ledges") or [], held, water.get("label"), say)
    trace(say, "notches", h)
    timing["blades"] = round(time.time() - t, 1)
    timing["notch"] = round(time.time() - t_notch, 1)
    laps.lap("notch")
    trace(say, "blades", h)
    fine = h.astype(np.float16)
    t = time.time()
    rock = rock_channels(C, fine.astype(np.float32))
    owned = owned_cells(C)
    timing["outputs"] = round(time.time() - t, 1)
    laps.lap("outputs")
    C.owned = owned
    paint = paint_classes_layer(C)          # (paint.bin and paint_ways.bin: after the planes stage, on its plates; bake/paint_stage.py)
    timing["paint"] = paint["seconds"] if paint else 0.0
    laps.lap("paint")
    timing["total"] = round(time.time() - t0, 1)
    timing["tiles"] = len(stats)
    timing["tiles_cached"] = sum(1 for s_ in stats if s_.get("cached"))
    timing["tile_seconds_sum"] = round(sum(s["seconds"] for s in stats), 1)
    if mode == "release":
        timing["cg_iterations_mean"] = round(sum(s.get("cg", 0) for s in stats) / max(len(stats), 1), 1)
        timing["cg_residual_max"] = max((s.get("residual", 0.0) for s in stats), default=0.0)
    doc, corridors = surface_documents(C, mode, pairs, stats, rivers_report, timing)
    doc["lips"] = getattr(C, "lips", [])        # the ridge and cliff lips (bake/ridge_lips.py): side_pieces stands crags on them
    doc["borders"] = {"what": "FEAT.67: what borders each room side (n e s w), by the land: R ridge, S step, B bank, G gully, V stream bed; else X an exit (the gap), "
                              "W water, T a town, F a feature (a deathtrap, a bridge, a portal, a place of a space), P a place sharing its cell, N no room for it, - none",
                      "sides": borders["sides"], "points": borders["points"], "highest": borders["highest"], "deepest": borders["deepest"], "rooms": borders["codes"],
                      # the barrier record per edge (FEAT.91 package 11, bake/surface_borders.py edge_records()): the client's edge layer reads it
                      "edges_fields": list(EDGE_FIELDS), "edges": borders.get("edges", {})}
    doc["sockets"] = {"what": "FEAT.287: each special place's bed (data/overlays/gems_hand.json, bake/socket_bed.py): `level` the bed, `floors` its rooms' floors on the gem, "
                             "`centre` [x, y] cells, `half` [east, north] units in the gem's frame, `turn` degrees (counter clockwise), `base`, `sink` and `floor` "
                             "the gem's (the game stands its model's bottom at level - sink); `laid` false with the `reason` when no bed was laid; `drawn` "
                             "false when the fit check failed (bake/socket_fit.py: `fails` [{rule, room, detail}], the planes' join checks R6 again on the "
                             "final land); `stairs` [[outside room, member]] the ways in laid as a stair; `ways_in` the compass ways walked in; `parts` the "
                             "hand's pieces on the bed (gems_hand.json, GemStand stands them)",
                      "list": getattr(C, "sockets", []), "refused": [list(r) for r in inputs.get("sockets_refused") or []],
                      "floor": list(inputs.get("floor_sockets") or [])}    # models on a room's own floor (socket_bed.floor_row(): no bed, GemStand.stand_floor())
    doc["house_pads"] = {"what": "FIX.668: each house model stood over rooms of the land (MapLayout.house_floor(), bake/house_pads.py): its rooms' plates a flat pad "
                                  "at each room's floor, `centre` [x, y] cells, `half` [east, north] units: the model's drawn footprint and a margin; "
                                  "`laid` false with `why` where none was laid", "list": getattr(C, "house_pads", [])}
    doc["terraces"] = {"what": "each miniature's footprint as one terrace: its realised rooms side by side, one plate at `level` (no tilt), the land's skirt round it",
                       "list": getattr(C, "terraces", [])}
    # A water room's plate is its water's level, the land under it the bed (the checks read the floor there from water.json).
    for rid, reach in water["document"]["rooms"].items():
        if rid in doc["plates"]:
            doc["plates"][rid]["water"] = water["document"]["reaches"][reach - 1]["level"]
    # A dock's plate is its deck over the water (water.json `decks`), the land under it the shore and the bed.
    for rid, deck in water["document"].get("decks", {}).items():
        if rid in doc["plates"] and rid not in water["document"]["rooms"]:      # (a pier that is a room of water keeps its water's plate)
            doc["plates"][rid]["deck"] = deck
    # A vessel's plate floats on the water (water.json `vessels`): no land holds it.
    for rid in water["document"].get("vessels", []):
        if rid in doc["plates"]:
            doc["plates"][rid]["afloat"] = True
    say("  surface: %s solved in %.1fs (%d tiles)" % (mode, timing["total"], len(stats)))
    # the parts as durations (seconds each took; FEAT.207 job 0), the tiles solved of the total beside them
    solved_tiles = len(stats) - timing["tiles_cached"]
    shown = ("read_back",) if read_back else ("context", "plates", "features", "corridors", "cuts", "keep_tiles", "solve", "borders", "rivers", "water",
                                              "crags, unblade")
    say(durations_line("surface (%s; %s)" % (mode, "the state before the notch read back" if read_back else "%d of %d tiles solved" % (solved_tiles, len(C.active))), {
        k: timing.get(k) for k in shown + ("notch", "outputs", "paint")}, timing["total"], laps.cpu, None))
    return {"fine": fine, "cuts": cutbits, "rock": rock, "owned": owned, "paint": paint, "document": doc, "corridors": corridors, "timing": timing, "tiles": stats,
            "water": {"runs": water["runs"], "document": water["document"], "label": water.get("label")}}


def synthetic(box, rooms, land=10.0, rivers=(), summits=(), lakes=()):
    """Inputs for a made-up map (tests/test_bake_rules.py): rooms [{"id", "x", "y", "terrain", "f", "exits": [(direction, [targets], [flags])], "sides", "w", "h", "words"}]."""
    columns, rows = (box["east"] - box["west"] + 1) * FINE, (box["north"] - box["south"] + 1) * FINE
    specs, info, mp = [], {}, {}
    for r in rooms:
        w, h = r.get("w", 1.0), r.get("h", 1.0)
        rect = (r["x"] - 0.5, r["y"] - 0.5, w, h)
        i0 = max(0, math.ceil((rect[0] - box["west"] + 0.5) * FINE - 0.5))
        i1 = min(columns, math.ceil((rect[0] + w - box["west"] + 0.5) * FINE - 0.5))
        j0 = max(0, math.floor((box["north"] + 0.5 - (rect[1] + h)) * FINE - 0.5) + 1)
        j1 = min(rows, math.floor((box["north"] + 0.5 - rect[1]) * FINE - 0.5) + 1)
        specs.append({"id": r["id"], "rect": rect, "f": r["f"], "words": r.get("words", False)})
        info[r["id"]] = {"sides": r.get("sides", "FFFF"), "core": [i0, i1, j0, j1], "inset": [0, 0, 0, 0], "floor": r["f"]}
        mp[r["id"]] = {"name": r.get("name", "room"), "terrain": r.get("terrain", "FIELD"), "exits": r.get("exits", []), "x": r["x"], "y": r["y"], "z": 0,
                       "rect": rect, "desc": r.get("desc", "")}
        if r.get("deck_front"):
            mp[r["id"]]["deck_front"] = r["deck_front"]       # the client's deck (FIX.807), as surface_io puts it
    texels = 2
    return {"box": box, "texels": texels, "coarse": np.full((rows // 4, columns // 4), land, np.float32), "water": np.zeros((rows // 4, columns // 4), np.float32),
            "detail": 0.0, "specs": specs, "info": info, "fixed": {}, "deathtraps": [], "realised": [], "map": mp,
            "fine_old": np.full((rows, columns), land, np.float16), "summits": list(summits), "rivers": list(rivers), "open_sides": {}, "ridges": [], "lakes": list(lakes),
            "deck_fronts": {r["id"]: r["deck_front"] for r in rooms if r.get("deck_front")}}


def tiles_in(box_cells, inputs):
    """The tiles whose windows hold the cells (x0, x1, y0, y1) (for trials on a block)."""
    box = inputs["box"]
    x0, x1, y0, y1 = box_cells
    i0 = int((x0 - box["west"] + 0.5) * FINE)
    i1 = int((x1 - box["west"] + 1.5) * FINE)
    j0 = int((box["north"] + 0.5 - y1 - 1) * FINE)
    j1 = int((box["north"] + 0.5 - y0) * FINE)
    return [(ty, tx) for ty in range(max(j0, 0) // ctx.CORE, j1 // ctx.CORE + 1) for tx in range(max(i0, 0) // ctx.CORE, i1 // ctx.CORE + 1)]


def main(argv=None):
    import argparse
    import pickle
    ap = argparse.ArgumentParser(description="re-run the surface from a bake's dump (world_bake.py --surface-dump)")
    ap.add_argument("--inputs", required=True, help="the dump file")
    ap.add_argument("--mode", default="release", choices=("quick", "release"))
    ap.add_argument("--cells", default=None, help="x0,x1,y0,y1: only the tiles round these cells (a trial)")
    ap.add_argument("--workers", type=int, default=None)
    ap.add_argument("--cache", default=None, help="quick mode: a folder of solved tiles; only tiles whose constraints changed are solved again")
    ap.add_argument("--save", default=None, help="write the result (fine as .npy, the documents) under this folder")
    args = ap.parse_args(argv)
    with open(args.inputs, "rb") as handle:
        inputs = pickle.load(handle)
    tiles = None
    if args.cells:
        x0, x1, y0, y1 = [float(v) for v in args.cells.split(",")]
        tiles = None
        # tiles are decided after the constraints exist; remember the window
        inputs["_cells"] = (x0, x1, y0, y1)
    out = build_with_window(inputs, args.mode, args.workers, args.cache)
    if args.save:
        os.makedirs(args.save, exist_ok=True)
        np.save(os.path.join(args.save, "fine.npy"), out["fine"])
        np.save(os.path.join(args.save, "cuts.npy"), out["cuts"])
        if out.get("water") and out["water"].get("label") is not None:
            np.save(os.path.join(args.save, "water_label.npy"), out["water"]["label"])
            with open(os.path.join(args.save, "water.json"), "w") as handle:
                json.dump(out["water"]["document"], handle)
        with open(os.path.join(args.save, "surface.json"), "w") as handle:
            json.dump(out["document"], handle)
    return 0


def build_with_window(inputs, mode, workers, cache=None):
    cells = inputs.pop("_cells", None)
    if cells is None:
        return build(inputs, mode, workers, cache=cache)
    workers = workers or os.cpu_count() or 4
    C = constraints(inputs, workers, log, "surface")
    C.cache_dir = cache
    wanted = set(tiles_in(cells, inputs))
    tiles = [t for t in C.active if t in wanted]
    h, cutbits, stats = solve_all(C, inputs, mode, workers, log, tiles)
    vars(C).pop("tile_held", None)          # (no held_points() here)
    plates = {p["id"]: {"f": p["f"], "c": [p["cx"], p["cy"]], "class": p["cls"], "rim": rim_of(p), "kind": p["kind"]} for p in C.plates}
    return {"fine": h.astype(np.float16), "cuts": cutbits, "stats": stats, "document": {"plates": plates}, "timing": C.timing}
