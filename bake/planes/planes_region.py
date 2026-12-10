"""One region (a tile) of the planes-and-faces stage: run(), a sequence of named steps (STEPS) over a
RegionContext, in the order the steps run: the window and its rooms, the classes and the words, the rooms' planes, the side kinds,
the stand areas, the face bands, the ledges, the side strips, the soft targets, the held points, the membrane solve, the water, the
style, the report (the side facts met) and the outputs.

Each step reads the fields the steps before it set and sets its own (a field read before it is set raises AttributeError). The
tunables stay in bake/planes/planes_faces.py and are read here as
`pf.NAME` when a step runs, the stage's facts (HOLD, SIDE_FACTS, GLOBAL_PLANES, ...) are ctx.pc's (the world's paths, keep, sea and aprons: ctx.pc). The stage (tools/planes_faces_stage.py) calls run(); planes_faces does not import this module: only the planes step's code key holds it."""
from __future__ import annotations

import collections
import math
import os
import time

import numpy as np

from bake.shared import exit_rule
from bake.planes import planes_faces as pf
from bake.planes import abrupt_face, blade_census, canyon_planes, crest_planes, side_angle
from bake.land import face_line
from bake.edges import doorways
from bake.inputs import core_claims
from bake.shared import land_samples
from bake.surface import surface_window
from bake.surface import surface_plates
from bake.inputs import rect_points
from bake.shared import noise, surface_math, surface_recipe
from bake.shared.common import env
from bake.shared.ctx import point_cell, pt_of
from bake.inputs.spaces import cells_mask


class RegionContext:
    """What the steps of one region hand each other (run()). The fields are set by the step named above them."""
    key: str                         # the region (ctx.pc.regions)
    inputs: object
    descs: dict
    today: tuple                     # (the land, water.json, the water levels, the water runs) as the bake left them (pf.load_today(keep))
    # window_step: the constraints of the bake for the window, the window's points and its rooms
    t_start: float
    timing: dict
    cells: tuple                     # the region's cells (x0, x1, y0, y1)
    fine_today: np.ndarray
    levels_today: object
    runs_today: object
    carve_keep_off: tuple            # (the dry cores' berth, the rooms' cores' berth): masks carve_and_fill() keeps the water off (water_step)
    C: object                        # the surface's context (a SurfaceContext) built for the window's rooms
    box: dict
    j0: int
    j1: int
    i0: int
    i1: int
    H: int
    W: int
    win: tuple                       # (j0, j1, i0, i1): the window's points
    JJ: np.ndarray
    II: np.ndarray
    cellx: np.ndarray
    celly: np.ndarray
    region: np.ndarray               # the window's points in the region's cells
    rooms: dict                      # the window's rooms and the bridges' decks
    reg_ids: list
    win_ids: list
    reg_set: set
    win_set: set
    plates: dict                     # room id -> its plate (C.plate_by_id)
    wl_today: dict                   # water room -> the bake's water level
    river_rooms: set                 # the rooms of river reaches (water.json kind "river"): narrower stands (water_shape)
    # classes_and_words_step
    t_planes: float
    pairs: dict                      # (a, b) -> the side two rooms share
    klass: dict                      # room id -> built | cultivated | natural | water | bridge
    why_class: dict
    words: dict                      # room id -> pf.read_words()
    B: np.ndarray                    # the coarse land and the broad swell
    wetc: np.ndarray
    relief: object                   # the mountains' share of B (bake/mountain/field.py through surface_math.detail_of()), or None
    # planes_step: every room's plane (h, gx, gy)
    held: dict
    planes: dict
    # side_kinds_step
    prim_rooms: dict
    side_kinds: list
    face_pairs: dict
    # stand_areas_step
    t_faces: float
    wet_up: np.ndarray
    kidx: list
    core_box: dict
    grown_for_way: dict              # FIX.731: {room: {from, to}}, the cores grown to hold a way down's opening (core_holding_opening())
    at_stairs: dict
    stair_cores: set
    stairs_unheld: list
    today_core: dict
    owner: np.ndarray
    pvalue: np.ndarray
    core_all: np.ndarray
    core_room: dict
    rock_info: dict
    rock_feet: dict
    oid: dict
    is_bridge: np.ndarray
    # face_bands_step
    sd1: np.ndarray
    band_w: np.ndarray
    gtx: np.ndarray
    gty: np.ndarray
    band_pair: np.ndarray
    top_w: np.ndarray
    top_t: np.ndarray
    band_t: np.ndarray
    fp_list: list
    # canyon_step (bake/planes/canyon_planes.py): the canyons' held profile (abrupt_face parts), its values, bridge plates over a body
    canyon_part: np.ndarray; canyon_v: np.ndarray; canyon_deck: np.ndarray; canyon_held: np.ndarray; crest_part: np.ndarray; crest_v: np.ndarray; crest_report: dict  # noqa: E702 (canyon_held: held_points_step; crest_*: crest_step, bake/planes/crest_planes.py)
    core_narrowed: dict              # _take(): {"shrunk": {room: {from, to}}, "whole": [room]} (B7 step 4, ADR 0168: a member keeps the core it holds)
    # ledges_step
    ledge_w: np.ndarray
    ledge_t: np.ndarray
    ledge_mask: np.ndarray
    ledges: list
    ex_c: np.ndarray
    ny_c: np.ndarray
    # side_strips_step
    side_w: np.ndarray
    side_t: np.ndarray
    side_recs: list
    side_wet: np.ndarray
    land_before: np.ndarray
    shared: dict
    vacated: np.ndarray              # the points of the cells the rooms of the spaces left (FIX.442), no stand's
    # soft_targets_step
    t_solve: float
    ctarget: np.ndarray
    road_mask: np.ndarray
    walk_tube: np.ndarray
    lf_recs: list
    door_recs: list
    door_any: np.ndarray
    prim_stand: np.ndarray
    near_face: np.ndarray
    asw: np.ndarray
    ast: np.ndarray
    # held_points_step
    today_land: np.ndarray
    abut: np.ndarray
    doorway: np.ndarray              # the doorways' held points (bake/edges/doorways.py)
    doorway_rows: list
    fixed: np.ndarray
    rfix: np.ndarray
    # membrane_step
    h: np.ndarray
    cor: np.ndarray
    solve_info: dict
    # water_step
    wet_new: np.ndarray
    lev_new: np.ndarray
    water_info: dict
    game_water: dict
    h_nostyle: np.ndarray
    t_core: float
    # style_step
    room_cells: np.ndarray
    near_cells: np.ndarray
    keep_new: np.ndarray
    knives: int
    h_style: np.ndarray
    t_total: float
    # report_step, outputs_step
    report: dict
    result: dict

    def __init__(self, pc, C, key, inputs, descs, today):
        from bake.planes.planes_keep import TileInputs
        if not isinstance(inputs, TileInputs):
            raise TypeError("a tile reads its inputs through planes_keep.TileInputs, not %s" % type(inputs).__name__)
        self.pc, self.C, self.key, self.inputs, self.descs, self.today = pc, C, key, inputs, descs, today

    def pv(self, i, x, y):
        """Room i's plane at the cell place (x, y)."""
        f, gx, gy = self.planes[i]
        r = self.rooms[i]
        return f + gx * (x - r["cx"]) * 16.0 + gy * (y - r["cy"]) * 16.0


def window_step(ctx):
    """The surface's constraints built for the window (the region and MARGIN cells round it), its points, its rooms (the bridges' decks
    with them) and the bake's water levels."""
    inputs, key, today = ctx.inputs, ctx.key, ctx.today
    spec = ctx.pc.regions[key]
    cells = spec["cells"]
    x0c, x1c, y0c, y1c = cells
    fine_today, wdoc, levels_today, runs_today = today
    t_start, timing = time.time(), {}
    # ---------------------------------------------------------------------------------- constraints of today's bake for the window
    C = ctx.C                                       # (built by the stage for this tile just before: planes_faces_stage.build_window())
    box = C.box
    j0, j1, i0, i1 = pf.window_points(cells, box, pf.MARGIN)
    H, W = j1 - j0, i1 - i0
    win = (j0, j1, i0, i1)
    JJ, II = np.mgrid[j0:j1, i0:i1]
    cellx = box["west"] + II // pf.FINE
    celly = box["north"] - JJ // pf.FINE
    region = (cellx >= x0c) & (cellx <= x1c) & (celly >= y0c) & (celly <= y1c)

    def in_cells(r, a, b, c, d):
        return a - 0.5 <= r["cx"] < b + 0.5 and c - 0.5 <= r["cy"] < d + 0.5
    rooms = dict(C.rooms)
    # the bridges' decks are solved with the rooms (flat, meeting both banks at their sides), and an AWAY gem's bed, held flat (FEAT.349)
    rooms.update({b: r for b, r in list(C.bridges.items()) + list(getattr(C, "beds", {}).items()) if b in C.plate_by_id})
    reg_ids = sorted((i for i, r in rooms.items() if in_cells(r, x0c, x1c, y0c, y1c)), key=int)
    win_ids = sorted((i for i, r in rooms.items() if in_cells(r, x0c - pf.MARGIN, x1c + pf.MARGIN, y0c - pf.MARGIN, y1c + pf.MARGIN)), key=int)
    reg_set, win_set = set(reg_ids), set(win_ids)
    plates = C.plate_by_id
    # today's water level of each water room (water.json rooms -> reach)
    wl_today = {}
    river_rooms = set()     # the rooms of river reaches, whose stands are narrower (water_shape.water_core_mask(river=True))
    for rid, reach in wdoc["rooms"].items():
        wl_today[rid] = float(wdoc["reaches"][reach - 1]["level"])
        if wdoc["reaches"][reach - 1].get("kind") == "river":
            river_rooms.add(rid)
    ctx.river_rooms = river_rooms
    ctx.C, ctx.H, ctx.II, ctx.JJ, ctx.W, ctx.box, ctx.cells = C, H, II, JJ, W, box, cells
    ctx.cellx, ctx.celly, ctx.fine_today, ctx.i0, ctx.i1, ctx.j0, ctx.j1 = cellx, celly, fine_today, i0, i1, j0, j1
    ctx.levels_today, ctx.plates, ctx.reg_ids, ctx.reg_set, ctx.region, ctx.rooms, ctx.runs_today = levels_today, plates, reg_ids, reg_set, region, rooms, runs_today
    ctx.t_start, ctx.timing, ctx.win, ctx.win_ids, ctx.win_set, ctx.wl_today = t_start, timing, win, win_ids, win_set, wl_today


def classes_and_words_step(ctx):
    """The pairs of rooms sharing a side, each room's class and words, the coarse land B with its broad swell, and B's slope."""
    C, box, descs, i0, i1, j0, j1 = ctx.C, ctx.box, ctx.descs, ctx.i0, ctx.i1, ctx.j0, ctx.j1
    plates, rooms, win_ids = ctx.plates, ctx.rooms, ctx.win_ids
    # ---------------------------------------------------------------------------------- classes and words
    t = time.time()
    # pairs sharing a side
    idx = surface_plates.RectIndex({i: rooms[i] for i in win_ids})
    pairs = {}
    for i in win_ids:
        r = rooms[i]
        reach = int(math.ceil(max(r["rect"][2], r["rect"][3]))) + 1
        for k in idx.near(r["cx"], r["cy"], reach):
            if k == i or int(k) < int(i):
                continue
            ss = pf.shared_side(r["rect"], rooms[k]["rect"])
            if ss is None:
                continue
            pairs[(i, k)] = {"letter": ss[0], "mid": ss[1], "len": ss[2]}

    klass, why_class = {}, {}
    words = {}
    opp_of = {"n": "s", "s": "n", "e": "w", "w": "e"}
    nb_names = collections.defaultdict(dict)
    for (a, b), pr in pairs.items():
        nb_names[a][b] = (pr["letter"], descs.get(b, (rooms[b]["name"], ""))[0])
        nb_names[b][a] = (opp_of[pr["letter"]], descs.get(a, (rooms[a]["name"], ""))[0])
    for i in win_ids:
        r = rooms[i]
        k, w = pf.classify(r, plates[i], descs)
        klass[i], why_class[i] = k, w
        name, desc = descs.get(i, (r["name"], ""))[:2]
        words[i] = pf.read_words(i, name, desc, nb_names.get(i, {}))
    # B: the coarse land and the broad swell (the crest is style)
    # the coarse land, eased over about a cell: bilinear texels and the filled holes under the rooms carry one-point creases of their own
    land = surface_math.blur(C.up_land.block(j0, j1, i0, i1), 3, 2)
    wetc = C.up_water.block(j0, j1, i0, i1)
    east, north = surface_math.east_units(box, np.arange(i0, i1))[None, :], surface_math.north_units(box, np.arange(j0, j1))[:, None]
    xs, zs = east + 0 * north, -north + 0 * east
    vn = noise.value_noise
    swell = 0.65 * vn(xs / 52.5, zs / 52.5) + 0.35 * vn(xs / 26.0 + 7.3, zs / 26.0 + 3.1) - 0.5
    rugged = noise.smoothstep(20.0, 120.0, land)
    calm, wetf = 1.0 - noise.smoothstep(0.45, 0.85, wetc), noise.smoothstep(0.25, 0.6, wetc)
    own = swell * (2.0 + 7.0 * rugged)
    B_plain = land + C.detail * calm * (own + (np.maximum(own, 0.0) - own) * wetf)
    # the mountains (round 2, 2026-10-22): the base carries the mountains' field (bake/mountain/field.py), as the surface's window_B() does, so
    # that the solve round the rooms keeps their crags instead of laying the land beside them flat; one source, faded on what is walked
    mountain = getattr(C, "mountain", None)
    if mountain is not None:
        relief = mountain.block(j0, j1, i0, i1).astype(np.float64)
        B = land + C.detail * surface_math.detail_of(land, wetc, east + 0 * north, north + 0 * east, relief)
    else:
        relief = None
        B = B_plain
    ctx.B, ctx.klass, ctx.pairs, ctx.t_planes, ctx.wetc = B, klass, pairs, t, wetc
    ctx.relief = None if relief is None else B - B_plain
    ctx.why_class, ctx.words = why_class, words


