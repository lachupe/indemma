"""The seat census (B3 + B11 of the cave/wall/ground blocks, docs/tasks/blocks/BLOCKS.md): every model the bake stands on the land at a way
(a cave mouth's frame, a building front: house, hut, tower, rock door) measured against the land and the room it serves, read-only, on the
baked world folder (mouth_seats.json, surface.json plates, height_fine.bin, water files, edges.json.gz). One rule for all, no room named.

  sill     the opening's lower border against the room's floor (its sink) and against the land at the door's front: off by more than SILL.
  size     the opening's height over the face behind it (more than FACE_OVER), and an opening wider than the side it serves.
  reuse    one model (or bare opening) id on more than REUSE unrelated ways (distinct spaces): one row per id.
  under    water under the footprint, a drop under it, or the land over its door (a door under its ground, a house over water). A mouth
           entered from a room of water (its plate has a `water` level: a river bend under a cliff, a pool under a fall) stands at that water
           by its nature: water at its front is its room, not a fault; its drop still is.
  door     a building's door point further than DOOR from the room side it serves, other than where the seat rule puts it (seat_rule_door():
           an inside front `back` short of the line, a door off a bridge or a course gate's hut its `gap` past it) or a house's own surveyed
           plot does (plot_door()).
  unseated a way in the bake gave a mouth value but no seat and no reason: the game stands a stand-in there (sill unmeasurable).

Not in the baked data (the game decides at run time, so not measurable here): a legend home's house model and its door (17235 S), the
stand-in model of an unseated way (113001 W's stone). Counting rows data/count_bands.json seat_*; bake/tools/verify.py verify_seats().
Rows: {"class", "key", "room", "side", "model", "value", "flag", "note"}.

    python3 -m bake.tools.seat_census WORLD_DIR [--json=FILE] [--top=15] [--rooms=ID:side,...]
"""
from __future__ import annotations

import gzip
import json
import os
import sys

import numpy as np

SILL = 0.5            # units: the opening's border off the floor or off the land at its front (either way)
FACE_OVER = 1.0       # units: the opening taller than the face behind it by this
REUSE = 5             # one model id on more than this many unrelated ways
DOOR = 0.5            # units: a building's door point from its room's side
DROP = 1.0            # units: land this far under (or over) a footprint's base is a drop (or a burial)
DOOR_BURY = 0.5       # units: land at the door's line this far over the floor buries the door
FRONT_BAND = 2.0      # units BEFORE the frame's front the land is read at (its threshold): one row of the fine grid (a point every 2 units),
                      # never a point behind the front (a seat between two rows read the face's rock behind it as the threshold: 110394 E)
CLASSES = ("sill", "size", "reuse", "under", "door", "unseated")


def row(cls, key, model, value, flag, note=""):
    room, _, side = key.partition(":")
    return {"class": cls, "key": key, "room": room, "side": side, "model": model, "value": round(float(value), 2), "flag": bool(flag), "note": note}


def runs_mask(runs, win, shape):
    """The mask of a footprint of runs ("j:i_from-i_to ...", the fine grid; mouth_seats.json laid/raised) on the window `win`."""
    j0, _j1, i0, _i1 = win
    mask = np.zeros(shape, bool)
    for run in str(runs or "").split():
        j, span = run.split(":")
        a, b = (int(v) for v in span.split("-"))
        if 0 <= int(j) - j0 < shape[0]:
            mask[int(j) - j0, max(a - i0, 0):max(b - i0, 0)] = True
    return mask


def opening_of(frame, table):
    """(half width, opening height over its sill, sink, depth) of a laid frame (mouth_seats.json `frames` row), None where unknown.
    A bare opening is [width, height] with its `sink`; a model's is its row's opening scaled (data/props/mouth_frames.json)."""
    if frame.get("bare"):
        wide, high = (float(v) for v in frame["bare"][:2])
        return wide / 2.0, high, float(frame.get("sink", 0.0)), 1.0
    rec = table.get(frame.get("model"))
    if rec is None:
        return None
    sc, o, b = frame["scale"], rec["opening"], rec["bounds"]
    return (0.5 * (float(o["x"][1]) - float(o["x"][0])) * sc[0], (float(o["top"]) - float(o["sill"])) * sc[1], 0.0,
            (float(b["z"][1]) - float(b["z"][0])) * sc[2])


