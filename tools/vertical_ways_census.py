#!/usr/bin/env python3
"""A read-only census of the vertical ways' footprints (block B10, FIX.606), end by end, in three classes:

  opening_off_plate   a way down whose opening (HOLE_REACH 2.15 round the way's pivot, HOLE_MARGIN 0.5 inside the rim) is not at the rules' spot
                      on the plate the bake sized for its room (surface.json `plates`). The BAKE decides the spot (bake/vertical_ways.py: the
                      rules, the plate grown to hold it by the planes stage, the nearest fit where it still does not, written as the plate's
                      `openings`): this census reads that record (`recorded` true) and compares it with the rules' spot. `moved`: the bake
                      put the way off the rules' spot onto the plate; `nowhere`: no spot of the plate holds the opening (the way stands at the
                      plate's middle). A world with no record (a bake before B10 step a): the census mirrors the fit as the game used to;
  arrow_buried        a way's arrow (the way down's opening point at the floor, 0.35 over it) under the ground of the cave shell: the highest top
                      of the shell's floor or rock cap over its plan point is above the arrow (clearance < 0: MAPEDIT.1260 118893, MAPEDIT.1262
                      118904, arrows in the stone). Shell rooms only (cave_shell.bin); a land room's arrow needs the land mesh, not read here;
  piece_into_neighbour the way piece's box (the footprint of its kind turned by its facing and boxed square, RoomLayout.stairwell_rect()) crosses
                      the rectangle of another room of the same frame and storey by more than PIECE_CROSS units on both axes (a ladder of the room
                      north sticking through this room: MAPEDIT.1211 109518).

What is mirrored from the game, in Python from the bake's outputs (edges.json.gz, surface.json, cave_shell.bin, the map): RoomGround.plate_from(),
opening_on() and the fit (bake/vertical_ways.py now: the bake's own); RoomWays.place_in_corner(), place_against(), place_in_slot(), corner_of(),
facing_to(), SIZES, hole(), hatch(); RoomLayout.toward_side(), inside_stand(), shorter_walk(), turned_rect(), exit_turn(), stairwell_rect().
NOT mirrored (a way placed by them may stand elsewhere in the game): a hand's `place`, a way over the ground (GroundWays), the way of a room
linked to the way up under it (linked()), a stairwell well of two ways, off_deck_way(), arrange()'s clearing of the two ways of a room, and
RoomWays.wall_depths() (the catalogue's boundary and masonry): the depths of a plated room's sides are WALL_OPEN (0.3, WALL_KIT 1.25 for a
city plate), a shell room's WALL_NATURAL 2.9 on a closed side and WALL_OPEN on a side with an open level exit, a built room's WALL_KIT. The way's
kind is the edge's `way_kind` (a kind the game has no size for is a flight, as RoomWays.SIZES.get(kind, stairs)).

Reads the world's own files and the map. Writes nothing.

    python3 tools/vertical_ways_census.py [--world=DIR] [--room=ID ...] [--json]

The map-wide counts are report-only bands in data/count_bands.json (vertical_ways_*): a line each, never a failure.
"""
from __future__ import annotations

import argparse
import gzip
import json
import math
import os
import re
import sys
import time

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.paths import ROOT  # noqa: E402

CLASSES = ("opening_off_plate", "arrow_buried", "piece_into_neighbour")

# --- RoomGround and the rules, moved to the bake (bake/vertical_ways.py: one implementation) -----------------------------------------
from bake import vertical_ways  # noqa: E402
from bake.vertical_ways import (  # noqa: E402,F401
    BACK_TURNS, BEARINGS, EXIT_FACING, FEATURE_WORDS, GRID, HOLE_MARGIN, HOLE_REACH, HOLE_STEP, LANDING, NORMALS, OWN_KIND, RUNS, SEAM_AT,
    SEAM_DEPTH, SEAM_HALF, SHORTEST_RUN, SIDE_CLEAR, SIDE_NAMES, SIZES, SLOTS, STAND_EDGE, STAND_LEAN, STAND_NEAR, STUB_RADIUS, WALL_KIT,
    WALL_NATURAL, WALL_OPEN, Table, corner_of, facing_to, hole_of, inside_stand, nearest_opening, opening_local, opening_on, open_sides,
    piece_box, place_against, place_in_corner, place_in_slot, plate_from, radius_toward, shell_anchor, shell_depths, shorter_walk, snap,
    to_room, toward_side, turn_of)
from bake.vertical_ways import fit_on_plate as hole_on_plate  # noqa: E402,F401  (the search the game had: the bake's now)

