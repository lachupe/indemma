"""The portals' doors on the land (FEAT.87 round 3; the user, 2026-10-22: "fix bugs with haystack and buried doors"): one place for
where a portal's door stands on a room's side, and one rule the land written keeps there.

A door (doors_of()): every way into a space from a stamped room of the world (world_bake.surface_entrances(), display "portal", a
compass side) -- the room, its side, the model's icon and the door's point: on the side's line, along it at the middle of the entrance's
footprint (the client stands a portal's model on its footprint's middle; LocalSpaceRoot), else the side's middle (door_point()). The
surface's niche (surface_cuts.door_area()), the planes stage's opening (planes_faces.door_openings()) and the mountains' clearance
(clearance(), bake/mountain/field.py) all stand there.

The rule (hold(), faults()): the door's THRESHOLD -- DOOR_IN units into the room, out_reach() past the side, DOOR_HALF either way along
it, its edge wandering and easing out over DOOR_FADE -- lies at the door's floor, the room's floor at its middle or, for a way on a
footprint with a ground room, that room's (level_of(), climbed to inside the room by approach()) (the client seats a
cave's mouth or a gate INTO_FACE at that floor, a tower or a hut LEVEL on the highest ground of its footprint): within DOOR_TOL of it
where the weight is whole. So no model's front is under the land (tests/entrances_smoke.gd, "buried") and no LEVEL model stands sunk
below its room's floor. Other rooms' cores and the room's own stand are never touched, its core is only let down, water never raised. Applied as
the last step that writes the land: world_bake.py's write stage, and the planes stage's join (tools/planes_faces_stage.py join_tiles());
world.json `doors` lists them, which `bake/tools/verify.py` reads back (faults())."""
from __future__ import annotations

import math

import numpy as np

from bake.shared.grid import FINE, east_cells, north_cells
from bake.shared.noise import smoothstep, value_noise
from bake.shared import land_mask, vocab  # noqa: E402