def planes_step(ctx):
    """1. Every room's plane (h, gx, gy): the whole map's, solved before any land by tools/room_planes.py, the one plane solver
    (BAKE.11: its report holds the words' orders, the side facts and what is left unmet). The tile holds them all, marks the sides
    walked, climbed, on a road or with an up/down exit across for the later steps, and rests a bridge's deck on its banks."""
    descs, klass, pairs, reg_set, rooms, t = ctx.descs, ctx.klass, ctx.pairs, ctx.reg_set, ctx.rooms, ctx.t_planes
    timing, win_ids = ctx.timing, ctx.win_ids
    # ---------------------------------------------------------------------------------- 1. the planes
    missing = [i for i in win_ids if i not in ctx.pc.global_planes]
    if missing:
        raise KeyError("rooms with no plane of room_planes.solve(): %s" % ", ".join(missing[:12]))
    held = {i: ctx.pc.global_planes[i] for i in win_ids}

    def exits_between(a, b):
        out = []
        for d, ts, fl in rooms[a]["exits"]:
            if b in ts:
                out.append((d, fl, a))
        for d, ts, fl in rooms[b]["exits"]:
            if a in ts:
                out.append((d, fl, b))
        return out
    for (a, b), pr in pairs.items():
        ex = exits_between(a, b)
        walked = [e for e in ex if e[0] in ("north", "east", "south", "west") and exit_rule.is_exit(e[1])]
        pr["walked"] = bool(walked)
        pr["random"] = doorways.no_walk(walked)       # (only RANDOM/SPECIAL ways: no doorway, bake/edges/doorways.py)
        pr["climb"] = any("CLIMB" in e[1] for e in ex)
        pr["road"] = any("ROAD" in e[1] for e in walked)
        pr["updown"] = [e for e in ex if e[0] in ("up", "down")]
    planes = dict(held)
    # a deck rests on its end rooms' solved floors where they meet it, and over a land room under it (bridges_under.deck_floor(), the one
    # rule the floor stage applied on its floors: FIX.271, Stone Bridge 115363, 113774 over Sloping Ravine); a bridge of this region only
    from bake.land.deck_floor import deck_floor
    for i in win_ids:
        if klass[i] != "bridge" or i not in reg_set:
            continue
        # its end rooms: the rooms its compass ways join (the span's two banks), each read where it meets the deck (its plane halfway
        # between the two middles); a room under the deck is never an end (113774 over Sloping Ravine 113179)
        ends = []
        for d, ts, _fl in rooms[i].get("exits") or ():
            if d not in ("north", "east", "south", "west"):
                continue
            for t_ in ts:
                o = str(t_)
                if o not in planes or klass.get(o) in ("bridge", "water") or o not in rooms:
                    continue
                f_, gx_, gy_ = planes[o]
                mx, my = (rooms[i]["cx"] + rooms[o]["cx"]) / 2.0, (rooms[i]["cy"] + rooms[o]["cy"]) / 2.0
                ends.append(f_ + gx_ * (mx - rooms[o]["cx"]) * 16.0 + gy_ * (my - rooms[o]["cy"]) * 16.0)
        bw_, bs_, bww_, bhh_ = rooms[i]["rect"]
        under = [planes[o][0] for o in win_ids if o != i and klass.get(o) not in ("water", "bridge") and rooms[o].get("rect") is not None
                 and min(rooms[o]["rect"][0] + rooms[o]["rect"][2], bw_ + bww_) - max(rooms[o]["rect"][0], bw_) > 0.1
                 and min(rooms[o]["rect"][1] + rooms[o]["rect"][3], bs_ + bhh_) - max(rooms[o]["rect"][1], bs_) > 0.1]
        text = " ".join(str(x) for x in (descs.get(i) or ("", ""))[:2])
        deck = deck_floor(planes[i][0], text, ends, under)
        if deck > planes[i][0]:
            planes[i] = (deck, 0.0, 0.0)
    timing["planes"] = round(time.time() - t, 2)
    ctx.held, ctx.planes = held, planes


def land_pair_scale(ra, rb):
    """The scale (a whole cell is 1) of two land rooms of one miniature (FEAT.118: surface_plates.make_rooms() `land_room`), else 1.0."""
    if ra.get("land_room") and rb.get("land_room") and ra.get("space") == rb.get("space"):
        return max(float(ra["scale"]), float(rb["scale"]))
    return 1.0


def side_kinds_step(ctx):
    """2. Each shared side's kind: a walk, a slope, or a face with an angle from the words, the side facts or the land (bake/planes/side_angle.py)."""
    klass, pairs, pv, rooms, timing, win_ids, words = ctx.klass, ctx.pairs, ctx.pv, ctx.rooms, ctx.timing, ctx.win_ids, ctx.words
    # ---------------------------------------------------------------------------------- 2. side kinds
    t = time.time()
    prim_rooms = ctx.prim_rooms = {i: words[i][2] for i in win_ids if words[i][2]}     # (side_angle.choose() reads it)
    side_kinds = []
    face_pairs = {}
    for (a, b), pr in sorted(pairs.items(), key=lambda kv: (int(kv[0][0]), int(kv[0][1]))):
        x, y = pr["mid"]
        d = pv(a, x, y) - pv(b, x, y)
        hi, lo = (a, b) if d >= 0 else (b, a)
        d = abs(d)
        la = pr["letter"]
        opp = {"n": "s", "s": "n", "e": "w", "w": "e"}
        letter_of = {a: la, b: opp[la]}
        rec = {"a": a, "b": b, "side": la, "drop": round(d, 2), "hi": hi}
        # FEAT.118: two rooms of one miniature whose rooms are land rooms: the constants made for whole cells (a face's drop and ramp, the stair's
        # half cell) at the miniature's scale, so a storey of its (1.97 at 0.43) over a closed side is a face, not a slope
        sc = land_pair_scale(rooms[a], rooms[b])
        owner = ctx.pc.abrupt_faces.get(frozenset((a, b))); cls_hi = "hills" if owner == "hill" else rooms[hi]["cls"]     # FEAT.226: an abrupt face (bake/planes/abrupt_face.py) is its owner's cliff
        if pr["walked"]:
            gw = surface_recipe.G_CLIMB if pr["climb"] else max(surface_recipe.G_WALK[rooms[a]["cls"]], surface_recipe.G_WALK[rooms[b]["cls"]])
            rec["kind"] = "walk"
            # the planes meet at the side: what is left is over the two half cells
            rec["stair"] = bool(d > 1e-6 and d / (8.0 * sc) > gw)
        elif d <= (pf.BANK_FACE_DROP if pf.cut_bank(rooms[hi], rooms[lo], klass[hi]) else pf.face_drop(cls_hi) * sc):
            rec["kind"] = "slope"
        else:
            bank = pf.cut_bank(rooms[hi], rooms[lo], klass[hi]); ang, src = side_angle.choose(ctx, hi, lo, letter_of, pr, bank, owner)     # (an abrupt face: at least its owner's angle)
            rec.update(kind="face", angle=ang, why=src, width=round(max(d / math.tan(math.radians(ang)), pf.UNIT), 2),
                       face_drop=pf.BANK_FACE_DROP if bank else pf.face_drop(cls_hi) * sc, face_ramp=pf.BANK_FACE_RAMP if bank else pf.face_ramp(cls_hi) * sc)
            face_pairs.update({} if owner in ("canyon", "bank") else {(a, b): rec})     # (a canyon's wall is canyon_planes': a band dug 104642's edge 5 down, P1)
        side_kinds.append(rec)
    timing["sides"] = round(time.time() - t, 2)
    ctx.face_pairs, ctx.prim_rooms, ctx.side_kinds = face_pairs, prim_rooms, side_kinds


OPENING_GROW_MAX = 2      # points a core grows a side at most to hold a way down's opening (FIX.731: one row is what the short cores lack)


def core_holding_opening(box, reach, level, within=None, faces=frozenset(), others=()):
    """The core box (c0, c1, c2, c3, points on the whole grid, end exclusive) grown just enough that the plate made on it (planes_faces.core_rim())
    reaches `reach` units at every bearing (WayRules.small_plate_reach(), the settle input's `way_down_reach`: the small kind's opening and its
    margins), so that the bake's way rules find it a place (WayRules.fit_on_plate()). FIX.731, after B10a (3782d9d56) took a growth that
    cut the land out: a side grows by one row of points at a time, only where
      - every point of the row has its land within a step of the room's floor (`level(points)`: the largest |land - floor| over the
        points [(i, j)], None where one lies off the window): the core is flattened to the floor, so it never cuts or fills more than a step;
      - the row stays inside the room's own block (`within`: shape_checks.block_of()) and off another room's core box (`others`);
      - the side carries no face (`faces`: "n", "s", "e", "w"; a drop, water or a portal's door: the 8548 ledge rule);
    and never more than OPENING_GROW_MAX rows a side; of the sides that widen the plate's narrowest radius, the levelest row first. A box
    that already holds, or that no such growth makes hold, is returned unchanged (the way rules then move the way or name the room)."""
    box = tuple(int(v) for v in box)
    if reach <= 0.0 or min(pf.core_rim(*box)) >= reach:
        return box
    grown = list(box)
    rows = {"w": 0, "e": 0, "n": 0, "s": 0}

    def row_of(side, b):
        c0, c1, c2, c3 = b
        if side == "w":
            return (c0 - 1, c1, c2, c3), [(c0 - 1, j) for j in range(c2, c3)]
        if side == "e":
            return (c0, c1 + 1, c2, c3), [(c1, j) for j in range(c2, c3)]
        if side == "n":
            return (c0, c1, c2 - 1, c3), [(i, c2 - 1) for i in range(c0, c1)]
        return (c0, c1, c2, c3 + 1), [(i, c3) for i in range(c0, c1)]

    while min(pf.core_rim(*grown)) < reach:
        least = min(pf.core_rim(*grown))
        best = None
        for side in ("w", "e", "n", "s"):
            if rows[side] >= OPENING_GROW_MAX:
                continue
            b, points = row_of(side, grown)
            if min(pf.core_rim(*b)) <= least:
                continue
            off = core_may_become(box, b, points, level, within, faces, others)
            if off is None:
                continue
            if best is None or off < best[0]:
                best = (off, side, b)
        if best is None:
            return box
        grown = list(best[2])
        rows[best[1]] += 1
    return tuple(grown)


def core_may_become(box, b, points, level, within=None, faces=frozenset(), others=()):
    """How far off its floor the land under `points` lies (`level(points)`), where the core box `box` may become `b` by taking them; None
    where it may not. One rule for every core that moves or grows (core_holding_opening(), core_holding_stairs()): `b` stays inside the
    room's own block (`within`: shape_checks.block_of()), the points lie off every other room's core box (`others`), no side that carries a
    face (`faces`: "n", "s", "e", "w"; a drop, water or a portal's door) moves past `box`'s, and the land under the points is within a step
    of the floor (pf.STEP_MAX): the core is flattened to the floor, so it never cuts or fills more than a step."""
    if within is not None and not (b[0] >= within[0] and b[1] <= within[1] and b[2] >= within[2] and b[3] <= within[3]):
        return None
    if ("w" in faces and b[0] < box[0]) or ("e" in faces and b[1] > box[1]) or ("n" in faces and b[2] < box[2]) or ("s" in faces and b[3] > box[3]):
        return None
    if any(o[0] <= i < o[1] and o[2] <= j < o[3] for o in others for i, j in points):
        return None
    if not points:
        return 0.0
    off = level(points)
    return None if off is None or off > pf.STEP_MAX else off


STAIR_GROW_MOST = 8


def core_plate(box, ci, cj):
    """(centre, rim) of the plate made on the core box (c0, c1, c2, c3) (planes_faces.write_world()'s plate move): its centre in units east
    and north of the point (ci, cj), its rim planes_faces.core_rim()."""
    c0, c1, c2, c3 = box
    return ((((c0 + c1 - 1) / 2.0) - ci) * pf.UNIT, -(((c2 + c3 - 1) / 2.0) - cj) * pf.UNIT), pf.core_rim(c0, c1, c2, c3)


def core_holds(box, ci, cj, stairs, margin):
    centre, rim = core_plate(box, ci, cj)
    return all(surface_plates.box_on_plate(rim, centre, s, margin) for s in stairs)


def core_holding_stairs(box, ci, cj, stairs, margin, level, within=None, faces=frozenset(), others=()):
    """The core box (c0, c1, c2, c3, points on the whole grid, end exclusive) whose plate holds every box of `stairs` (x0, y0, x1, y1: units east
    and north of the room's middle, the point (ci, cj); way_records.front_stair_boxes()) `margin` inside its rim (surface_plates.box_on_plate(),
    the game's footing check). A front stair never moves: its plate is made where it stands. Of the core's own size, the placement nearest
    the core that holds them; where none does, a point wider and deeper, up to STAIR_GROW_MOST. Every placement keeps the bounds of
    core_may_become() (its block, its faces, the other cores, a step off the land at most). None where no core within them holds them."""
    box = tuple(int(v) for v in box)
    if core_holds(box, ci, cj, stairs, margin):
        return box
    x0 = min(s[0] for s in stairs) / pf.UNIT + ci
    x1 = max(s[2] for s in stairs) / pf.UNIT + ci
    y0 = cj - max(s[3] for s in stairs) / pf.UNIT
    y1 = cj - min(s[1] for s in stairs) / pf.UNIT
    mi, mj = (box[0] + box[1]) / 2.0, (box[2] + box[3]) / 2.0
    for grow in range(STAIR_GROW_MOST + 1):
        w, h = box[1] - box[0] + grow, box[3] - box[2] + grow
        found = []
        for a in range(int(math.floor(x1)) - w + 1, int(math.ceil(x0)) + 1):
            for b in range(int(math.floor(y1)) - h + 1, int(math.ceil(y0)) + 1):
                held = (a, a + w, b, b + h)
                if not core_holds(held, ci, cj, stairs, margin):
                    continue
                points = [(i, j) for i in range(a, a + w) for j in range(b, b + h)
                          if not (box[0] <= i < box[1] and box[2] <= j < box[3])]
                if core_may_become(box, held, points, level, within, faces, others) is not None:
                    found.append(((a + w / 2.0 - mi) ** 2 + (b + h / 2.0 - mj) ** 2, a, b, held))
        if found:
            return min(found)[3]
    return None