# --- the census's own measures ----------------------------------------------------------------------------------------------------------
ARROW_UP = 0.35          # units over the floor a way's arrow stands (map_room_view.gd: the point + Vector3.UP * 0.35)
CAP_OVER = 6.0           # units over the floor, the highest a shell top counts as the ground of the way's cell
PIECE_CROSS = 0.3        # units a piece's box must cross another room's rectangle on both axes to count
FLAT = 0.4               # |normal's up| of a floor or cap triangle, at least
FLOOR, WALLS, RIM_CAP, HIGH, DARK = 0, 1, 2, 3, 4


class World(Table):
    """The bake's Table (rooms, open level exits, vertical ends: bake/vertical_ways.py) of a world folder, with its plates and the map's names."""

    def __init__(self, world_dir):
        from bake import mapxml
        with open(os.path.join(world_dir, "surface.json")) as handle:
            self.plates = json.load(handle).get("plates", {})
        super().__init__(vertical_ways.read_table(world_dir), mapxml.read_map(mapxml.default_map()))


def spot_of(w, k, direction, far, kind, shell):
    """The anchor the rules give the way (RoomLayout.placed_ways()'s plain path): its corner, a plated room's stand spot, a way down at the
    bake's record on its plate (surface.json plate `openings`, bake/vertical_ways.py write()); a world with no record: the spot the bake's
    fit (vertical_ways.fit_on_plate(), the search the game had) would give. Returns (anchor, how: "kept" | "moved" | "nowhere" | "")."""
    plate_row = w.plates.get(k)
    city = plate_row is not None and plate_row.get("class") == "city"
    if shell or plate_row is None:
        depths = vertical_ways.depths_of(w, k, city, shell)
        _side, _doors, placed = vertical_ways.placed_by_rules(w, k, direction, far, kind, depths if shell else [WALL_KIT] * 4)
        return placed, ""
    placed = vertical_ways.rules_anchor(w, k, direction, far, kind, city)
    how = ""
    if direction == "down":
        plate = plate_from(plate_row, w.middle(k))
        rec = (plate_row.get("openings") or {}).get("down")
        if rec:
            at = (rec[0], rec[1])
            how = ("kept" if math.hypot(at[0] - placed["at"][0], at[1] - placed["at"][1]) < 0.01 else "moved") if opening_on(plate, at) else "nowhere"
            placed = dict(placed, recorded=True)
        else:
            at, how = hole_on_plate(plate, placed["at"])
        placed = dict(placed, at=(at[0], at[1]))
    return placed, how


# --- the shell ---------------------------------------------------------------------------------------------------------------------------

def tops_over(view, x, z, floor):
    """The highest top of the shell's ground (floor and rock cap faces, facing up) over plan point (x east, z south) below floor + CAP_OVER, or
    None where no such face covers it. (tools/cave_shell_census.py's reading of the file's tiles.)"""
    import cave_shell_census as C
    best = None
    px, pz = np.array([x]), np.array([z])
    for b in (C.FLOOR, C.RIM_CAP):
        if b not in view:
            continue
        v, t = view[b]
        t = C.near_box(v, t, x, z, x, z, pad=0.5)
        if not len(t):
            continue
        t = t[C.face_up(v, t) >= FLAT]
        if not len(t):
            continue
        inside, h = C.covered(px, pz, v, t)
        hs = h[inside & (h < floor + CAP_OVER)]
        if hs.size:
            top = float(hs.max())
            best = top if best is None else max(best, top)
    return best


