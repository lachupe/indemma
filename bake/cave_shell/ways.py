"""A vertical way (a way up or down) of a cave shell room, as the shell cuts and seats it (blocks B10b, B10c; FIX.795).

Where each way stands is decided once, by the bake's rules (bake/steps/bake_ways.gd, WayRules), and read here from the way records
(bake/way_records.py, through rooms.spot_ways()): the shell cuts the opening of each way its rock's rule placed (a way down's shaft through
the ground and lid, a way up's through the ceiling, ADR 0185), lines it (FIX.779/780) and seats a way up in its hollow (seat_ups()); the
seated spots go back into the records (seated()). Nothing here places a way.
"""
from __future__ import annotations

import numpy as np


def piece_box(direction, anchor, room):
    """The plan rectangle (x0, y0, x1, y1) of a way's footprint in `room` (its record's `footprint_off` at its spot, the game's geometry),
    read in the room's frame (Room.way_frame, FIX.905)."""
    from bake import way_records
    return way_records.piece_box(direction, anchor, room.way_frame)


def hole_box(anchor, room):
    """The plan rectangle (x0, y0, x1, y1) a way of `room` opens: its record's `opening_off` at its spot (a way down's hole, a way up's in
    the ceiling, RoomWays.OPENING_MARGIN past the way: the game's shape and margin), read in the room's frame (Room.way_frame, FIX.905)."""
    from bake import way_records
    return way_records.hole_box(anchor, room.way_frame)


CUT_PARTS = ("floor", "rim", "cap", "bed")     # what a shaft down is cut through: the ground, the rock's rim and top over it, the bed under the rock


def shaft_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the footprints of the ways down of the shell rooms on `storey` that show (a hidden way
    keeps the floor whole, as the game keeps it), at the spot the rules give them."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "down" or room.storey != storey or anchor.get("hidden") or anchor.get("seat_only"):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


ARROW_PARTS = ("rim", "cap")     # what a way down's arrow is cut clear of: the rock's rim and top over it; the ground under it stays
ARROW_CLEAR = 0.6                # units round a way down's arrow kept clear of the rock over it (a cut box's half side)