def cores_at_stairs(core_box, stairs_of, place):
    """Every core made where its room's front stairs stand, in the rooms' order: `place(room, box, stairs, others)` is core_holding_stairs()
    with the room's bounds, `others` the other rooms' core boxes as they stand then (one moved before counts where it moved). Changes
    `core_box` in place; returns ({room: {from, to}}, the rooms whose core moved, the rooms whose core holds their stairs, moved or not,
    the rooms whose stairs no core holds: a defect, to None)."""
    at_stairs, moved, held, unheld = {}, set(), set(), []
    for i, before in sorted(core_box.items()):
        stairs = stairs_of.get(i)
        if not stairs:
            continue
        made = place(i, tuple(before), stairs, [b for o, b in core_box.items() if o != i])
        if made is None:
            at_stairs[i] = {"from": [int(v) for v in before], "to": None}
            unheld.append(i)
            continue
        held.add(i)
        if tuple(made) == tuple(before):
            continue
        moved.add(i)
        core_box[i] = tuple(made)
        at_stairs[i] = {"from": [int(v) for v in before], "to": [int(v) for v in made]}
    return at_stairs, moved, held, unheld


def core_follows(p, box):
    """A disc plate's core rect and clip following its core box (the partition and the raster), as the core rounds set them."""
    if p["kind"] != "blob" or not p.get("rects"):
        return
    g0, g1, g2, g3 = box
    e0, e1 = (g0 - p["ci"]) * pf.UNIT, (g1 - 1 - p["ci"]) * pf.UNIT
    n0, n1 = -(g3 - 1 - p["cj"]) * pf.UNIT, -(g2 - p["cj"]) * pf.UNIT
    p["rects"] = p["rects"][:-1] + [(e0 - 0.5, n0 - 0.5, e1 + 0.5, n1 + 0.5)]
    cw, ce, cs, cn = p["clip"]
    p["clip"] = (max(cw, -e0 + 0.6), max(ce, e1 + 0.6), max(cs, -n0 + 0.6), max(cn, n1 + 0.6))


def stand_areas_step(ctx):
    """The stand areas on the new planes: the plates, each room's flat core, the word-rocks' masses, at least 2 x 2 points a room."""
    B, C, H, W, i0, inputs, j0 = ctx.B, ctx.C, ctx.H, ctx.W, ctx.i0, ctx.inputs, ctx.j0
    klass, pairs, planes, plates, prim_rooms, side_kinds, wetc = ctx.klass, ctx.pairs, ctx.planes, ctx.plates, ctx.prim_rooms, ctx.side_kinds, ctx.wetc
    win, win_ids = ctx.win, ctx.win_ids
    # ---------------------------------------------------------------------------------- the stand areas (today's shapes on the new planes)
    t = time.time()
    wet_up = wetc
    for i in win_ids:
        p = plates[i]
        p["f"], p["tilt"] = planes[i][0], (planes[i][1], planes[i][2])
        if prim_rooms.get(i) in ("boulder", "rock", "stone", "crag", "pillar"):
            # round 5: a word-rock is a rounded rock mass ROCK_R units round the room's middle (over free land beside a squeezed rect),
            # its core a small flat top; its flanks are laid in after the raster (rock_mass below)
            p["kind"] = "blob"
            p["radii"] = [float(pf.rock_radius(k * math.pi / 4.0)) for k in range(8)]
            p["cap"], p["least"], p["clip"], p["rects"] = max(p["radii"]), min(p["radii"]), (99.0, 99.0, 99.0, 99.0), []
            p["phase"] = (0.0, 0.0)
            p["reach"] = max(p["radii"]) + 10.0
            p["tilt"] = (0.0, 0.0)
            planes[i] = (planes[i][0], 0.0, 0.0)          # the rock's top is flat: its plane says so too
    plate_ids = list(win_ids)
    kidx = [C.plate_index[i] for i in plate_ids if i in C.plate_index]
    # round 3: every room's whole flat core (heights.json `core`, today's box) is part of its stand area, on its plane: a disc plate's sd takes the core box as one of its rects (so the faces' partition starts at the core's edge), and the core's points are held after the raster
    core_box, today_core, held_box = {}, {}, {}     # held_box: a built room off the grid holds its whole rect's land (rect_points)
    face_sides = collections.defaultdict(set)
    for sk in side_kinds:
        # a face, or a river's own step between two water rooms (a drop over STEP_MAX: the water needs room to fall)
        river_step = sk["kind"] == "walk" and sk["drop"] > pf.FACE_DROP and klass.get(sk["a"]) == "water" and klass.get(sk["b"]) == "water"
        if sk["kind"] == "face" or river_step:
            face_sides[sk["a"]].add(sk["side"])
            face_sides[sk["b"]].add({"n": "s", "s": "n", "e": "w", "w": "e"}[sk["side"]])
        elif (klass.get(sk["a"]) == "water") != (klass.get(sk["b"]) == "water"):
            # a land room's side on a room of water gives its cell up too (FIX.295): its flat core keeps off the water, so the shore is
            # the land's own wandering edge (planes_faces.carve_and_fill(): SHORE_NOISE, the fill up to the held core), not the core box's
            # straight side on the cell's line
            land_, side_ = (sk["b"], {"n": "s", "s": "n", "e": "w", "w": "e"}[sk["side"]]) if klass.get(sk["a"]) == "water" else (sk["a"], sk["side"])
            face_sides[land_].add(side_)
        # a portal's door on a shared side (102856 N into 5267's): no flat core reaches the line, as on a face side, so the mouth's land never lies where two stand areas meet
        portals, opp = getattr(C, "portal_sides", None) or {}, {"n": "s", "s": "n", "e": "w", "w": "e"}[sk["side"]]
        if (sk["a"], sk["side"]) in portals or (sk["b"], opp) in portals:
            face_sides[sk["a"]].add(sk["side"])
            face_sides[sk["b"]].add(opp)
    for i in win_ids:
        e = inputs["info"].get(i)
        if not e or not e.get("core") or i not in C.plate_index:
            continue
        c0, c1, c2, c3 = e["core"]
        if c1 <= c0 or c3 <= c2:
            continue
        today_core[i] = (c0, c1, c2, c3)
        if ctx.rooms[i].get("land_room"):
            # FEAT.118: a miniature's land room is its whole rect on the fine grid (3 x 3 points at 0.375): the core is the room's block, no band
            # inset, so two rooms' sides on the shared line meet with no free point between them: a closed side between levels is a face
            # exactly on the line (a drop over one point), not a ramp across the inset
            b0_, b1_, b2_, b3_ = land_samples.block_of(e)
            core_box[i] = (b0_, b1_, b2_, b3_)
            p_ = plates[i]
            if p_["kind"] == "blob":
                e0, e1 = (b0_ - p_["ci"]) * pf.UNIT, (b1_ - 1 - p_["ci"]) * pf.UNIT
                n0, n1 = -(b3_ - 1 - p_["cj"]) * pf.UNIT, -(b2_ - p_["cj"]) * pf.UNIT
                p_["rects"] = list(p_.get("rects") or []) + [(e0 - 0.5, n0 - 0.5, e1 + 0.5, n1 + 0.5)]
                cw, ce, cs, cn = p_["clip"]
                p_["clip"] = (max(cw, -e0 + 0.6), max(ce, e1 + 0.6), max(cs, -n0 + 0.6), max(cn, n1 + 0.6))
            continue
        if prim_rooms.get(i) in ("boulder", "rock", "stone", "crag", "pillar"):
            pp_ = plates[i]
            mi, mj = int(round(pp_["ci"])), int(round(pp_["cj"]))
            b0_, b1_, b2_, b3_ = land_samples.block_of(e)
            # its top within the room's own block (heights.json's insets stay whole)
            core_box[i] = (max(mi - pf.ROCK_TOP, b0_), min(mi + pf.ROCK_TOP + 1, b1_), max(mj - pf.ROCK_TOP, b2_), min(mj + pf.ROCK_TOP + 1, b3_))
            continue
        if klass[i] in ("natural", "cultivated", "water"):
            # round 4 (the user): a natural room keeps a flat core for a crowd, CORE_KEEP points a side, and gives the rest of the cell up on the
            # sides that carry a face: kept to the edge of today's core on a side without one, centred between two faces
            fs = face_sides.get(i, set())
            def cut(a, b, lo_face, hi_face):
                if b - a <= pf.CORE_KEEP or not (lo_face or hi_face):
                    return a, b
                if lo_face and hi_face:
                    a2 = int(round((a + b) / 2.0 - pf.CORE_KEEP / 2.0))
                    return a2, a2 + pf.CORE_KEEP
                return (b - pf.CORE_KEEP, b) if lo_face else (a, a + pf.CORE_KEEP)
            c0, c1 = cut(c0, c1, "w" in fs, "e" in fs)
            c2, c3 = cut(c2, c3, "n" in fs, "s" in fs)
        core_box[i] = (c0, c1, c2, c3)
        held_box[i] = rect_points.cover(ctx.rooms[i].get("rect"), ctx.box, (c0, c1, c2, c3), [ctx.rooms[j].get("rect") for j in win_ids if j != i and j in ctx.rooms]) if klass[i] == "built" else (c0, c1, c2, c3)  # (MAPEDIT.953, 970: the land only; its plate stays its core's)
        p = plates[i]
        # a room of water's stand is no box (FIX.295, bake/water/water_shape.py): its plate takes no core rect, its core is rounded below
        if p["kind"] == "blob" and prim_rooms.get(i) not in ("boulder", "rock", "stone", "crag", "pillar") and klass[i] != "water":
            e0, e1 = (c0 - p["ci"]) * pf.UNIT, (c1 - 1 - p["ci"]) * pf.UNIT
            n0, n1 = -(c3 - 1 - p["cj"]) * pf.UNIT, -(c2 - p["cj"]) * pf.UNIT
            p["rects"] = list(p.get("rects") or []) + [(e0 - 0.5, n0 - 0.5, e1 + 0.5, n1 + 0.5)]
            cw, ce, cs, cn = p["clip"]
            p["clip"] = (max(cw, -e0 + 0.6), max(ce, e1 + 0.6), max(cs, -n0 + 0.6), max(cn, n1 + 0.6))
    # round 5b: a natural core in the way of a word-rock's footprint (and its one-point margin) gives way, to CORE_KEEP points on the axis
    # facing the rock, kept at its far edge; built cores never move
    rock_shrunk = {}
    for r_ in [i for i in win_ids if prim_rooms.get(i) in ("boulder", "rock", "stone", "crag", "pillar")]:
        pr_ = plates[r_]
        for o, (c0, c1, c2, c3) in list(core_box.items()):
            if o == r_ or klass.get(o) not in ("natural", "cultivated", "water"):
                continue
            before = (c0, c1, c2, c3)
            for _ in range(2):
                I_, J_ = np.meshgrid(np.arange(c0 - 1, c1 + 1), np.arange(c2 - 1, c3 + 1))
                dx_, dy_ = (I_ - pr_["ci"]) * pf.UNIT, -(J_ - pr_["cj"]) * pf.UNIT
                inside = np.hypot(dx_, dy_) <= pf.rock_radius(np.arctan2(dy_, dx_))
                if not inside.any():
                    break
                ex_dir = np.mean(dx_[inside]) / pf.UNIT
                ny_dir = np.mean(dy_[inside]) / pf.UNIT
                # the rock lies west of the core where its overlap's offset from the rock's middle points east (dx > 0): keep the east edge
                if c1 - c0 > pf.CORE_KEEP and abs(ex_dir) >= abs(ny_dir) * 0.5:
                    c0, c1 = (c1 - pf.CORE_KEEP, c1) if ex_dir > 0 else (c0, c0 + pf.CORE_KEEP)
                elif c3 - c2 > pf.CORE_KEEP:
                    c2, c3 = (c2, c2 + pf.CORE_KEEP) if ny_dir > 0 else (c3 - pf.CORE_KEEP, c3)
                else:
                    break
            if (c0, c1, c2, c3) != before:
                core_box[o] = (c0, c1, c2, c3)
                rock_shrunk[o] = {"from": list(map(int, before)), "to": [int(c0), int(c1), int(c2), int(c3)],
                                  "points": [int((before[1] - before[0]) * (before[3] - before[2])), int((c1 - c0) * (c3 - c2))]}
                # its disc plate's core rect follows (the partition and the raster)
                p = plates[o]
                if p["kind"] == "blob" and p.get("rects"):
                    e0, e1 = (c0 - p["ci"]) * pf.UNIT, (c1 - 1 - p["ci"]) * pf.UNIT
                    n0, n1 = -(c3 - 1 - p["cj"]) * pf.UNIT, -(c2 - p["cj"]) * pf.UNIT
                    p["rects"] = p["rects"][:-1] + [(e0 - 0.5, n0 - 0.5, e1 + 0.5, n1 + 0.5)]
    # round 6 (FIX.731): a natural or cultivated room's way down holds the small kind's opening on its plate: the core grows toward it over
    # land already at its floor (core_holding_opening()), never cutting or filling more than a step, never past its block or over a face
    reach = float(inputs.get("way_down_reach") or 0.0)

    def level_of(p):
        def level(points):
            off = 0.0
            for gi, gj in points:
                li, lj = gi - i0, gj - j0
                if not (0 <= lj < H and 0 <= li < W):
                    return None
                floor = surface_plates.plate_plane(p, (gi - p["ci"]) * pf.UNIT, -(gj - p["cj"]) * pf.UNIT)
                off = max(off, abs(float(ctx.fine_today[gj, gi]) - floor))
            return off
        return level

    grown_for_way = {}
    for i, (c0, c1, c2, c3) in list(core_box.items()):
        p = plates[i]
        e = inputs["info"].get(i)
        if (reach <= 0.0 or klass.get(i) not in ("natural", "cultivated") or "down" not in (p.get("stair") or ()) or not e
                or ctx.rooms[i].get("land_room") or prim_rooms.get(i) in ("boulder", "rock", "stone", "crag", "pillar") or i in ctx.pc.front_stairs):
            continue
        grown = core_holding_opening((c0, c1, c2, c3), reach, level_of(p), land_samples.block_of(e), frozenset(face_sides.get(i, set())),
                                     [b for o, b in core_box.items() if o != i])
        if grown == (c0, c1, c2, c3):
            continue
        core_box[i] = held_box[i] = grown
        grown_for_way[i] = {"from": [int(c0), int(c1), int(c2), int(c3)], "to": [int(v) for v in grown]}
        core_follows(p, grown)
    ctx.grown_for_way = grown_for_way
    margin = float(inputs.get("way_hole_margin") or 0.0)
    def place(i, before, stairs, others):
        p = plates[i]
        e = inputs["info"].get(i)
        return core_holding_stairs(before, p["ci"], p["cj"], stairs, margin, level_of(p), land_samples.block_of(e) if e else None,
                                   frozenset(face_sides.get(i, set())), others)

    stairs_of = {i: ctx.pc.front_stairs.get(i) for i in core_box if klass.get(i) != "water"}
    at_stairs, moved, stair_cores, stairs_unheld = cores_at_stairs(core_box, stairs_of, place)
    for i in sorted(moved):
        if klass.get(i) != "built":
            held_box[i] = core_box[i]
        core_follows(plates[i], core_box[i])
    ctx.at_stairs, ctx.stair_cores, ctx.stairs_unheld = at_stairs, stair_cores, stairs_unheld
    owner, pvalue, sdmin, near_v = surface_window.raster_plates(C, win, kidx, B, wet_up)
    core_all = np.zeros((H, W), bool)
    core_room = {}
    # a core point is its room's against a neighbour's rastered plate (bake/inputs/core_claims.py, B7 step 3): only another core or a deck keeps it,
    # and a room drawn inside another's rectangle takes its whole stand from it (core_claims.yields_to(), FIX.878: the owner rule)
    claimed = core_claims.claims((H, W), (j0, i0), core_box.values())
    decks = [k_ for k_ in kidx if C.plates[k_]["kind"] == "bridge"]
    rock_ks = [C.plate_index[r_] for r_ in prim_rooms if prim_rooms[r_] in ("boulder", "rock", "stone", "crag", "pillar") and r_ in C.plate_index]
    rects = {i: ctx.rooms[i].get("rect") for i in core_box if i in ctx.rooms}
    for i, (c0, c1, c2, c3) in ((i, held_box.get(i, b)) for i, b in core_box.items()):
        k = C.plate_index[i]
        a0, a1, b0, b1 = max(c2 - j0, 0), min(c3 - j0, H), max(c0 - i0, 0), min(c1 - i0, W)
        if a0 >= a1 or b0 >= b1:
            continue
        m = np.zeros((H, W), bool)
        if klass.get(i) == "water":
            # the water's stand rounded and wandering inside the box (FIX.295: "And then there are some squares")
            from bake.water.water_shape import water_core_mask
            m[a0:a1, b0:b1] = water_core_mask(c0, c1, c2, c3, i in ctx.river_rooms)[a0 - (c2 - j0):a1 - (c2 - j0), b0 - (c0 - i0):b1 - (c0 - i0)]
        else:
            m[a0:a1, b0:b1] = True
        # (a core wins over a word-rock's disc, in m's box: 4c)
        free_or_own = core_claims.takes(m[a0:a1, b0:b1], core_claims.box_mask((H, W), (j0, i0), core_box[i])[a0:a1, b0:b1], owner[a0:a1, b0:b1], k,
                                        claimed[a0:a1, b0:b1], keep=decks,
                                        give=[r_ for r_ in rock_ks if r_ != k] + [C.plate_index[o] for o in core_claims.yields_to(i, rects) if o in C.plate_index])
        p = plates[i]
        Y, X = (v + o for v, o in zip(np.nonzero(free_or_own), (a0, b0)))
        owner[Y, X] = k
        pvalue[Y, X] = surface_plates.plate_plane(p, (X + i0 - p["ci"]) * pf.UNIT, -(Y + j0 - p["cj"]) * pf.UNIT)
        core_all |= m
        core_room[i] = m
    # the word-rocks' masses: a rounded dome from the flat top down to the land of the rooms round it, never into another room's core
    rock_info, rock_feet = {}, {}
    rock_noise = None
    for i in win_ids:
        if prim_rooms.get(i) not in ("boulder", "rock", "stone", "crag", "pillar") or i not in C.plate_index:
            continue
        k = C.plate_index[i]
        p = plates[i]
        others = np.zeros((H, W), bool)
        for o, m_ in core_room.items():
            if o != i:
                others |= m_
        others = pf.dilate(others, 1)
        Y, X = np.mgrid[0:H, 0:W]
        rr = np.hypot((X + i0 - p["ci"]) * pf.UNIT, (Y + j0 - p["cj"]) * pf.UNIT)
        # the base: the lowest plane of the rooms beside it, at each point
        nbr = [b if a == i else a for (a, b) in pairs if i in (a, b)]
        base = np.full((H, W), np.inf)
        for o in nbr:
            po = plates[o]
            base = np.minimum(base, surface_plates.plate_plane(po, (X + i0 - po["ci"]) * pf.UNIT, -(Y + j0 - po["cj"]) * pf.UNIT))
        if not np.isfinite(base).any():
            base = B.copy()
        top = planes[i][0]
        ang = np.arctan2(-(Y + j0 - p["cj"]) * pf.UNIT, (X + i0 - p["ci"]) * pf.UNIT)
        # the hand's edges (land_hand.json rock_edges, pf.rock_edge_shape()): nearer and sheer one way, further and climbable another
        share_, power_ = pf.rock_edge_shape(ang, ctx.pc.rock_edges.get(i))
        Rr = pf.rock_radius(ang) * share_
        q = np.clip((rr - pf.ROCK_SHOULDER) / np.maximum(Rr - pf.ROCK_SHOULDER, 1e-6), 0.0, 1.0)
        dome = top - (top - base) * q ** power_
        # (round 2, 2026-10-22: these masses stood as round haystacks beside the rooms) its faces broken as rock: the mountains' crags
        # (bake/mountain/field.py crags(), the one source), none on the flat top or at the foot, their size by the mass's height
        if rock_noise is None:
            from bake.mountain.field import ROCK_MASS, crags
            rock_noise = crags(surface_math.east_units(ctx.box, np.arange(i0, i0 + W))[None, :], -surface_math.north_units(ctx.box, np.arange(j0, j0 + H))[:, None])
        rise_ = np.maximum(top - base, 0.0)
        dome = dome + np.minimum(ROCK_MASS[0] * rise_, ROCK_MASS[1]) * np.maximum(rock_noise, ROCK_MASS[2]) * np.sin(np.pi * q) ** 0.7
        foot = ((rr <= Rr) & ~others) | core_room.get(i, np.zeros((H, W), bool))
        owner[(owner == k) & ~foot] = -1
        owner[foot] = k
        pvalue[foot] = dome[foot]
        top_core = core_room.get(i)
        if top_core is not None:
            pvalue[top_core] = top                         # its flat top, on its plane
        js_, is__ = np.nonzero(foot)
        rock_info[i] = {"footprint_points": int(foot.sum()), "across_east_units": round(float((is__.max() - is__.min() + 1) * pf.UNIT), 1),
                        "across_north_units": round(float((js_.max() - js_.min() + 1) * pf.UNIT), 1), "top": round(top, 2),
                        "base_mean": round(float(base[foot & np.isfinite(base)].mean()), 2), "cut_by_cores": int(((rr <= Rr) & others).sum()),
                        "cut_by": sorted({o for o, m_ in core_room.items() if o != i and (pf.dilate(m_, 1) & (rr <= Rr)).any()}),
                        "cores_shrunk": rock_shrunk}
        rock_feet[i] = foot
    owner_id = np.full(owner.shape, "", object)
    oid = {k: C.plates[k]["id"] for k in kidx}
    # ensure every room's stand area has at least 2 x 2 points
    for k in kidx:
        p = C.plates[k]
        if p["kind"] == "bridge":
            continue
        m = owner == k
        if m.sum() < 4:
            cj, ci = p["cj"] - j0, p["ci"] - i0
            a_, b_ = int(math.floor(cj)), int(math.floor(ci))
            for dj in (0, 1):
                for di in (0, 1):
                    jj_, ii_ = a_ + dj, b_ + di
                    if 0 <= jj_ < H and 0 <= ii_ < W:
                        owner[jj_, ii_] = k
                        dx, dy = (ii_ + i0 - p["ci"]) * pf.UNIT, -(jj_ + j0 - p["cj"]) * pf.UNIT
                        pvalue[jj_, ii_] = surface_plates.plate_plane(p, dx, dy)
    is_bridge = np.zeros(owner.shape, bool)
    for k in kidx:
        if C.plates[k]["kind"] == "bridge":
            is_bridge |= owner == k
    ctx.core_all, ctx.core_box, ctx.core_room, ctx.is_bridge, ctx.kidx, ctx.oid, ctx.owner = core_all, core_box, core_room, is_bridge, kidx, oid, owner
    ctx.pvalue, ctx.rock_feet, ctx.rock_info, ctx.t_faces, ctx.today_core, ctx.wet_up = pvalue, rock_feet, rock_info, t, today_core, wet_up


