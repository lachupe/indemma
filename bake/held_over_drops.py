"""A room's number from the room graph held over land solved apart from it (FIX.266, FIX.267; MAPEDIT.91 and 92), in a baked world:

  plates   a built floor plate (surface.json kind "floor") whose land beside it lies far under its floor: a table top on a column
           (8343 Animal Pen, 18.3 over the valley east of it, before FIX.266 made a pen under the open sky a natural place);
  waters   a room of water whose sheet as the bake works it out (water_verdict.sheet_window(), water_spikes.sheet_points()) lies far under its
           reach's level at its middle. Down a river's own flume that is a rapid swum down (FIX.248: 8197, 8198 River); where the sheet
           that ramps it down is another water body's (rooms of water no exit joins, water.json `bodies`), the room is drawn in water
           it has no way to (7658 A Washed-out Trail in the river far below it, before FIX.267 made such a step a fall).

world_bake.py --verify reports both lists and fails on a plate over a drop of PLATE_FAIL and on a room of water drawn SHEET_FAIL under its
level by another body's water. The bake's rules (fine.natural_places(), water_bake.real_fall()) keep both at none.

    python3 bake/held_over_drops.py [WORLD] [--json]     the lists for a baked world (default data/world)
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)

if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)
from bake.grid import FINE  # noqa: E402
from bake.common import is_deck  # noqa: E402
PLATE_OUT = 6.0            # how far out from a plate's side its land is read (units: past the plate's FLOOR_OVER skirt and a point's blur)
PLATE_DROP = 4.0           # a side whose land lies a storey (4 units) under the floor is listed: a floor on a slope keeps a low side,
                           # its terrace's fill, which the hand may want to see
PLATE_FAIL = 16.0          # --verify fails where the land beside a built floor lies a cell's width (16 units) or more under it: higher
                           # over the land than the room is wide, a column, no terrace a built floor stands in (8343 had 18.3; the
                           # deepest on main after it, 119241 Mirror of Ice, 11.7)
ROCK_CLASS = "rock"        # a floor of the rock class (surface_plates.class_of(): a cave's or a rock room's stone floor in a mountain) is listed
                           # but never fails: its drop is the mountain's own face with the cave in it, no column (FIX.303: 119241 Mirror of
                           # Ice 19.4 over the Mountain Pass 119219 below its west wall, a rock wall seen from the pass)
SHEET_UNDER = 2.0          # a room of water whose drawn sheet at its middle lies this far under its reach's level is listed (a bed's depth
                           # and a ramp's first knee stay under it)
SHEET_FAIL = 4.0           # --verify fails where that is a storey or more and the water that lowers it is another body's


def _value(fine, box, x, y):
    """The land at (x, y) in cells, bilinear on the fine grid (the plates' own reading, verify_fine())."""
    fx = (x - box["west"] + 0.5) * FINE - 0.5
    fy = (box["north"] + 0.5 - y) * FINE - 0.5
    i0, j0 = int(math.floor(fx)), int(math.floor(fy))
    if not (0 <= j0 < fine.shape[0] - 1 and 0 <= i0 < fine.shape[1] - 1):
        return None
    tx, ty = fx - i0, fy - j0
    b = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
    return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)


def plates_over_drops(fine, box, plates, out=PLATE_OUT, drop=PLATE_DROP):
    """[{"room", "f", "drops" (west, east, south, north: the floor less the land `out` units past that side, the median of five reads along
    the side), "deepest"}] of the built floor plates with a side `drop` or more under the floor, the deepest first."""
    rows = []
    for key, p in plates.items():
        if p.get("kind") != "floor" or "water" in p or is_deck(p):
            continue
        cx, cy = p["c"]
        hw, hh = p.get("part", [16.0, 16.0])[0] / 2.0, p.get("part", [16.0, 16.0])[1] / 2.0
        got = []
        for ex, ny in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            reads = []
            for t in (-0.6, -0.3, 0.0, 0.3, 0.6):
                ux = ex * (hw + out) + (t * hw if ny else 0.0)
                uy = ny * (hh + out) + (t * hh if ex else 0.0)
                v = _value(fine, box, cx + ux / 16.0, cy + uy / 16.0)
                if v is not None:
                    reads.append(v)
            got.append(round(float(p["f"]) - float(np.median(reads)), 2) if reads else None)
        deepest = max((d for d in got if d is not None), default=None)
        if deepest is not None and deepest >= drop:
            rows.append({"room": key, "f": p["f"], "drops": got, "deepest": deepest, "class": p.get("class", "")})
    rows.sort(key=lambda r: (-r["deepest"], int(r["room"])))
    return rows


