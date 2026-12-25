"""A hand `set_in` statement's orders for the story solve (FIX.618 (a)): the rooms across each named side of a set-in room stand over it
by the statement's height, as `above` rows story_begin() solves and heights.json reports (and bake/tools/verify.py statement_faults() reads
back). The face and the land beyond stay the side facts' (bake/side_plan/side_facts.py set_in_facts(), tools/room_planes.py)."""
from __future__ import annotations

from bake.shared import exit_rule
from bake.inputs import hand_layers
from bake.shared.grid import rect_overlaps
from bake.shared.meet import on_one_line
from bake.inputs.rect_points import rect_of

SET_IN_SIDES = ("north", "east", "south", "west")
SET_IN_LEAST = 0.05                     # cells: a set_in orders only the rooms sharing its side over this length (tools/room_planes.py's)
SET_IN_VEC = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}


def set_in_across(rooms, room, side, rects=None):
    """The rooms across `side` of `room` for a set_in (any storey: story_begin() keeps those on the land): their rects share that side over
    SET_IN_LEAST or more, and no compass way between the two is walked (a walk is no face, as tools/room_planes.py skips it; a CLIMB is a
    face's way and counts as none). `rects`: a cache {id: rect} filled here. Sorted ids."""
    if rects is None:
        rects = {}
    if not rects:
        rects.update({i: rect_of(r) for i, r in rooms.items() if r.get("rect") or ("x" in r and "y" in r)})
    if room not in rects:
        return []
    a = rects[room]
    vx, vy = SET_IN_VEC[side]
    cx, cy = a[0] + a[2] / 2.0, a[1] + a[3] / 2.0
    reach = max(a[2], a[3]) + 4.0
    out = []
    for j, b in rects.items():
        if j == room:
            continue
        bx, by = b[0] + b[2] / 2.0, b[1] + b[3] / 2.0
        if abs(bx - cx) > reach or abs(by - cy) > reach:
            continue
        ox, oy = rect_overlaps(a, b)
        along, gap, ahead = (ox, oy, (by - cy) * vy) if vy else (oy, ox, (bx - cx) * vx)
        if along < SET_IN_LEAST or not on_one_line(gap, 0.0) or ahead <= 0.0:
            continue
        walked = any(direction in SET_IN_VEC and exit_rule.is_exit(flags) and "CLIMB" not in flags and other in targets
                     for one, other in ((room, j), (j, room)) for direction, targets, flags in rooms[one].get("exits") or ())
        if not walked:
            out.append(j)
    return sorted(out, key=str)


def story_set_in(raw, rooms, rects=None):
    """A hand `set_in` statement (heights_hand.json, SPEC section 5): {id, kind "set_in", rooms [X...], sides [north|east|south|west...],
    by_at_least, reason, author, made, request?}: the rooms are set into the land, which rises round them on those sides by at least
    `by_at_least`, as a face (the user, 2026-10-21, of the Great Gates: "hand exception in bake"; a miniature's flat terrace,
    surface_bake.miniature_terraces(), stays the rule for every other place). The story holds it as its own `above` orders: every room
    across a named side (set_in_across()) stands over the set-in room by `by_at_least` (FIX.618 (a): before, only the planes stage read
    it, room middle to room middle, and the rims stayed where the story's walks put them, MAPEDIT.951's dale 3-6 under its rims, patched by
    hand `above` rows HS.708-715). The face and the land beyond stay the side facts' (tools/side_facts.py set_in_facts(): a hand cliff up
    on each named side, which tools/room_planes.py orders as well). A row of a room not on the land (a miniature's realised room) is left
    out by story_begin(). Returns (the `above` entries, each with `set_in` its side, and the refused row or none)."""
    entry = {"id": str(raw.get("id", "")), "kind": "set_in", "rooms": [str(r) for r in (raw.get("rooms") or [])],
             "sides": list(raw.get("sides") or []), "by_at_least": raw.get("by_at_least"), "storey": False,
             "reason": str(raw.get("reason") or ""), "author": str(raw.get("author") or ""), "made": str(raw.get("made") or ""),
             "request": str(raw.get("request") or "")}
    why = None
    if (not entry["rooms"] or len(set(entry["rooms"])) != len(entry["rooms"]) or not entry["sides"]
          or any(side not in SET_IN_SIDES for side in entry["sides"]) or not isinstance(entry["by_at_least"], (int, float))
          or entry["by_at_least"] <= 0):
        why = "malformed"
    elif not hand_layers.provenance_ok(entry):
        why = "no reason"
    elif any(r not in rooms for r in entry["rooms"]):
        why = "no such room"
    if why:
        return [], [dict(entry, held=False, why=why)]
    rows, set_in = [], set(entry["rooms"])
    for room in entry["rooms"]:
        for side in entry["sides"]:
            for across in set_in_across(rooms, room, side, rects):
                if across not in set_in:
                    rows.append(dict(entry, kind="above", rooms=[across, room], by_at_least=float(entry["by_at_least"]), set_in=side))
    return rows, []