def measure_mouth(over, out, along, seat, dims, wet=None, run=None):
    """The numbers of one laid mouth on the points (`over` the door's floor; `out`, `along` units): {sill_floor, sill_land, high, face,
    wide, run, drop, wet}. sill_floor: the opening's border under the floor (its sink, negative); sill_land: that border minus the median
    land over the opening's width at the frame's front; face: the land behind the opening (75th percentile, 0.5 to 2.5 behind the
    pocket's back); drop: the lowest land under the front strip below the border; wet: water points in the front strip. None: no points."""
    half, high, sink, depth = dims
    s_out, s_at = float(seat[0]), float(seat[1]) if len(seat) > 1 else 0.0
    a = along - s_at
    wide = np.abs(a) < half
    lip = s_out - 0.1
    front = wide & (out <= lip + 1e-6) & (out > lip - FRONT_BAND)
    behind = (np.abs(a) < max(half * 0.6, 1.1)) & (out >= s_out - 0.1 + depth - 0.5) & (out <= s_out - 0.1 + depth + 2.5)
    if not front.any() or not behind.any():
        return None
    base = -sink
    land = float(np.median(over[front]))
    return {"sill_floor": base, "sill_land": base - land, "high": high, "face": float(np.percentile(over[behind], 75)), "wide": 2.0 * half,
            "run": None if run is None else 2.0 * float(run), "drop": min(0.0, float(over[front].min()) - base),
            "wet": int(wet[front].sum()) if wet is not None else 0}


def mouth_rows(key, model, m, unlaid_note="", water_room=False):
    """The sill, size, under rows of one measured mouth (measure_mouth()); `water_room`: the room the way is entered from is water (its plate's
    `water` level: 98938 Bend in the Anduin by a Cliff, its hidden cliff door): the water at the front is that room's, only a drop is a fault."""
    sill = m["sill_land"] if abs(m["sill_land"]) >= abs(m["sill_floor"]) else m["sill_floor"]
    over_face = m["high"] - m["face"]
    wide_over = (m["wide"] - m["run"]) if m["run"] else 0.0
    return [row("sill", key, model, sill, abs(m["sill_floor"]) > SILL or abs(m["sill_land"]) > SILL,
                "border %.1f under the floor, %.1f off the land at its front" % (-m["sill_floor"], m["sill_land"])),
            row("size", key, model, over_face, over_face > FACE_OVER or wide_over > 0,
                "opening %.1f high, face behind %.1f; %.1f wide, side %s" % (m["high"], m["face"], m["wide"], "?" if not m["run"] else "%.1f" % m["run"])),
            row("under", key, model, m["drop"], m["drop"] < -DROP or m["wet"] > 0 and not water_room,
                "front strip: drop %.1f, water points %d%s" % (m["drop"], m["wet"], " (a room of water: its own)" if water_room else ""))]


def seat_rule_door(brow):
    """Whether a building front's door stands off its side where the seat rule itself puts it (bake/planes/building_fronts.py, one rule for the seat and
    this census, FIX.785): an inside front's `back` one of BACKS (at the edge, or a fine point short of it where the land past the line falls
    away: 110813 S at 2.25), an outside front's `gap` one of GAPS (a door off a bridge: 118836 E 2.0) or a course gate's hut COURSE_GAP behind
    its gate (10332 E 5.0). Only a door off its side by anything else is a fault."""
    from bake.planes import building_fronts as bf
    if brow.get("inside"):
        return any(abs(float(brow.get("back", bf.BACK_IN)) - b) < 0.01 for b in bf.BACKS)
    gap = float(brow.get("gap", 0.0))
    return any(abs(gap - g) < 0.01 for g in tuple(bf.GAPS) + (bf.COURSE_GAP,))


def plot_door(key, brow):
    """Whether the front of way `key` is a house on a surveyed plot of its own (data/house_kit/land_plots.json) and stands exactly on it: in the
    middle of its side, its back wall on the plot's far edge (bake/planes/building_fronts.py on_stamp()). The user, 2027-01-02, of the five
    houses that stand 2.0 to 2.6 from their field's edge this way: "Keep where they are"."""
    from bake.planes import mouth_land as ml
    from bake.shared import outer_crowns
    site = next((site for site in outer_crowns.land_plots().values() if "%s:%s" % (site["front"], site["way"]) == key), None)
    if site is None or not brow.get("inside") or float(brow.get("along", 0.0)) != 0.0 or "back" not in brow:
        return False
    return abs(float(brow["back"]) + float(brow["depth"]) - outer_crowns.plot_deep(site) * ml.CELL) < 0.01