def arrow_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: ARROW_CLEAR round the arrow of each way down of the shell rooms on `storey` that shows
    (its record's `arrow_off` at its spot, way_records.arrow_spot()). The arrow stands at the way's mouth, just past its opening (0.2 to 0.25
    units past hole_box()): the shaft's cut (shaft_boxes()) left the rock's rim standing over it, 1.7 to 2.6 over the floor (FIX.931:
    105888, Dol Guldur's 115686, 115782, 115842, 14554, the arrows in the stone of MAPEDIT.1260 and 1262)."""
    from bake import way_records
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "down" or room.storey != storey or anchor.get("hidden") or anchor.get("seat_only"):
            continue
        x, y = way_records.arrow_spot(anchor, room.way_frame)
        out.append((k, (x - ARROW_CLEAR, y - ARROW_CLEAR, x + ARROW_CLEAR, y + ARROW_CLEAR)))
    return out


# FIX.931 slice 5: the hollow reaches every way's arrow. The arrow stands at the way's mouth (its record's `arrow_off` past its spot); where
# the way stood at the hollow's edge its arrow fell past it, in the rock (floor_field > 0: up 3160, 99388, 8595, 104828, 108048, 116782,
# 117166, 117169, 119374, down 111037, 118674; the census's arrow_buried, tools/vertical_ways_census.py). The rim cut (arrow_boxes()) only
# took the rock over a way down's arrow, never the rock it stood in. StoreyField keeps ARROW_HOLLOW round each arrow hollow.
ARROW_HOLLOW = 1.0      # units round a way's arrow kept in the hollow (a box's half side)


def arrow_reach(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: ARROW_HOLLOW round the arrow of every way up or down of the shell rooms on `storey` that
    shows (its record's `arrow_off` at its spot, way_records.arrow_spot()); a hidden way's stays rock until its patch cuts it."""
    from bake import way_records
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if room.storey != storey or anchor.get("hidden"):
            continue
        x, y = way_records.arrow_spot(anchor, room.way_frame)
        out.append((k, (x - ARROW_HOLLOW, y - ARROW_HOLLOW, x + ARROW_HOLLOW, y + ARROW_HOLLOW)))
    return out


CEILING_PARTS = ("ceiling", "dark", "cap")      # what a way up is cut through (ADR 0185): the rock's ceiling, its dark sheet and its top, the lid


def up_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the openings of the ways up of the shell rooms on `storey` that show (a hidden way keeps the
    ceiling whole), as their records give them (hole_box())."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "up" or room.storey != storey or anchor.get("hidden") or anchor.get("seat_only"):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


SEAT_CLEAR, SEAT_MOST, SEAT_STEP, SEAT_PROBE = 1.4, 4.0, 0.5, 0.25    # CaveShellWays (the game's, before ADR 0185): hollow a way up keeps round it, how far it may be moved in, in what steps


def seat_ups(f, place, storey):
    """A way up of a shell room on `storey` stood in off the wall where the hollow round it is less than SEAT_CLEAR deep, up to SEAT_MOST, in steps of
    SEAT_STEP toward where the hollow deepens (what CaveShellWays.seat() did in the game): the bake's spot is the one place a way up stands. Once a way."""
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "up" or room.storey != storey or anchor.get("seated"):
            continue
        anchor["seated"] = True
        frame = room.way_frame      # FIX.905: seated in plan units, the spot written back in the room's frame
        at, moved = list(frame.in_plan(anchor["at"])), 0.0

        def depth(x, y):
            return float(-f(np.array([x]), np.array([y]))[0])
        inside = in_room(anchor, frame)
        while depth(at[0], at[1]) < SEAT_CLEAR and moved < SEAT_MOST:
            gx = depth(at[0] + SEAT_PROBE, at[1]) - depth(at[0] - SEAT_PROBE, at[1])
            gy = depth(at[0], at[1] + SEAT_PROBE) - depth(at[0], at[1] - SEAT_PROBE)
            n = (gx * gx + gy * gy) ** 0.5
            if n <= 0.001 or not inside(at[0] + gx / n * SEAT_STEP, at[1] + gy / n * SEAT_STEP):
                break
            at[0], at[1], moved = at[0] + gx / n * SEAT_STEP, at[1] + gy / n * SEAT_STEP, moved + SEAT_STEP
        lean_back(depth, anchor, at, frame, inside)
        back = frame.from_plan(at)
        anchor["at"] = (round(back[0], 2), round(back[1], 2))
        for _room, _d, other, _kind in (v for v in place.vertical if v[0] == k and v[1] == "up"):
            under = place.way_spots.get((other, "down"))     # the way down right under it is this way seen from the top: it follows
            if under is not None and under.get("linked"):
                under["at"] = anchor["at"]
                if anchor.get("support") and under.get("support"):
                    under["support"] = dict(anchor["support"], column=True)


# FIX.795 step 4: a climbed way stands against its support (the record's `support`, WayRules.lean()): after its seat, its back is slid along
# the support's normal until the rock stands within LEAN_REACH behind it, its middle kept LEAN_CLEAR deep in the hollow, at most SEAT_MOST.
LEAN_REACH, LEAN_CLEAR, LEAN_STEP = 0.5, 0.3, 0.1


# FIX.942: a way stands inside its own room. The seat follows the hollow and the lean the support's normal, and either could carry a way
# up past the room's cell into the rock or the room beside (98609's climb at 8.45 north, 113650's ladder at 8.35, half a cell 8.0): its
# entrance's way then met no way above (Storeys.entrance_reach()), its piece crossed the room beside (17668). Neither moves it out.
def in_room(anchor, frame):
    """Whether a plan point keeps the way's middle inside its room: within half a cell of the room's middle (in its frame, as `at` is
    read: RoomFrame), less half the way's narrower side (its own shape, frame.shape()), so that its back stays within the room's line."""
    from bake import grid
    size = anchor.get("size") or (0.0, 0.0)
    margin = frame.shape(min(float(size[0]), float(size[1])) / 2.0) if len(size) >= 2 else 0.0
    half = grid.CELL_UNITS / 2.0

    def inside(x, y):
        at = frame.from_plan((x, y))
        return abs(at[0]) * frame.dims[0] <= half * frame.dims[0] - margin and abs(at[1]) * frame.dims[1] <= half * frame.dims[1] - margin
    return inside


def lean_back(depth, anchor, at, frame, inside=None):
    """`at` (a seated way up's spot in plan units, changed in place; `depth` read in plan) moved along its support's normal so that its back
    (half its size's depth behind its middle, against the normal) has rock within LEAN_REACH behind it while its middle stays LEAN_CLEAR deep
    in the hollow; the support's `at` set to the rock found behind it, in the room's frame. `frame` the room's RoomFrame (bake/way_records.py,
    FIX.905): the support's normal and the way's size read through it. A way with no support (or none with a normal) is left as it is."""
    support = anchor.get("support") or {}
    normal = support.get("normal") or ()
    if len(normal) != 2 or (normal[0] == 0 and normal[1] == 0):
        return
    nx, ny = frame.normal(normal)
    half = frame.shape(anchor["size"][1]) / 2.0

    def rock_behind(x, y):
        bx, by = x - nx * half, y - ny * half
        for i in range(int(LEAN_REACH / LEAN_STEP) + 1):
            if depth(bx - nx * i * LEAN_STEP, by - ny * i * LEAN_STEP) <= 0.0:
                return (bx - nx * i * LEAN_STEP, by - ny * i * LEAN_STEP)
        return None

    def back_in_rock(x, y):
        return depth(x - nx * half, y - ny * half) < -LEAN_STEP

    moved = 0.0
    # Out of the rock first: its back no more than a step into it, its middle LEAN_CLEAR in the hollow.
    inside = inside or in_room(anchor, frame)
    while (back_in_rock(at[0], at[1]) or depth(at[0], at[1]) < LEAN_CLEAR) and moved < SEAT_MOST:
        if not inside(at[0] + nx * LEAN_STEP, at[1] + ny * LEAN_STEP):
            break
        at[0], at[1], moved = at[0] + nx * LEAN_STEP, at[1] + ny * LEAN_STEP, moved + LEAN_STEP
    # Then back to the rock behind it, never into it, SEAT_MOST at most; where none is found it stays where the seat stood it.
    seat, back_moved = (at[0], at[1]), 0.0
    while rock_behind(at[0], at[1]) is None and back_moved < SEAT_MOST:
        bx, by = at[0] - nx * LEAN_STEP, at[1] - ny * LEAN_STEP
        if back_in_rock(bx, by) or depth(bx, by) < LEAN_CLEAR or not inside(bx, by):
            break
        at[0], at[1], back_moved = bx, by, back_moved + LEAN_STEP
    found = rock_behind(at[0], at[1])
    if found is None:
        at[0], at[1] = seat
    support = dict(support)
    if found is not None:
        found = frame.from_plan(found)
        support["at"] = [round(found[0], 2), round(found[1], 2)]
    support["seated"] = found is not None
    anchor["support"] = support


# FIX.779/780 (the Caves session's pictures of FEAT.453, 2026-12-01: a way's opening was a straight-edged box of missing triangles, the
# void or the room below's flat top showing through it): an opening is a rounded, wobbled outline round the way's box (opening_field()),
# and a lining of rock runs down from a way down's opening (up from a way up's) to a dark lid, so no void shows through it.
OPENING_ROUND = 0.9     # the opening's corners: this share of its shorter half side
OPENING_WOBBLE = 0.22   # how far its edge wanders off the rounded box, in units (no straight line in nature)
LINING_OUT = 1.5        # the lining stands this far out past the opening: past the edge of any triangle the cut leaves (the grid's 1 unit)
LINING_RING = 32        # points round a lining
LINING_DOWN = 4.6       # a way down's lining runs this far under the floor: a storey, to the room below's ceiling
LINING_UP = 3.0         # a way up's runs this far over the ceiling, up into the rock (the rock's top stands only CAP_OVER over the ceiling)
LINING_ROWS = 4


def opening_field(px, py, box):
    """Units from a way's opening at plan points, negative inside: a rounded box on `box` (x0, y0, x1, y1), its edge wandering by
    OPENING_WOBBLE."""
    from bake.cave_shell.field import rounded_rect
    from bake.noise import value_noise
    x0, y0, x1, y1 = box
    hx, hy = (x1 - x0) / 2.0, (y1 - y0) / 2.0
    d = rounded_rect(px, py, (x0 + x1) / 2.0, (y0 + y1) / 2.0, hx, hy, min(hx, hy) * OPENING_ROUND)
    return d + (value_noise(px / 0.9 + 3.1, py / 0.9 + 8.3) - 0.5) * 2.0 * OPENING_WOBBLE


def cut_shafts(parts, rects, cut=CUT_PARTS):
    """`parts` with every triangle of `cut` (CUT_PARTS: a way down's) that has a point inside one of `rects`' openings (opening_field())
    left out: the shaft a way down leaves open through the storey's ground and lid, so that its opening and its arrow stand clear; a way
    up's opening through the ceiling (CEILING_PARTS). A triangle over the opening's middle goes too, so the middle is always bare."""
    if not rects:
        return parts
    out = {}
    for name, (v, n, tri) in parts.items():
        if name in cut and len(tri):
            px, py = v[tri][:, :, 0], -v[tri][:, :, 2]
            hit = np.zeros(len(tri), bool)
            for box in rects:
                x0, y0, x1, y1 = box
                mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
                hit |= (opening_field(px, py, box) < 0).any(axis=1)
                hit |= (px.max(axis=1) > mx) & (px.min(axis=1) < mx) & (py.max(axis=1) > my) & (py.min(axis=1) < my)
            tri = tri[~hit]
        if len(tri):
            out[name] = (v, n, tri)
    return out


def lining(f, box, direction):
    """{"walls": (v, tri), "lid": (v, tri)} of one opening's lining: a ring LINING_OUT outside its opening, from just under the floor down
    LINING_DOWN (a way down) or from just over the ceiling up LINING_UP (a way up), facing in, closed at its far end by a dark lid that
    faces back toward the room."""
    from bake.cave_shell import mesh
    x0, y0, x1, y1 = box
    mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    angle = np.linspace(0.0, 2.0 * np.pi, LINING_RING, endpoint=False)
    dx, dy = np.cos(angle), np.sin(angle)
    lo, hi = np.zeros(LINING_RING), np.full(LINING_RING, max(x1 - x0, y1 - y0) + 2.0 * LINING_OUT + 2.0)
    for _ in range(24):      # the radius along each ray where the opening's field reaches LINING_OUT
        mid = (lo + hi) / 2.0
        inside = opening_field(mx + dx * mid, my + dy * mid, box) < LINING_OUT
        lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
    px, py = mx + dx * lo, my + dy * lo
    fl, ce = mesh.heights(f, px, py)
    if direction == "down":
        near, far = fl - 0.05, fl - LINING_DOWN
    else:
        near, far = ce + 0.05, ce + LINING_UP
    rows = [np.stack([px, near + (far - near) * r / LINING_ROWS, -py], axis=1) for r in range(LINING_ROWS + 1)]
    v = np.concatenate(rows)
    tri = mesh.quads(0, LINING_ROWS, LINING_RING)
    # The ring runs counter-clockwise in plan (east, north), its inside on its left, as a cave wall's loop runs (mesh.build()): a way up's
    # rows run upward, a way down's downward, so the down lining's triangles turn the other way to face in too.
    if direction == "down":
        tri = tri[:, ::-1]
    centre = np.array([[mx, float(np.mean(far)), -my]])
    lid_v = np.concatenate([np.stack([px, far, -py], axis=1), centre])
    k = np.arange(LINING_RING)
    lid = np.stack([np.full(LINING_RING, LINING_RING), (k + 1) % LINING_RING, k], axis=1)
    if direction == "up":
        lid = lid[:, ::-1]
    return {"walls": (v, tri), "lid": (lid_v, lid)}


def lined(f, parts, rects, direction):
    """`parts` with the linings (lining()) of the openings `rects` added to its walls (a way up's to walls_high, as the wall above the rock's top), their far ends a part of their own ("lid", drawn as
    the dark sheet: packing.BATCHES)."""
    from bake.cave_shell import mesh, packing
    out = dict(parts)
    for box in rects:
        for name, (v, tri) in lining(f, box, direction).items():
            if name == "walls":
                name = packing.LINING_PARTS[direction]      # which batch the camera sees it in: packing's (BATCHES)
            if name in out:
                ov, _on, ot = out[name]
                v, tri = np.concatenate([ov, v]), np.concatenate([ot, tri + len(ov)])
            out[name] = (v, mesh.normals(v, tri), tri)
    return out


def seated(place):
    """{(room, direction): anchor} of the frame's ways as seated: what the parent writes back into the way records (way_records.set_shell())."""
    return {key: {"at": a["at"], "hidden": bool(a.get("hidden")), "seat_only": bool(a.get("seat_only")), "support": a.get("support")}
            for key, a in place.way_spots.items()}
