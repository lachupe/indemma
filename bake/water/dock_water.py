"""A dock's water (water_bake's docks and piers beside the water, by their words): the half of each room of water toward the dock it
shares a side with, and the dock's own rect, also a dock realised from a hand space (MAPEDIT.328: Hobbiton's 114593 stood dry).
Rects are (west, south, width, height) in cells."""
from __future__ import annotations

import math

from bake.shared import land_mask
from bake.shared.meet import MEET_WITHIN, on_one_line


def toward(rect, water):
    """The half of `water` (a room of water's rect) toward `rect` along the side they share flush, or None where they share none."""
    w, s_, ww, hh = rect
    qw, qs, qww, qhh = water
    lo_y, hi_y = max(qs, s_), min(qs + qhh, s_ + hh)
    lo_x, hi_x = max(qw, w), min(qw + qww, w + ww)
    if on_one_line(qw, w + ww):
        return (qw, lo_y, qww * 0.5, hi_y - lo_y)
    if on_one_line(qw + qww, w):
        return (qw + qww * 0.5, lo_y, qww * 0.5, hi_y - lo_y)
    if on_one_line(qs, s_ + hh):
        return (lo_x, qs, hi_x - lo_x, qhh * 0.5)
    if on_one_line(qs + qhh, s_):
        return (lo_x, qs + qhh * 0.5, hi_x - lo_x, qhh * 0.5)
    return None


GAP_MOST = 0.5


def water_reach(rect, water, gap=GAP_MOST):
    """The rect from `rect`'s side facing `water` (a room of water's rect, at most `gap` cells off it, over a stretch of it) to the
    middle of `water`: what joins a dock's water to its room of water's across the two rooms' facing edges (water_verdict.dock_decks():
    17243 A Landing's pool stood alone, a ridge of land between it and the Brandywine, its plate 1/8 cell off the river's rect, FIX.596).
    None where they do not face each other."""
    w, s_, ww, hh = rect
    qw, qs, qww, qhh = water
    lo_y, hi_y = max(qs, s_), min(qs + qhh, s_ + hh)
    lo_x, hi_x = max(qw, w), min(qw + qww, w + ww)
    if hi_y - lo_y > MEET_WITHIN:
        if -MEET_WITHIN < qw - (w + ww) <= gap:
            return (w + ww, lo_y, qw + qww * 0.5 - (w + ww), hi_y - lo_y)
        if -MEET_WITHIN < w - (qw + qww) <= gap:
            return (qw + qww * 0.5, lo_y, w - (qw + qww * 0.5), hi_y - lo_y)
    if hi_x - lo_x > MEET_WITHIN:
        if -MEET_WITHIN < qs - (s_ + hh) <= gap:
            return (lo_x, s_ + hh, hi_x - lo_x, qs + qhh * 0.5 - (s_ + hh))
        if -MEET_WITHIN < s_ - (qs + qhh) <= gap:
            return (lo_x, qs + qhh * 0.5, hi_x - lo_x, s_ - (qs + qhh * 0.5))
    return None


def water_of(levels, stand):
    """Which room of water beside a dock its water is: of `levels` ({room of water: its reach's level}), the highest under the dock's
    stand `stand`, never one over its ground (709 On a Dock: the river above a fall west of it, 24.47, flooded its stand at 23.39 while
    its words' pond, 23.28, lay north), the lower-numbered of equals; None where every water beside it stands over its ground."""
    under = [q for q, level in levels.items() if level < stand]
    return max(under, key=lambda q: (levels[q], -int(q))) if under else None


def dock_of(rect, waters, stand, over, built=False):
    """A dock's (reach, record, body rects) from the rooms of water sharing a side with its `rect` (`waters`: {room: (rect, reach, level)}), its
    stand's floor `stand` and the deck's height over the water `over`; None where every water beside it stands over its ground. The deck
    and the water under its own rect are the same for a room a hand space realises as for one on its cell (FIX.388); but a `built` plate is a
    miniature's footprint, its planks and ground the miniature's: no record, and only the water's halves toward it."""
    from bake.shared.common import f16_up
    j = water_of({q: level for q, (_, _, level) in waters.items()}, stand)
    if j is None:
        return None
    _, k, level = waters[j]
    halves = (toward(rect, r) for r, reach, _ in waters.values() if reach == k)
    halves = [h for h in halves if h is not None]
    if built:
        return k, None, halves
    record = {"reach": k, "rect": tuple(rect), "floor": float(f16_up(level + over)), "level": level, "water_room": j}
    return k, record, [tuple(rect)] + halves


