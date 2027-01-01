#!/usr/bin/env python3
"""A read-only census of the vertical ways' footprints (block B10, FIX.606, FIX.795), end by end, in three classes, read off the way records
the bake wrote (data/world/ways.json.gz, bake/ways/way_records.py: the rules placed every way once, in bake/steps/bake_ways.gd; this census
recomputes no spot):

  opening_off_plate   a way down the rules stood on its plate (`fit_plate`) away from their own spot: `moved` the plate search put it
                      elsewhere to hold its opening outline (RoomGround.opening_on()), `nowhere` no spot
                      of the plate holds it (the way stands at the plate's middle);
  arrow_buried        a way's arrow (its mouth's plan point, the record's `arrow_off`, 0.35 over the floor) under the ground of the cave shell: the highest top
                      of the shell's floor or rock cap over its plan point is above the arrow (clearance < 0: MAPEDIT.1260 118893, MAPEDIT.1262
                      118904, arrows in the stone). Read in the shell as the game shows it where the arrow is drawn (arrow_states()): the tiles hold a
                      hidden way's place as rock, and its arrow is drawn only once it is found, with its patch laid in the tiles' cut. Shell rooms
                      only (cave_shell.bin); a land room's arrow needs the land mesh, not read here;
  piece_into_neighbour the way piece's box (its record's `footprint`, RoomLayout.stairwell_rect()) crosses the rectangle of another room of the
                      same frame and storey by more than PIECE_CROSS units on both axes, a room that holds this room's whole rectangle aside, and so the room the way leads into where it stands over or
                      under this one a level up or down (column_of(), WayRules.stacked()) (a ladder of the room north sticking through this room:
                      MAPEDIT.1211 109518).

Reads the world's own files (ways.json.gz, edges.json.gz, cave_shell.bin) and the map. Writes nothing.

    python3 -m bake.tools.vertical_ways_census [--world=DIR] [--room=ID ...] [--json]

The census is the gate (FIX.795 step 7): the three classes' room counts and the rooms whose plate holds the opening nowhere are held against
the ceilings in tests/way_plate_ratchet.json ("most": opening_off_plate, arrow_buried, piece_into_neighbour, plate_nowhere), which only fall
(a ceiling rises only by the user's word); the command exits 1 above one, and tests/test_vertical_ways_census.py runs it over data/world.
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import sys
import time

import numpy as np

from bake.shared.paths import ROOT

CLASSES = ("opening_off_plate", "arrow_buried", "piece_into_neighbour")

from bake.ways import way_records

from bake.shared.grid import CELL_UNITS as GRID
from bake.shared.grid import LEVEL_HEIGHT

# --- the census's own measures ----------------------------------------------------------------------------------------------------------
ARROW_UP = 0.35          # units over the floor a way's arrow stands (map_room_view.gd: the point + Vector3.UP * 0.35)
CAP_OVER = 6.0           # units over the floor, the highest a shell top counts as the ground of the way's cell
PIECE_CROSS = 0.3        # units a piece's box must cross another room's rectangle on both axes to count
ENCLOSE_SLACK = 0.01     # cells a room's rectangle may fall short of another's and count as drawn inside it (not a neighbour)
FLAT = 0.4               # |normal's up| of a floor or cap triangle, at least
FLOOR, WALLS, RIM_CAP, HIGH, DARK = 0, 1, 2, 3, 4


class Rects:
    """The rooms' rectangles in cells (frame, west, south, width, height, storey) from a world's edge table (its frames' rows and the rooms
    drawn off their cell), a room it does not list standing in its map cell; and the rooms of each (frame, storey)."""

    def __init__(self, world_dir):
        from bake.shared import mapxml
        with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        self.rect, self.scale, self.floor = {}, {}, {}
        for k, row in table["world"].items():
            self.rect[k] = ("", row[0], row[1], row[2], row[3], int(row[4]))
            self.scale[k] = float(row[5]) if len(row) > 5 else 1.0
        for frame, body in table["frames"].items():
            for k, row in body["rooms"].items():
                self.rect[k] = (frame, row[0], row[1], row[2], row[3], int(row[4]))
                self.scale[k] = float(row[6]) if len(row) > 6 else 1.0
                self.floor[k] = float(row[5]) if len(row) > 5 else 0.0
        for k, m in mapxml.read_map(mapxml.default_map()).items():
            if k not in self.rect:
                self.rect[k] = ("", m["x"] - 0.5, m["y"] - 0.5, 1.0, 1.0, m["z"])
        self.by_frame = {}
        for k, r in self.rect.items():
            self.by_frame.setdefault((r[0], r[5]), []).append(k)

    def middle(self, k):
        _f, w, s, wd, ht, _st = self.rect[k]
        return (w + wd / 2.0, s + ht / 2.0)

    def way_frame(self, k):
        """Room `k`'s own frame in plan units (bake/ways/way_records.py RoomFrame, FIX.905): where its way records' spots and shapes stand."""
        _f, _w, _s, wd, ht, _st = self.rect[k]
        mx, my = self.middle(k)
        return way_records.RoomFrame((mx * GRID, my * GRID), (wd, ht), self.scale.get(k, 1.0))


# --- the shell ---------------------------------------------------------------------------------------------------------------------------

def tops_over(view, x, z, floor):
    """The highest top of the shell's ground (floor and rock cap faces, facing up) over plan point (x east, z south) below floor + CAP_OVER, or
    None where no such face covers it. (bake/tools/cave_shell_census.py's reading of the file's tiles.)"""
    from bake.tools import cave_shell_census as C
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


def arrow_states(way, hidden):
    """The knowledge states a way's arrow is drawn in, each a `known`("room:direction") of ShellFile.secrets(): a hidden way's with it alone
    found and with every way found; a shown way's with none found and with every way found (a neighbour's patch may lie over it)."""
    every = lambda _other: True
    return (lambda other: other == way, every) if hidden else (lambda _other: False, every)


def shown_view(tiles, patches, x, z):
    """`tiles` ({batch: (points, triangles)}) about plan point (x, z) as the game shows them with `patches` ([(key, rect, view)]) laid in: cut
    out under each patch's rect (clip_out()), the patch's triangles in their place."""
    from bake.tools import cave_shell_census as C
    near = {b: (v, C.near_box(v, t, x, z, x, z, pad=0.5)) for b, (v, t) in tiles.items()}
    rows = {b: [part] for b, part in C.clip_out(near, [rect for _key, rect, _view in patches]).items()}
    for _key, _rect, patch in patches:
        for b, part in patch.items():
            rows.setdefault(b, []).append(part)
    return C.join(rows)


def column_of(w, k, direction, far):
    """The room a way leads into when it stands over or under this one in plan, a level up or down on one storey (WayRules.stacked()):
    the way rises or drops through it, so it is no neighbour of the way's piece (piece_into_neighbour; WayRules.crossed_rooms())."""
    if not far or far not in w.rect or far == k:
        return None
    kf, kw, ks, kwd, kht, kst = w.rect[k]
    ff, fw, fs, fwd, fht, fst = w.rect[far]
    if ff != kf or fst != kst:
        return None
    eps = 0.001
    if min(kw + kwd, fw + fwd) - max(kw, fw) <= eps or min(ks + kht, fs + fht) - max(ks, fs) <= eps:
        return None
    rise = 1.0 if direction == "up" else -1.0
    return far if rise * (w.floor.get(far, 0.0) - w.floor.get(k, 0.0)) >= LEVEL_HEIGHT * 0.5 else None