def waters_under_their_level(folder, box, plates, under=SHEET_UNDER, sheets=None):
    """[{"room", "level", "sheet", "under", "own", "other_body"}] of the rooms of water (surface.json plates with `water`) whose drawn sheet at
    their middle lies `under` or more beneath their reach's level, the deepest first. `own` is the sheet there with every step between two
    water bodies (water.json `bodies`) parted, the water of the room's own body alone; `other_body` where that stands `under` or more over
    the drawn sheet: another body's water draws the room down. `sheets`: a water_verdict.WindowSheets (one is made here without it): the
    two step sets share every window whose water the bodies' parting leaves alone."""
    from bake import water_spikes as ws
    from bake.water_verdict import WindowSheets
    sheets = sheets if sheets is not None else WindowSheets()
    with open(os.path.join(folder, "water.json")) as handle:
        doc = json.load(handle)
    bodies = doc.get("bodies") or {}
    body_of_reach = {}
    for r in doc["reaches"]:
        body_of_reach[r["id"]] = {bodies[str(q)] for q in r.get("rooms") or [] if str(q) in bodies}
    own_steps = []
    for st in doc["steps"]:
        a, b = body_of_reach.get(int(st["upper"])) or set(), body_of_reach.get(int(st["lower"])) or set()
        apart = bool(a) and bool(b) and not (a & b)
        own_steps.append(dict(st, named=True, drop=max(float(st["drop"]), ws.FALL_LEAST)) if apart else st)
    mids = {}
    for key, p in plates.items():
        if "water" not in p or p.get("kind") in ("bridge", "built"):
            continue
        fx = (p["c"][0] - box["west"] + 0.5) * FINE - 0.5
        fy = (box["north"] + 0.5 - p["c"][1]) * FINE - 0.5
        mids[key] = (int(round(fx)), int(round(fy)))
    points = sorted(set(mids.values()))
    sheet = ws.sheet_points(folder, points, sheets=sheets)
    own = ws.sheet_points(folder, points, own_steps, sheets) if bodies else sheet
    rows = []
    for key, pt in mids.items():
        s, o = sheet.get(pt), own.get(pt)
        if s is None:
            continue
        gap = float(plates[key]["water"]) - s
        if gap < under:
            continue
        o = s if o is None else o
        rows.append({"room": key, "level": plates[key]["water"], "sheet": round(s, 2), "under": round(gap, 2), "own": round(o, 2),
                     "other_body": bool(o - s >= under)})
    rows.sort(key=lambda r: (-r["under"], int(r["room"])))
    return rows


def faults(folder, fine, box, plates, sheets=None):
    """(the plates' rows, the waters' rows, the failing ones of each) for --verify. `sheets`: waters_under_their_level()'s."""
    a = plates_over_drops(fine, box, plates)
    b = waters_under_their_level(folder, box, plates, sheets=sheets)
    return a, b, failing_plates(a), [r for r in b if r["under"] >= SHEET_FAIL and r["other_body"]]


def failing_plates(rows):
    """The rows of plates_over_drops() --verify fails on: PLATE_FAIL or more over the land beside, not of ROCK_CLASS."""
    return [r for r in rows if r["deepest"] >= PLATE_FAIL and r.get("class") != ROCK_CLASS]


def load(folder):
    """(fine grid float16 rows x columns, box, surface.json plates) of a baked world."""
    from bake.world_io import WorldFolder
    world_folder = WorldFolder(folder)
    world = world_folder.meta
    box = world["box"]
    columns, rows = (box["east"] - box["west"] + 1) * FINE, (box["north"] - box["south"] + 1) * FINE
    fine = world_folder.fine.reshape(rows, columns)
    with open(os.path.join(folder, world["surface"]["document"])) as handle:
        plates = json.load(handle)["plates"]
    return fine, box, plates


def main(argv):
    folder = next((a for a in argv if not a.startswith("--")), os.path.join(PROJECT, "data", "world"))
    fine, box, plates = load(folder)
    a, b, bad_a, bad_b = faults(folder, fine, box, plates)
    if "--json" in argv:
        print(json.dumps({"plates_over_drops": a, "waters_under_their_level": b}, indent=1))
        return 0
    print("built floor plates with a side %.1f or more over the land beside it: %d (%.1f or more, failing: %d)" % (
        PLATE_DROP, len(a), PLATE_FAIL, len(bad_a)))
    for r in a:
        print("  %s f %.2f drops w/e/s/n %s" % (r["room"], r["f"], r["drops"]))
    print("rooms of water drawn %.1f or more under their level at the middle: %d (%.1f or more by another body's water, failing: %d)" % (
        SHEET_UNDER, len(b), SHEET_FAIL, len(bad_b)))
    for r in b:
        print("  %s level %.2f sheet %.2f under %.2f%s" % (r["room"], r["level"], r["sheet"], r["under"], "  another body's" if r["other_body"] else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