def face_bands_step(ctx):
    """3. The faces: the window parted between the two nearest stand areas, a band of gradient targets on each face pair's part."""
    C, H, W, face_pairs, i0, j0, kidx, klass = ctx.C, ctx.H, ctx.W, ctx.face_pairs, ctx.i0, ctx.j0, ctx.kidx, ctx.klass
    # ---------------------------------------------------------------------------------- 3. the faces (bands on the partition of the two nearest)
    sd1 = np.full((H, W), np.inf)
    sd2 = np.full((H, W), np.inf)
    sd3 = np.full((H, W), np.inf)
    k1 = np.full((H, W), -1, np.int64)
    k2 = np.full((H, W), -1, np.int64)
    g1 = np.zeros((H, W, 2))
    g2 = np.zeros((H, W, 2))
    room_k = [k for k in kidx if C.plates[k]["kind"] != "bridge"]
    for k in room_k:
        p = C.plates[k]
        reach = int(math.ceil((p["cap"] + pf.FACE_REACH + 4.0) / pf.UNIT)) + 2
        cj, ci = p["cj"] - j0, p["ci"] - i0
        ya, yb = max(int(cj) - reach, 0), min(int(cj) + reach + 2, H)
        xa, xb = max(int(ci) - reach, 0), min(int(ci) + reach + 2, W)
        if ya >= yb or xa >= xb:
            continue
        Y, X = np.mgrid[ya:yb, xa:xb]
        dx, dy = (X - ci) * pf.UNIT, -(Y - cj) * pf.UNIT
        sd = surface_plates.plate_sd(p, dx, dy)
        gy_, gx_ = np.gradient(sd, pf.UNIT) if min(sd.shape) > 1 else (np.zeros(sd.shape), np.zeros(sd.shape))
        gvec = np.stack([gx_, -gy_], -1)       # east, north (rows run south)
        s1, s2 = sd1[ya:yb, xa:xb], sd2[ya:yb, xa:xb]
        a1, a2 = k1[ya:yb, xa:xb], k2[ya:yb, xa:xb]
        G1, G2 = g1[ya:yb, xa:xb], g2[ya:yb, xa:xb]
        better1 = sd < s1
        better2 = ~better1 & (sd < s2)
        s3 = sd3[ya:yb, xa:xb]
        better3 = ~better1 & ~better2 & (sd < s3)
        s3[better1 | better2] = s2[better1 | better2]
        s3[better3] = sd[better3]
        s2[better1], a2[better1], G2[better1] = s1[better1], a1[better1], G1[better1]
        s1[better1], a1[better1], G1[better1] = sd[better1], k, gvec[better1]
        s2[better2], a2[better2], G2[better2] = sd[better2], k, gvec[better2]
    band_w = np.zeros((H, W))
    gtx = np.zeros((H, W))
    gty = np.zeros((H, W))
    band_pair = np.full((H, W), -1, np.int64)
    top_w = np.zeros((H, W))
    top_t = np.zeros((H, W))
    band_t = np.zeros((H, W))
    fp_list = list(face_pairs.items())
    NK = len(C.plates) + 1
    # a clear two-room zone: at a corner of three rooms the membrane makes the land, no face (but along a shared side less its ends, bake/planes/abrupt_face.py side_strip())
    with np.errstate(invalid="ignore"):
        valid = (k1 >= 0) & (k2 >= 0) & (sd1 > 0) & (sd1 <= pf.FACE_REACH) & ((sd3 - sd2) > pf.CORNER_CLEAR)
    code = np.where(valid, np.minimum(k1, k2) * NK + np.maximum(k1, k2), -1).ravel()
    order = np.argsort(code, kind="stable")
    sorted_code = code[order]
    for n_, ((a, b), rec) in enumerate(fp_list):
        ka, kb = C.plate_index[a], C.plate_index[b]
        cc = min(ka, kb) * NK + max(ka, kb)
        lo_i, hi_i = np.searchsorted(sorted_code, cc), np.searchsorted(sorted_code, cc, side="right")
        hi = rec["hi"]
        lo = b if hi == a else a
        kh, kl = C.plate_index[hi], C.plate_index[lo]
        ph, pl = C.plates[kh], C.plates[kl]
        pj, pi_, sdh, sdl, gh, gl = abrupt_face.pair_points(order[lo_i:hi_i], (k1, sd1, sd2, g1, g2), ph, pl, kh, ctx.pairs.get((a, b)), ctx.box, (j0, j0 + H, i0, i0 + W))
        if not len(pj):
            continue
        tt = (sdh - sdl) / 2.0                                # < 0 toward the high room, 0 on the bisector
        XX, YY = pi_ + i0 + 0.0, pj + j0 + 0.0
        vh = surface_plates.plate_plane(ph, (XX - ph["ci"]) * pf.UNIT, -(YY - ph["cj"]) * pf.UNIT)
        vl = surface_plates.plate_plane(pl, (XX - pl["ci"]) * pf.UNIT, -(YY - pl["cj"]) * pf.UNIT)
        dl = vh - vl
        # round 3: the band lies between the two stand areas (cores included) less a point at each: on the low side of the bisector where
        # it fits, reaching over it toward the high room where not, and steeper than its angle (to the 84 degree cap) where even the whole
        # gap is too narrow; it never enters a core
        gap = sdh + sdl
        wdt, t0, room_w, want = abrupt_face.band(dl, gap, rec["angle"])
        half = gap / 2.0
        need84 = dl / math.tan(math.radians(84.0))
        fd = rec.get("face_drop", pf.FACE_DROP)              # the pair's face threshold and ramp (package 7: a hill's 1.5, 0.5)
        fr = rec.get("face_ramp", pf.FACE_RAMP)
        nofit = (dl > fd) & (room_w < need84)
        if nofit.any():
            rec["does_not_fit_at_84"] = {"points": int(nofit.sum()), "drop": round(float(dl[nofit].max()), 1),
                                        "room_units": round(float(room_w[nofit].min()), 1)}
        rec["steepened"] = bool((want > room_w + 1e-6).any())
        # the natural face line (bake/land/face_line.py): the band's top wanders off the bisector (on a shared side, the cell line) by the
        # one line both rooms and the side round the corner read, within the gap the band leaves between the two stand areas (it never
        # enters a core or a walk's stand); a face beside a built room keeps the bisector (a built edge is straight)
        if klass.get(hi) in ("built", "bridge") or klass.get(lo) in ("built", "bridge"):
            o_ = 0.0
        else:
            l_hi = rec["side"] if hi == rec["a"] else pf.OPP[rec["side"]]
            o_ = face_line.bounded(face_line.toward(surface_math.east_units(ctx.box, XX), surface_math.north_units(ctx.box, YY), l_hi),
                                   -(half - pf.UNIT) - t0, (half - pf.UNIT) - t0 - wdt)
        tt = tt - t0 - o_                                     # 0 at the band's top
        inband = (tt >= -0.5 * pf.UNIT) & (tt <= wdt + 0.5 * pf.UNIT) & (dl > 0)
        top = (tt < -0.5 * pf.UNIT) & (dl > fd) & (sdh <= pf.TOP_REACH)
        tw_ = pf.W_TOP * noise.smoothstep(fd, fd + fr, dl)
        tk = top & (tw_ > top_w[pj, pi_])
        top_w[pj[tk], pi_[tk]] = tw_[tk]
        top_t[pj[tk], pi_[tk]] = vh[tk]
        if not inband.any():
            continue
        nvec = gl - gh                                        # grad sd_low points toward the high room, grad sd_high away from it: uphill
        nn = np.maximum(np.hypot(nvec[:, 0], nvec[:, 1]), 1e-9)
        nx, ny = nvec[:, 0] / nn, nvec[:, 1] / nn
        slope = dl / wdt
        taper = noise.smoothstep(fd, fd + fr, dl)
        take = inband & (pf.W_BAND * taper > band_w[pj, pi_])
        tj, ti = pj[take], pi_[take]
        band_w[tj, ti] = pf.W_BAND * taper[take]
        # the face's profile as values (bounded by the two planes: no overshoot): the top at the bisector, the foot a width down the low side
        band_t[tj, ti] = abrupt_face.profile(tt, dl, wdt, vl)[take]
        gtx[tj, ti] = (slope * nx)[take]                      # dh/d(east) units a unit
        gty[tj, ti] = (slope * ny)[take]                      # dh/d(north)
        band_pair[tj, ti] = n_
    ctx.band_pair, ctx.band_t, ctx.band_w, ctx.fp_list, ctx.gtx, ctx.gty, ctx.sd1 = band_pair, band_t, band_w, fp_list, gtx, gty, sd1
    ctx.top_t, ctx.top_w = top_t, top_w


