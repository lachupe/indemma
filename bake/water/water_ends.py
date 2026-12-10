"""FIX.369 + FEAT.197: the open river end (water_verdict.closed_sides() asks it), split out of water_verdict.py (file sizes)."""
from __future__ import annotations

import numpy as np

from bake.land.water_rules import BRIDGE_GAP
from bake.water.rect_faces import faces_across

## A hand course (rivers_hand.json) leaves a room's side when its end lies this far (cells) off the side's line, inside the side's span.
COURSE_LEAVES = 0.75
## R6 leaves this much (cells) of a closed side's strip out at a corner an open river end joins: there the river's own channel and its bank
## (the course's cut) turn away through the end, and the closed bank, full up to the corner, is not the land a player stands on beside the water.
OPEN_CLEAR = 0.25


def open_corners(zones):
    """[[room, side, perp]] the closed sides of `zones` (closed_sides()) whose corner towards the side `perp` is an open river end: shipped in water.json for R6."""
    return [[z["room"], z["side"], perp] for z in zones for perp in z.get("open", ())]


def clear_of_open_ends(strip, side, perps, fine):
    """`strip` (the land points across a closed side, north to south or west to east) without the OPEN_CLEAR stretch at each corner towards a side in `perps` (an open river end)."""
    n = int(round(OPEN_CLEAR * fine))
    first, last = ("north", "south") if side in ("west", "east") else ("west", "east")
    if first in perps:
        strip = strip[n:]
    if last in perps:
        strip = strip[:len(strip) - n] if len(strip) > n else strip[:0]
    return strip


def open_river_end(rid, side, water, ends):
    """FIX.369 + FEAT.197: whether `side` of the room of water `rid` is an OPEN RIVER END, not a closed side: a hand course (`ends["hand"]`: lists of
    (x, y) in cells, rivers_hand.json) leaves through the side, the room is under the open sky (not an enclosed terrain, not under water) and no
    room of any kind lies across the side (`ends["rects"]`: every room's rect, bridges and docks too). There the river runs on into the course:
    no bank, no face. Water behind a side is no reason (the first trial opened ends with nothing beyond, and the water stood over drops); without
    a course the closed rule holds."""
    from bake.water import water_verdict as V
    if not ends or not ends.get("hand"):
        return False
    r = water[rid]
    if r.get("terrain") in ends.get("enclosed", ()) or r.get("natural"):
        return False
    rect = tuple(r["rect"])
    # (a course leaving through the side first: it is rare, and the room across test runs over every room's rect; both are pure tests,
    # so the order changes nothing but the time: bake-speed 4c, 39 M rect tests a stage before)
    if not _course_leaves(rect, side, ends["hand"]):
        return False
    return not any(faces_across(rect, side, o, BRIDGE_GAP) for o in ends.get("rects", ()))


def _course_leaves(rect, side, hand):
    """Whether an end of a hand course in `hand` leaves room rect `rect` through `side` (open_river_end())."""
    w, s, ww, hh = rect[:4]
    for path in hand:
        for x, y in (path[0], path[-1]):
            dx, dy = (x - w - ww / 2) / (ww / 2), (y - s - hh / 2) / (hh / 2)
            if (side in ("west", "east")) != (abs(dx) >= abs(dy)):      # the end lies out of the side it is nearest to in the room's own measure
                continue
            if side in ("west", "east"):
                edge = w if side == "west" else w + ww
                if abs(x - edge) <= COURSE_LEAVES and s - 1e-6 <= y <= s + hh + 1e-6:
                    return True
            else:
                edge = s if side == "south" else s + hh
                if abs(y - edge) <= COURSE_LEAVES and w - 1e-6 <= x <= w + ww + 1e-6:
                    return True
    return False


def open_end_facts(rooms, traps, bridges, inputs):
    """`ends` of closed_sides() for the bake (water_bake.closed_side_banks()): the enclosed terrains, every room's rect (traps and bridges too),
    the hand's courses (inputs["rivers"] points)."""
    from bake.shared.common import ENCLOSED, ENCLOSED_TERRAIN
    return {"enclosed": set(ENCLOSED) | set(ENCLOSED_TERRAIN) | {"UNDERWATER"},
            "rects": [tuple(r["rect"]) for r in list(rooms.values()) + list(traps.values()) + list(bridges.values())],
            "hand": [rv["points"] for rv in inputs.get("rivers") or [] if rv.get("points")]}


