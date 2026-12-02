"""The rules that place a vertical way (a way up or down) in a cave shell room, ONE place for the shell stage and the census (block B10b).

The game stands a way where RoomLayout.placed_ways() puts it (RoomWays.place_in_corner(), place_against(), place_in_slot(), RoomLayout.toward_side(),
inside_stand(), shorter_walk(), exit_turn(), stairwell_rect()); these are those rules in Python, from the room's cells, its open sides and the way's kind.
The shell stage (step.py) cuts the shell's ground and lid over the way's footprint at the spot shell_anchor() gives and writes the spot into the
shell's header (`ways`); tools/vertical_ways_census.py calls the same functions, so the census and the cut never differ.

NOT mirrored (a way placed by them may stand elsewhere in the game): a hand's `place`, a way over the ground (GroundWays), the way of a room linked to
the way up under it, a stairwell of two ways, off_deck_way(), arrange()'s clearing of the two ways of a room, and RoomWays.wall_depths()' catalogue
boundary and masonry: a shell room's depths are WALL_NATURAL on a closed side and WALL_OPEN on a side with an open level exit.
"""
from __future__ import annotations

import numpy as np

from bake.vertical_ways import (  # noqa: F401  (re-exported: the one home of the rules is bake/vertical_ways.py)
    BACK_TURNS, EXIT_FACING, FEATURE_WORDS, GRID, LANDING, NORMALS, OWN_KIND, RUNS, SEAM_AT, SEAM_DEPTH, SEAM_HALF, SHORTEST_RUN, SIDE_CLEAR,
    SIDE_NAMES, SIZES, SLOTS, STAND_EDGE, STAND_LEAN, STAND_NEAR, WALL_KIT, WALL_NATURAL, WALL_OPEN, corner_of, facing_to, hole_of,
    inside_stand, opening_local, open_sides, piece_box, place_against, place_in_corner, place_in_slot, run_toward, shell_anchor, stacked_depths, linked, shell_depths, shorter_walk, snap,
    to_room, toward_side, turn_of)

HOLE_GROW = 0.1       # CaveShellDraw.HOLE_MARGIN: how far past a way's footprint the game's own floor hole runs


def opening_spot(direction, anchor):
    """The way's opening at the floor, (east, north) from the room's middle: a way down's hatch middle (RoomWays.hatch()), a way up's pivot."""
    if direction == "down":
        return to_room(direction, anchor, opening_local(anchor))
    return anchor["at"]


def hole_box(anchor, grow=HOLE_GROW):
    """The rectangle (x0, y0, x1, y1), east and north from the room's middle, the way down's opening cuts (RoomLayout.hole_rect() grown by `grow`)."""
    x, z, w, d = hole_of(anchor)
    xs, ys = [], []
    for cx, cz in ((x, z), (x + w, z), (x + w, z + d), (x, z + d)):
        e, n = to_room("down", anchor, (cx, cz))
        xs.append(e)
        ys.append(n)
    return (min(xs) - grow, min(ys) - grow, max(xs) + grow, max(ys) + grow)


CUT_PARTS = ("floor", "rim", "cap", "bed")     # what a shaft down is cut through: the ground, the rock's rim and top over it, the bed under the rock


def shaft_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the footprints of the ways down of the shell rooms on `storey` that show (a hidden way
    keeps the floor whole, as the game keeps it), at the spot the rules give them."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "down" or room.storey != storey or anchor.get("hidden"):
            continue
        cx, cy = room.centre
        x0, y0, x1, y1 = hole_box(anchor)
        out.append((k, (cx + x0, cy + y0, cx + x1, cy + y1)))
    return out


CEILING_PARTS = ("ceiling", "dark", "cap")      # what a way up is cut through (ADR 0185): the rock's ceiling, its dark sheet and its top, the lid