def measure_building(over, out, along, brow, wet=None, air=0.0, class_wet=None):
    """{door, under, over_land, wet, air}: a building front's door point from the side (`back` or `gap`; an outside front's door is on the
    line), the land under its footprint (width x depth, inside: back from the line into the room; else out from it) against the floor
    (lowest, highest), the land at the door's line over the floor, water points under the footprint (the sheet's `wet`, and classes.bin's
    `class_wet`, which the game reads: building_fronts.class_wet()), and `air`: the lowest of the 25 samples the game reads under the box,
    how far under the floor (building_fronts.box_air(), the bake's rule AIR_KEEP; FIX.708)."""
    width, depth, at = float(brow["width"]), float(brow["depth"]), float(brow.get("along", 0.0))
    inside = bool(brow.get("inside"))
    back, gap = float(brow.get("back", 0.25)), float(brow.get("gap", 0.0))
    door = back if inside else gap
    o0, o1 = (-back - depth, -back) if inside else (gap, gap + depth)
    foot = (np.abs(along - at) <= width / 2.0) & (out >= o0) & (out <= o1)
    line = (np.abs(along - at) <= min(width / 2.0, 1.2)) & (np.abs(out - (-door if inside else gap)) <= 0.6)
    if not foot.any():
        return None
    return {"door": door, "low": float(over[foot].min()), "high": float(over[foot].max()),
            "door_land": float(np.median(over[line])) if line.any() else float(over[foot].max()),
            "wet": int(wet[foot].sum()) if wet is not None else 0, "class_wet": int(class_wet[foot].sum()) if class_wet is not None else 0,
            "air": float(air)}


def building_rows(key, piece, b, brow):
    note = "%s: door %.1f from the side; land under it %.1f..%.1f, at the door %.1f; water points %d (classes %d); air %.2f%s" % (
        piece, b["door"], b["low"], b["high"], b["door_land"], b["wet"], b.get("class_wet", 0), b["air"],
        "; " + str(brow["no_ground"]) if brow.get("no_ground") else "")
    bad = b["low"] < -DROP or b["wet"] > 0 or b["door_land"] > DOOR_BURY or bool(brow.get("no_ground"))
    return [row("door", key, piece, b["door"], b["door"] > DOOR and not (seat_rule_door(brow) or plot_door(key, brow)), note),
            row("under", key, piece, b["door_land"] if b["door_land"] > DOOR_BURY else min(b["low"], 0.0), bad, note)]


def reuse_rows(uses, spaces):
    """One row per model id used on more than REUSE ways of distinct spaces. `uses` {id: [way key]}, `spaces` {way key: space}."""
    out = []
    for mid, keys in sorted(uses.items()):
        unrelated = len({spaces.get(k, k) for k in keys})
        out.append(row("reuse", keys[0], mid, unrelated, unrelated > REUSE, "%d ways in %d spaces" % (len(keys), unrelated)))
    return out