def holds(outer, inner):
    """Whether the rectangle `outer` (west, south, width, height, cells) holds `inner`'s whole, ENCLOSE_SLACK aside: a room drawn inside
    another is no neighbour of it (piece_into_neighbour; WayRules.crossed_rooms(), FIX.930)."""
    ow, os_, owd, oht = outer
    kw, ks, kwd, kht = inner
    return ow - ENCLOSE_SLACK <= kw and os_ - ENCLOSE_SLACK <= ks and ow + owd + ENCLOSE_SLACK >= kw + kwd and os_ + oht + ENCLOSE_SLACK >= ks + kht


def census(world_dir, rooms=None, say=None):
    """{"counts": {class: rooms}, "rows": [...], "ends": n, "shell_ends": n, "plated_ends": n} over every vertical way end the records hold."""
    from bake.tools import cave_shell_census as C
    from bake.cave_shell import rooms as R
    doc = way_records.read(way_records.path_in(world_dir))
    w = Rects(world_dir)
    shell = C.ShellFile(os.path.join(world_dir, "cave_shell.bin"))
    pilot = os.path.join(ROOT, "data", "cave_shell_pilot.json")
    edges = os.path.join(world_dir, "edges.json.gz")
    shell_rooms, hidden = {}, {}
    for frame in sorted(shell.frames):
        place = R.load(frame, edges, None, pilot)
        for k, r in place.rooms.items():
            if r.shell:
                shell_rooms[k] = (frame, r)
        hidden.update({way: bool(anchor.get("hidden")) for way, anchor in place.way_spots.items()})
        if say:
            say(frame)
    ends = way_records.ends(doc)
    rows, views = [], {}
    n_shell = n_plated = 0
    for k, direction, end in ends:
        if (rooms and k not in rooms) or k not in w.rect or end.get("ground") or end.get("arrow") or not end.get("way"):
            continue
        kind = end["way"]
        anchor = way_records.anchor_of(end)
        frame, _west, _south, _wd, _ht, storey = w.rect[k]
        if end.get("fit_plate"):
            n_plated += 1
            if end.get("plate_fit") in ("moved", "nowhere"):
                rows.append({"class": "opening_off_plate", "room": k, "dir": direction, "kind": kind, "frame": frame,
                             "what": {"spot": [round(anchor["at"][0], 2), round(anchor["at"][1], 2)], "outcome": end["plate_fit"]}})
        if k in shell_rooms:
            n_shell += 1
            sframe, r = shell_rooms[k]
            key = (sframe, r.storey)
            if key not in views:
                views[key] = shell.storey(sframe, r.storey)
                C._boxes.clear()
            ex, ny = way_records.arrow_spot(anchor, r.way_frame)
            x, z = ex, -ny
            tops = []
            for known in arrow_states("%s:%s" % (k, direction), hidden.get((k, direction), False)):
                patches = shell.secrets(sframe, r.storey, known)
                tops.append(tops_over(shown_view(views[key], patches, x, z) if patches else views[key], x, z, r.floor))
            top = max((t for t in tops if t is not None), default=None)
            if top is not None:
                clearance = (r.floor + ARROW_UP) - top
                if clearance < 0.0:
                    rows.append({"class": "arrow_buried", "room": k, "dir": direction, "kind": kind, "frame": sframe,
                                 "what": {"clearance": round(clearance, 2), "ground_top": round(top, 2), "floor": round(r.floor, 2),
                                          "arrow": [round(ex, 2), round(ny, 2)]}})
        b = way_records.piece_box(direction, anchor, w.way_frame(k))
        hit = []
        _f, kw, ks, kwd, kht, _st = w.rect[k]
        column = column_of(w, k, direction, end.get("far"))
        for o in w.by_frame.get((frame, storey), ()):
            if o == k or o == column:
                continue
            _f, ow, os_, owd, oht, _st = w.rect[o]
            if holds((ow, os_, owd, oht), (kw, ks, kwd, kht)):
                continue
            ox0, oy0, ox1, oy1 = ow * GRID, os_ * GRID, (ow + owd) * GRID, (os_ + oht) * GRID
            if min(b[2], ox1) - max(b[0], ox0) > PIECE_CROSS and min(b[3], oy1) - max(b[1], oy0) > PIECE_CROSS:
                hit.append(o)
        if hit:
            rows.append({"class": "piece_into_neighbour", "room": k, "dir": direction, "kind": kind, "frame": frame,
                         "what": {"into": sorted(hit), "pivot": [round(anchor["at"][0], 2), round(anchor["at"][1], 2)], "size": list(anchor["size"])}})
    counts = {c: len({r["room"] for r in rows if r["class"] == c}) for c in CLASSES}
    holds_nowhere = len({r["room"] for r in rows if r["class"] == "opening_off_plate" and r["what"]["outcome"] == "nowhere"})
    return {"ends": len(ends), "shell_ends": n_shell, "plated_ends": n_plated, "counts": counts, "holds_nowhere": holds_nowhere, "rows": rows}