def ledges_step(ctx):
    """The ledges the words name: a shelf above the room cut into the face, with the path up to it."""
    C = ctx.C
    B, H, II, JJ, W, band_w, owner = ctx.B, ctx.H, ctx.II, ctx.JJ, ctx.W, ctx.band_w, ctx.owner
    planes, pv, reg_ids, rooms, words = ctx.planes, ctx.pv, ctx.reg_ids, ctx.rooms, ctx.words
    # the ledges from the words (round 2): a shelf above a room "below a ledge", cut into the face its words name, with the path up to it
    ledge_w = np.zeros((H, W))
    ledge_t = np.zeros((H, W))
    ledge_mask = np.zeros((H, W), bool)
    ledges = []
    ex_c, ny_c = point_cell(II.astype(np.float64), JJ.astype(np.float64))
    for i in reg_ids:
        lg = words[i][4]["ledge"]
        if not lg or lg[0] != "above":
            continue
        r = rooms[i]
        w_, s_, ww, hh = r["rect"]
        sides_named = [l for l in lg[1] if l in "nesw"]
        if not sides_named:
            # no side named: the side whose land outside stands highest over the room (a cliff the room is below)
            best = None
            for l in "nesw":
                ox, oy = {"n": (0, hh / 2 + 0.4), "s": (0, -hh / 2 - 0.4), "e": (ww / 2 + 0.4, 0), "w": (-ww / 2 - 0.4, 0)}[l]
                v = surface_plates.base_at(C, r["cx"] + ox, r["cy"] + oy) - planes[i][0]
                if best is None or v > best[0]:
                    best = (v, l)
            sides_named = [best[1]] if best and best[0] > 3.0 else []
        if not sides_named:
            ledges.append({"room": i, "skipped": "no side named and no higher land beside it"})
            continue
        L = sides_named[0]
        if L in "ns":
            along = (ex_c - w_) / ww
            out = ((s_ - ny_c) if L == "s" else (ny_c - (s_ + hh))) * 16.0
            mid = (r["cx"], s_ if L == "s" else s_ + hh)
            run = ww * 16.0
        else:
            along = (ny_c - s_) / hh
            out = ((w_ - ex_c) if L == "w" else (ex_c - (w_ + ww))) * 16.0
            mid = (w_ if L == "w" else w_ + ww, r["cy"])
            run = hh * 16.0
        base_f = pv(i, *mid)
        top = base_f + pf.LEDGE_RISE
        shelf = (along >= 0.12) & (along <= 0.88) & (out >= 0.8) & (out <= 0.8 + pf.LEDGE_DEPTH)
        cliff = (along >= 0.0) & (along <= 1.0) & (out > 0.8 + pf.LEDGE_DEPTH) & (out <= 0.8 + pf.LEDGE_DEPTH + 6.0)
        take = shelf & (owner < 0)
        ledge_w[take], ledge_t[take] = pf.W_LEDGE, top
        take = cliff & (owner < 0) & ~shelf
        ledge_w[take], ledge_t[take] = pf.W_LEDGE / 2.0, np.maximum(B[take], top + pf.LEDGE_WALL)
        rec = {"room": i, "side": L, "shelf_top": round(top, 2), "room_floor_at_side": round(base_f, 2), "depth_units": pf.LEDGE_DEPTH,
               "length_units": round(0.76 * run, 1), "why": lg[2]}
        if words[i][4]["path_up"] or pf.LEDGE_NEAR_NAME.search(r["name"] or ""):
            # the path: from the side's far end, just inside the room, up along the face to the shelf's near end
            a0, a1, o0, o1 = 0.95, 0.12, -1.0, 0.8 + pf.LEDGE_DEPTH / 2.0
            length = math.hypot((a0 - a1) * run, o1 - o0)
            P = np.stack([along * run, out], -1)
            p0, p1 = np.array([a0 * run, o0]), np.array([a1 * run, o1])
            dv = p1 - p0
            tpar = np.clip(((P[..., 0] - p0[0]) * dv[0] + (P[..., 1] - p0[1]) * dv[1]) / (dv @ dv), 0, 1)
            dist = np.hypot(P[..., 0] - (p0[0] + tpar * dv[0]), P[..., 1] - (p0[1] + tpar * dv[1]))
            lane = (dist <= pf.LEDGE_PATH_HALF) & (owner < 0)
            ledge_w[lane], ledge_t[lane] = pf.W_LEDGE, (base_f + (top - base_f) * tpar)[lane]
            ledge_mask |= lane
            rec.update(path_length_units=round(length, 1), path_grade=round(pf.LEDGE_RISE / length, 2))
        ledge_mask |= (ledge_w > 0)
        rec["_shelf"] = shelf & (owner < 0)
        ledges.append(rec)
    band_w[ledge_mask] = 0.0
    ctx.ex_c, ctx.ledge_mask, ctx.ledge_t, ctx.ledge_w, ctx.ledges, ctx.ny_c = ex_c, ledge_mask, ledge_t, ledge_w, ledges, ny_c