def census_of(folder, seats, meta, plates, fine, wet_all, decks, edges):
    """Every row for decoded world data; also {"unmeasured": n} of frames or fronts with no points."""
    from bake.planes import building_fronts, mouth_frames
    from bake.planes import mouth_land as ml
    from bake.shared.grid import east_cells, north_cells
    from bake.shared.world_io import as_folder, read_raster
    world = as_folder(folder)
    box = meta["box"]
    spec = meta.get("classes")
    class_all = building_fronts.class_wet(read_raster(world, spec, depth=4), fine.shape) if spec and world.exists(spec["file"]) else None
    names = {v: k for k, v in ml.SIDES.items() if len(k) > 1}
    table = {r["id"]: r for r in mouth_frames.table()}
    spaces = {e["key"]: (e.get("portal") or {}).get("space", "") for e in edges if isinstance(e, dict) and e.get("portal")}
    rows, uses, unmeasured = [], {}, 0

    def window(plate, letter, inside, foot=(0.0, 0.0)):
        letter = ml.SIDES[letter]
        j0, j1, i0, i1 = ml.window_of(plate, letter, box, inside, foot)
        j0, i0 = max(j0, 0), max(i0, 0)
        j1, i1 = min(j1, fine.shape[0]), min(i1, fine.shape[1])
        jj, ii = np.mgrid[j0:j1, i0:i1]
        out, along, run = ml.frame(plate, letter, east_cells(box, ii), north_cells(box, jj))
        return (j0, j1, i0, i1), out, along, run

    for key, frame in sorted((seats.get("frames") or {}).items()):
        room, side = key.split(":")
        plate, seat, dims = plates.get(room), (seats.get("seats") or {}).get(key), opening_of(frame, table)
        if plate is None or seat is None or dims is None:
            unmeasured += 1
            continue
        win, out, along, run = window(plate, side, ml.WINDOW_IN)
        over = fine[win[0]:win[1], win[2]:win[3]].astype(np.float32) - ml.door_floor(plate)
        wet = None if wet_all is None else wet_all[win[0]:win[1], win[2]:win[3]]
        m = measure_mouth(over, out, along, seat, dims, wet, run)
        mid = frame.get("model") or "bare %.1f x %.1f" % tuple(frame["bare"])
        if frame.get("model"):
            uses.setdefault(mid, []).append(key)
        if m is None:
            unmeasured += 1
            continue
        rows += mouth_rows(key, mid, m, water_room=plate.get("water") is not None)
    for key, brow in sorted((seats.get("buildings") or {}).items()):
        room, side = key.split(":")
        plate = plates.get(room)
        if plate is None or "width" not in brow:
            unmeasured += 1
            continue
        win, out, along, _run = window(plate, side, ml.WINDOW_IN + 1.0, (abs(float(brow.get("along", 0.0))) + float(brow["width"]) / 2.0,
                                                                        float(brow.get("gap", 0.0)) + float(brow["depth"])))
        floor = ml.door_floor(building_fronts.deck_plate(plate, decks, room)) + float(brow.get("rise", 0.0))
        block = fine[win[0]:win[1], win[2]:win[3]]
        over = block.astype(np.float32) - floor
        wet = None if wet_all is None else wet_all[win[0]:win[1], win[2]:win[3]]
        air = building_fronts.box_air(block.astype(np.float64), (-out - float(brow.get("back", 0.25))) if brow.get("inside")
                                      else out - float(brow.get("gap", 0.0)), along - float(brow.get("along", 0.0)), floor, float(brow["depth"]), float(brow["width"]))
        b = measure_building(over, out, along, brow, wet, 0.0 if brow.get("no_ground") or not np.isfinite(air) else air,
                             None if class_all is None else class_all[win[0]:win[1], win[2]:win[3]])
        if brow.get("model"):
            uses.setdefault(str(brow["model"]), []).append(key)
        if b is None:
            unmeasured += 1
            continue
        rows += building_rows(key, brow.get("piece", "building"), b, brow)
    known = set(seats.get("seats") or {}) | set(seats.get("unlaid") or {})
    for m in ml.world_mouths(world, edges, seats):
        key = "%s:%s" % (m["room"], names[m["side"]])
        if key not in known and key not in (seats.get("buildings") or {}):
            rows.append(row("unseated", key, m.get("value", ""), 1, True, "mouth %s: no seat, no frame, no reason: the game stands a stand-in" % m.get("value")))
    rows += reuse_rows(uses, spaces)
    return rows, unmeasured


def census(folder):
    """Every row for the world folder `folder` (see the module text); also {"unmeasured": n} of frames or fronts with no points."""
    from bake.shared.world_io import as_folder
    from bake.tools import ground_census as gc
    world = as_folder(folder)
    seats = world.load("mouth_seats.json")
    meta = world.load("world.json")
    plates = world.load(meta["surface"]["document"])["plates"]
    fine = world.fine
    wet_all = gc.read_wet(folder, fine)
    decks = (world.load("water.json").get("decks") or {}) if world.exists("water.json") else {}
    with gzip.open(os.path.join(folder, "edges.json.gz")) as handle:
        edges = json.load(handle).get("edges") or []
    from bake.planes import mouth_patch
    return census_of(folder, mouth_patch.found_doc(seats), meta, plates, mouth_patch.found_land(fine, seats), wet_all, decks, edges)


def counts(rows):
    return {c: sum(1 for r in rows if r["class"] == c and r["flag"]) for c in CLASSES}


def main(argv):
    import argparse
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world")
    ap.add_argument("--json", default=None, help="write every row to this file")
    ap.add_argument("--top", type=int, default=15)
    ap.add_argument("--rooms", default="", help="print every row of these room:side keys (or room ids)")
    args = ap.parse_args(argv[1:])
    rows, unmeasured = census(args.world)
    got = counts(rows)
    print("seat census: %d rows, %d not measured; flagged: %s" % (len(rows), unmeasured, ", ".join("%s %d" % (c, got[c]) for c in CLASSES)))
    want = {w for w in args.rooms.split(",") if w}
    for c in CLASSES:
        flagged = [r for r in rows if r["class"] == c and r["flag"]]
        print("\n%s (%d):" % (c, len(flagged)))
        for r in flagged[:args.top]:
            print("  %s %s %s: %s" % (r["key"], r["model"], r["value"], r["note"]))
    if want:
        print("\nasked:")
        for r in rows:
            if r["key"] in want or r["room"] in want:
                print("  %-8s %s %s %s %s %s" % (r["class"], r["key"], "FLAG" if r["flag"] else "ok", r["model"], r["value"], r["note"]))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(rows, handle, indent=0)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