def closed_faults(land, box, plates, heights, doc, levels, bank=None, share=None):
    """R6: {"bank": [(room, side, share)], "letter": [(room, side)], "listed": [(room, side)]}: closed sides whose land (the strip of points
    just across the room's rect, the neighbour's edge) stands `bank` over the water along `share` of the side, whose letter in heights.json
    `sides` is not C, and which the room's `closed` does not list."""
    from bake.water import water_verdict as V
    SIDES, _points_of, _rect, step_of, listed_sides = V.SIDES, V._points_of, V._rect, V.step_of, V.listed_sides
    np = V.np
    bank = V.CLOSED_BANK if bank is None else bank
    share = V.CLOSED_SHARE if share is None else share
    out = {"bank": [], "letter": [], "listed": []}
    rooms = heights.get("rooms") or {}
    open_at = {}
    for rid, side, perp in doc.get("open_corners") or []:       # (the corners an open river end joins: water_ends.OPEN_CLEAR)
        open_at.setdefault((str(rid), side), set()).add(perp)
    for rid, side in listed_sides(doc):
        plate, hroom, reach = plates.get(rid), rooms.get(rid), (doc.get("rooms") or {}).get(rid)
        if plate is None or reach is None or not (0 < int(reach) < len(levels)):
            continue
        level = float(levels[int(reach)])
        j0, j1, i0, i1 = _points_of(_rect(plate), box, land.shape)
        if j0 >= j1 or i0 >= i1:
            continue
        # the strip of points across the side: one point beyond the rect's edge
        if side == "north" and j0 > 0:
            strip = land[j0 - 1, i0:i1]
        elif side == "south" and j1 < land.shape[0]:
            strip = land[j1, i0:i1]
        elif side == "west" and i0 > 0:
            strip = land[j0:j1, i0 - 1]
        elif side == "east" and i1 < land.shape[1]:
            strip = land[j0:j1, i1]
        else:
            continue
        strip = clear_of_open_ends(strip, side, open_at.get((rid, side), ()), V.FINE)
        held = float((strip.astype(np.float32) >= level + bank - step_of(level + bank)).mean()) if strip.size else 1.0
        if held < share:
            out["bank"].append((rid, side, held))
        if hroom is not None:
            letters = hroom.get("sides") or ""
            k = SIDES.index(side)
            if len(letters) > k and letters[k] != "C":
                out["letter"].append((rid, side))
            if side[0] not in (hroom.get("closed") or ""):
                out["listed"].append((rid, side))
    return out


def marsh_labels(reaches, rooms_all):
    """(labels, rects) of the marsh by the one marsh rule (marsh.is_marshy): the labels (reach index + 1) of the reaches holding a marshy
    room and the marshy rooms' rects, whose pools a closed side never takes (closed_cut())."""
    from bake.water import marsh
    marshy = {rid for rid, r in rooms_all.items() if marsh.is_marshy(r)}
    return (np.array(sorted(k + 1 for k, x in enumerate(reaches) if marshy.intersection(x.get("rooms") or ())), np.int64),
            [tuple(rooms_all[rid]["rect"]) for rid in sorted(marshy) if rooms_all[rid].get("rect") is not None])


def closed_cut(lab, reach, out_u, inset, d_low, d_high, hold, cut_out, marsh_lab=(), marsh_in=None):
    """The water a closed side takes back (water_bake.closed_side_banks()): within `cut_out` of the side, off the held middle, its own reach's
    (`lab` is reach index + 1) and any other water but a marsh's: another reach holding a marshy room (`marsh_lab`, marsh_labels()) keeps
    its pools (11902 beside 11907's side), and nothing inside a marshy room's rect (`marsh_in`, bool) is cut, even of the side's own reach
    (12190 Marshy Ground shares the Forglanduin's reach: 12189's west side took 16 of its 17 pools). A channel or course point at the side
    goes as before (8197 River: keeping those left a spur over a drop)."""
    ours = (lab == reach + 1) | ~np.isin(lab, np.asarray(marsh_lab, np.int64))
    if marsh_in is not None:
        ours &= ~marsh_in
    return (lab > 0) & ours & (out_u > -inset) & (out_u < cut_out) & (d_low >= 0) & (d_high >= 0) & ~hold