def side_strips_step(ctx):
    """The side facts on the land beyond a side: the strips that climb or fall by the fact's height; no band, top or shelf at a core."""
    C, H, W, band_w, core_all, ex_c, fine_today = ctx.C, ctx.H, ctx.W, ctx.band_w, ctx.core_all, ctx.ex_c, ctx.fine_today
    i0, i1, j0, j1, kidx, ledge_mask, ledge_w = ctx.i0, ctx.i1, ctx.j0, ctx.j1, ctx.kidx, ctx.ledge_mask, ctx.ledge_w
    levels_today, ny_c, oid, owner, pairs, planes, pv = ctx.levels_today, ctx.ny_c, ctx.oid, ctx.owner, ctx.pairs, ctx.planes, ctx.pv
    reg_ids, rooms, runs_today, t, timing, top_w, wetc = ctx.reg_ids, ctx.rooms, ctx.runs_today, ctx.t_faces, ctx.timing, ctx.top_w, ctx.wetc
    # the side facts on the land beyond a side (2026-10-21, the user: "a real sharp corner, with real mountain wall going up in such a
    # room"): from a foot just inside the room's cell edge, wandering along it, the land climbs (or falls) by the fact's height over the
    # face's width (height / tan(angle)) and is held there for SIDE_DEPTH; only where no stand area, face band, shelf or walk is
    side_w = np.zeros((H, W))
    side_t = np.zeros((H, W))
    free_land = (owner < 0) & ~(vacated := cells_mask(ctx.pc.vacated_cells, ex_c, ny_c, owner))     # FIX.442: a cell a space's room left is plain land: no strip reaches in
    rock_w = np.zeros((H, W))            # the natural walls' rock masses (round 3), whose crags style_step() lays on after the solve
    side_recs, lines = [], {}            # (lines: face_line.line_by())
    side_wet = pf.dilate(pf.water_window(runs_today, levels_today, j0, j1, i0, i1)[0] | (wetc > 0.45), 2)   # no wall over a pond (8294)
    land_before = fine_today[j0:j1, i0:i1].astype(np.float64)      # the bake's land: a wall never digs it, a drop never raises it
    # a side another room shares is the pair's: the order above and the pair's own face carry the fact there (a wall squeezed into the
    # gap between two stand areas is a blade)
    rock = None
    if any(f_.get("way") == "up" for i in reg_ids for f_ in ctx.pc.side_facts.get(i, {}).values()):
        from bake.mountain.field import ROCK_EDGE, ROCK_FALL, ROCK_KNOLL, crags
        ux_, uz_ = surface_math.east_units(ctx.box, np.arange(i0, i1))[None, :], -surface_math.north_units(ctx.box, np.arange(j0, j1))[:, None]
        rock = crags(ux_, uz_)
        # (round 3) the mass's knolls (its top rises and falls by ROCK_KNOLL of its height) and its edge's wander (ROCK_EDGE units)
        knoll = 2.0 * noise.value_noise(ux_ / ROCK_KNOLL[1] + 4.7, uz_ / ROCK_KNOLL[1] + 1.9) - 1.0
        edge_wander = ROCK_EDGE * (0.6 * rock + 0.4 * (2.0 * noise.value_noise(ux_ / 9.0 + 7.3, uz_ / 9.0 + 2.6) - 1.0))
    shared = collections.defaultdict(set)
    for (a, b), pr in pairs.items():
        shared[a].add(pr["letter"])
        shared[b].add(pf.OPP[pr["letter"]])
    for i in reg_ids:
        for L, f_ in sorted(ctx.pc.side_facts.get(i, {}).items()):
            if f_.get("walked") or i not in planes or env("PF_SIDE_STRIPS", "on") == "off":
                continue
            if L in shared.get(i, ()):
                side_recs.append({"room": i, "side": L, "skipped": "a room shares the side (the order carries it)"})
                continue
            r = rooms[i]
            w_, s_, ww, hh = r["rect"]
            if L in "ns":
                along = (ex_c - w_) / ww
                out = ((s_ - ny_c) if L == "s" else (ny_c - (s_ + hh))) * 16.0
                mid = (r["cx"], s_ if L == "s" else s_ + hh)
                run = ww * 16.0
            else:
                along = (ny_c - s_) / hh
                out = ((w_ - ex_c) if L == "w" else (ex_c - (w_ + ww))) * 16.0
                mid = (w_ if L == "w" else w_ + ww, r["cy"])
                run = hh * 16.0
            base_f = pv(i, *mid)
            hgt = float(f_["height"])
            wf = min(max(hgt / math.tan(math.radians(min(f_["angle"], 84.0))), pf.UNIT), pf.SIDE_FACE_MOST)
            depth = pf.SIDE_DEPTH_HIGH if (hgt >= pf.SIDE_HIGH and f_["way"] == "up") else float(np.clip(6.0 + hgt, *pf.SIDE_DEPTH))
            # the foot on the natural face line (bake/land/face_line.py); a built room's wall stands straight on its side
            wob = face_line.none(ex_c) if ctx.klass.get(i) in ("built", "bridge") else face_line.line_by(lines, ex_c, ny_c, L)
            o = out + pf.SIDE_FOOT_IN - wob                      # 0 at the foot
            sel = (along >= -0.08) & (along <= 1.08) & (o >= 0.0) & (o <= wf + depth) & free_land
            if not sel.any():
                side_recs.append({"room": i, "side": L, "skipped": "no free land beyond the side"})
                continue
            ramp = np.clip(o / wf, 0.0, 1.0)
            # the height eases off past the side's ends (the wall's end slopes away instead of stopping)
            e_ = max(pf.SIDE_END * run, hgt, 4.0) / run          # the ends ease out over the wall's own height (a slope of about 1)
            taper = noise.smoothstep(-e_, 0.0, along) * (1.0 - noise.smoothstep(1.0, 1.0 + e_, along))
            # a natural wall going up is rock (round 3, the user 2026-10-22: the haystacks over the Impassable Mountain): a mass whose top
            # takes knolls and crags, whose back and whose sides toward the rooms round it fall away as broken rock (ROCK_FALL), not a
            # level shelf whose edges the membrane rounds into a dome
            rocky = f_["way"] == "up" and rock is not None and ctx.klass.get(i) == "natural"
            back = np.maximum(o - (wf + depth), 0.0)
            reach = (hgt * (1.0 + ROCK_KNOLL[0]) / ROCK_FALL if rocky else
                     min(hgt / pf.SIDE_BACK, pf.SIDE_BACK_MOST) if f_["way"] == "up" else 0.0)
            sel = (along >= -e_) & (along <= 1.0 + e_) & (o >= 0.0) & (o <= min(wf + depth, pf.SIDE_REACH_MOST) + reach) & free_land & ~side_wet
            if f_["way"] == "up":
                rise = np.maximum(hgt * ramp - pf.SIDE_BACK * back, 0.0)
                if rocky:
                    # the top: knolls (ROCK_KNOLL of the height, by noise) over the face's upper part and the held depth; the back: rock
                    # falling ROCK_FALL a unit from the held depth's end, its line wandering; the mountains' crags (bake/mountain/field.py
                    # crags(), the one source) on the face's upper part, the top and the back, pointed, never level
                    top_ = hgt * (1.0 + ROCK_KNOLL[0] * knoll)
                    rise = np.where(back > 0.0, np.maximum(top_ - ROCK_FALL * np.maximum(back + edge_wander, 0.0), 0.0),
                                    top_ * np.clip(o / wf, 0.0, 1.0))
                t_ = np.maximum(land_before, base_f + rise * taper)
            else:
                t_ = np.minimum(land_before, base_f - np.maximum(hgt * ramp - pf.SIDE_BACK * back, 0.0) * taper)
            k_i = C.plate_index.get(i, -1)
            # the clearance cone of the other rooms near the strip: the land rises at most SIDE_CONE a unit over their planes (falls under)
            ys_, xs_ = np.nonzero(sel)
            if len(ys_):
                ya, yb, xa, xb = int(ys_.min()), int(ys_.max()) + 1, int(xs_.min()), int(xs_.max()) + 1
                Xc, Yc = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
                cone = np.full(Xc.shape, np.inf if f_["way"] == "up" else -np.inf)
                for k_o in kidx:
                    if k_o == k_i:
                        continue
                    p_o = C.plates[k_o]
                    cx0, cy0 = p_o["ci"] - i0, p_o["cj"] - j0
                    rr_ = p_o["reach"] / pf.UNIT + 8.0
                    if cx0 < xa - rr_ or cx0 > xb + rr_ or cy0 < ya - rr_ or cy0 > yb + rr_:
                        continue
                    dx_, dy_ = (Xc - cx0) * pf.UNIT, -(Yc - cy0) * pf.UNIT
                    sd_ = np.maximum(surface_plates.plate_sd(p_o, dx_, dy_), 0.0)
                    v_ = surface_plates.plate_plane(p_o, dx_, dy_)
                    if rocky:
                        # toward a room round it the rock falls away steeply, its foot's line wandering (no round cone round the room)
                        sd_r = np.maximum(sd_ - 1.0 + edge_wander[ya:yb, xa:xb], 0.0)
                        cone = np.minimum(cone, v_ + ROCK_FALL * sd_r)
                    else:
                        cone = np.minimum(cone, v_ + pf.SIDE_CONE * sd_) if f_["way"] == "up" else np.maximum(cone, v_ - pf.SIDE_CONE * sd_)
                sub_ = (slice(ya, yb), slice(xa, xb))
                if f_["way"] == "up":
                    t_[sub_] = np.minimum(t_[sub_], np.maximum(cone, base_f))
                else:
                    t_[sub_] = np.maximum(t_[sub_], np.minimum(cone, base_f))
            # a room standing within the held depth that is not over the wall's top (under the drop's foot): the layout already puts
            # something else there, and the wall (or the drop) between would be a ridge (a trench)
            beyond = (along >= 0.15) & (along <= 0.85) & (o >= 0.0) & (o <= wf + pf.SIDE_LOOK) & (owner >= 0) & (owner != k_i)
            if beyond.any():
                there = []
                for k_o in np.unique(owner[beyond]):
                    o_id = oid.get(int(k_o))
                    if o_id is None or o_id not in planes:
                        continue
                    v_o = pv(o_id, *mid)
                    if (v_o < base_f + pf.SIDE_MET * hgt) if f_["way"] == "up" else (v_o > base_f - pf.SIDE_MET * hgt):
                        there.append(o_id)
                if there:
                    side_recs.append({"room": i, "side": L, "skipped": "a room stands beyond: %s" % ",".join(sorted(there))})
                    continue
            clear = noise.smoothstep(0.5, pf.SIDE_CLEAR, pf.dist_points(((owner >= 0) & (owner != k_i)) | vacated, int(pf.SIDE_CLEAR) + 1))
            end_ = min(wf + depth, pf.SIDE_REACH_MOST) + reach
            wgt = pf.W_SIDE * clear * (1.0 - noise.smoothstep(end_ - 4.0, end_, o))
            if reach > 0 and not rocky:
                wgt = wgt * np.where(back > 0, 1.0 - 0.75 * np.clip(back / reach, 0.0, 1.0), 1.0)   # the back eases into the land
            # two facts meeting at a corner: the higher wall (or the deeper drop) wins
            better = sel & (wgt > 0) & ((side_w == 0) | ((t_ > side_t) if f_["way"] == "up" else (t_ < side_t)))
            side_w[better], side_t[better] = np.maximum(wgt[better], side_w[better]), t_[better]
            if rocky:
                # the crags (bake/mountain/field.py crags(), the one source) on its face's upper part, its top and its back: after the solve, which
                # would round them away (style_step())
                mass = sel & (wgt > 0) & (t_ > land_before + 0.5)
                share_ = np.where(mass, (wgt / pf.W_SIDE) * noise.smoothstep(0.1, 0.6, np.clip(o / wf, 0.0, 1.0)), 0.0)
                rock_w = np.maximum(rock_w, share_)
            probe = sel & (o >= wf + 1.0) & (o <= wf + 4.0) & (along >= 0.2) & (along <= 0.8)
            # the floor's own strip just inside the side (the final land's floor there, shape_checks.side_facts_final())
            inner = (along >= 0.2) & (along <= 0.8) & (o >= -6.0) & (o <= -2.5)
            side_recs.append({"room": i, "side": L, "way": f_["way"], "height": hgt, "angle": f_["angle"], "floor_at_side": round(base_f, 2),
                              "face_units": round(wf, 2), "source": f_["source"], "quote": f_["quote"][:120], "_probe": probe,
                              "_inner": inner, "_origin": (j0, i0)})
    side_w[ledge_mask | (band_w > 0)] = 0.0
    # no face band, face top or shelf within a point of a core (they start outside it)
    core_margin = pf.dilate(core_all, 1)
    band_w[core_margin] = 0.0
    top_w[core_margin] = 0.0
    ledge_w[core_margin & (owner < 0)] = 0.0
    timing["faces"] = round(time.time() - t, 2)
    rock_w[ledge_mask | (band_w > 0) | core_margin] = 0.0
    ctx.land_before, ctx.shared, ctx.side_recs, ctx.side_t, ctx.side_w, ctx.side_wet, ctx.vacated = land_before, shared, side_recs, side_t, side_w, side_wet, vacated
    ctx.rock_w, ctx.rock_noise = rock_w, rock


def soft_targets_step(ctx):
    """4. The solve's soft targets: the walks, the catalogue's shapes, the doors' openings, the footprints, the ways up and down, the kept areas."""
    B, C, H, W, band_w, core_all, ex_c = ctx.B, ctx.C, ctx.H, ctx.W, ctx.band_w, ctx.core_all, ctx.ex_c
    i0, i1, j0, j1, kidx, klass, land_before = ctx.i0, ctx.i1, ctx.j0, ctx.j1, ctx.kidx, ctx.klass, ctx.land_before
    ledge_mask, ledge_w, ny_c, oid, owner, planes, plates = ctx.ledge_mask, ctx.ledge_w, ctx.ny_c, ctx.oid, ctx.owner, ctx.planes, ctx.plates
    prim_rooms, pv, reg_ids, reg_set, rooms, shared, side_recs = ctx.prim_rooms, ctx.pv, ctx.reg_ids, ctx.reg_set, ctx.rooms, ctx.shared, ctx.side_recs
    side_t, side_w, side_wet, top_w, win = ctx.side_t, ctx.side_w, ctx.side_wet, ctx.top_w, ctx.win
    # ---------------------------------------------------------------------------------- 4. the solve
    t = time.time()
    # walks: soft targets along today's paths, profiles from the new planes
    cor_new = []
    for rec in C.corridors:
        a, b = rec["a"], rec["b"]
        if a not in planes or b not in planes or "seg" not in rec:
            cor_new.append(rec)
            continue
        seg = rec["seg"].astype(np.float64)
        pa, pb = plates[a], plates[b]
        ha = surface_plates.plate_plane(pa, (seg[0, 0] - pa["ci"]) * pf.UNIT, -(seg[0, 1] - pa["cj"]) * pf.UNIT)
        hb = surface_plates.plate_plane(pb, (seg[-1, 0] - pb["ci"]) * pf.UNIT, -(seg[-1, 1] - pb["cj"]) * pf.UNIT)
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(seg, axis=0).T))])
        tt = arc / max(arc[-1], 1e-9)
        rr = dict(rec)
        rr["prof"] = (ha + (hb - ha) * (0.6 * tt + 0.4 * (tt * tt * (3 - 2 * tt)))).astype(np.float32)
        cor_new.append(rr)
    saved_cor = C.corridors
    C.corridors = cor_new
    objs = surface_window.objects_for_window(C, win)
    ctarget, ccentre = surface_window.raster_corridors(C, win, objs["corridors"], owner)
    road_mask = np.zeros((H, W), bool)
    for k in objs["corridors"]:
        rec = C.corridors[k]
        if rec["a"] in klass and rec["b"] in klass and (klass[rec["a"]] == "cultivated" or klass[rec["b"]] == "cultivated"):
            seg = rec["seg"].astype(np.int64) - np.array([i0, j0])
            ok = (seg[:, 0] >= 0) & (seg[:, 0] < W) & (seg[:, 1] >= 0) & (seg[:, 1] < H)
            road_mask[seg[ok, 1], seg[ok, 0]] = True
    road_mask = pf.dilate(road_mask, 1)
    C.corridors = saved_cor
    # no face on a walk (K7): the band leaves a walk's tube and a point round it; the walk is held more firmly beside a face or a primitive
    walk_tube = pf.dilate(~np.isnan(ctarget), 1)
    band_w[walk_tube] = 0.0
    side_w *= noise.smoothstep(0.5, pf.SIDE_CLEAR, pf.dist_points(walk_tube, int(pf.SIDE_CLEAR) + 1))     # faded in off a walk: no notch
    lf_recs = []
    if ctx.pc.land_shapes:
        # the catalogue's shapes (tools/land_features.py hook B): soft targets by the side strips' rules, where nothing else holds
        from bake.planes import land_features
        lf_w, lf_t, lf_recs = land_features.tile_targets(ctx.pc.land_shapes, {
            "reg_ids": reg_ids, "rooms": rooms, "planes": planes, "ex": ex_c, "ny": ny_c, "owner": owner, "oid": oid, "plates": C.plates,
            "plate_index": C.plate_index, "kidx": kidx, "win": (j0, j1, i0, i1), "land": land_before, "walk": walk_tube, "wet": side_wet,
            "shared": shared, "keep": (side_w > 0) | (band_w > 0) | ledge_mask | pf.dilate(core_all, 1)})
        m = lf_w > 0
        side_w[m], side_t[m] = lf_w[m], lf_t[m]
    # doors beat side facts (the user, 2026-10-21: "Doors beat side facts"): where a portal's door stands on a room's side the land leaves
    # the opening clear at the door's floor -- no side fact's strip, catalogue wall or footprint hold over it -- and the fact holds along
    # the rest of the side (since the 10-20 stage the strips buried cave and portal doors: 103154, 6777, 14265, 18170, 8345)
    decked = {i for i in rooms if klass.get(i) == "bridge"} | {str(r) for r in ((ctx.today[1] if ctx.today else {}) or {}).get("decks") or {}}
    door_w, door_t, door_recs = pf.door_openings(C, rooms, planes, pv, reg_set, ex_c, ny_c, owner, land_before, decked)
    if door_recs:
        door_any = (door_w > 0) & (owner < 0)
        # ... nor a face's band or top, a shelf or a cave mouth's niche (a cliff's foot wandering over the door: 8565, 8490; a niche
        # digging under the door's floor to a low base): the opening is held at the door's floor, its hold blending into what the
        # side's strip or the footprint holds at its fading edge
        band_w[door_any] = 0.0
        top_w[door_any] = 0.0
        ledge_w[door_any] = 0.0
        kept = side_w * (1.0 - door_w)
        wd = np.where(door_any, pf.W_DOOR * door_w, 0.0)
        both = kept + wd
        side_t = np.where(both > 0, (kept * side_t + wd * door_t) / np.maximum(both, 1e-12), side_t)
        side_w = np.where(door_any, both, side_w)
        for rec in side_recs:
            if "_probe" in rec:
                rec["_probe"] = rec["_probe"] & ~door_any
    else:
        door_any = np.zeros((H, W), bool)
    # a space's footprint keeps the level the bake laid it at (the rooms round it): solved free, the membrane took two down into pits
    # 5-9 under their rooms (patch:mume:10085070 at Rivendell's gate -5.5, space:mume:12476201 near Fornost -7.6; ground_edges_smoke, 2026-10-20);
    # so does a cell a space's room left (FIX.442, laid at its neighbours' level: free under a neighbour's drop, Alkarambar's was 7.2 deep) ...
    foot = cells_mask(ctx.pc.footprint_cells, ex_c, ny_c, owner) | ctx.vacated
    # ... where no room owns the point and no side fact or catalogue wall stands, nor a door's opening or the water: held over them, it took
    # 27 side facts unmet (full6: 119699's "deep fall blocks your way" at Rivendell's gate, the walls of Fornost)
    foot &= ~side_wet & (owner < 0) & (side_w == 0) & ~door_any
    side_w[foot], side_t[foot] = pf.W_SIDE, land_before[foot]
    # a way up or down between rooms a cell or two apart (no walked corridor: surface_bake.walked_pairs() gives one only under 20 units) walks
    # the land between them: that land, off the rooms, stands no higher than the upper floor (8239 down to 8206, 36 units apart, crossed a
    # ridge 6 over both floors; the user, 2026-10-20: "Exit down leads up up up on the ridge and then down down down")
    way_mask = np.zeros((H, W), bool)
    way_cap = np.full((H, W), np.inf)
    for a_ in reg_ids:
        for d_, ts_, fl_ in rooms[a_]["exits"]:
            if d_ not in ("up", "down"):
                continue
            for b_ in ts_:
                if a_ not in plates or b_ not in plates or b_ not in rooms or (b_ in reg_set and int(b_) < int(a_)):
                    continue
                pa_, pb_ = plates[a_], plates[b_]
                run_ = math.hypot(rooms[a_]["cx"] - rooms[b_]["cx"], rooms[a_]["cy"] - rooms[b_]["cy"]) * pf.FINE
                if not (20.0 <= run_ * pf.UNIT <= pf.UPDOWN_REACH):
                    continue
                hi_ = max(surface_plates.plate_plane(pa_, 0.0, 0.0), surface_plates.plate_plane(pb_, 0.0, 0.0))
                ai_, aj_ = pt_of(rooms[a_]["cx"], rooms[a_]["cy"])
                bi_, bj_ = pt_of(rooms[b_]["cx"], rooms[b_]["cy"])
                for t_ in np.linspace(0.0, 1.0, int(run_) + 2):
                    ii_ = int(round(ai_ + (bi_ - ai_) * t_)) - i0
                    jj_ = int(round(aj_ + (bj_ - aj_) * t_)) - j0
                    if 2 <= ii_ < W - 2 and 2 <= jj_ < H - 2:
                        way_mask[jj_ - 2:jj_ + 3, ii_ - 2:ii_ + 3] = True
                        way_cap[jj_ - 2:jj_ + 3, ii_ - 2:ii_ + 3] = np.minimum(way_cap[jj_ - 2:jj_ + 3, ii_ - 2:ii_ + 3], hi_)
    way_mask &= (owner < 0) & (land_before > way_cap + 0.3)          # (over water too: it only lowers the land)
    side_w[way_mask], side_t[way_mask] = pf.W_SIDE, way_cap[way_mask]
    prim_stand = np.zeros((H, W), bool)
    for i in prim_rooms:
        if prim_rooms[i] in ("boulder", "rock", "stone", "crag", "pillar") and i in C.plate_index:
            prim_stand |= owner == C.plate_index[i]
    near_face = pf.dilate((band_w > 0) | prim_stand, 3)
    # (a bridge's gorge too, FIX.271: the cut under its deck the surface made, which the tiles solved away)
    keep_areas = [k for k in objs["areas"] if str(C.areas[k].get("why", "")).startswith(("portal", "deathtrap", "ridge", "gorge"))]
    asw, ast = surface_window.raster_areas(C, win, keep_areas, B)
    ctx.ast, ctx.asw, ctx.ctarget, ctx.door_any, ctx.door_recs, ctx.lf_recs, ctx.near_face = ast, asw, ctarget, door_any, door_recs, lf_recs, near_face
    ctx.prim_stand, ctx.road_mask, ctx.side_t, ctx.side_w, ctx.t_solve, ctx.walk_tube = prim_stand, road_mask, side_t, side_w, t, walk_tube