def under(heights, doc):
    """{dock: its stand's floor under its water}: a dock whose room stands below the level of the water it is the dock of (709 On a Dock
    under the river above a fall, 1.08: water_of())."""
    rooms = heights.get("rooms") or {}
    return {d["room"]: round(float(d["level"]) - float(rooms[d["room"]]["floor"]), 3) for d in doc.get("docks") or []
            if "floor" in rooms.get(d["room"], {}) and float(rooms[d["room"]]["floor"]) < float(d["level"])}


def pier_decks(C, final, levels, reach_of, docks, over):
    """{room: its deck's top} for each room of water drawn as a deck over it (a pier, a dock, a landing:
    water_verdict.is_deck_room(), the client's MapPresentation.waterfront_deck(), FIX.73's "Yes, a deck over the water"): `over` (water_bake.DOCK_OVER) over the highest water under
    its rect, its own reach's or another's drawn into it (FIX.481: The Natural Pier on Celebrant 17143 and A Ruined Log Dock in the River
    Anduin 105885 stood at their own reach's level, their planks at it or 1.2 under the Anduin drawn over the room). The game stands the room
    there (GroundHeight.baked_floor()); its plate stays its water's level."""
    from bake.shared.common import f16_up
    from bake.shared.ctx import pt_of
    from bake.water.water_verdict import is_deck_room
    out = {}
    for rid in reach_of:
        r = C.rooms.get(rid)
        if str(rid).startswith("b") or rid in docks or r is None or not is_deck_room(r):
            continue
        w, s_, ww, hh = r["rect"]
        i0, j1 = pt_of(w, s_)
        i1, j0 = pt_of(w + ww, s_ + hh)
        sub = final[max(int(math.ceil(j0)), 0):int(j1) + 1, max(int(math.ceil(i0)), 0):int(i1) + 1]
        wet = sub[sub > 0]
        if wet.size:
            out[rid] = float(f16_up(float(levels[wet - 1].max()) + over))
    return out


def join(land, final, box, keep, plate, water_plate, reach, bed, still=None):
    """The land between a dock's footprint and the middle of its room of water (water_reach()) made that water, in place: its dry points
    labelled `reach` in `final`, the land let down to `bed` (SHEET_BED under the level), but a land plate's stand or a built cell (`keep`)
    other than the dock's own cell. Before it the two rooms' facing edges stayed a ridge of land and the dock's water a pool alone in it
    (17243 A Landing, the verifier: "the dock deck lies on dry grass", FIX.596). Returns the points made wet (water_verdict.dock_decks())."""
    import numpy as np
    from bake.shared.common import f16_down
    from bake.water.deck_plates import _points_of, _rect
    strip = water_reach(_rect(plate), _rect(water_plate)) if water_plate is not None else None
    if strip is None:
        return 0
    j0, j1, i0, i1 = _points_of(strip, box, land.shape)
    if j0 >= j1 or i0 >= i1:
        return 0
    held = keep[j0:j1, i0:i1].copy()
    mx, my = plate.get("middle") or plate["c"]
    c0, c1, c2, c3 = _points_of((mx - 0.5, my - 0.5, 1.0, 1.0), box, land.shape)
    held[max(c0 - j0, 0):max(c1 - j0, 0), max(c2 - i0, 0):max(c3 - i0, 0)] = False
    wet = (final[j0:j1, i0:i1] == 0) & ~held
    final[j0:j1, i0:i1][wet] = reach
    beds = np.where(wet, f16_down(np.float32(bed)), np.nan)
    land_mask.write(land, np.fmin(land[j0:j1, i0:i1], beds), win=(j0, j1, i0, i1), ceiling=beds, own_only=True, still=still)
    return int(wet.sum())
