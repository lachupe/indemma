"""A massif room's step into a fall: the land past that side is air (the user, 2026-11-22, at Durin's summit 38005: "a platform on the mountain with
cliffs dropping down west, north and east. Not some bulky edges first"). tools/massifs.py lays it after the plateau: the land past the side starts
well under the plateau and keeps falling, so the plateau ends in a cut face right on the side's line. Which rooms are falls: bake/water/falls.py."""
from __future__ import annotations

import math

import numpy as np

from bake.land import face_line
from bake.water.falls import is_fall
from bake.shared.exit_rule import walk_kind
from bake.shared.grid import FINE, east_cells, north_cells

DROP = 30.0           # units the land stands under the plateau right past the side's line, at the least
SLOPE = 0.25          # units a unit the limit keeps falling away from the line
REACH = 40.0          # units past the line the limit holds in full
EASE = 16.0           # units past REACH over which the land returns to its own
END = 2.0             # units a unit the limit rises past a side's end where no other drop continues it
COMPASS = ("north", "east", "south", "west")


def fall_room(room):
    """Whether a room is air one falls through: MMapper's DEATHTRAP flag and a fall's words (bake/water/falls.py is_fall())."""
    return bool(room.get("deathtrap")) and is_fall(room.get("name"), room.get("text"))


def in_air(faces):
    """Whether every face of an edge (side_compose.faces_of(): [(id, room, side)]) is a fall: no floor either side of the line, so no wall, fence, kit
    or course stands on it. A side shared with a room one can stand in stays that room's."""
    return bool(faces) and all(fall_room(room) for _, room, _ in faces)


def drop_sides(edges, faces_of):
    """{(room id, side)} of the sides a standing room steps off into a fall by."""
    out = set()
    for e in edges:
        faces = faces_of(e)
        if e.get("kind") != "closed" and len(faces) == 2 and fall_room(faces[0][1]) != fall_room(faces[1][1]):
            rid, _, side = faces[1] if fall_room(faces[0][1]) else faces[0]
            out.add((rid, side))
    return out


def between_drops(rid, side, drops):
    """Whether both sides that meet `side` at its corners are steps into a fall: a way on a platform's last edge, with no course to run on to."""
    across = ("east", "west") if side in ("north", "south") else ("north", "south")
    return all((rid, s) in drops for s in across)


def falls_of(inputs):
    """{room id} of the falls among the planes stage's deathtraps."""
    mp = inputs.get("map") or {}
    return {str(t) for t in inputs.get("deathtraps") or () if str(t) in mp and is_fall(mp[str(t)].get("name"), mp[str(t)].get("desc"))}


def letters(exits, falls):
    """The compass letters of a room's exits that step into a fall (`falls`: their ids), by bake/water/falls.py's walk_kind()."""
    return {d[0] for d, ts, fl in exits if d in COMPASS and walk_kind(fl, ts, lambda t: t in falls) == "death"}


def pad(inputs, rooms, least):
    """The cells round a massif's rooms its window needs: `least`, or the reach of the land past a drop."""
    falls, mp = falls_of(inputs), inputs.get("map") or {}
    return max(least, int(math.ceil((REACH + EASE) / 16.0))) if any(letters(mp.get(r, {}).get("exits", ()), falls) for r in rooms) else least


def land(h, ex, ny, rect, sides, floor, held):
    """The land `h` past the sides `sides` (letters) of the room at `rect` (x, y, w, h in cells; `ex`, `ny` each point's cells east and north): no
    higher than DROP under `floor` right past the line, falling on at SLOPE. It only lowers land, never inside the rect nor where `held` (walks,
    water, other rooms). Past REACH it eases back to the land's own; past a side's end with no drop beside it the limit rises at END, so the
    mountain beyond (a tower's rock) stays; round a corner between two drops the two limits meet."""
    x0, y0, w, hh = rect
    x1, y1 = x0 + w, y0 + hh
    out = h.copy()
    inside = (ex >= x0) & (ex <= x1) & (ny >= y0) & (ny <= y1)
    for L in sorted(sides):
        if L in "ns":
            past, along, lo, hi, at_lo, at_hi = (ny - y1 if L == "n" else y0 - ny) * 16.0, ex, x0, x1, "w", "e"
        else:
            past, along, lo, hi, at_lo, at_hi = (ex - x1 if L == "e" else x0 - ex) * 16.0, ny, y0, y1, "s", "n"
        below, above = np.maximum(lo - along, 0.0) * 16.0, np.maximum(along - hi, 0.0) * 16.0
        round_corner = np.where(below > 0, below if at_lo in sides else 0.0, above if at_hi in sides else 0.0)     # past an end another drop continues
        free_end = np.where(below > 0, 0.0 if at_lo in sides else below, 0.0 if at_hi in sides else above)        # past an end with no drop beside it
        off = np.maximum(past, round_corner)
        cap = floor - DROP - SLOPE * np.minimum(past, REACH) + END * free_end
        back = np.clip((off - REACH) / EASE, 0.0, 1.0)
        target = np.minimum(h, cap) * (1.0 - back) + h * back
        m = (past > 0.0) & (off < REACH + EASE) & ~inside & ~held
        out = np.where(m, np.minimum(out, target), out)
    return out