def held_points_step(ctx):
    """The held points: the stand areas, the window's edge at the bake's land and the bridges' abutments."""
    B, C, H, W, fine_today, i0, i1 = ctx.B, ctx.C, ctx.H, ctx.W, ctx.fine_today, ctx.i0, ctx.i1
    j0, j1, klass, levels_today, owner, planes, plates = ctx.j0, ctx.j1, ctx.klass, ctx.levels_today, ctx.owner, ctx.planes, ctx.plates
    pvalue, rooms, runs_today = ctx.pvalue, ctx.rooms, ctx.runs_today
    hard = owner >= 0
    # a bridge spans its gorge (a canyon body under the deck, bake/surface/canyon_gorge.py; its bed a soft area above): its plate is no dam over it, the deck is
    # the client's and only its abutments are held (FIX.271, the user at 15265 Bridge in the Pass: "if there is a bridge, it has to be over
    # something"; the tiles held the whole plate at the deck, the gorge the surface cut filled to it)
    hard &= ~(ctx.is_bridge & (ctx.asw > 0)) & ~ctx.canyon_deck       # (... and over a canyon body, FEAT.227: the bed under it is held)
    edge = np.zeros((H, W), bool)
    edge[:pf.EDGE_HELD, :] = edge[-pf.EDGE_HELD:, :] = True
    edge[:, :pf.EDGE_HELD] = edge[:, -pf.EDGE_HELD:] = True
    today_land = fine_today[j0:j1, i0:i1].astype(np.float64)
    # round 5: each bridge end an abutment: from the deck's end along the walk into the bank's core, ABUT_HALF either way of the line,
    # held at the walk's grade (deck height to the bank's plane), so the walk off the deck never dips
    abut = np.zeros((H, W), bool)
    abut_v = np.zeros((H, W))
    wet_t0, _ = pf.water_window(runs_today, levels_today, j0, j1, i0, i1)
    river_near = surface_math.circle_extreme(wet_t0.astype(np.float64), blade_census.CENSUS_WIDTH + 1, True) > 0   # under the deck the river keeps its room

    for rec in C.corridor_records:
        a, b = rec["a"], rec["b"]
        if "seg" not in rec or not (klass.get(a) == "bridge" or klass.get(b) == "bridge") or a not in planes or b not in planes:
            continue
        if klass.get(a) == "bridge" and klass.get(b) == "bridge" and pf.decks_continue(rooms[a]["rect"], rooms[b]["rect"]):
            continue                                  # a deck into a deck: no ground end, no abutment (MAPEDIT.833)
        seg = rec["seg"].astype(np.float64)
        if klass.get(b) == "bridge":
            seg = seg[::-1]
            a, b = b, a
        pa, pb = plates[a], plates[b]
        ha = planes[a][0]
        hb = surface_plates.plate_plane(pb, (seg[-1, 0] - pb["ci"]) * pf.UNIT, -(seg[-1, 1] - pb["cj"]) * pf.UNIT)
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(seg, axis=0).T))])
        tt_ = arc / max(arc[-1], 1e-9)
        prof = ha + (hb - ha) * tt_
        xa, xb = max(int(seg[:, 0].min() - i0) - 3, 0), min(int(seg[:, 0].max() - i0) + 4, W)
        ya, yb = max(int(seg[:, 1].min() - j0) - 3, 0), min(int(seg[:, 1].max() - j0) + 4, H)
        Yb, Xb = np.mgrid[ya:yb, xa:xb]
        dd = np.hypot((Xb + i0)[..., None] - seg[None, None, :, 0], (Yb + j0)[..., None] - seg[None, None, :, 1])
        kk = dd.argmin(-1)
        dm = dd.min(-1) * pf.UNIT
        # from the deck's end (the bridge's rect: the deck the client draws) onto the bank, not under the deck
        bw_, bs_, bww_, bhh_ = rooms[a]["rect"]
        exb, nyb = point_cell((Xb + i0).astype(np.float64), (Yb + j0).astype(np.float64))
        under_deck = (exb >= bw_) & (exb <= bw_ + bww_) & (nyb >= bs_) & (nyb <= bs_ + bhh_)
        # ... and a point under the deck's end (within ABUT_UNDER of the bank's rect), so the land read at the deck's edge is the abutment's
        qw, qs, qww, qhh = rooms[b]["rect"]
        to_bank = np.maximum(np.maximum(qw - exb, exb - (qw + qww)), np.maximum(qs - nyb, nyb - (qs + qhh))) * 16.0
        sel = (dm <= pf.ABUT_HALF) & (owner[ya:yb, xa:xb] < 0) & (~under_deck | (to_bank <= pf.ABUT_UNDER))
        abut[ya:yb, xa:xb] |= sel
        abut_v[ya:yb, xa:xb] = np.where(sel, prof[kk], abut_v[ya:yb, xa:xb])
    hard = hard | abut
    pvalue = np.where(abut, abut_v, pvalue)
    # the doorways (bake/edges/doorways.py, B7): the land between two rooms an exit on the level joins, at the walk's grade, held
    door, door_v, ctx.doorway_rows = doorways.holds(ctx.pairs, rooms, ctx.win_ids, klass, ctx.core_box, owner, pvalue, (j0, i0), C.plate_index,
                                                    free=~ctx.is_bridge & ~abut & ~edge)
    hard = hard | door
    pvalue = np.where(door, door_v, pvalue)
    ctx.doorway = door
    fixed = hard | edge
    rfix = np.where(edge & ~hard, today_land - B, np.where(hard, pvalue - B, 0.0))
    ctx.abut, ctx.fixed, ctx.pvalue, ctx.rfix, ctx.today_land = abut, fixed, pvalue, rfix, today_land
    ctx.canyon_held = canyon_planes.settle(ctx) & ~hard & ~edge; abrupt_face.hold(fixed, rfix, B, ctx.canyon_held, ctx.canyon_v)  # noqa: E702 (FEAT.227 R2: held, not weighted)


def membrane_step(ctx):
    """The membrane solve on r = h - B (multigrid PCG) with the targets and the held points."""
    B, H, W, ast, asw, band_t, band_w = ctx.B, ctx.H, ctx.W, ctx.ast, ctx.asw, ctx.band_t, ctx.band_w
    ctarget, fixed, gtx, gty, ledge_t, ledge_w, near_face = ctx.ctarget, ctx.fixed, ctx.gtx, ctx.gty, ctx.ledge_t, ctx.ledge_w, ctx.near_face
    rfix, road_mask, side_t, side_w, t, timing, top_t, top_w = ctx.rfix, ctx.road_mask, ctx.side_t, ctx.side_w, ctx.t_solve, ctx.timing, ctx.top_t, ctx.top_w
    cor = ~np.isnan(ctarget)
    sw = np.zeros((H, W))
    st = np.zeros((H, W))
    m = asw > 0
    sw[m], st[m] = asw[m], ast[m] - B[m]
    # a face wins over a trap's bed or a portal's soft area where both reach
    m = (top_w > 0) & (band_w == 0)
    sw[m], st[m] = top_w[m], top_t[m] - B[m]
    m = band_w > 0
    sw[m], st[m] = band_w[m], band_t[m] - B[m]
    m = ledge_w > 0
    sw[m], st[m] = ledge_w[m], ledge_t[m] - B[m]
    m = (side_w > 0) & (ledge_w == 0) & (band_w == 0)
    sw[m], st[m] = side_w[m], side_t[m] - B[m]
    wwalk = np.where(road_mask | near_face, pf.W_ROAD, pf.W_WALK)
    sw[cor] = np.maximum(sw[cor], wwalk[cor])
    st[cor] = ctarget[cor] - B[cor]
    # edges: weight 1, band edges more, gradient targets on dh (residual targets dr = dh - dB)
    bw_h = np.maximum(band_w[:, :-1], band_w[:, 1:])
    bw_v = np.maximum(band_w[:-1, :], band_w[1:, :])
    wh = np.ones(bw_h.shape)
    wv = np.ones(bw_v.shape)
    bw_h = bw_h * 0.0
    bw_v = bw_v * 0.0
    gx_e = np.where(band_w[:, :-1] >= band_w[:, 1:], gtx[:, :-1], gtx[:, 1:])
    gy_e = np.where(band_w[:-1, :] >= band_w[1:, :], gty[:-1, :], gty[1:, :])
    th = np.where(bw_h > 0, gx_e * pf.UNIT, B[:, 1:] - B[:, :-1]) - (B[:, 1:] - B[:, :-1])      # east step: +gx * 2 units
    tv = np.where(bw_v > 0, -gy_e * pf.UNIT, B[1:, :] - B[:-1, :]) - (B[1:, :] - B[:-1, :])     # a row south: -gy * 2
    # weighted edges whose gradient target applies (band edges); plain edges target 0 on r
    th = np.where(bw_h > 0, th, 0.0)
    tv = np.where(bw_v > 0, tv, 0.0)
    b = sw * st
    b[:, :-1] -= wh * th
    b[:, 1:] += wh * th
    b[:-1, :] -= wv * tv
    b[1:, :] += wv * tv
    diag = sw + pf.EPS
    freem = ~fixed
    # fixed neighbours into the right side and the diagonal
    for (ww, axis) in ((wh, 1), (wv, 0)):
        if axis == 1:
            a_f, b_f = fixed[:, :-1], fixed[:, 1:]
            ra, rb = rfix[:, :-1], rfix[:, 1:]
            sl_a, sl_b = (slice(None), slice(0, -1)), (slice(None), slice(1, None))
        else:
            a_f, b_f = fixed[:-1, :], fixed[1:, :]
            ra, rb = rfix[:-1, :], rfix[1:, :]
            sl_a, sl_b = (slice(0, -1), slice(None)), (slice(1, None), slice(None))
        cross_a = ~a_f & b_f          # a free, b fixed
        cross_b = a_f & ~b_f
        diag[sl_a] += np.where(cross_a, ww, 0.0)
        b[sl_a] += np.where(cross_a, ww * rb, 0.0)
        diag[sl_b] += np.where(cross_b, ww, 0.0)
        b[sl_b] += np.where(cross_b, ww * ra, 0.0)
    mg = pf.Multigrid(pf.Level(wh, wv, diag, freem))
    x, iters, resid = mg.pcg(b)
    r_sol = np.where(fixed, rfix, x)
    h = B + r_sol
    timing["solve"] = round(time.time() - t, 2)
    solve_info = {"unknowns": int(freem.sum()), "levels": len(mg.levels), "pcg_iterations": iters, "relative_residual": resid,
                  "converged": bool(resid < 1e-7)}
    ctx.cor, ctx.h, ctx.solve_info = cor, h, solve_info