def up_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the footprints of the ways up of the shell rooms on `storey` that show (a hidden way keeps the
    ceiling whole), the way's piece boxed square (piece_box()) and grown by HOLE_GROW, at the spot the rules give them."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "up" or room.storey != storey or anchor.get("hidden"):
            continue
        cx, cy = room.centre
        x0, y0, x1, y1 = piece_box("up", anchor)
        out.append((k, (cx + x0 - HOLE_GROW, cy + y0 - HOLE_GROW, cx + x1 + HOLE_GROW, cy + y1 + HOLE_GROW)))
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
        cx, cy = room.centre
        at, moved = [float(anchor["at"][0]), float(anchor["at"][1])], 0.0

        def depth(x, y):
            return float(-f(np.array([cx + x]), np.array([cy + y]))[0])
        while depth(at[0], at[1]) < SEAT_CLEAR and moved < SEAT_MOST:
            gx = depth(at[0] + SEAT_PROBE, at[1]) - depth(at[0] - SEAT_PROBE, at[1])
            gy = depth(at[0], at[1] + SEAT_PROBE) - depth(at[0], at[1] - SEAT_PROBE)
            n = (gx * gx + gy * gy) ** 0.5
            if n <= 0.001:
                break
            at[0], at[1], moved = at[0] + gx / n * SEAT_STEP, at[1] + gy / n * SEAT_STEP, moved + SEAT_STEP
        anchor["at"] = (round(at[0], 2), round(at[1], 2))
        for _room, _d, other, _kind in (v for v in place.vertical if v[0] == k and v[1] == "up"):
            under = place.way_spots.get((other, "down"))     # the way down right under it is this way seen from the top: it follows
            if under is not None and under.get("linked"):
                under["at"] = anchor["at"]


# FIX.779/780 (the Caves session's pictures of FEAT.453, 2026-12-01: a way's opening was a straight-edged box of missing triangles, the
# void or the room below's flat top showing through it): an opening is a rounded, wobbled outline round the way's box (opening_field()),
# and a lining of rock runs down from a way down's opening (up from a way up's) to a dark lid, so no void shows through it.
OPENING_ROUND = 0.9     # the opening's corners: this share of its shorter half side
OPENING_WOBBLE = 0.22   # how far its edge wanders off the rounded box, in units (no straight line in nature)
LINING_OUT = 1.5        # the lining stands this far out past the opening: past the edge of any triangle the cut leaves (the grid's 1 unit)
LINING_RING = 32        # points round a lining
LINING_DOWN = 4.6       # a way down's lining runs this far under the floor: a storey, to the room below's ceiling
LINING_UP = 3.0         # a way up's runs this far over the ceiling, to the rock's top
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
    """`parts` with the linings (lining()) of the openings `rects` added to its walls, their far ends a part of their own ("lid", drawn as
    the dark sheet: packing.BATCHES)."""
    from bake.cave_shell import mesh
    out = dict(parts)
    for box in rects:
        for name, (v, tri) in lining(f, box, direction).items():
            if name in out:
                ov, _on, ot = out[name]
                v, tri = np.concatenate([ov, v]), np.concatenate([ot, tri + len(ov)])
            out[name] = (v, mesh.normals(v, tri), tri)
    return out


def written(place):
    """The shell header's `ways`: {room: {"down" | "up": {"at": [east, north], "facing", "way", "size", "opening": [east, north], "hidden"}}}, every
    way's spot from the rules (east and north in units from the room's middle), for the game to read."""
    out = {}
    for (k, direction), a in sorted(place.way_spots.items()):
        spot = opening_spot(direction, a)
        out.setdefault(k, {})[direction] = {"at": [round(a["at"][0], 2), round(a["at"][1], 2)], "facing": round(a["facing"], 1), "way": a["way"],
                                            "size": [round(a["size"][0], 2), round(a["size"][1], 2)],
                                            "opening": [round(spot[0], 2), round(spot[1], 2)], "hidden": bool(a.get("hidden"))}
    return out