RATCHET = os.path.join(ROOT, "tests", "way_plate_ratchet.json")
GATED = CLASSES + ("plate_nowhere",)


def ceilings(path=RATCHET):
    """{key: ceiling} of the gated counts (a key the ratchet lacks allows none)."""
    with open(path, encoding="utf-8") as handle:
        most = json.load(handle).get("most", {})
    return {k: int(most.get(k, 0)) for k in GATED}


def failing(path=RATCHET):
    """The counts that fail above their ceiling without --gate (the ratchet's `fail`: FIX.930 piece_into_neighbour); the rest report only."""
    with open(path, encoding="utf-8") as handle:
        return set(json.load(handle).get("fail", []))


def over(out, held):
    """[(key, count, ceiling)] the census's counts above their ceiling. Pure: `out` is census()'s result, `held` ceilings()'."""
    counts = dict(out["counts"])
    counts["plate_nowhere"] = out["holds_nowhere"]
    return [(k, counts[k], held[k]) for k in GATED if counts[k] > held[k]]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder of ways.json.gz, cave_shell.bin and edges.json.gz")
    ap.add_argument("--room", action="append", help="only the ends of this room (repeatable)")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--gate", action="store_true", help="exit 1 when a count is above its ceiling (FIX.795 step 7: failing waits for the user's word; report only without it)")
    args = ap.parse_args(argv)
    started = time.time()
    out = census(args.world, set(args.room) if args.room else None)
    out["seconds"] = round(time.time() - started, 1)
    if args.json:
        print(json.dumps(out, indent=1))
        return 1 if any(args.gate or k in failing() for k, _n, _m in over(out, ceilings())) else 0
    print("vertical ways census: %d ends (%d in shell rooms, %d in plated rooms), %.1f s" % (out["ends"], out["shell_ends"], out["plated_ends"], out["seconds"]))
    for c in CLASSES:
        print("  vertical ways %s: %d rooms" % (c, out["counts"][c]))
    print("  opening_off_plate of which the plate holds the opening nowhere: %d rooms" % out["holds_nowhere"])
    for c in CLASSES:
        ids = sorted({r["room"] for r in out["rows"] if r["class"] == c}, key=lambda s: (len(s), s))
        print("%s: %s" % (c, " ".join(ids[:400]) + (" ..." if len(ids) > 400 else "")))
    rose = over(out, ceilings())
    fail = failing()
    for k, n, most in rose:
        print("%s: %s %d rooms, above the ceiling %d of tests/way_plate_ratchet.json (it only falls)" % ("FAIL" if args.gate or k in fail else "WARNING", k, n, most))
    return 1 if any(args.gate or k in fail for k, _n, _m in rose) else 0


if __name__ == "__main__":
    sys.exit(main())