def census(world_dir, rooms=None, say=None):
    """{"counts": {class: rooms}, "rows": [...], "ends": n, "shell_ends": n, "plated_ends": n} over every vertical way end."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import cave_shell_census as C
    from bake.cave_shell import rooms as R
    w = World(world_dir)
    shell = C.ShellFile(os.path.join(world_dir, "cave_shell.bin"))
    pilot = os.path.join(ROOT, "data", "cave_shell_pilot.json")
    edges = os.path.join(world_dir, "edges.json.gz")
    shell_rooms, floors = {}, {}
    for frame in sorted(shell.frames):
        place = R.load(frame, edges, None, pilot)
        for k, r in place.rooms.items():
            if r.shell:
                shell_rooms[k] = (frame, r)
        if say:
            say(frame)
    ends = w.ends()
    rows, views = [], {}
    n_shell = n_plated = 0
    for k, direction, far, kind in ends:
        if rooms and k not in rooms:
            continue
        is_shell = k in shell_rooms
        anchor, how = spot_of(w, k, direction, far, kind, is_shell)
        frame, west, south, wd, ht, storey, _floor = w.rect[k]
        mx, my = w.middle(k)
        if k in w.plates and not is_shell:
            n_plated += 1
            if direction == "down":
                plate = plate_from(w.plates[k], (mx, my))
                rules = vertical_ways.rules_spot(w, k, direction, far, kind, w.plates[k].get("class") == "city")
                if how in ("moved", "nowhere"):
                    rows.append({"class": "opening_off_plate", "room": k, "dir": direction, "kind": kind, "frame": frame,
                                 "what": {"rules_spot": [round(rules[0], 2), round(rules[1], 2)], "game_spot": [round(anchor["at"][0], 2), round(anchor["at"][1], 2)],
                                          "outcome": how, "recorded": bool(anchor.get("recorded")), "widest_rim": round(max(plate["r"]), 2)}})
        if is_shell:
            n_shell += 1
            sframe, r = shell_rooms[k]
            key = (sframe, r.storey)
            if key not in views:
                views[key] = shell.storey(sframe, r.storey)
                C._boxes.clear()
            cx, cy = r.centre
            if direction == "down":
                lx, lz = opening_local(anchor)
                ex, ny = to_room(direction, anchor, (lx, lz))
            else:
                ex, ny = anchor["at"]
            x, z = cx + ex, -(cy + ny)
            top = tops_over(views[key], x, z, r.floor)
            if top is not None:
                clearance = (r.floor + ARROW_UP) - top
                if clearance < 0.0:
                    rows.append({"class": "arrow_buried", "room": k, "dir": direction, "kind": kind, "frame": sframe,
                                 "what": {"clearance": round(clearance, 2), "ground_top": round(top, 2), "floor": round(r.floor, 2),
                                          "at": [round(ex, 2), round(ny, 2)]}})
        box = piece_box(direction, anchor)
        mine = (mx * GRID, my * GRID)
        b = (box[0] + mine[0], box[1] + mine[1], box[2] + mine[0], box[3] + mine[1])
        hit = []
        for o in w.by_frame.get((frame, storey), ()):
            if o == k:
                continue
            _f, ow, os_, owd, oht, _st, _fl = w.rect[o]
            ox0, oy0, ox1, oy1 = ow * GRID, os_ * GRID, (ow + owd) * GRID, (os_ + oht) * GRID
            if min(b[2], ox1) - max(b[0], ox0) > PIECE_CROSS and min(b[3], oy1) - max(b[1], oy0) > PIECE_CROSS:
                hit.append(o)
        if hit:
            rows.append({"class": "piece_into_neighbour", "room": k, "dir": direction, "kind": kind, "frame": frame,
                         "what": {"into": sorted(hit), "pivot": [round(anchor["at"][0], 2), round(anchor["at"][1], 2)], "size": list(anchor["size"])}})
    counts = {c: len({r["room"] for r in rows if r["class"] == c}) for c in CLASSES}
    holds_nowhere = len({r["room"] for r in rows if r["class"] == "opening_off_plate" and r["what"]["outcome"] == "nowhere"})
    return {"ends": len(ends), "shell_ends": n_shell, "plated_ends": n_plated, "counts": counts, "holds_nowhere": holds_nowhere, "rows": rows}


def bands(counts):
    """The report-only band lines of data/count_bands.json, one a class: never a failure."""
    from bake import count_bands
    say = "vertical ways %s: %d rooms"
    return [count_bands.check("vertical_ways_opening_off_plate", counts["opening_off_plate"], say % ("opening_off_plate", counts["opening_off_plate"]))[1],
            count_bands.check("vertical_ways_arrow_buried", counts["arrow_buried"], say % ("arrow_buried", counts["arrow_buried"]))[1],
            count_bands.check("vertical_ways_piece_into_neighbour", counts["piece_into_neighbour"], say % ("piece_into_neighbour", counts["piece_into_neighbour"]))[1]]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder of cave_shell.bin, edges.json.gz and surface.json")
    ap.add_argument("--room", action="append", help="only the ends of this room (repeatable)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    started = time.time()
    out = census(args.world, set(args.room) if args.room else None)
    out["seconds"] = round(time.time() - started, 1)
    if args.json:
        print(json.dumps(out, indent=1))
        return 0
    print("vertical ways census: %d ends (%d in shell rooms, %d in plated rooms), %.1f s" % (out["ends"], out["shell_ends"], out["plated_ends"], out["seconds"]))
    for line in bands(out["counts"]):
        print("  " + line)
    print("  opening_off_plate of which the plate holds the opening nowhere: %d rooms" % out["holds_nowhere"])
    for c in CLASSES:
        ids = sorted({r["room"] for r in out["rows"] if r["class"] == c}, key=lambda s: (len(s), s))
        print("%s: %s" % (c, " ".join(ids[:400]) + (" ..." if len(ids) > 400 else "")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
