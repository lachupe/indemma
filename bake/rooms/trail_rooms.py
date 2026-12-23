"""Trail rooms and their ways for the ground's paint (FIX.500).

A room is a trail room when its name says so (TRAIL_NAME, decided by Fable 2026-11-14), whatever its terrain: before, the paint drew a
trail only where an exit carried MUME's ROAD flag (surface_paint.way_of()), so 475 trail-named rooms on the land (101 of them hills,
115023 "An Overgrown Trail around the Hills") wore only the faint trace of an unmarked walk. And a compass way between two rooms that do not
meet (4920 west to 4921, three cells apart) had no corridor (surface_corridors.walked_pairs() pairs touching rooms only), so no path at all,
even between two trail rooms: far_ways() gives those ways' lines for the paint, over the land between, where both rooms are trail rooms.

The paint only: no corridor is carved for a far way (the land between keeps its heights), and the room floor's road (MapPresentation.roads())
is not touched, so the two ways' systems double nowhere they did not before (FIX.490 part 3).
"""
from __future__ import annotations

import math
import re

import numpy as np

from bake.shared import exit_rule, grid
from bake.shared import words

# The words (built on bake/shared/words.py's pattern(); kept here, not in words.py, which every stage from `read` imports, so that they bake only the
# paint). A room whose NAME says it is a trail: "An Overgrown Trail around the Hills", "Farm Track", "Cart Tracks through the Field", and
# where paths or trails meet ("Joining of Paths", "Meeting of the Trails", "Intersecting Paths": MAPEDIT.802, 593, the plural was not read);
# not a room beside, off or overlooking one ("Off the Track", "Hills above a Track", "Beside the Intersection of Trails", "Hill Overlooking a
# Trail"), an animal's tracks ("Bear Tracks on the Grass", "Cluster of Tracks": "tracks" alone stays footprints) or a row of trees ("A Track
# of Rowans").
TRAIL_NAME = re.compile(r"\b(?:trail|path|footpath|pathway)s?\b|\btrack\b|\b(?:cart|farm|wagon|old) tracks\b", re.I)
NOT_TRAIL_NAME = re.compile(r"\b(?:off|beside|above|below|near|by|over|under|from|overlooking) (?:the |a |an )?(?:[\w-]+ ){0,2}"
                            r"(?:trail|path|track|footpath|pathway)s?\b|\b(?:track|trail|path)s? of\b", re.I)
# Grass the words say grows there (decided by Fable 2026-11-14: a HILLS room so worded shows grass, not the hills' bare earth), unless the
# two words before deny it ("no grass", "little grass", "the grass has withered" reads "withered" after: not denied, a rare miss).
GRASS = words.pattern(r"grass\w*|overgrown|meadows?|turf|sward")
GRASS_DENIED = re.compile(r"\b(?:no|little|sparse|scant|scarce|without|barely|hardly|dead|withered|dry|brown|patchy|thin|few)\W+(?:\w+\W+)?$", re.I)
# terrains of the land's own ground: a trail-named room in a city or indoors keeps what the ROAD flags give it (paving), one in the water none
TRAIL_TERRAINS = frozenset(("FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD"))
FAR_GAP = 3.0          # cells: the most land between two rooms' rects that a far way's trail crosses (PathRules' MOST_FREE free cells)
GRASSY_STONY = 0.15    # the stony class of a HILLS room whose words say grass (0.5 otherwise): grass shows, a little earth still reads as hill


def trail_name(name):
    """Whether a room's name says the room is a trail (not a room beside one, nor an animal's tracks)."""
    name = name or ""
    return bool(TRAIL_NAME.search(name)) and not NOT_TRAIL_NAME.search(name)


def trail_room(r):
    """Whether room record `r` (surface_plates.make_rooms()) is a trail room of the land: its name says trail, on the land's own ground."""
    return r is not None and r.get("kind") != "bridge" and r.get("terrain") in TRAIL_TERRAINS and trail_name(r.get("name"))


def grassy(text):
    """Whether words say grass grows there: a grass word not denied by the two words before it ("little grass", "no grass")."""
    text = text or ""
    for m in GRASS.finditer(text):
        if not GRASS_DENIED.search(text[max(m.start() - 40, 0):m.start()]):
            return True
    return False


def hills_stony(r):
    """The stony paint class of a HILLS room (not rock): GRASSY_STONY where its words say grass, else half."""
    return GRASSY_STONY if grassy(r.get("name")) or grassy(r.get("desc")) else 0.5


def _gap(ra, rb):
    """The land between two rooms' rects in cells (the larger of the two axes' gaps; 0 or less where they meet)."""
    (aw, a_s, aww, ahh), (bw, b_s, bww, bhh) = ra["rect"], rb["rect"]
    gx = max(bw - (aw + aww), aw - (bw + bww))
    gy = max(b_s - (a_s + ahh), a_s - (b_s + bhh))
    return max(gx, gy)


def far_pairs(rooms, way_of):
    """The compass ways between two rooms of `rooms` whose rects do not meet, at most FAR_GAP cells of land apart, both ends trail rooms (a
    trail name, or the way a trail by the ROAD flags: `way_of(ra, rb)` not ""), neither a water room: [(a, b)] sorted, a < b by id."""
    out = set()
    for i, r in rooms.items():
        for direction, targets, flags in r.get("exits", []):
            if direction not in ("north", "east", "south", "west") or not exit_rule.is_exit(flags):
                continue
            for t in targets:
                o = rooms.get(t)
                if o is None or t == i or "water" in (r.get("cls"), o.get("cls")):
                    continue
                if grid.rects_meet(r["rect"], o["rect"]) or _gap(r, o) > FAR_GAP + 1e-6:
                    continue
                if way_of(r, o) or (trail_room(r) and trail_room(o)):
                    out.add(tuple(sorted((i, t), key=int)))
    return sorted(out, key=lambda k: (int(k[0]), int(k[1])))


def far_line(pa, pb, index=None):
    """A far way's centre line (global points) from plate `pa`'s centre to `pb`'s, straight (the paint smooths and meanders it); None where it
    crosses a room of water on the way (`index`, a surface_plates.RectIndex, in cells)."""
    A = np.array([pa["ci"], pa["cj"]], np.float64)
    B = np.array([pb["ci"], pb["cj"]], np.float64)
    if index is not None:
        n = 16
        for t in np.linspace(0.0, 1.0, n + 1)[1:-1]:
            x, y = pa["cx"] + (pb["cx"] - pa["cx"]) * t, pa["cy"] + (pb["cy"] - pa["cy"]) * t
            hit = index.at(x, y)
            if hit is not None and hit.get("cls") == "water":
                return None
    return np.array([A, B], np.float64)


def far_records(C, way_of):
    """The far ways as corridor-like records for surface_paint._edge_lines(): {"a", "b", "line"} with the line from far_line()."""
    recs = []
    for a, b in far_pairs(C.rooms, way_of):
        pa, pb = C.plate_by_id.get(a), C.plate_by_id.get(b)
        if pa is None or pb is None:
            continue
        ra, rb = C.rooms[a], C.rooms[b]
        line = far_line({**pa, "cx": ra["cx"], "cy": ra["cy"]}, {**pb, "cx": rb["cx"], "cy": rb["cy"]}, getattr(C, "index", None))
        if line is not None and math.isfinite(float(line.sum())):
            recs.append({"a": a, "b": b, "line": line})
    return recs