def water_step(ctx):
    """5. The water carved and filled."""
    C, H, W, abut, box, core_room, descs = ctx.C, ctx.H, ctx.W, ctx.abut, ctx.box, ctx.core_room, ctx.descs
    fine_today, h, is_bridge, klass, levels_today, owner, planes = ctx.fine_today, ctx.h, ctx.is_bridge, ctx.klass, ctx.levels_today, ctx.owner, ctx.planes
    plates, rooms, runs_today, t_start, timing, today_land, win = ctx.plates, ctx.rooms, ctx.runs_today, ctx.t_start, ctx.timing, ctx.today_land, ctx.win
    win_ids = ctx.win_ids
    # ---------------------------------------------------------------------------------- 5. carve and fill
    t = time.time()
    dry_cores = np.zeros((H, W), bool)
    for i, m in core_room.items():
        if klass.get(i) not in ("water", "bridge"):
            dry_cores |= m                                  # (the whole stand area as the berth's start made more fins: 2/4 against 1/3)
    # the berth is round (a disc), not a diamond: the census looks along the diagonals too
    rooms_cores = dry_cores.copy()
    dry_cores |= abut                                       # a bridge's abutment is dry ground the river keeps off, as a core
    keep_off_dry = (surface_math.circle_extreme(dry_cores.astype(np.float64), pf.DRY_CORE_BERTH, True) > 0) | abut
    # ... but a room of water under the deck stays water beside the abutments (under_bridge_smoke: the Nen-i-Sul dry at its level):
    # only the rooms' own cores keep a water room's stand dry near them
    keep_off_rooms = surface_math.circle_extreme(rooms_cores.astype(np.float64), blade_census.CENSUS_WIDTH + 1, True) > 0
    ctx.carve_keep_off = (keep_off_dry, keep_off_rooms); C.canyon_halves = canyon_planes.bed_halves(getattr(ctx.pc, "canyons", None))     # (the stand-area cores and their berths; the water rooms' own cores' berth) for carve_and_fill(); the canyon members' beds: their rivers as wide
    h, wet_new, lev_new, water_info = pf.carve_and_fill(h, win, rooms, win_ids, plates, planes, klass, owner, is_bridge, C, descs, today_land,
                                                     fine_today, runs_today, levels_today, box, ctx.carve_keep_off, ctx.pc.waded, abrupt_face.wall_points(ctx.canyon_part, ctx.canyon_held))  # (the canyons' walls: never cut, FEAT.227)
    timing["water"] = round(time.time() - t, 2)
    game_water = {k: water_info.pop(k) for k in ("_reaches", "_steps", "_label", "_reach_level", "_bars", "_cut_banks")}
    h_nostyle = h.copy()
    t_core = time.time() - t_start
    ctx.game_water, ctx.h, ctx.h_nostyle, ctx.lev_new, ctx.t_core, ctx.water_info, ctx.wet_new = game_water, h, h_nostyle, lev_new, t_core, water_info, wet_new


ROCK_FLANK = 6                  # points round a natural wall's rock mass that take its crags too (its flanks), and the reach of local_rise()


def style_step(ctx):
    """6. The bake's land away from what the rooms need, its edges laid back round them."""
    C, band_w, cellx, celly, cor, core_all, fixed = ctx.C, ctx.band_w, ctx.cellx, ctx.celly, ctx.cor, ctx.core_all, ctx.fixed
    h, i0, i1, inputs, j0, j1, ledge_w = ctx.h, ctx.i0, ctx.i1, ctx.inputs, ctx.j0, ctx.j1, ctx.ledge_w
    levels_today, owner, runs_today, side_w, t_start, timing, today_land = ctx.levels_today, ctx.owner, ctx.runs_today, ctx.side_w, ctx.t_start, ctx.timing, ctx.today_land
    top_w, wet_new = ctx.top_w, ctx.wet_new
    # ---------------------------------------------------------------------------------- 6. today's land away from what the rooms need
    # (round 2, the user: the mountains stay high and edgy): the new solve where it is needed (stand areas, walks, faces, ledges, water, today's
    # water) and a cell round it, easing over the next cell into today's land as it is, less its one-point knife-edge creases
    t = time.time()
    room_cells = pf.room_cell_mask(C, cellx, celly, inputs)
    near_cells = pf.dilate_cells(room_cells, cellx, celly)
    today_wet0, _ = pf.water_window(runs_today, levels_today, j0, j1, i0, i1)
    needed = (owner >= 0) | ctx.canyon_held | cor | (band_w > 0) | (top_w > 0) | (ledge_w > 0) | (side_w > 0) | wet_new | today_wet0
    keep_new = 1.0 - noise.smoothstep(0.0, float(pf.BLEND_EASE), pf.dist_points(pf.dilate(needed, pf.BLEND_HOLD), pf.BLEND_EASE + 1))
    mountain = getattr(C, "mountain", None)
    if mountain is not None:
        from bake.mountain.field import KNIFE_EXTRA
        far_today, knives = pf.unknife(today_land, steep=2.0 + KNIFE_EXTRA * mountain.share_block(j0, j1, i0, i1))
    else:
        far_today, knives = pf.unknife(today_land)
    # today's edges at their own scale (today less its 16-unit blur) laid back on the new solve round the rooms, but not on what they need
    blocked = (owner >= 0) | ctx.canyon_held | cor | (band_w > 0) | (ledge_w > 0) | (side_w > 0) | pf.dilate(wet_new, 2) | pf.dilate(core_all, 1) | (room_cells if pf.EDGES_OFF_ROOM_CELLS else False)
    # ... less the mountains' field, which the new solve's base already carries (classes_and_words_step(): one source, not twice)
    own_today = far_today if ctx.relief is None else far_today - ctx.relief
    edges = (own_today - surface_math.box_blur(own_today, 4)) * noise.smoothstep(1.0, 4.0, pf.dist_points(blocked, 5))
    h_style = keep_new * (h + pf.EDGES_BACK * edges) + (1.0 - keep_new) * far_today
    if ctx.rock_noise is not None and (ctx.rock_w > 0).any():
        # (round 3) the natural walls' rock masses (side_strips_step()) and the flanks the solve rounded off them into domes (the
        # misty-close haystacks): the mountains' crags (bake/mountain/field.py rock_crags(), the one source) laid on after the solve, by how high
        # the mass stands over the lowest land round it (local_rise()), off the walks and the stand areas and two points round them
        from bake.mountain.field import local_rise, rock_crags
        mass = pf.dilate(ctx.rock_w > 0, ROCK_FLANK) & ~fixed
        rise_ = np.where(mass, local_rise(h, ROCK_FLANK), 0.0)
        rock_share = noise.smoothstep(1.0, 3.0, pf.dist_points(cor | (owner >= 0), 4))
        # (eased over a point either way: the ridged noise's creases at the grid's own spacing stood as one-point blades)
        cr_ = rock_crags(ctx.rock_noise, rise_)
        h_style = h_style + rock_share * surface_math.box_blur(cr_, 1)
    h_style = np.where(fixed, h, h_style)
    timing["style"] = round(time.time() - t, 2)
    t_total = time.time() - t_start
    ctx.h_style, ctx.keep_new, ctx.knives, ctx.near_cells, ctx.room_cells, ctx.t_total = h_style, keep_new, knives, near_cells, room_cells, t_total


def report_step(ctx):
    """The tile's report as the stage reads it (planes_faces_stage.py): its side facts met (and their probes, measured again on the final
    land), its door openings, its solve. The prototype's measures of the land (census, plates, walks, cores, tilts, ruggedness) and its
    files went with BAKE.10: nothing in the stage read them."""
    door_recs, h_style, lf_recs, side_recs = ctx.door_recs, ctx.h_style, ctx.lf_recs, ctx.side_recs
    # the side facts met: the land a few units past the face's top (or foot), against the floor at the side (their orders, the
    # contradicted and the unmet ones: room_planes.solve()'s report, the stage's planes report)
    sf_rep = {"met": 0, "unmet": [], "skipped": 0}
    sf_rep["probes"] = []          # every measured fact's probe in world points, measured again on the final land (shape_checks.side_facts_final())
    for rec in side_recs:
        pr_ = rec.pop("_probe", None)
        in_ = rec.pop("_inner", None)
        org_ = rec.pop("_origin", (0, 0))
        if "skipped" in rec or pr_ is None or not pr_.any():
            sf_rep["skipped"] += 1
            continue
        got = float(np.median(h_style[pr_])) - rec["floor_at_side"]
        rec["got"] = round(got, 2)
        ok = got >= pf.SIDE_MET * rec["height"] if rec["way"] == "up" else got <= -pf.SIDE_MET * rec["height"]
        if ok:
            sf_rep["met"] += 1
        else:
            sf_rep["unmet"].append(rec)
        pj, pi = np.nonzero(pr_)
        ij, ii_ = np.nonzero(in_) if in_ is not None else (pj[:0], pi[:0])
        sf_rep["probes"].append({"room": rec["room"], "side": rec["side"], "way": rec["way"], "height": rec["height"], "angle": rec["angle"],
                                 "source": rec["source"], "floor_at_side": rec["floor_at_side"], "got": rec["got"], "met": bool(ok),
                                 "probe": [int(v) for v in np.stack([pj + org_[0], pi + org_[1]], 1).ravel()],
                                 "inner": [int(v) for v in np.stack([ij + org_[0], ii_ + org_[1]], 1).ravel()]})
    if lf_recs:
        from bake.planes import land_features
        sf_rep["land_shapes"] = land_features.measure(lf_recs, h_style)
    sf_rep["catalogue_walls"] = dict(collections.Counter(("met" if r_ not in sf_rep["unmet"] else "unmet") if "skipped" not in r_ else "skipped"
                                                         for r_ in side_recs if str(r_.get("source", "")).startswith("catalogue")))
    ctx.report = {"side_facts": sf_rep, "door_openings": sum(1 for d_ in door_recs if d_["in_region"]), "region": ctx.key, "cells": ctx.cells,
                  "solve": ctx.solve_info, "timing": ctx.timing}


def outputs_step(ctx):
    """The result the stage lays into the world."""
    B, band_pair, band_w, cor, core_all = ctx.B, ctx.band_pair, ctx.band_w, ctx.cor, ctx.core_all
    core_box, door_any, fp_list, game_water, h_nostyle, h_style, held = ctx.core_box, ctx.door_any, ctx.fp_list, ctx.game_water, ctx.h_nostyle, ctx.h_style, ctx.held
    klass, land_before, ledge_w, ledges, lev_new, near_cells = ctx.klass, ctx.land_before, ctx.ledge_w, ctx.ledges, ctx.lev_new, ctx.near_cells
    oid, owner, planes, reg_ids, reg_set, region = ctx.oid, ctx.owner, ctx.planes, ctx.reg_ids, ctx.reg_set, ctx.region
    rock_feet, rock_info, rooms, sd1, side_kinds, side_t = ctx.rock_feet, ctx.rock_info, ctx.rooms, ctx.sd1, ctx.side_kinds, ctx.side_t
    side_w, today_land, walk_tube, wet_new, win, win_ids = ctx.side_w, ctx.today_land, ctx.walk_tube, ctx.wet_new, ctx.win, ctx.win_ids
    # what this tile does not write: the rooms held for themselves (built, water, decks, the hand's) and the ring; a room held only at
    # its global plane (tools/room_planes.py) is this tile's to write, floor and tilt
    # (a built floor of a miniature's land rooms is solved with its group, FEAT.118 P2: room_planes.solve())
    held_out = {i for i in held if i not in ctx.pc.global_planes or i not in reg_set
                or (klass[i] in ("built", "water", "bridge") and not (klass[i] == "built" and rooms[i].get("land_room"))) or i in ctx.pc.hold}
    game = {"planes": planes, "held": held_out, "klass": klass, "side_kinds": side_kinds, "owner": owner, "oid": oid, "reg_ids": reg_ids,
            "win_ids": win_ids, "water": game_water, "rooms": {i: rooms[i] for i in win_ids},
            "ledge_sides": {lg["room"]: lg["side"] for lg in ledges if "side" in lg}, "core_box": core_box, "rocks": {i: {"foot": None} for i in rock_info}, "rock_foot": rock_feet}
    rj, ri = np.nonzero(region)
    ctx.report["cores_grown_for_way"] = ctx.grown_for_way        # FIX.731: {room: {from, to}} (core_holding_opening())
    ctx.report["cores_at_front_stairs"] = ctx.at_stairs
    ctx.report["front_stairs_unheld"] = sorted(ctx.stairs_unheld)
    (held_faces, ctx.report["canyons"]), ctx.report["crests"] = canyon_planes.result(ctx), ctx.crest_report    # FEAT.227: the held points the join keeps
    ctx.result = {"held_faces": held_faces, "win": win, "core": (int(rj.min()), int(rj.max()) + 1, int(ri.min()), int(ri.max()) + 1), "new": (h_nostyle, wet_new, lev_new), "newstyle": (h_style, wet_new, lev_new), "game": game,
                  "debug": {"side_w": side_w, "door": door_any, "core_near": pf.dilate(core_all, 1), "land_before": land_before, "side_t": side_t, "ledge_w": ledge_w, "walk_tube": walk_tube, "band_w": band_w, "owner": owner, "cor": cor, "region": region, "near": near_cells, "B": B, "today": today_land,
                            "band_pair": band_pair, "face_list": fp_list, "kidx_ids": oid, "sd1": sd1}}


STEPS = (window_step, classes_and_words_step, planes_step, side_kinds_step, stand_areas_step, face_bands_step, crest_planes.crest_step,
         canyon_planes.canyon_step, ledges_step, side_strips_step, soft_targets_step, held_points_step, membrane_step, water_step, style_step, report_step, outputs_step)


def run(pc, C, key, inputs, descs, today):
    """One region (a tile of the stage): the rooms' planes, the faces, one membrane solve, the water and the style, as the steps over a
    new RegionContext. Returns (the report: side facts, door openings, solve; the result: the window, its core, the new land with and
    without style, the game's records and the debug fields)."""
    ctx = RegionContext(pc, C, key, inputs, descs, today)
    for step in STEPS:
        step(ctx)
    return ctx.report, ctx.result