def level(h, ex, ny, rect, floor, kept):
    """The land `h` inside `rect` at `floor` right up to its lines, but where `kept` (a walk, water): a `flat` platform has no raised or sunken rim."""
    x0, y0, w, hh = rect
    on = (ex >= x0) & (ex <= x0 + w) & (ny >= y0) & (ny <= y0 + hh)
    p = np.pad(on, 1)
    spur = on & (p[:-2, 1:-1].astype(int) + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:] < 2)     # the wandering line's lone point past the edge: no tooth
    q = np.pad(h, 1, mode="edge")
    low = np.minimum.reduce((q[:-2, 1:-1], q[2:, 1:-1], q[1:-1, :-2], q[1:-1, 2:]))
    return np.where(spur & ~kept, low, np.where(on & ~kept, floor, h))


def lay(st, new, info, ex, ny, held, kept):
    """Every massif room's drops on the massif's land `new` (massifs.lay(), before its cuts); `kept` the walks and water."""
    for rid in sorted(st.rooms):
        sides = letters(info.get(rid, {}).get("exits", ()), st.falls)
        if sides and rid in st.planes:
            new = land(new, ex, ny, info[rid]["rect"], sides, st.planes[rid][0], held)
            new = level(new, ex, ny, info[rid]["rect"], st.planes[rid][0], kept) if st.entry.get("flat") else new
    return new


def air_cells(shape, box, inputs):
    """Bool on the fine grid: the whole cells of the falls. heights.json keeps a fall's floor and core for the client (where a figure is drawn); they are
    no land to hold, and the land's late passes that raise land (the hand's summits and horns) raise none here."""
    out = np.zeros(shape, bool)
    falls = falls_of(inputs or {})
    for s in (inputs or {}).get("specs") or ():
        if str(s["id"]) in falls:
            x, y, w, hh = s["rect"]
            i0, i1 = int(round((x - box["west"] + 0.5) * FINE)), int(round((x + w - box["west"] + 0.5) * FINE))
            j0, j1 = int(round((box["north"] + 0.5 - y - hh) * FINE)), int(round((box["north"] + 0.5 - y) * FINE))
            out[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)] = True
    return out


def cut_again(fine, box, inputs, rows, massif_rooms, held):
    """Every massif room's drops once more on the land `fine` (in place), after the passes that raise land over them (a hand's horn seated on the room:
    LH.H2 at 38005 rose round the falls' cores and left them as notches). `rows`: heights.json's rooms; `held`: what stays. Returns the points lowered."""
    out = np.zeros(fine.shape, bool)
    falls, mp = falls_of(inputs or {}), (inputs or {}).get("map") or {}
    rects = {str(s["id"]): tuple(s["rect"]) for s in (inputs or {}).get("specs") or ()}
    for rid in sorted(massif_rooms):
        sides = letters(mp.get(rid, {}).get("exits", ()), falls)
        if not sides or rid not in rects or "floor" not in rows.get(rid, {}):
            continue
        x, y, w, hh = rects[rid]
        pad_ = (REACH + EASE) / 16.0 + 1.0
        i0, i1 = max(int((x - pad_ - box["west"] + 0.5) * FINE), 0), min(int((x + w + pad_ - box["west"] + 0.5) * FINE) + 1, fine.shape[1])
        j0, j1 = max(int((box["north"] + 0.5 - y - hh - pad_) * FINE), 0), min(int((box["north"] + 0.5 - y + pad_) * FINE) + 1, fine.shape[0])
        jj, ii = np.mgrid[j0:j1, i0:i1]
        ex, ny = east_cells(box, ii), north_cells(box, jj)
        we, wn = face_line.warp(ex * 16.0, ny * 16.0)                # the same wandering line massifs.lay() cut
        h = fine[j0:j1, i0:i1].astype(np.float64)
        new = land(h, ex - we / 16.0, ny - wn / 16.0, rects[rid], sides, float(rows[rid]["floor"]), held[j0:j1, i0:i1])
        low = new < h - 1e-3
        fine[j0:j1, i0:i1] = np.where(low, new, h).astype(fine.dtype)
        out[j0:j1, i0:i1] |= low
    return out