SIDES = {"north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0), "west": (-1.0, 0.0)}
LETTERS = vocab.letters(4)
DOOR_IN = 6.5          # units into the room the threshold reaches: a side door's model reaches 3-4 units in past the side (a cave's box,
                       # 8227 west), one standing inside the room against its side 5.5 (LocalSpaceRoot.SIDE_DOOR_SPOT)
DOOR_OUT = 5.0         # units past the side, into the footprint: the model's front half
DOOR_OUT_INSIDE = 2.0  # units past the side for a portal with no footprint of its own (its model stands inside its room against the side,
                       # LocalSpaceRoot's side door spot): what lies past the side is another room's cell or the land's, not the model's, and
                       # the door's works keep to a mouth in the face there (the caves in the Stone Bridge's canyon walls, 115325 and 115326
                       # west: niche, opening and threshold dug 6 units into 115360 and 115361 on the ridge, to 2 units of their middles)
DOOR_LEAN_INSIDE = 6.0  # rise a unit of such a mouth's back up to the face's top: the face stays a wall behind it, not a slope into the cell
DOOR_HALF = 5.5        # units either way along the side
DOOR_FADE = 3.0        # units over which the hold eases out at the threshold's edge (no notch with straight cheeks)
DOOR_WANDER = 1.2      # units the edge wanders either way (two noises: nothing natural on a straight line)
DOOR_TOL = 0.5         # units: the threshold's land within this of the door's floor (entrances_smoke allows a front 1.5 over its base)
CORE_MARGIN = 1        # points round another room's core the threshold never touches
DOOR_STAND = 3.5       # units round the room's middle the threshold never touches: the room's stand content's ring (height_invariants
                       # STAND_RING 3) on its plane
ENTRANCE_INTO = 0.5    # cells: the mountains' clearance of a door: from the room's centre through its side this far into the footprint


PAD_IN = 1.0
RISE_IN = 5.0


def level_of(way, floor_of):
    ground = floor_of(str(way["ground_room"])) if way.get("ground_room") else None
    return floor_of(str(way["room"])) if ground is None else ground


def approach(own, level, out, half):
    start = -max(min(RISE_IN, half), 2.0 * PAD_IN)
    share = np.clip((np.asarray(out, np.float64) - start) / (-PAD_IN - start), 0.0, 1.0)
    return own + (level - own) * share


def out_reach(cells, fade=0.0):
    """Where past the side a portal's door works (the threshold here, the surface's niche, the planes stage's opening) begin to ease out
    over `fade` units and where they end, (start, end) in units: into its footprint (`cells`, the cells its model takes) from DOOR_OUT;
    with none, ended by DOOR_OUT_INSIDE, its fade included."""
    if cells:
        return DOOR_OUT, DOOR_OUT + fade
    return max(DOOR_OUT_INSIDE - fade, 0.0), DOOR_OUT_INSIDE


def door_point(rect, side, cells=()):
    """Where a portal's door stands on `side` (north/east/south/west) of a room whose rect is (west, south, width, height) in cells:
    (x, y) in cells, on the side's line, along it at the middle of the footprint's cells, else the side's middle."""
    w, s, ww, hh = rect
    ex, ny = SIDES[side]
    cx, cy = w + ww / 2.0, s + hh / 2.0
    if cells:
        if ex:
            cy = sum(float(c[1]) for c in cells) / len(cells)
        else:
            cx = sum(float(c[0]) for c in cells) / len(cells)
    return cx + ex * ww / 2.0, cy + ny * hh / 2.0


def mark_deck_ends(doors, plates, tol=0.1):
    """Mark (in place, "deck_end": True) each door whose side line is a bridge's walked end (bake/planes/deck_ends.py): the
    deck rests on the bank there, so the threshold reaches no further out than the side line (threshold()). Returns how many."""
    from bake.planes import deck_ends
    ends = deck_ends.deck_ends(plates)
    marked = 0
    for d in doors:
        for side, line, lo, hi, _rect in ends:
            if d["side"] != side:
                continue
            on_line, across = (d["x"], d["y"]) if side in ("west", "east") else (d["y"], d["x"])
            if abs(on_line - line) <= tol and lo - tol <= across <= hi + tol:
                d["deck_end"] = True
                marked += 1
                break
    return marked


def doors_of(entrances, rects):
    """The doors: [{"space", "room", "side", "icon", "x", "y", "cx", "cy", "cells"}] (x, y the door, cx, cy the room's middle, cells; the way's `ground_room` where it names one) for
    each portal way in from a room in `rects` (room id -> its stamped rect, cells) across a compass side; a room not stamped (off storey 0, in a space) has none here."""
    out = []
    for e in entrances or ():
        if e.get("display") != "portal" or e.get("side") not in SIDES:
            continue
        rect = rects.get(str(e.get("room")))
        if rect is None:
            continue
        cells = [tuple(c[:2]) for c in e.get("cells") or ()]
        x, y = door_point(rect, e["side"], cells)
        out.append({"space": str(e.get("space", "")), "room": str(e["room"]), "side": e["side"], "icon": str(e.get("icon", "")),
                    "x": round(x, 4), "y": round(y, 4), "cx": round(rect[0] + rect[2] / 2.0, 4), "cy": round(rect[1] + rect[3] / 2.0, 4),
                    "cells": [list(map(int, c)) for c in cells], **({"ground_room": e["ground_room"]} if e.get("ground_room") else {})})
    return out


def clearance(entrances, rects):
    """What the mountains' field keeps clear for the ways into the spaces (bake/mountain/field.py walked_clearance(); every way in, a portal's,
    a miniature's or a plain one): ([rect], [((x, y), (x, y))]) in cells: each footprint cell whole, and the front, the line from the
    room's centre through its side ENTRANCE_INTO into the footprint (rooms not stamped give no front)."""
    kept, fronts = set(), set()
    for e in entrances or ():
        for cell in e.get("cells") or ():
            kept.add((float(cell[0]) - 0.5, float(cell[1]) - 0.5, 1.0, 1.0))
        rect = rects.get(str(e.get("room")))
        if rect is None or e.get("side") not in SIDES:
            continue
        w, s, ww, hh = rect
        cx, cy = w + ww / 2.0, s + hh / 2.0
        ex, ny = SIDES[e["side"]]
        reach = (ww if ex else hh) / 2.0 + ENTRANCE_INTO
        fronts.add(((cx, cy), (cx + ex * reach, cy + ny * reach)))
    return sorted(kept), sorted(fronts)


def threshold(door, xs, ys):
    """The weight (0..1) of the door's threshold at points xs (east, cells, a row) and ys (north, cells, a column): whole within it,
    easing out over DOOR_FADE past its wandering edge."""
    ex, ny = SIDES[door["side"]]
    dx, dy = (xs[None, :] - door["x"]) * 16.0, (ys[:, None] - door["y"]) * 16.0
    out = dx * ex + dy * ny                 # units past the side (into the footprint)
    along = dx * ny - dy * ex               # units along it
    # the edge wanders: by the place, so the same door wanders the same in every window
    ux, uz = xs[None, :] * 16.0, -ys[:, None] * 16.0
    wob = DOOR_WANDER * (2.0 * value_noise(ux / 7.0 + 3.1, uz / 7.0 + 5.3) - 1.0) + 0.5 * DOOR_WANDER * (2.0 * value_noise(ux / 3.0 + 1.7, uz / 3.0 + 8.9) - 1.0)
    w_along = 1.0 - smoothstep(DOOR_HALF, DOOR_HALF + DOOR_FADE, np.abs(along) + wob)
    w_in = smoothstep(-DOOR_IN - DOOR_FADE, -DOOR_IN, out - wob)
    start, end = out_reach(door.get("cells"), DOOR_FADE)
    if door.get("deck_end") or door.get("gem"):     # a bridge's walked end: the bank beyond the side line is the deck's abutment, not the
        start, end = -DOOR_FADE, 0.0                # door's; a gem's way in (gem_fronts.mark_doors()): past the line lies the gem's bed
    w_out = 1.0 - smoothstep(start, end, out + wob)
    return w_along * w_in * w_out, out


REACH = (max(DOOR_IN, DOOR_OUT, DOOR_HALF) + DOOR_FADE + 2.0 * DOOR_WANDER) / 16.0


def touched(doors, xs, ys):
    out = np.zeros((len(ys), len(xs)), bool)
    for d in doors:
        if xs[0] - REACH <= d["x"] <= xs[-1] + REACH and ys.min() - REACH <= d["y"] <= ys.max() + REACH:
            out |= threshold(d, xs, ys)[0] > 0.0
    return out


def _window(door, box, rows, columns):
    """The fine points [j0, j1) x [i0, i1) the threshold of `door` can reach, and their (xs, ys) in cells."""
    i0 = max(int(math.floor((door["x"] - REACH - box["west"] + 0.5) * FINE - 0.5)), 0)
    i1 = min(int(math.ceil((door["x"] + REACH - box["west"] + 0.5) * FINE - 0.5)) + 1, columns)
    j0 = max(int(math.floor((box["north"] + 0.5 - door["y"] - REACH) * FINE - 0.5)), 0)
    j1 = min(int(math.ceil((box["north"] + 0.5 - door["y"] + REACH) * FINE - 0.5)) + 1, rows)
    xs = east_cells(box, np.arange(i0, i1))
    ys = north_cells(box, np.arange(j0, j1))
    return (j0, j1, i0, i1), xs, ys


class Blocks:
    """The flat cores of the rooms of heights.json `rooms` and a point round them (CORE_MARGIN), found by window: a door's threshold never
    touches another room's core, a smaller room's stamped inside its own cell (an overlap) included; their bands (the insets) it may
    level (16346's door stands on the band of the room north of its half-cell rect)."""

    def __init__(self, rooms_doc):
        self.by_tile = {}
        for rid, e in rooms_doc.items():
            if not e.get("core"):
                continue
            c0, c1, c2, c3 = e["core"]
            box_ = (c2 - CORE_MARGIN, c3 + CORE_MARGIN, c0 - CORE_MARGIN, c1 + CORE_MARGIN)
            for tj in range(box_[0] // 64, (box_[1] - 1) // 64 + 1):
                for ti in range(box_[2] // 64, (box_[3] - 1) // 64 + 1):
                    self.by_tile.setdefault((tj, ti), []).append((rid, box_))

    def mask(self, j0, j1, i0, i1, but):
        """The other rooms' cores and their margins (all but room `but`) over the window [j0, j1) x [i0, i1)."""
        out = np.zeros((j1 - j0, i1 - i0), bool)
        seen = set()
        for tj in range(j0 // 64, (j1 - 1) // 64 + 1):
            for ti in range(i0 // 64, (i1 - 1) // 64 + 1):
                for rid, (a, b, c, d) in self.by_tile.get((tj, ti), ()):
                    if rid == but or rid in seen:
                        continue
                    seen.add(rid)
                    out[max(a - j0, 0):max(b - j0, 0), max(c - i0, 0):max(d - i0, 0)] = True
        return out


def _own(door, e, box, window):
    """Over a window (j0, j1, i0, i1): the room's own core (only ever let down; its bands toward the door are levelled to the threshold)
    and its stand (DOOR_STAND round its middle: never touched)."""
    j0, j1, i0, i1 = window
    block = np.zeros((j1 - j0, i1 - i0), bool)
    if e.get("core"):
        c0, c1, c2, c3 = e["core"]
        block[max(c2 - j0, 0):max(c3 - j0, 0), max(c0 - i0, 0):max(c1 - i0, 0)] = True
    xs = east_cells(box, np.arange(i0, i1))
    ys = north_cells(box, np.arange(j0, j1))
    stand = np.hypot((xs[None, :] - door.get("cx", door["x"])) * 16.0, (ys[:, None] - door.get("cy", door["y"])) * 16.0) <= DOOR_STAND
    return block, stand


def game_floors(rooms_doc, decks):
    """`rooms_doc` (heights.json `rooms`) with each room at the floor the game stands it at (GroundHeight.baked_floor()): a dock's or a pier's
    deck where water.json `decks` gives one (its planks over the water, FIX.481/708), the room's own floor otherwise. heights.json keeps a dock
    room's floor from the planes' solve: 8557's 48.97 over its deck's 47.91, its hut's threshold laid at the deck (the front's seat,
    building_fronts.deck_plate()) and read 1.07 under the other. The doors' hold and the release's check both read it. Pure."""
    if not decks:
        return rooms_doc
    out = dict(rooms_doc)
    for room, deck in decks.items():
        if str(room) in out and "floor" in out[str(room)]:
            out[str(room)] = dict(out[str(room)], floor=float(deck))
    return out


def thresholds(shape, box, doors, rooms_doc):
    """Each door's threshold over the grid of `shape`: [(door, its floor at each point, (j0, j1, i0, i1), weight)], a door listed twice (two ways into one
    space across one side) once, and where two thresholds meet (two rooms' doors a half cell apart, at other floors) each point the
    door's whose weight there is the higher (the nearer door wins: no point is held at two floors). A door's weight counts there only where
    that door may hold the land (off the other rooms' cores and its own stand, hold()): a point the nearer door may not hold falls to the
    other (107793 E's threshold reached into 107795's core margin, where it could not hold it, and took it from 107795 E's, so no door held
    it: a pit 1.5 under 107795's floor in its own door's threshold)."""
    rows, columns = shape
    others = Blocks(rooms_doc)
    out, seen = [], set()
    for d in doors:
        e = rooms_doc.get(d["room"])
        key = (d["room"], d["side"], d["x"], d["y"])
        if not e or "floor" not in e or key in seen:
            continue
        seen.add(key)
        (j0, j1, i0, i1), xs, ys = _window(d, box, rows, columns)
        if j0 < j1 and i0 < i1:
            weight, past = threshold(d, xs, ys)
            level = level_of(d, lambda room: (rooms_doc.get(room) or {}).get("floor"))
            half = max(abs(d["x"] - d.get("cx", d["x"])), abs(d["y"] - d.get("cy", d["y"]))) * 16.0
            floors = np.broadcast_to(approach(float(e["floor"]), float(level), past, half), weight.shape)
            out.append([d, floors, (j0, j1, i0, i1), weight])
    raw = []
    for d, _f, win, w in out:
        _own_core, stand = _own(d, rooms_doc[d["room"]], box, win)
        raw.append(np.where(others.mask(*win, d["room"]) | stand, 0.0, w))
    for k, (_d, _f, (a0, a1, b0, b1), wk) in enumerate(out):
        for j, (_dj, _fj, (c0, c1, e0, e1), _wj) in enumerate(out):
            if j == k:
                continue
            y0, y1, x0, x1 = max(a0, c0), min(a1, c1), max(b0, e0), min(b1, e1)
            if y0 >= y1 or x0 >= x1:
                continue
            mine = raw[k][y0 - a0:y1 - a0, x0 - b0:x1 - b0]
            theirs = raw[j][y0 - c0:y1 - c0, x0 - e0:x1 - e0]
            lose = (theirs > mine) | ((theirs == mine) & (theirs > 0) & (j < k))
            wk[y0 - a0:y1 - a0, x0 - b0:x1 - b0][lose] = 0.0
    return out


def hold(fine, box, doors, rooms_doc, wet=None, keep=None, deck_end_keep=None, cuts=None):
    """The rule on the grid `fine` (rows north to south, FINE points a cell; changed in place): each door's threshold at its room's floor
    (rooms_doc: heights.json `rooms`) within DOOR_TOL, eased out over its edge. Never on another room's core nor on the room's own stand
    (DOOR_STAND); the room's own core only let down; with `wet` (a mask of water points) never raised there, and with none never raised at all.
    Never on `keep` (a mask over the grid): the cave mouths' own land (bake/planes/mouth_land.py laid_mask(): terrace, face and lip), whose
    terrace already stands at the floor up to the seat and whose face behind it is the mouth (FEAT.224, E7: one owner of the land
    behind a room). `deck_end_keep` (bake/planes/deck_ends.py deck_end_mask()): the bridges' abutments, spared only by the doors marked on a
    deck's walked end (mark_deck_ends()); any other door's threshold wins over them (a door beside a deck's end: 5550 S, 12638 S). `cuts`: the
    land's cut bits (land_mask.write()). Returns a report."""
    others = Blocks(rooms_doc)
    moved, worst, held = 0, 0.0, 0
    for d, floor, (j0, j1, i0, i1), wgt in thresholds(fine.shape, box, doors, rooms_doc):
        e = rooms_doc[d["room"]]
        h = fine[j0:j1, i0:i1].astype(np.float64)
        own, stand = _own(d, e, box, (j0, j1, i0, i1))
        theirs = others.mask(j0, j1, i0, i1, d["room"]) | stand
        if keep is not None:
            theirs |= keep[j0:j1, i0:i1]
        if deck_end_keep is not None and d.get("deck_end"):
            theirs |= deck_end_keep[j0:j1, i0:i1]
        lo = floor - DOOR_TOL
        lo[own] = -np.inf                                          # the room's own core only let down
        if wet is None:
            lo[:] = -np.inf                                        # with no water mask, never raised
        else:
            lo[wet[j0:j1, i0:i1]] = -np.inf
        target = np.clip(h, lo, floor + DOOR_TOL)
        new = h + wgt * (target - h)
        new[theirs] = h[theirs]
        delta = np.abs(new - h)
        if (delta > 1e-3).any():
            held += 1
            moved += int((delta > 0.05).sum())
            worst = max(worst, float(delta.max()))
        land_mask.write(fine, new, win=(j0, j1, i0, i1), keep=theirs | (wgt > 0.999), cuts=cuts, own_only=True)
    return {"doors": len(doors), "held": held, "points_moved": moved, "most": round(worst, 2)}


def _whole(d, e, box, window, wgt, others):
    """Where a door's threshold holds the land at its room's floor: its weight whole, off the other rooms' cores and the room's stand."""
    j0, j1, i0, i1 = window
    _own_core, stand = _own(d, e, box, window)
    return (wgt > 0.999) & ~others.mask(j0, j1, i0, i1, d["room"]) & ~stand


def whole_mask(shape, box, doors, rooms_doc):
    """Bool over the grid of `shape`: every door's threshold where it is whole (_whole(), what faults() reads; not the eased edge round it)."""
    others = Blocks(rooms_doc)
    mask = np.zeros(shape, bool)
    for d, _floor, (j0, j1, i0, i1), wgt in thresholds(shape, box, doors, rooms_doc):
        mask[j0:j1, i0:i1] |= _whole(d, rooms_doc[d["room"]], box, (j0, j1, i0, i1), wgt, others)
    return mask


def whole_masks(shape, box, doors, rooms_doc):
    """As whole_mask(), each door's alone: [(door, (j0, j1, i0, i1), bool mask over that window)]."""
    others = Blocks(rooms_doc)
    return [(d, win, _whole(d, rooms_doc[d["room"]], box, win, wgt, others)) for d, _floor, win, wgt in thresholds(shape, box, doors, rooms_doc)]


def faults(fine, box, doors, rooms_doc, wet=None, keep=None, steps=None):
    """The doors whose threshold (thresholds(): where its weight is whole, off the other rooms' cores and the room's stand, and off `keep`,
    the cave mouths' own land as hold() reads it) the land stands over the room's floor by more
    than DOOR_TOL (a little more for the grid's float16), or, where the land is not water, under it by more: [(room, side, over, under)].
    `steps`: {"room:side": units} the second doors of one house whose land the bake levelled to its front room's floor (building_fronts
    step_of(), ADR 0163, at most building_fronts.STEP_MOST): such a door's threshold may stand that much over (or, negative, under) its floor."""
    others = Blocks(rooms_doc)
    out = []
    for d, floor, (j0, j1, i0, i1), wgt in thresholds(fine.shape, box, doors, rooms_doc):
        e = rooms_doc[d["room"]]
        own, _stand = _own(d, e, box, (j0, j1, i0, i1))
        whole = _whole(d, e, box, (j0, j1, i0, i1), wgt, others)
        if keep is not None:
            whole &= ~keep[j0:j1, i0:i1]
        if not whole.any():
            continue
        h = fine[j0:j1, i0:i1].astype(np.float64)
        slack = DOOR_TOL + 0.02 + float(np.abs(floor).max()) * 1e-3
        step = float((steps or {}).get("%s:%s" % (d["room"], d["side"]), 0.0))
        over = float((h - floor)[whole].max())
        dry = whole & ~own if wet is None else whole & ~own & ~wet[j0:j1, i0:i1]
        under = float((floor - h)[dry].max()) if (wet is not None and dry.any()) else 0.0
        if over > slack + max(step, 0.0) or under > slack + max(-step, 0.0):
            out.append((d["room"], d["side"], round(over, 2), round(under, 2)))
    return out
