#!/usr/bin/env python3
# ticket: FIX.532
"""The walls census of places (FIX.532; the user, 2026-11-15: "Most broken and annoying things - cities, walls, instance entrances",
"Miniature and instances, it seems - villages and cities"): every side with no exit of every room of a place -- a space of the edge
table (an instance, a miniature, a legend home, a hidden space) or a town's rooms on the land -- held against what the bake laid on it
(side_pieces.bin: the pieces that close the side, the header's held reasons, the city's own list, the interface). Read-only.

A side is OUTER where no room of its place stands across it (the place meets the world or its parent there), else INNER.
Buckets (one per side with no exit, the first that fits):
  kit          closed from end to end by its own kit's wall (pieces of a kit mesh)
  kit_gap      a kit wall with a gap of GAP units or more along the side's line: WRONG (a wall cut for a way that is not the side's)
  twin         such a gap left for the way of a room drawn on the same rectangle (the header's `twin_ways`, side_kits.lay()): two rooms
               the layout draws as one place; a fault of the layout, counted (only falls)
  course       closed from end to end by other pieces (the town's wall, a hedge, a fence, rock, the land's course)
  course_gap   such pieces with a gap of GAP or more where they stack lower than CLOSE_H: an upper bound (the land's own steep face
               may close it: the bake's census of walkable sides, FIX.496, measures the land too), reported, not held
  city         the room's own builders draw it (the header's `city`: a town's stated wall, its gate): not measured here
  reason       nothing laid, with a stated reason (held: a twin on the line, a way-in model's room, a drop, a bridge's parapet, a mouth,
               a ring, the land closes it, an `open_by` on the edge's closure)
  interface    nothing laid: the side lies beside a town's footprint (the header's `interface`): WRONG
  bare         nothing laid and no reason (held `unstated` with no open_by, `open`, or no row at all): WRONG
Groups: towns (a space with a town or village way in, or mostly CITY rooms; a town's CITY rooms on the land), the land beside a town
(the interface's sides of rooms that are no town's), other places (every other space; a building's room drawn in place on the land).

The city ring (FIX.535; the user, 2026-11-15: "Each building must have walls. City walls are additional, around the whole city ... Not in
every room - piers, sea, may be ruined walls ... When looking at miniature from the outside, this are the walls that define it's exits
outside too"): ring_census() holds the header's `ring` rows (bake/side_pieces/city_ring.py: the outline's sides of every town, [kind, why no ring
stands, a gate, laid]) against the pieces:
  ring_missing       a side of the outline with no exit, no stated exception, and no ring on it (no ring piece; a hedge, fence or low
                     wall town's side left bare or on the interface): WRONG
  ring_inner         a ring's piece on a side that is not the outline's (no row), or between two rooms of the town: WRONG
  ring_on_exception  a ring's piece on a side whose words or stated facts except it (a pier, the sea, a bridge, water): WRONG
  gate_missing       a way out of a walled town with no gate or flank of the ring: WRONG
  town_no_ring       a town, village or camp (the header's `ring_towns`) with an outline and no side of it carrying its ring (FIX.536; the
                     user, 2026-11-15: "It is in general always a ring, except for exceptions"): WRONG; a town whose every side is a gate or an
                     exception (a bridge's way, the waterfront, no ground) is towns_all_excepted, printed, not wrong
  exit_bare          a way out of a miniature (its room's way to a room that is not the place's) with nothing drawn on it: no piece,
                     no entrance row, not the city's own, no held reason: WRONG (the place's outer walls show its exits)
and prints the towns' rings by kind and the exceptions by reason.

    python3 -m bake.tools.place_walls_census [--world=DIR] [--map=MAP] [--out=DIR] [--examples=N] [--rooms=ID,...] [--json]
    python3 -m bake.tools.place_walls_census --stretches [--world=DIR] [--pieces=BIN] [--json]     FIX.793 T3: positions with two keys' pieces, by rule (two_key_census())
    python3 -m bake.tools.place_walls_census --miniatures [--rooms=ID,...] [--out=DIR] [--json]     the miniatures' four fault classes (FEAT.360; see below);
        their unnamed counts are report-only bands of data/count_bands.json (miniature_land_sides, ...; FEAT.361): a line each, never a failure

--out writes census.tsv (place, kind, town, room, dir, key, where, bucket, gap, why) and summary.json. tests/test_place_walls.py holds
the WRONG buckets and `twin` of the shipped bake to tests/place_walls_ratchet.json (each only falls).
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import math
import os
import struct
import sys

from bake.inputs import gate_assembly, rect_points
from bake.shared import found_layer, side_key
from bake.side_pieces import side_miniature as smi
from bake.side_pieces.gap_rule import CLOSE_H

from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.paths import ROOT
GAP = 2.0                       # units: a gap this wide in a closing run reads as a way through (a kit wall's module is 4 wide; a door 2)
OFF_LINE = 3.0                  # units: a piece farther than this from the side's line does not close it
STEP = 0.25                     # units: the step the side's line is sampled at
SIDES = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
WRONG = ("kit_gap", "interface", "bare")     # held at 0 by tests/test_place_walls.py
LISTED = ("twin", "course_gap")                 # printed with examples: the layout's and the land's
BUCKETS = ("kit", "kit_gap", "twin", "course", "course_gap", "city", "reason", "interface", "bare")
NO_REASON = ("unstated", "open")      # held rows that state no reason by themselves
TOWN_ICONS = ("town", "village")
CITY = "CITY"
BUILT = ("INDOORS",)            # a room of the land in no space and no town that is a building of its own (a house drawn in place)
LAND_TOWN = "land:"             # the id prefix of a town's rooms drawn on the land (CITY rooms in no frame), by area


def world_dir(given):
    for d in (given, os.environ.get("MUME_WORLD_FINE", ""), os.path.join(ROOT, "data", "world")):
        if d and os.path.exists(os.path.join(d, "edges.json.gz")):
            return d
    raise SystemExit("place_walls_census: no edges.json.gz (give --world=DIR)")


def read_pieces(path):
    """(header, records) of side_pieces.bin, through its one reader (bake/side_pieces/side_pieces_file.py)."""
    from bake.side_pieces import side_pieces_file  # noqa: PLC0415
    return side_pieces_file.read(path)


def piece_spans(head, rec):
    """{edge key: [(x, y, diameter, height, kit)]} of the pieces that close their side (the role's 0x80), in the units of their frame."""
    import numpy as np
    tile = float(head["tile"])
    x = np.zeros(len(rec)); y = np.zeros(len(rec))
    for tx, ty, first, count, _frame, _storey in head["tiles"]:
        x[first:first + count] = tx * tile
        y[first:first + count] = ty * tile
    x += rec["x"] / 65535.0 * tile
    y += rec["y"] / 65535.0 * tile
    kit = np.array([str(m).startswith("kit:") for m in head["meshes"]])[rec["mesh"]]
    pieces = ring_meshes()
    ring = np.array([any(m in str(name) for m in pieces) for name in head["meshes"]], bool)[rec["mesh"]]
    closes = (rec["role"] & 0x80) != 0
    keys = head["edges"]
    out = collections.defaultdict(list)
    for i in np.nonzero(closes | kit)[0]:
        out[keys[rec["edge"][i]]].append((float(x[i]), float(y[i]), rec["w"][i] / 100.0, rec["h"][i] / 100.0, bool(kit[i]), bool(ring[i])))
    return out


def side_line(rect, side):
    """((x0, y0), (x1, y1)) in units of a rect's (west, south, w, h in cells) side."""
    w, s, dw, dh = (v * CELL for v in rect[:4])
    return {"north": ((w, s + dh), (w + dw, s + dh)), "south": ((w, s), (w + dw, s)), "east": ((w + dw, s), (w + dw, s + dh)), "west": ((w, s), (w, s + dh))}[side]


def along(line, x, y):
    """(u, L, v): where (x, y) falls along the line from its start, the line's length, and how far off the line it lies."""
    (x0, y0), (x1, y1) = line
    L = math.hypot(x1 - x0, y1 - y0) or 1.0
    ax, ay = (x1 - x0) / L, (y1 - y0) / L
    return (x - x0) * ax + (y - y0) * ay, L, abs(-(x - x0) * ay + (y - y0) * ax)


def own_stretch(line, rect, side, others):
    """The stretches [(lo, hi)] of a room's side line that are one edge's own: where the room across (`rect`, None for no room) stands along it,
    or for a side with no room across the whole line less where the rooms of the side's other edges (`others`) stand."""
    def shadow(r):
        a = side_line(r, side)
        u0, L, _ = along(line, *a[0])
        u1, _, _ = along(line, *a[1])
        return max(0.0, min(u0, u1)), min(L, max(u0, u1))
    L = along(line, *line[0])[1]
    if rect is not None:
        lo, hi = shadow(rect)
        return [(lo, hi)] if hi - lo > 0.01 else []
    out, at = [], 0.0
    for lo, hi in sorted(shadow(r) for r in others):
        if lo - at > 0.01:
            out.append((at, lo))
        at = max(at, hi)
    if L - at > 0.01:
        out.append((at, L))
    return out


def widest_gap(line, stretches, pieces, scale=1.0, close_h=CLOSE_H):
    """The widest part of the side's own stretches where the pieces standing on the line (within OFF_LINE of it: farther ones are another
    line's, a corner's post or a twin's wall) stack lower than CLOSE_H, in units. A kit's piece closes by itself; courses stack (a wall of
    blocks is several low pieces over one spot)."""
    on = []
    for px, py, d, h, kit, *_ in pieces:
        u, _, v = along(line, px, py)
        if v <= OFF_LINE:
            on.append((u - d / 2.0, u + d / 2.0, close_h if kit else h / scale))
    best = 0.0
    for lo, hi in stretches:
        run, n = 0.0, max(1, int(round((hi - lo) / STEP)))
        for i in range(n):
            u = lo + (i + 0.5) * (hi - lo) / n
            if sum(h for s0, s1, h in on if s0 <= u <= s1) >= close_h:
                run = 0.0
            else:
                run += (hi - lo) / n
                best = max(best, run)
    return best


def places_of(table, found, terrain, area, cells=None):
    """({place id: {"kind", "town", "rooms": {room: rect}}}, {room: place id}): the table's frames, the CITY rooms of the land by area, and
    each building's room on the land (BUILT) as a house of its own: at the table's `world` rect where the layout moved it, else on its own
    map cell (`cells` {room: (x, y)}: the table lists only the moved rooms; before FIX.616 the census left the unmoved houses out)."""
    spaces = (found.get("bake") or {}).get("spaces") or {}
    places, of = {}, {}
    for fid, frame in (table.get("frames") or {}).items():
        rooms = {rid: row[:4] for rid, row in frame["rooms"].items()}
        icons = {p.get("icon") for p in (spaces.get(fid) or {}).get("portals") or () if isinstance(p, dict)}
        city = sum(1 for r in rooms if terrain.get(r) == CITY)
        town = bool(icons & set(TOWN_ICONS)) or len(rooms) >= 4 and city * 2 >= len(rooms)
        places[fid] = {"kind": frame.get("kind", ""), "town": town, "rooms": rooms}
        of.update({rid: fid for rid in rooms})
    world = table.get("world") or {}
    for rid, t in terrain.items():
        if t == CITY and rid not in of and rid in world:
            pid = LAND_TOWN + (area.get(rid) or "")
            places.setdefault(pid, {"kind": "land", "town": True, "rooms": {}})["rooms"][rid] = world[rid][:4]
            of[rid] = pid
    for rid, row in world.items():
        if rid not in of and terrain.get(rid) in BUILT:
            places["house:" + rid] = {"kind": "house", "town": False, "rooms": {rid: row[:4]}}
            of[rid] = "house:" + rid
    for rid, (x, y) in (cells or {}).items():
        if rid not in of and terrain.get(rid) in BUILT:
            places["house:" + rid] = {"kind": "house", "town": False, "rooms": {rid: [x - 0.5, y - 0.5, 1.0, 1.0]}}
            of[rid] = "house:" + rid
    return places, of


def census(table, head, spans, places, of):
    """The rows: one per side with no exit of a place's room."""
    held = head.get("held") or {}
    laid = set(head.get("edges") or ())
    city, interface = set(head.get("city") or ()), set(head.get("interface") or ())
    twins = head.get("twin_ways") or {}
    by_face = {}
    for e in table["edges"]:
        if e.get("dir_a") in SIDES:
            by_face.setdefault((e["a"], e["dir_a"]), []).append(e)
        if e.get("b") and (e.get("dir_b") or OPPOSITE.get(e.get("dir_a"))) in SIDES:
            by_face.setdefault((e["b"], e.get("dir_b") or OPPOSITE[e["dir_a"]]), []).append(e)
    rows = []
    rects = {rid: rect for place in places.values() for rid, rect in place["rooms"].items()}
    scales = {rid: float(row[5]) for rid, row in (table.get("world") or {}).items() if len(row) > 5}
    for rid, row in (table.get("world") or {}).items():
        rects.setdefault(rid, row[:4])
    for frame in (table.get("frames") or {}).values():
        scales.update({rid: float(row[6]) for rid, row in frame["rooms"].items() if len(row) > 6})
    for pid, place in places.items():
        for rid, rect in place["rooms"].items():
            for side in SIDES:
                es = by_face.get((rid, side)) or ()
                if not es or any(e.get("kind") != "closed" for e in es):
                    continue                              # a way crosses the side (or the table holds no side): not a wall's
                for e in es:
                    other = e.get("b") if e.get("a") == rid else e.get("a")
                    if other and of.get(other) == pid and e.get("a") != rid:
                        continue                          # an inner side is counted once, from its a face
                    where = "inner" if other and of.get(other) == pid else "outer"
                    key = e["key"]
                    pieces = spans.get(key) or ()
                    why = held.get(key, "")
                    open_by = next(((e.get(c) or {}).get("open_by") for c in ("closure_a", "closure_b") if (e.get(c) or {}).get("open_by")), "")
                    gap = 0.0
                    if pieces:
                        line = side_line(rect, side)
                        scale = scales.get(rid, 1.0)
                        if scale < 1.0 and not any(along(line, p[0], p[1])[2] <= OFF_LINE for p in pieces):
                            cx, cy = rect_points.drawn_at({"rect": rect})
                            line = side_line(rect_points.rect_of({"x": cx, "y": cy}), side)
                        across = rects.get(other) if other else None
                        rest = [rects[o] for o in (x.get("b") if x.get("a") == rid else x.get("a") for x in es if x is not e) if o in rects]
                        gap = widest_gap(line, own_stretch(line, across, side, rest), pieces, scale)
                        kit = any(p[4] for p in pieces)
                        bucket = ("kit" if kit else "course") + ("_gap" if gap >= GAP * scale else "")
                        if bucket == "kit_gap" and key in twins:
                            bucket, why = "twin", "the way of a room on its rectangle: " + ", ".join(twins[key])
                    elif key in city:
                        bucket = "city"
                    elif key in interface:
                        bucket = "interface"
                    elif open_by or why and why not in NO_REASON:
                        bucket, why = "reason", open_by or why
                    else:
                        bucket = "bare"
                        why = why or ("laid no closing piece" if key in laid else "no row")
                    rows.append({"place": pid, "kind": place["kind"], "town": place["town"], "room": rid, "dir": side, "key": key, "where": where,
                                 "bucket": bucket, "gap": round(gap, 2), "why": why})
    return rows


def beside(table, head, places, of):
    """Rows of the land's sides with no exit beside a town: the header's interface sides of rooms that are no town's (nothing is laid there)."""
    by_key = {e["key"]: e for e in table["edges"]}
    rows = []
    for key in head.get("interface") or ():
        e = by_key.get(key)
        if e is None or e.get("kind") != "closed":
            continue
        if any(places.get(of.get(r), {}).get("town") for r in (e.get("a"), e.get("b")) if r):
            continue                                      # a town's own room: census() has it
        rows.append({"place": "beside:" + (of.get(e.get("a")) or "land"), "kind": "beside", "town": True, "room": e["a"], "dir": e.get("dir_a", ""), "key": key,
                     "where": "beside", "bucket": "interface", "gap": 0.0, "why": "beside a town's footprint"})
    return rows


GROUPS = (("towns", lambda r: r["town"] and r["kind"] != "beside"), ("beside a town", lambda r: r["kind"] == "beside"),
          ("other places", lambda r: not r["town"]))


def summary(rows):
    out = {}
    for name, pick in GROUPS:
        for where in ("outer", "inner", "beside"):
            sel = [r for r in rows if pick(r) and r["where"] == where]
            if sel:
                c = collections.Counter(r["bucket"] for r in sel)
                out["%s, %s" % (name, where)] = {b: c.get(b, 0) for b in BUCKETS}
    return out


def ratchet_counts(rows):
    """{"<group>/<bucket>": n} of the WRONG buckets: what tests/test_place_walls.py holds."""
    out = {}
    for name, pick in GROUPS:
        for b in WRONG:
            n = sum(1 for r in rows if pick(r) and r["bucket"] == b)
            if name != "beside a town" or b == "interface":
                out["%s/%s" % (name, b)] = n
        if name != "beside a town":
            out["%s/twin" % name] = sum(1 for r in rows if pick(r) and r["bucket"] == "twin")
    return out


# The buildings' walls (FIX.616; the user, 2026-11-22: "Main ticket for miniatures missing walls complained because buildings lacked walls,
# btw. Not rocks or something"): every side with no exit of a building's room (a room MMapper calls INDOORS, in any frame: a miniature, a
# town, a village, an instance, a house on the land) carries a wall of its own: a kit's room-high wall (the ruined kit's for a ruin), or the
# twin edge's on the same line, or the city's own builders'. Rocks, thickets, trees, a low course or nothing is no building's wall.
#   wall          a kit's wall closes it (bucket kit), the city's own builders draw it (city), or its twin on the line does (held `twin`)
#   wall_gap      a kit wall with a gap (kit_gap, twin): the layout's or a way's, listed
#   no_wall       anything else: course pieces only (rock, thicket, tree, fence, a low course), nothing with a held reason, nothing at all
# A no_wall side is put down to its cause: `open sky, names a building` (the sky rule draws the room under the open sky, a ruin, a roofless
# or sun-flagged hut, and its name names a building: Settlements.roofless_building(), the building's wall since FIX.616), `open sky, an open
# place` (a tower's top, battlements, a flet, a deck, a garden, a deathtrap's fall: no building's side, kept), or the bucket and held reason.
BUILDING = "INDOORS"
BUILDING_NAMES = r"\b(?:huts?|houses?|homes?|cottages?|cabins?|shack|sheds?|hovel|barns?|stables?|storerooms?|store ?rooms?|storage|building|farmhouse|watchtower|watch ?room|guard ?room|towers?|shelter|cellar|quarters|inns?|tavern|shops?|chapel|temple|mill|smithy|workshop)\b"   # Settlements.ROOFLESS_BUILDING_NAMES
OPEN_NAMES = r"\b(?:balcony|terraces?|terrasse|patio|battlements?|ramparts?|rooftops?|roofs?|tower-roof|top of|atop|platform|veranda|porch|portico|ledge|gardens?|park|lawn|orchard|grove|beach|overlook|lookout|look-out|gazebo|deck|promenade|pavilion|under|beneath|below|above|before|outside|yard|courtyard|in front of)\b"   # Settlements.OPEN_PLACE_NAMES and ROOFLESS_OPEN_NAMES
BUILDING_VERDICTS = ("wall", "wall_gap", "no_wall")


def names_building(name):
    """Whether a room's name names a building and no open place (Settlements.roofless_building()'s words)."""
    import re
    low = (name or "").lower()
    return bool(re.search(BUILDING_NAMES, low)) and not re.search(OPEN_NAMES, low)


def building_census(table, rows, terrain, names):
    """Rows of the buildings' sides: each census row with a building's room (BUILDING) on a face, once a face, with `verdict` (BUILDING_VERDICTS)
    and `cause` for a no_wall side (the module's words)."""
    by_key = {e["key"]: e for e in table["edges"]}
    out = []
    for r in rows:
        e = by_key.get(r["key"]) or {}
        for k in ("a", "b"):
            rid = e.get(k)
            if not rid or terrain.get(rid) != BUILDING or rid != r["room"] and r["where"] != "inner":
                continue
            b = r["bucket"]
            if b in ("kit", "city") or b == "reason" and r["why"] == "twin":
                verdict, cause = "wall", ""
            elif b in ("kit_gap", "twin"):
                verdict, cause = "wall_gap", b
            else:
                verdict = "no_wall"
                if e.get("outdoors_" + k):
                    cause = "open sky, names a building" if names_building(names.get(rid)) else "open sky, an open place"
                else:
                    cause = b + (": " + r["why"].split(":")[0] if r["why"] else "")
            out.append(dict(r, room=rid, name=names.get(rid, ""), verdict=verdict, cause=cause))
    return out


def building_report(brows, examples):
    """Lines of the buildings' census: verdicts by place kind, the no_wall sides by cause with examples."""
    lines = ["buildings (FIX.616): %d sides with no exit of %d building rooms" % (len(brows), len({r["room"] for r in brows}))]
    kinds = sorted({r["kind"] for r in brows})
    lines.append("%-14s %s" % ("", " ".join("%9s" % v for v in BUILDING_VERDICTS)))
    for kind in kinds:
        c = collections.Counter(r["verdict"] for r in brows if r["kind"] == kind)
        lines.append("%-14s %s" % (kind, " ".join("%9d" % c.get(v, 0) for v in BUILDING_VERDICTS)))
    bad = [r for r in brows if r["verdict"] == "no_wall"]
    for cause, n in collections.Counter(r["cause"] for r in bad).most_common():
        sel = [r for r in bad if r["cause"] == cause]
        lines.append("  no_wall / %s: %d sides of %d rooms" % (cause, n, len({r["room"] for r in sel})))
        seen = []
        for r in sel:
            if r["room"] not in seen:
                seen.append(r["room"])
        lines.extend("     %s %s  [%s]" % (rid, next(r["name"] for r in sel if r["room"] == rid)[:40], next(r["place"] for r in sel if r["room"] == rid)) for rid in seen[:examples])
    return lines


RING_LAID = ("stone", "ruined", "palisade")     # bake/side_pieces/city_ring.py LAID: the kinds with pieces of their own
RING_MESHES = ("Town_Wall_", "Town_Gatehouse", "Tharbad_Gate_Tower", "tharbad/city-wall", "tharbad/corner-tower", "tharbad/gate-tower", "Palisade_Run_", "Ruin_Wall_Run", "Palisade_Gate", "Dunland_Bronze_Gate",
               "Wall_Ashlar_Straight", "Tower_Intact", "Gate_Arch")
RING_WRONG = ("ring_missing", "ring_inner", "ring_on_exception", "gate_missing", "exit_bare", "town_no_ring")


def ring_meshes():
    """What the name of a ring's model holds: RING_MESHES, or a file a gate assembly lays."""
    return RING_MESHES + tuple(gate_assembly.files())


def ring_keys(head, rec):
    """The edge keys with a piece of a ring's model (ring_meshes)."""
    import numpy as np
    pieces = ring_meshes()
    ring = np.array([any(m in str(name) for m in pieces) for name in head["meshes"]], bool)
    return {head["edges"][i] for i in set(rec["edge"][ring[rec["mesh"]]].tolist())} if len(rec) else set()


def ring_census(table, head, with_ring, rows, places, of, terrain):
    """({name: count}, {name: [keys]}) of the city ring's rows (the module's words): RING_WRONG and what is printed beside them."""
    ring = head.get("ring") or {}
    bucket = {r["key"]: r["bucket"] for r in rows}
    by_key = {e["key"]: e for e in table["edges"]}
    drawn = set(head.get("edges") or ()) | set(head.get("entrances") or ()) | set(head.get("city") or ()) | set(head.get("held") or ()) | set(head.get("interface") or ())
    count, keys = collections.Counter(), collections.defaultdict(list)

    def hit(name, key):
        count[name] += 1
        keys[name].append(key)

    by_town = collections.defaultdict(lambda: [0, 0, 0])  # place -> [outline sides, of them with the ring laid, of them that may carry it]
    for key, row in sorted(ring.items()):
        kind, why, gate, laid = row[:4]
        if len(row) > 4:
            by_town[row[4]][0] += 1
            by_town[row[4]][1] += int(bool(laid))
            by_town[row[4]][2] += int(not why and not gate)   # an exception (bridge, waterfront, ...) or a gate carries no ring
        count["outline"] += 1
        count["kind:" + kind] += 1
        if kind in RING_LAID and laid and (row[5] if len(row) > 5 and row[5] else key) not in with_ring:
            hit("ring_missing", key)                      # the header says laid and no ring's piece stands on the side or with its room
        if why:
            count["excepted:" + why] += 1
            if key in with_ring or laid:
                hit("ring_on_exception", key)
        elif gate:
            count["gates"] += 1
            if kind in RING_LAID and not laid:
                hit("gate_missing", key)
        elif not laid:
            hit("ring_missing", key)
    for place, (kind, _by, _rooms) in sorted((head.get("ring_towns") or {}).items()):      # FIX.536: "It is in general always a ring"
        count["towns"] += 1
        count["town_kind:" + (kind or "none")] += 1
        if not by_town.get(place, [0, 0, 0])[0]:
            count["towns_no_outline"] += 1                # every room of it up a tree or under the ground, or none of this bake's: nothing to ring
        elif kind and not by_town[place][1] and not by_town[place][2]:
            count["towns_all_excepted"] += 1              # every side of its outline a gate or an exception ("always a ring, except for exceptions")
        elif not kind or not by_town[place][1]:
            hit("town_no_ring", place)
    for key in sorted(with_ring):
        if key.startswith("ring:"):
            continue
        e = by_key.get(key) or {}
        both = e.get("a") and e.get("b") and of.get(e["a"]) == of.get(e["b"]) and terrain.get(e["a"]) == CITY and terrain.get(e["b"]) == CITY
        if key not in ring or both:
            hit("ring_inner", key)
    for e in table["edges"]:
        a, b = e.get("a"), e.get("b")
        pa, pb = of.get(a), of.get(b or "")
        if e.get("kind") not in ("opening", "drawn") or pa == pb or not any(places.get(p, {}).get("kind") == "miniature" for p in (pa, pb)):
            continue
        count["miniature_exits"] += 1
        faces = {e["key"], "%s:%s|" % (a, e.get("dir_a")), "%s:%s|" % (b, e.get("dir_b") or OPPOSITE.get(e.get("dir_a"), ""))}     # a way laid by one face has that face's key
        if not faces & drawn:
            hit("exit_bare", e["key"])
    for name in RING_WRONG:
        count[name] += 0
    return dict(count), dict(keys)


# The miniatures' wall detectors (FEAT.360, batch D1; the plan: storage/packages/batch-d-plan.md; FEAT.216, FIX.653, FIX.597): four classes of fault
# at a miniature, counted from the shipped world (side_pieces.bin, the edge table) and found.json, each only to fall once batch D's fixes land.
# A miniature is a found space the bake draws small, no cave (family `cave`, or a portal whose icons are all NATURAL_ICONS): an IN-PLACE one (display `miniature`, no frame of the table: its rooms stand on the land
# at found's `realised` rects, its footprint is where its rooms are), a FRAME one (a table frame of kind `miniature` or `portal`: its rooms stand
# in the frame at the frame's rects; its found footprint, a portal's model, is the cell it stands on the land).
#   land_sides            a land room's side pieces (frame 0, not a kit's, not a ring's, not a door's) lying along a miniature's footprint
#                         or inside it: the land lays only terrain there (FEAT.216 point 3, batch D3). A key counts where its pieces stand on
#                         the footprint grown by OFF_LINE for ALONG_SHARE of them or more (bake/side_pieces/side_miniature.py on_footprint(), the rule the
#                         side pass holds a side by: a side meeting the footprint at a corner is not along it), and an in-place miniature's
#                         own side counts where a piece of it stands taller than TALLEST times its room's scale (laid at the land's scale,
#                         a land body's mass on the cell's line: the rock band across Fornost, MAPEDIT.615, FIX.370)
#   side_no_course        (B6, B5's rule at miniature scale) a closed or void side of a miniature's room with no piece of any kind on its line
#   door_bare_side        a side of a miniature's room with a way that has a door or an arch (a closure door, or an entrance of kind doorway,
#                         archway, portal, gate, gateway) and, outside that way's opening and an open floor's stretch, a gap of GAP or more
#                         where no course piece COURSE_H tall at the room's scale stands (a low dry-stone wall is a course; batch D4)
#   closed_across_way     a piece that closes its side (not a door's, a gate's or a threshold's) standing inside the opening of a real exit
#                         (an `opening` or `drawn` way) or of a model's entrance (an entrance of kind `model`) of a miniature's room: a wall or
#                         a ring across a way (MAPEDIT.907; batch D4)
#   Batch D4's measure: the opening is the way's own furniture on the line (between a gate's posts, a doorway's span; a way laid on its face alone,
#   side_portals, under its face key), else its entrance row's width at the room's scale; the pieces of the room's own storey of a frame only, never
#   another room's canopy. Each row's `held` names a remainder's reason: the header's (held, city, interface), or twin, neighbour, secret (below).
#   plate_no_room         a cell of an in-place miniature's ground plate that no room of the miniature takes on any storey (FIX.653: the plate
#                         was laid over the bounding box; batch D2). The plate's cells are the answer's: `room_cells` where `own_ground` (a
#                         cellar, LayoutLand.ground_cells(), FIX.662), none on the land; an answer made before them: the footprint of a
#                         miniature whose level is by `cells`
MINI_CLASSES = ("land_sides", "overlap_sides", "door_bare_side", "closed_across_way", "side_no_course", "plate_no_room")
TALLEST = 15.0                                   # units: over the tallest piece a full room's side lays (a hero tree, 14.3)
OPENING_ROLES = ("frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth")      # side_pieces.bin roles of a way's own furniture
DOOR_KINDS = ("doorway", "archway", "portal", "gate", "gateway")      # entrance kinds with a door or an arch
WAY_KINDS = ("opening", "drawn")                 # the edge kinds of a real exit with a door, an arch or a threshold
DOOR_W = 2.0                                     # units: the opening of a way with no entrance row (a door is 2 wide)
TILE_UNITS = 64.0
Piece = collections.namedtuple("Piece", "frame x y d h closes kit ring role mesh key storey z", defaults=(0, 0.0))     # z: the base's height (the file's)
CANOPY_MESHES = ("crown", "limb")                # side_canopy.py: a room up a tree's leaves and limb, lifted to its platform


def located_pieces(head, rec):
    """[Piece]: every piece of side_pieces.bin with its place in its frame's units (frame: the header's index, 0 the world), whether it closes its
    side, whether it is a kit's or a ring's, its role and mesh names and its edge key."""
    import numpy as np
    tile = float(head["tile"])
    x = np.zeros(len(rec)); y = np.zeros(len(rec)); frame = np.zeros(len(rec), int); storey = np.zeros(len(rec), int)
    for tx, ty, first, count, fr, st in head["tiles"]:
        storey[first:first + count] = st
        x[first:first + count] = tx * tile
        y[first:first + count] = ty * tile
        frame[first:first + count] = fr
    x += rec["x"] / 65535.0 * tile
    y += rec["y"] / 65535.0 * tile
    meshes, roles, keys = [str(m) for m in head["meshes"]], [str(r) for r in head["roles"]], head["edges"]
    kit = [m.startswith("kit:") for m in meshes]
    held = ring_meshes()
    ring = [any(r in m for r in held) for m in meshes]
    return [Piece(int(frame[i]), float(x[i]), float(y[i]), rec["w"][i] / 100.0, rec["h"][i] / 100.0, bool(rec["role"][i] & 0x80), kit[rec["mesh"][i]],
                  ring[rec["mesh"][i]], roles[rec["role"][i] & 0x7F], meshes[rec["mesh"][i]], keys[rec["edge"][i]], int(storey[i]), rec["z"][i] / 100.0) for i in range(len(rec))]


class Pieces:
    """The pieces by frame and tile: near() the pieces of a frame inside a box."""
    def __init__(self, pieces):
        self.grid = collections.defaultdict(list)
        for p in pieces:
            self.grid[(p.frame, int(p.x // TILE_UNITS), int(p.y // TILE_UNITS))].append(p)

    def near(self, frame, x0, y0, x1, y1):
        for tx in range(int(x0 // TILE_UNITS), int(x1 // TILE_UNITS) + 1):
            for ty in range(int(y0 // TILE_UNITS), int(y1 // TILE_UNITS) + 1):
                for p in self.grid.get((frame, tx, ty), ()):
                    if x0 <= p.x <= x1 and y0 <= p.y <= y1:
                        yield p


def is_opening(p):
    """Whether a piece is a way's own furniture (a door's frame, a lintel, a ford, a gate) and so closes nothing."""
    return p.role in OPENING_ROLES or "gate" in p.mesh.lower()


def faces_of(key):
    """The rooms of an edge key ('a:north|b:south', 'a:north|'): the key's faces, a ring's or a lip's none."""
    return [] if side_key.of_a_room(key) else side_key.rooms_of(key)


def miniatures_of(table, found):
    """[{"id", "kind" (the frame's kind, or `land` for an in-place miniature), "display", "family", "frame" (the table's frame name, '' in place),
    "rooms" {room: (rect, scale)}, "footprint" [(x, y)], "plate" [(x, y)] (its own ground's cells: plate_cells()), "storeys" {room: storey} (a
    frame miniature's: the side pieces of its other storeys stand on the same lines)}]: the miniatures of the shipped
    world, as the side pass reads them (bake/side_pieces/side_miniature.py miniatures_of())."""
    frames = table.get("frames") or {}
    return [dict({k: v for k, v in m.items() if k != "space"}, plate=plate_cells(m["space"], m["footprint"]) if m["kind"] == "land" else [],
                 storeys={r: int(row[4]) for r, row in ((frames.get(m["frame"]) or {}).get("rooms") or {}).items() if len(row) > 4})
            for m in smi.miniatures_of(table, found)]


def plate_cells(sp, foot):
    """The cells an in-place miniature lays its own ground plate in, as the answer says (tools/found_gd/steps/bake_answer.gd, FIX.662): its `room_cells`
    where it has `own_ground`, none where it stands on the land; for an answer made before them, the footprint of one whose level is by `cells`."""
    if "own_ground" in sp:
        return sorted({(int(c[0]), int(c[1])) for c in sp.get("room_cells") or () if int(c[2]) == 0}) if sp["own_ground"] else []
    return list(foot) if sp.get("floor_by") == "cells" else []


def cell_rect_units(cell, grow=0.0):
    """(x0, y0, x1, y1) in units of the map cell (x, y) (its middle), grown by `grow` units."""
    return ((cell[0] - 0.5) * CELL - grow, (cell[1] - 0.5) * CELL - grow, (cell[0] + 0.5) * CELL + grow, (cell[1] + 0.5) * CELL + grow)


def land_piece(p):
    """Whether piece `p` is a land side's that closes (frame 0, not a kit's, a ring's, a tree room's canopy or a way's own furniture: the side pass
    keeps a kit wall and a canopy on a held side, bake/side_pieces/side_miniature.py kept())."""
    return (p.frame == 0 and p.closes and not p.kit and not p.ring and p.mesh not in CANOPY_MESHES and not is_opening(p)
            and not p.key.startswith("ring:"))


def course_gate_keys(edges):
    """{key}: the edge keys and face keys ('a:east|', a way laid on its face alone) of the land course's gates (bake/side_pieces/side_miniature.py course_gate():
    the hedge or fence with the gate in it is the land's side, laid by the side pass, never held for the miniature behind: Birch Gate 10332 east)."""
    out = set()
    for e in edges:
        if smi.course_gate(e):
            out.add(e["key"])
            out.add("%s:%s|" % (e["a"], e.get("dir_a")))
            if e.get("b"):
                out.add("%s:%s|" % (e["b"], e.get("dir_b") or OPPOSITE.get(e.get("dir_a"))))
    return out


def line_on_footprint(cells, rect, side):
    """Whether a side's line (side_line() of `rect`, SAMPLES points) touches the footprint `cells` (bake/side_pieces/side_miniature.py touches()): the side pass's own test of a
    land side (bake/side_pieces/side_miniature.py held_keys(): the line's points, not its pieces, so a side meeting the footprint at a corner whose band's
    pieces crowd that corner is not along it)."""
    (x0, y0), (x1, y1) = side_line(rect, side)
    n = smi.SAMPLES
    return smi.touches(cells, [(x0 + (x1 - x0) * (i + 0.5) / n, y0 + (y1 - y0) * (i + 0.5) / n) for i in range(n)])


ROOM_EDGE = 0.25


def line_in_rooms(rooms, rect, side):
    if rect is None:
        return False
    (x0, y0), (x1, y1) = side_line(rect, side)
    low_x, high_x, low_y, high_y = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
    for (x, y, w, h), _scale in rooms.values():
        left, right, bottom, top = x * CELL, (x + w) * CELL, y * CELL, (y + h) * CELL
        if min(high_x, right - ROOM_EDGE) >= max(low_x, left + ROOM_EDGE) and min(high_y, top - ROOM_EDGE) >= max(low_y, bottom + ROOM_EDGE):
            return True
    return False


def land_sides(mini, index, by_key=None, rect_of=None, gates=(), others=None):
    if by_key is None:
        by_key = collections.defaultdict(list)
        for ps in index.grid.values():
            for p in ps:
                if land_piece(p):
                    by_key[p.key].append(p)
    others = others or {}
    members, cells, found_keys = set(mini["rooms"]), set(mini["footprint"]), {}
    for cell in mini["footprint"]:
        for p in index.near(0, *cell_rect_units(cell, OFF_LINE)):
            if not land_piece(p) or p.key in found_keys or p.key in gates:
                continue
            faces = faces_of(p.key)
            land = [r for r in faces if r not in members]
            own = [r for r in faces if r in members] if mini["kind"] == "land" else []
            foreign = [r for r in land if others.get(r, mini["id"]) != mini["id"]]
            if own:
                most = TALLEST * min(mini["rooms"][r][1] for r in own)
                if any(q.h > most for q in by_key[p.key]):
                    found_keys[p.key] = ("land_sides", own, "own side laid at the land's scale")
            elif land and not foreign and smi.touches(cells, [(q.x, q.y) for q in by_key[p.key]]):
                rects = [(r, rect_of(r)) for r in land if side_of(p.key, r) in SIDES] if rect_of else []
                if any(q is not None for _r, q in rects) and not any(q is not None and line_on_footprint(cells, q, side_of(p.key, r))
                                                                     for r, q in rects):
                    continue
                found_keys[p.key] = ("land_sides", land, "land pieces along the footprint")
    return [{"class": cls, "space": mini["id"], "room": ",".join(rooms), "dir": side_of(key, rooms[0]), "key": key, "detail": why}
            for key, (cls, rooms, why) in sorted(found_keys.items())]


def overlap_sides(mini, index, rect_of, others):
    if mini["kind"] != "land":
        return []
    found_keys = {}
    for (x, y, w, h), _scale in mini["rooms"].values():
        for p in index.near(0, x * CELL - OFF_LINE, y * CELL - OFF_LINE, (x + w) * CELL + OFF_LINE, (y + h) * CELL + OFF_LINE):
            if p.frame != 0 or not p.closes or p.ring or p.key in found_keys:
                continue
            faces = faces_of(p.key)
            if any(r in mini["rooms"] for r in faces):
                continue
            over = [r for r in faces if others.get(r, mini["id"]) != mini["id"] and side_of(p.key, r) in SIDES
                    and line_in_rooms(mini["rooms"], rect_of(r), side_of(p.key, r))]
            if over:
                found_keys[p.key] = over
    return [{"class": "overlap_sides", "space": mini["id"], "room": ",".join(rooms), "dir": side_of(key, rooms[0]), "key": key,
             "detail": "the own side of %s's room runs through a room of this miniature" % others[rooms[0]]}
            for key, rooms in sorted(found_keys.items())]


def side_of(key, room):
    """The side of `room` an edge key names."""
    return next((side for of, side in side_key.sides_of(side_key.edge_of(key)) if of == room), "")


def plate_no_room(mini):
    """Rows of a miniature's plate_no_room: the footprint cells no room takes (a room takes the cells its rect overlaps, on any storey)."""
    if not mini["plate"]:
        return []
    taken = set()
    for rect, _scale in mini["rooms"].values():
        x0, y0, w, h = rect
        for cx in range(math.floor(x0 + 0.5), math.ceil(x0 + w - 0.5) + 1):
            for cy in range(math.floor(y0 + 0.5), math.ceil(y0 + h - 0.5) + 1):
                if x0 < cx + 0.5 - 1e-6 and cx - 0.5 < x0 + w - 1e-6 and y0 < cy + 0.5 - 1e-6 and cy - 0.5 < y0 + h - 1e-6:
                    taken.add((cx, cy))
    return [{"class": "plate_no_room", "space": mini["id"], "room": "", "dir": "", "key": "%d,%d" % cell, "detail": "cell (%d, %d): a ground plate, no room on any storey" % cell}
            for cell in mini["plate"] if cell not in taken]


def way_window(rect, side, key, entrances, near=(), scale=1.0, room="", way_scale=None, other=None):
    """(line, lo, hi): a way's opening along the line of a rect's side, in units from the line's start: the span the way's own furniture of its
    key takes on the line (a door's frame, a kit's doorway, a lintel, a mouth: is_opening()); else the entrance row's width at the room's scale
    (the row's width is a full room's; the client draws the way at the room's scale) about `room`'s own offset (the row's first, room b's the
    sixth; a smaller room's is per cell of its side, side_small.room_units()), else DOOR_W at the room's scale at the middle (batch D4: a full room's 4-unit window on a room drawn at 0.4 took
    the wall beside its door for a wall across it). `way_scale`: the scale the way is laid at where it is not the room's (a way into a room drawn
    smaller, way_scale_of()): the width's. `other`: the rect of the room across, whose side's middle a row without room b's own offset is
    measured from (side_compose.along_of(): the row's first is room a's; B6, Moria 37909 south: about b's middle it put the window on b's wall)."""
    line = side_line(rect, side)
    L = along(line, *line[0])[1]
    keys = {key, "%s:%s|" % (room, side)} if room else {key}        # a way out of a frame is laid on its face alone (side_portals.face_key())
    own = [(along(line, p.x, p.y)[0], p.d) for p in near if p.key in keys and is_opening(p) and along(line, p.x, p.y)[2] <= OFF_LINE]
    if len(own) > 1:        # a gate's two posts (a frame's, a lintel's ends): the opening is between them
        return line, max(0.0, min(u for u, _d in own)), min(L, max(u for u, _d in own))
    if own:                 # a kit's doorway, a mouth: the one piece's span
        return line, max(0.0, own[0][0] - own[0][1] / 2.0), min(L, own[0][0] + own[0][1] / 2.0)
    row = entrances.get(key) or (entrances.get("%s:%s|" % (room, side)) if room else None)
    if row:
        face_b = side_key.rooms_of(key)[1:] == [room]
        val = float(row[5]) if face_b and len(row) > 5 else float(row[0])
        width, offset = float(row[1]) * (way_scale or scale), val * (L / CELL if scale < 1.0 else 1.0)
        if face_b and entrances.get(key) and len(row) <= 5 and other is not None and scale >= 1.0:     # the edge's row; a face's own is about its middle
            (ax, ay), (bx, by) = side_line(other, OPPOSITE[side])
            middle, _L, off = along(line, (ax + bx) / 2.0, (ay + by) / 2.0)
            if off <= OFF_LINE and 0.0 <= middle <= L:      # the two sides on one line, facing; rooms placed apart keep the row's offset about this side's middle
                return line, middle + offset - width / 2.0, middle + offset + width / 2.0
    else:
        width, offset = DOOR_W * (way_scale or scale), 0.0
    return line, L / 2.0 + offset - width / 2.0, L / 2.0 + offset + width / 2.0


def row_of(edge, room, entrances):
    """The entrance row of a way at `room`'s face: the edge's, else its face's own where the way is laid on each face alone (side_portals)."""
    side = edge.get("dir_a") if edge.get("a") == room else (edge.get("dir_b") or OPPOSITE.get(edge.get("dir_a")))
    return entrances.get(edge["key"]) or entrances.get("%s:%s|" % (room, side))


def has_door(edge, room, entrances):
    """Whether a way is a door or an arch at `room`'s face: a closure door, or an entrance row of kind DOOR_KINDS."""
    face = "closure_a" if edge.get("a") == room else "closure_b"
    row = row_of(edge, room, entrances)
    return bool((edge.get(face) or {}).get("door")) or bool(row and row[2] in DOOR_KINDS)


OPEN_KINDS = ("open",)
CLOSED_KINDS = ("closed", "void")                # the edge kinds of a side with no way: the bake owes it one closer (B5's rule at miniature scale)
TINY = 0.25                                     # decision 11: a room drawn under this scale (sides_checks()'s `tiny`)
COURSE_H = 0.4                                  # units at the room's scale: a course piece this tall stands on the line (door_bare_side asks whether a
                                                # wall course runs beside the door, a knee-high dry-stone wall's or a ruin's blocks too, not whether it shuts)                          # an open floor between two rooms: no wall course on its stretch by design


def subtract(gaps, cuts):
    """The stretches [(lo, hi)] of `gaps` outside every stretch of `cuts`."""
    out = list(gaps)
    for c0, c1 in cuts:
        nxt = []
        for g0, g1 in out:
            if c1 <= g0 or c0 >= g1:
                nxt.append((g0, g1))
                continue
            if c0 - g0 > 0.01:
                nxt.append((g0, c0))
            if g1 - c1 > 0.01:
                nxt.append((c1, g1))
        out = nxt
    return out


# Named remainders of closed_across_way beyond the header's reasons (the census's own words, each a fault of another stage than the side pass):
#   twin       the pieces are another room's side drawn on this room's or the way's other room's rectangle (the layout draws two rooms on one place)
#   neighbour  the pieces are a third room's side standing in the opening (the way leads elsewhere, a legend home's door or a space's way,
#              and the layout draws another room where it opens: Fornost's 102574 west into Avid's residence, 102593's east side in its door)
#   secret     a hidden way whose course runs whole over it until found (D4, FIX.512)
#   natural    (door_bare_side) a place's front from the open land whose side is the land's own growth, no wall course by nature (natural_front())
#   apart      (door_bare_side, B6 step 2) the rooms either side of the way do not meet on one line in the miniature's layout (the room across stands
#              more than OFF_LINE from this side's line: a cell or more off, a way laid between rooms placed apart, Moria's halls, Savage Garden): the
#              pair's key laid its wall and doorway on ONE face's line (before B6 step 2b bake/side_pieces/side_portals.py long_lone() split only a way with one kit
#              face); now each such way is two faces, so a row left here is a face the split did not reach. Counted, named so it is not read as the door's gap
#   tiny       a room drawn under TINY (the Fields of Combe at about 0.17): the pieces are the room's or its neighbours' other sides, none of them the
#              way's own, crowding a window a few units wide (decision 11, batch D4b, decided by Fable 2026-11-26: an accepted remainder)


WALK_REACH = 0.1                                # units a piece must reach into the walk line to stand across it (D4b)


def on_walk(u, p, lo, hi, scale=1.0):
    """Whether piece `p` at `u` along the side stands on the way's walk: its span reaches more than WALK_REACH into the stretch a body walks through,
    DOOR_W at the room's scale about the window's middle (batch D4b: a kit wall's halves beside its 2-unit doorway stood inside a portal row's
    4-unit window, The Grey Havens 1608 west), and it is no plank door's head (a `kit_plain` piece as wide as the gap: the wall over the door,
    side_frames.plank_pieces(), the Farm House 117467 east)."""
    mid, half = (lo + hi) / 2.0, min(hi - lo, DOOR_W * scale) / 2.0
    if p.role == "kit_plain" and p.d <= (hi - lo) + 0.1 and abs(u - mid) < 0.25:
        return False
    return min(u + p.d / 2.0, mid + half) - max(u - p.d / 2.0, mid - half) > WALK_REACH


def natural_front(e, rid, side, entrances, near):
    """Whether way `e` at `rid`'s side is a place's front from the open land (a portal's way in: entrance row type "portal", no frame, D5 answer 6)
    whose side is the land's own growth (NATURAL_MESHES: a thicket, reeds, stones of a bank): no wall course runs there by nature, a gap in it is
    the land's (door_bare_side's `natural`, batch D4b: Entangled Bushes, Intertwined Paths, the Log Jam, the Shallow Gulf)."""
    row = row_of(e, rid, entrances)
    if not row or row[2] != "portal" or (row[4] if len(row) > 4 and isinstance(row[4], dict) else {}).get("frame", "none") != "none":
        return False
    own = [p for p in near if p.closes]
    return bool(own) and all(p.mesh.split(":")[0] in NATURAL_MESHES for p in own)


NATURAL_MESHES = ("thicket", "tree", "tuft", "reed", "stone", "rock", "bush", "shrub", "boulder")


def twin_piece(p, rid, rect, rect_of):
    """Whether piece `p` is another room's side standing on room `rid`'s rectangle `rect`: a face of its key that is not `rid` drawn over it
    (rect_of(): their rectangles overlap by more than a sliver), so the layout draws two rooms on one place (the census's `twin`: a fault of the
    layout, counted)."""
    for r in faces_of(p.key):
        o = rect_of(r) if r != rid else None
        if o is not None and len(o) > 4 and len(rect) > 4 and o[4] != rect[4]:
            continue
        if o is not None and min(rect[0] + rect[2], o[0] + o[2]) - max(rect[0], o[0]) > 0.05 and min(rect[1] + rect[3], o[1] + o[3]) - max(rect[1], o[1]) > 0.05:
            return True
    return False


def named_of(head):
    """{edge key: the reason the side pass states for what it laid there}: the header's `held` reasons, `city` (the town's own builders draw it) and
    `interface` (the land beside a town): a finding on such a key is a named remainder, not a fault of the side pass."""
    named = {k: str(v) for k, v in (head.get("held") or {}).items()}
    for k in head.get("city") or ():
        named.setdefault(k, "city")
    for k in head.get("interface") or ():
        named.setdefault(k, "interface")
    return named


def apart_from(rect, side, other_rect):
    """Whether the room across (`other_rect`) stands apart from side `side` of `rect`: its facing side's line is more than OFF_LINE from this side's
    line, or it stands beside it with no stretch of it along this side (B6 step 2: a way between rooms placed a cell or more off, laid by its pair's key on one face only, side_portals.long_lone())."""
    if other_rect is None:
        return False
    a, b = side_line(rect, side), side_line(other_rect, OPPOSITE[side])
    return along(a, *b[0])[2] > OFF_LINE or not own_stretch(a, other_rect, OPPOSITE[side], ())


def way_scale_of(scale, other, scale_of=None):
    """The scale a way of a room drawn at `scale` into room `other` is laid at: the smaller of the two rooms' (side_small.scale_of(): an edge is laid
    at its smallest face's scale), `scale` where `other`'s is unknown. FIX.663: a way from a full room into a miniature drawn at a third is laid
    at the miniature's scale; a miniature's front (The Grey Havens 1616 west into the Elven Village's 1699) is cut wider in the row itself
    (side_small.front_width(): the row's width times this scale is the full room's door)."""
    theirs = scale_of(other) if scale_of and other else None
    return min(scale, theirs) if theirs else scale


def landing_face(e, rid):
    """Whether room `rid` is the landing face of one-way way `e`: the other room has the exit, `rid` has none on this side. The bake
    closes such a face as the room's own closed side (B5 step 5, bake/side_portals.one_face(landing=True): the forest mazes' one-way
    paths, 98536, 116022), so its course across the arriving way is the game's own: no way out of the room there."""
    if not e.get("one_way"):
        return False
    k, o = ("a", "b") if e.get("a") == rid else ("b", "a")
    return not e.get("exit_" + k) and bool(e.get("exit_" + o))


def flagged(e, rid):
    """Whether edge record `e` flags an exit at room `rid`'s face (`exit_a` for its a, `exit_b` for its b; FIX.833: every exit of the map is one
    record's flag)."""
    return bool(e.get("exit_a")) if e.get("a") == rid else bool(e.get("exit_b")) if e.get("b") == rid else False


def face_ways(face, rid, entrances):
    """The ways of room `rid`'s side among the records `face` on it: a flagged exit of the room (FIX.833), an `opening` or `drawn` way (a one-way's
    landing face too: landing_face()), or a model's entrance (an entrance row of kind `model`)."""
    return [e for e in face if flagged(e, rid) or e.get("kind") in WAY_KINDS or (row_of(e, rid, entrances) or [0, 0, ""])[2] == "model"]


def side_near(index, frame_ix, rect, side, keys_of, storey=None, keep=None):
    """(line, L, pieces): the line of `rect`'s side, its length and the pieces of frame `frame_ix` standing on it (within OFF_LINE, along its
    length): of the room's own storey of a frame only (`storey`), never another room's canopy, and `keep(p)` where given (the land's own level)."""
    line = side_line(rect, side)
    L = along(line, *line[0])[1]
    box = (min(line[0][0], line[1][0]) - OFF_LINE, min(line[0][1], line[1][1]) - OFF_LINE, max(line[0][0], line[1][0]) + OFF_LINE, max(line[0][1], line[1][1]) + OFF_LINE)
    near = [p for p in index.near(frame_ix, *box) if along(line, p.x, p.y)[2] <= OFF_LINE and 0.0 <= along(line, p.x, p.y)[0] <= L
            and (not frame_ix or storey is None or p.storey == storey) and not (p.mesh in CANOPY_MESHES and p.key not in keys_of) and (keep is None or keep(p))]
    return line, L, near


def way_windows(rid, rect, side, ways, near, entrances, scale, L, rect_of=None, scale_of=None):
    """[(lo, hi, e)]: each way's window on the side's line (way_window()), clipped to it."""
    out = []
    for e in ways:
        other = e.get("b") if e.get("a") == rid else e.get("a")
        ws = way_scale_of(scale, other, scale_of)
        _, lo, hi = way_window(rect, side, e["key"], entrances, near, scale, rid, ws, rect_of(other) if rect_of and other else None)
        out.append((max(0.0, lo), min(L, hi), e))
    return out


class WayIndex(collections.defaultdict):
    """stage_ways()'s {way key: rows}, with `decks` {key: deck} (the keys laid off deck 0)."""
    decks = {}


def read_ways(world):
    """The corridors file beside side_pieces.bin in `world` (bake/side_pieces/side_frames.py WAYS_FILE, ways_doc()), None where the bake wrote none."""
    from bake.side_pieces import side_frames as sf
    path = os.path.join(world, sf.WAYS_FILE)
    if not os.path.exists(path):
        return None
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def stage_ways(doc, head=None):
    """{way key: [(frame, (storey, deck), corridor, lets)]}: the corridors the side stage cleared and T3 held, as it wrote them beside
    side_pieces.bin (`doc`, read_ways(): bake/side_pieces/side_frames.py ways_doc(), FIX.833 hole 2c; the deck of rooms stacked in one storey,
    side_frames.storey_decks(), whose pass T3 asks over its own pieces only: its `decks`), side_pieces.exit_way()'s rectangle (cx, cy, ax, ay,
    hw, hl, h) in its frame's units, and `lets`, the keys whose pieces T3 lets stand in it (over the way's head room, another storey's, a way the
    layout draws over a wall, a small room's beside the way). The frame is the index into side_pieces.bin's header `frames` (`head`: mapped by
    name). The census never derives a corridor of its own."""
    doc = doc or {}
    out = WayIndex(list)
    out.decks = dict(doc.get("decks") or {})
    names = doc.get("frames")
    at = {n: i for i, n in enumerate(head.get("frames") or ())} if head is not None and names is not None else None
    for key, frame, storey, deck, cx, cy, ax, ay, hw, hl, h, lets in doc.get("ways") or ():
        fr = int(frame) if at is None else at.get(names[int(frame)], -1)
        out[key].append((fr, (int(storey), int(deck)), {"cx": cx, "cy": cy, "ax": ax, "ay": ay, "hw": hw, "hl": hl, "h": h}, frozenset(lets)))
    return out


RECORD_REACH = 0.006        # units: the most a piece's reach can move in side_pieces.bin's record (its place, u16 of a 64-unit tile: 0.0005; its
                            # footprint's radius, the diameter u16 / 100: 0.005); a piece T3 kept out of a corridor reads back at most this far in
RECORD_HEIGHT = 0.005       # units: the most a piece's height can move in the record (u16 / 100)


def way_hits(index, frame, storey, w, lets, decks=None):
    """[Piece]: the pieces of the drawn file standing in corridor `w` of frame `frame`'s `storey` (storey, deck), as side_pieces.verify()'s T3 asks it
    (bake/side_pieces/way_clear.py corridor_hits() over the pieces of the 3 x 3 cells about the way's middle, its storey's only, not a way's own furniture
    by role (side_pieces.NONBLOCK_ROLES), any base: the file keeps no ground, the stage names the keys it lets stand (`lets`)), the corridor
    narrowed and its clear height raised by what the record's rounding can move (RECORD_REACH, RECORD_HEIGHT): a piece T3 passed never reads
    back in it, one T3 failed always does past the rounding. One rule: the census and T3 give one answer on one file."""
    import numpy as np
    from bake.side_pieces import way_clear
    from bake.side_pieces import side_pieces as sp
    i0, j0 = math.floor(w["cx"] / sp.CELL), math.floor(w["cy"] / sp.CELL)
    box = ((i0 - 1) * sp.CELL, (j0 - 1) * sp.CELL, (i0 + 2) * sp.CELL, (j0 + 2) * sp.CELL)
    decks = decks or {}
    cand = [p for p in index.near(frame, *box) if (p.storey, decks.get(p.key, 0)) == storey and abs(math.floor(p.x / sp.CELL) - i0) <= 1 and abs(math.floor(p.y / sp.CELL) - j0) <= 1
            and p.role not in sp.NONBLOCK_ROLES and p.key not in lets]
    if not cand:
        return []
    hit = way_clear.corridor_hits(np.array([p.x for p in cand]), np.array([p.y for p in cand]), np.array([p.d / 2.0 for p in cand]), np.array([p.h for p in cand]),
                            np.array([p.z for p in cand]), way_clear.ANY_GROUND, w["cx"], w["cy"], w["ax"], w["ay"], w["hw"] - RECORD_REACH, w["hl"] - RECORD_REACH,
                            w["h"] + RECORD_HEIGHT)
    return [cand[i] for i in hit]


def across_ways(space, rid, rect, scale, side, ways, ways_of, index, named, rect_of=None):
    """The one rule of a piece across a way (FIX.833 hole 2; batch D4's closed_across_way): rows {"class": "closed_across_way", ...}, one per way of
    `ways` (edge records of room `rid`'s side) with a piece in a corridor the stage wrote for it (`ways_of`, stage_ways(): under its key, or its
    face's key where the way is laid on its face alone), way_hits(), T3's own test. Each row's `held` names a remainder's reason: the header's
    (named_of(): held, city, interface; `over_wall` is Fable's call A, the way drawn as the wall's marker), else landing (a one-way's arriving
    face), twin, neighbour or tiny. The miniatures' census (sides_checks()) and the census of every way (exit_windows()) both ask it."""
    rows, face_key = [], "%s:%s|" % (rid, side)
    for e in ways:
        across = []
        for frame, storey, w, lets in ways_of.get(e["key"], ()) or ways_of.get(face_key, ()):
            across = way_hits(index, frame, storey, w, lets, getattr(ways_of, "decks", None))
            if across:
                break
        if not across:
            continue
        other = e.get("b") if e.get("a") == rid else e.get("a")
        held = sorted({named[k] for k in {p.key for p in across} | {e["key"], face_key} if k in named})
        if not held and landing_face(e, rid):
            held = ["landing"]
        rects = [(rid, rect)] + ([(other, rect_of(other))] if rect_of and other and rect_of(other) is not None else [])
        if not held and rect_of and rect is not None and all(p.key not in (e["key"], face_key) and any(twin_piece(p, r, q, rect_of) for r, q in rects) for p in across):
            held = ["twin"]
        if not held and all(not {rid, other} & set(faces_of(p.key)) and not p.key.startswith("ring:") for p in across):
            held = ["neighbour"]
        if not held and scale < TINY and all(p.key not in (e["key"], face_key) for p in across):
            held = ["tiny"]
        rows.append({"class": "closed_across_way", "space": space, "room": rid, "dir": side, "key": e["key"], "held": ",".join(held),
                     "flagged": flagged(e, rid), "across": sorted({p.key for p in across}),
                     "detail": "%d pieces (%s) in the way" % (len(across), ", ".join(sorted({p.mesh for p in across})[:3]))})
    return rows


def sides_checks(mini, by_face, entrances, index, frame_ix, rect_of=None, named=None, scale_of=None, ways_of=None):
    """Rows of a miniature's door_bare_side and closed_across_way over its rooms' sides. `rect_of(room)`: a room's rect where known (its
    stretch on the side an open floor takes: no course there by design); `named` named_of(): a row's stated reason (`held`); `scale_of(room)`: a
    room's scale where drawn smaller than its cell (scales_of(); a way into such a room opens at its scale, way_scale_of()); `ways_of`
    stage_ways(): the corridors the stage wrote (closed_across_way asks only those, across_ways())."""
    rows, named = [], named or {}
    for rid, (rect, scale) in sorted(mini["rooms"].items()):
        for side in SIDES:
            face = by_face.get((rid, side), ())
            ways = face_ways(face, rid, entrances)
            keys_of = {e["key"] for e in face}
            line, L, near = side_near(index, frame_ix, rect, side, keys_of, (mini.get("storeys") or {}).get(rid))
            if not ways:
                if face and all(e.get("kind") in CLOSED_KINDS for e in face) and not near:     # B6 gap: a closed side with no piece of any kind on its line
                    side_keys = keys_of | {"%s:%s|" % (rid, side)}
                    rows.append({"class": "side_no_course", "space": mini["id"], "room": rid, "dir": side, "key": sorted(keys_of)[0],
                                 "held": ",".join(sorted({named[k] for k in side_keys if k in named})), "detail": "a closed side with no course on its line (%.1f units)" % L})
                continue
            windows = way_windows(rid, rect, side, ways, near, entrances, scale, L, rect_of, scale_of)
            rows += across_ways(mini["id"], rid, rect, scale, side, ways, ways_of or {}, index, named, rect_of)
            doors = [(lo, hi) for lo, hi, e in windows if has_door(e, rid, entrances)]
            if doors:
                gaps, at = [], 0.0
                for lo, hi in sorted((lo, hi) for lo, hi, _e in windows):
                    if lo - at > 0.01:
                        gaps.append((at, lo))
                    at = max(at, hi)
                if L - at > 0.01:
                    gaps.append((at, L))
                cuts = []
                for o in by_face.get((rid, side), ()):
                    other = o.get("b") if o.get("a") == rid else o.get("a")
                    r = rect_of(other) if rect_of and other and o.get("kind") in OPEN_KINDS else None
                    if r is not None:
                        cuts += own_stretch(line, r, side, ())
                gaps = subtract(gaps, cuts)
                walls = [(p.x, p.y, p.d, p.h, p.kit) for p in near if (p.closes or p.kit) and not is_opening(p) and p.role != "small"]
                widest = widest_gap(line, gaps, walls, scale, COURSE_H)
                if widest >= GAP * scale:
                    side_keys = {o["key"] for o in by_face.get((rid, side), ())} | {"%s:%s|" % (rid, side)}
                    held = sorted({named[k] for k in side_keys if k in named})
                    door_e = next(e for lo, hi, e in windows if has_door(e, rid, entrances))
                    if not held and natural_front(door_e, rid, side, entrances, near):
                        held = ["natural"]
                    across = door_e.get("b") if door_e.get("a") == rid else door_e.get("a")
                    if not held and rect_of and across and apart_from(rect, side, rect_of(across)):
                        held = ["apart"]
                    rows.append({"class": "door_bare_side", "space": mini["id"], "room": rid, "dir": side, "key": next(e["key"] for lo, hi, e in windows if has_door(e, rid, entrances)),
                                 "held": ",".join(held), "detail": "a gap of %.1f units in the wall course beside the door" % widest})
    return rows


def rects_of(table, found, cells=None):
    """rect_of(room): a room's rect (west, south, w, h in cells) as the miniature rows read it: its frame's row, the table's `world` row of a room
    moved or drawn smaller, found's `realised` one, else its map cell (`cells` {room: (x, y)}, the land's rooms at full size); None unknown."""
    rows = {rid: row for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items()}
    world, realised, cells = table.get("world") or {}, ((found.get("bake") or {}).get("realised") or {}), cells or {}

    def rect_of(rid):
        row = rows.get(rid) or world.get(rid) or realised.get(rid)
        if row is not None:
            return [float(v) for v in row[:4]]
        if rid in cells:
            return [cells[rid][0] - 0.5, cells[rid][1] - 0.5, 1.0, 1.0]
        return None
    return rect_of


def scales_of(table, found):
    """scale_of(room): the scale of a room drawn smaller than its cell (its frame's row's seventh, the table's `world` row's sixth), None for a
    room at full size or unknown."""
    scales = {rid: float(row[6]) for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items() if len(row) > 6}
    scales.update({rid: float(row[5]) for rid, row in (table.get("world") or {}).items() if len(row) > 5})

    def scale_of(rid):
        s = scales.get(rid)
        return s if s is not None and s < 1.0 else None
    return scale_of


def by_faces(edges):
    """{(room, side): [edge records on that face]} of the four sides (a way up or down has no side line)."""
    out = {}
    for e in edges:
        if e.get("dir_a") in SIDES:
            out.setdefault((e["a"], e["dir_a"]), []).append(e)
        if e.get("b") and (e.get("dir_b") or OPPOSITE.get(e.get("dir_a"))) in SIDES:
            out.setdefault((e["b"], e.get("dir_b") or OPPOSITE[e["dir_a"]]), []).append(e)
    return out


def exit_windows(table, found, head, rec, cells, ways):
    """FIX.833 hole 2c, the drawn check of exit.record on side_pieces.bin: (rows, count). Every corridor the stage wrote beside the file (`ways`, side_ways.json.gz,
    stage_ways(): every way it framed and every other side with a flagged exit, side_pieces.exit_way()) is asked across_ways()'s one rule, T3's;
    a row "closed_across_way" is a FAILURE (exit_window_failures()). Every side of the map with a flagged exit (flagged()) is then counted by
    what the file holds for it: a corridor (`windowed`), a way drawn as another room's face's marker (`over_wall`, Fable's call A: a row
    "over_wall", reported), or none (a row "no_window" naming the header's reason: a FAILURE, FIX.833 acceptance 3). `cells` {room: (x, y)}: the map's cells (rects_of())."""
    rect_of, scale_of, named = rects_of(table, found, cells), scales_of(table, found), named_of(head)
    over = head.get("over_wall") or {}
    ways_of = stage_ways(ways, head)
    index = Pieces(located_pieces(head, rec))
    by_key = {e["key"]: e for e in table["edges"]}
    rows, count = [], collections.Counter()
    for key in sorted(ways_of):
        count["ways"] += 1
        e = by_key.get(key) or pseudo_edge(key)      # a key the table lacks (a face laid alone, a frame's own wall past its ways): its first face
        rid = e["a"] if flagged(e, e["a"]) or not e.get("b") or not flagged(e, e["b"]) else e["b"]
        side = e["dir_a"] if rid == e["a"] else (e.get("dir_b") or OPPOSITE.get(e["dir_a"]))
        rows += across_ways("", rid, rect_of(rid), scale_of(rid) or 1.0, side, [e], ways_of, index, named, rect_of)
    asked = {r["key"] for r in rows}
    for (rid, side), face in sorted(by_faces(table["edges"]).items()):
        mine = [e for e in face if flagged(e, rid)]
        if not mine:
            continue
        count["faces"] += 1
        face_key = "%s:%s|" % (rid, side)
        for e in mine:
            if e["key"] in ways_of or face_key in ways_of:
                count["windowed"] += 1
                if e["key"] not in ways_of:
                    rows += [r for r in across_ways("", rid, rect_of(rid), scale_of(rid) or 1.0, side, [e], ways_of, index, named, rect_of) if r["key"] not in asked]
            elif e["key"] in over or face_key in over:
                count["over_wall"] += 1
                rows.append({"class": "over_wall", "space": "", "room": rid, "dir": side, "key": e["key"], "held": "over_wall", "flagged": True,
                             "across": [over.get(e["key"]) or over.get(face_key)], "detail": "drawn as the marker of %s" % (over.get(e["key"]) or over.get(face_key))})
            else:
                count["no_window"] += 1
                rows.append({"class": "no_window", "space": "", "room": rid, "dir": side, "key": e["key"], "held": named.get(e["key"]) or named.get(face_key) or "",
                             "flagged": True, "across": [], "detail": "a flagged exit with no corridor in the file (%s)" % e.get("kind")})
    return rows, dict(count)


def pseudo_edge(key):
    """An edge record for a way key the edge table lacks ("room:dir|..." a face laid alone, side_portals.face_key(); else no room): its first face."""
    rid, side = (side_key.sides_of(key) or [("", "")])[0]
    return {"key": key, "a": rid, "dir_a": side, "pseudo": True}


def exit_window_failures(rows):
    """The rows of exit_windows() that fail: a piece in a corridor the stage wrote (T3's rule on the drawn file), and a flagged exit with no
    corridor at all (`no_window`, FIX.833 acceptance 3: every flagged exit has a window T3 holds, or is the marker of the wall over it)."""
    return [r for r in rows if r["class"] in ("closed_across_way", "no_window")]


def run_exit_windows(world, found_path, map_path=""):
    from bake.shared import mapxml
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    found = found_layer.load(found_path)
    head, rec = read_pieces(os.path.join(world, "side_pieces.bin"))
    rooms = list(mapxml.rooms_of(map_path or mapxml.default_map()))
    return exit_windows(table, found, head, rec, {m.id: (m.x, m.y) for m in rooms}, read_ways(world))


def miniature_census(table, found, head, rec, cells=None, ways=None):
    """[row]: every miniature class's findings of the shipped world, with the miniature's `kind`, `display` and `family` (`rows` of the module's words).
    `cells` {room: (x, y)}: the map's cells (rects_of()). Each row's `held` is the reason the side pass states for its keys (named_of()), '' none."""
    minis = miniatures_of(table, found)
    rect_of, named, scale_of = rects_of(table, found, cells), named_of(head), scales_of(table, found)
    located = located_pieces(head, rec)
    index = Pieces(located)
    by_key = collections.defaultdict(list)
    for p in located:
        if land_piece(p):
            by_key[p.key].append(p)
    frames = {name: i for i, name in enumerate(head.get("frames") or ())}
    by_face = by_faces(table["edges"])
    entrances = head.get("entrances") or {}
    ways_of = stage_ways(ways, head)
    gates = course_gate_keys(table["edges"])
    others = {r: m["id"] for m in minis if m["kind"] == "land" for r in m["rooms"]}      # the rooms of every in-place miniature (side_miniature.load()'s mini_rooms)
    rows = []
    for m in minis:
        got = land_sides(m, index, by_key, rect_of, gates, others) + overlap_sides(m, index, rect_of, others) + plate_no_room(m) + sides_checks(m, by_face, entrances, index, frames.get(m["frame"], 0) if m["frame"] else 0, rect_of, named, scale_of, ways_of)
        rows += [dict(r, kind=m["kind"], display=m["display"], family=m["family"], held=r.get("held", "")) for r in got]
    return minis, rows


def miniature_report(minis, rows, examples):
    """Lines of the miniatures' census: each class's findings, spaces and rooms, by kind, with examples."""
    lines = ["miniature wall detectors (FEAT.360): %d miniatures (%s)" % (len(minis), ", ".join("%s %d" % kv for kv in sorted(collections.Counter(m["kind"] for m in minis).items())))]
    for name in MINI_CLASSES:
        sel = [r for r in rows if r["class"] == name]
        by_kind = collections.Counter(r["kind"] for r in sel)
        lines.append("%-18s %5d findings in %4d miniatures; by kind %s" % (name, len(sel), len({r["space"] for r in sel}), dict(sorted(by_kind.items()))))
        held = collections.Counter(r["held"] for r in sel if r.get("held"))
        if held:
            lines.append("     %d unnamed; named (held) %s" % (sum(1 for r in sel if not r.get("held")), dict(sorted(held.items()))))
        worst = collections.Counter(r["space"] for r in sel).most_common(examples)
        for space, n in worst:
            rs = sorted({r["room"] or r["key"] for r in sel if r["space"] == space})
            lines.append("     %-44s %3d  %s" % (space, n, ", ".join(rs[:8]) + (" ..." if len(rs) > 8 else "")))
    return lines


def bands(rows):
    """The report-only band lines of data/count_bands.json (FEAT.361), one a class over its rows with no held reason: never a failure."""
    from bake.shared import count_bands
    n = {c: sum(1 for r in rows if r["class"] == c and not r.get("held")) for c in MINI_CLASSES}
    say = "miniature %s: %d unnamed findings"
    return [count_bands.check("miniature_land_sides", n["land_sides"], say % ("land_sides", n["land_sides"]))[1],
            count_bands.check("miniature_overlap_sides", n["overlap_sides"], say % ("overlap_sides", n["overlap_sides"]))[1],
            count_bands.check("miniature_door_bare_side", n["door_bare_side"], say % ("door_bare_side", n["door_bare_side"]))[1],
            count_bands.check("miniature_closed_across_way", n["closed_across_way"], say % ("closed_across_way", n["closed_across_way"]))[1],
            count_bands.check("miniature_side_no_course", n["side_no_course"], say % ("side_no_course", n["side_no_course"]))[1],
            count_bands.check("miniature_plate_no_room", n["plate_no_room"], say % ("plate_no_room", n["plate_no_room"]))[1]]


def run_miniatures(world, found_path, map_path=""):
    from bake.shared import mapxml
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    found = found_layer.load(found_path)
    head, rec = read_pieces(os.path.join(world, "side_pieces.bin"))
    cells = {m.id: (m.x, m.y) for m in mapxml.rooms_of(map_path or mapxml.default_map())}
    return miniature_census(table, found, head, rec, cells, read_ways(world))


TWO_KEY_CLASSES = ("double", "one_floor", "end_meet", "corner", "own_corner", "two_lines", "apart", "inside_apart", "pseudo")
# FIX.793 T3, the census of positions with two keys' pieces (`--stretches`). Two closing pieces of two keys, in one frame and storey, whose
# heights meet and whose centres stand within half the narrower one's footprint, are one position. Its class, by rule (the first that fits;
# a position's class is its worst pair's):
#   pseudo        a key that names no face of a room (a ring, a dress, a lip, steps: bake/side_stretches.faces_of()): no side's course
#   inside_apart  a building's inside walls (the header's `inside_only`) not shown to the other key's rooms: never drawn together
#   own_corner    the two keys name two sides of one room meeting at its corner (one room's own two lines)
#   corner        two lines across each other (a north or south side against an east or west one): two courses meeting at a corner
#   end_meet      two keys on one line whose stretches (side_stretches.line_of(), else their pieces' centres) overlap by no more than
#                 side_stretches.LEAST: two stretches' end pieces meeting where the stretches meet (owners()'s rule)
#   apart         two keys the bake never draws together (two storeys of the map; two decks of one cell, side_frames.storey_decks();
#                 side_stretches.drawn_together():
#                 one room over the other on one rectangle,
#                 another storey of one miniature drawn one at a time): two storeys' walls, never one course laid twice
#   one_floor     two keys the bake draws apart by their floors (one room over the other, not storeys shown one at a time) whose pieces stand on one floor (their bases' medians within FLOOR_AGREE): a
#                 storey's course laid on another storey's floor (a watchtower's top railed on the ground under it): a fault of where the
#                 course stands, not of who owns the stretch
#   double        two keys' courses on one line (or two parallel lines one footprint apart) drawn together: a stretch laid twice (T3: 0)
AXIS = {"north": "x", "south": "x", "east": "y", "west": "y"}


def key_faces(key):
    """[(room, side)] of a side's key, None for a key that names no room's face (bake/side_stretches.faces_of())."""
    from bake.side_pieces import side_stretches  # noqa: PLC0415
    return side_stretches.faces_of(key)


PARALLEL = 0.1
MEET = 0.01
FLOOR_AGREE = 0.3       # units: bake/side_stand.FLOOR_AGREE


def pair_class(k1, k2, inside, reach=None, world=None, together=None, base=None, met=True):
    """The class (TWO_KEY_CLASSES) of a position two keys' pieces share (two_key_census()). `reach(key, axis)`: (lo, hi) of the key's piece
    centres along a line of `axis` (world units) in the position's frame and storey; `world`: the bake's world (load_census_world()) whose
    rooms give each key its stretch (side_stretches.line_of()); `together`: side_stretches.drawn_together(world)."""
    from bake.side_pieces import side_stretches as ss  # noqa: PLC0415
    f1, f2 = key_faces(k1), key_faces(k2)
    if not f1 or not f2:
        return "pseudo"
    r1, r2 = {r for r, _ in f1}, {r for r, _ in f2}
    if (k1 in inside and not r2 <= set(inside[k1])) or (k2 in inside and not r1 <= set(inside[k2])):
        return "inside_apart"
    a1, a2 = {AXIS[s] for _, s in f1}, {AXIS[s] for _, s in f2}
    if not a1 & a2:
        return "own_corner" if r1 & r2 else "corner"
    e1, e2 = (ss.edges_of((world or {}).get("census_edges") or {}, {k: ()})[k] for k in (k1, k2))
    rooms = (world or {}).get("rooms") or {}
    l1, l2 = ss.line_of(rooms, e1), ss.line_of(rooms, e2)
    if l1 is not None and l2 is not None and l1[0][:2] == l2[0][:2]:
        if min(l1[2], l2[2]) - max(l1[1], l2[1]) <= ss.LEAST:
            return "end_meet"
    elif reach is not None:
        axis = next(iter(a1 & a2))
        (lo1, hi1), (lo2, hi2) = reach(k1, axis), reach(k2, axis)
        if min(hi1, hi2) - max(lo1, lo2) <= ss.LEAST * CELL:
            return "end_meet"
    if not met and l1 is not None and l2 is not None and l1[0][:2] != l2[0][:2]:
        return "two_lines"
    from bake.side_pieces import side_small as sm  # noqa: PLC0415
    storeys = (world or {}).get("mini_storeys")
    if sm.twin_unseen(storeys, e1, e2) or sm.twin_unseen(storeys, e2, e1):
        return "apart"          # two storeys of one miniature, drawn one at a time
    deck = [max([int((rooms.get(r) or {}).get("deck") or 0) for r in rs] or [0]) for rs in (r1, r2)]
    storey = l1 is not None and l2 is not None and l1[0][2] != l2[0][2]       # two storeys of the map: two lines (side_stretches.line_of())
    if deck[0] != deck[1] or storey:      # two decks of one cell and storey: laid by two passes, each on its own floor (side_frames.storey_decks())
        return "one_floor" if base is not None and abs(base(k1) - base(k2)) <= FLOOR_AGREE else "apart"
    if together is not None and not together(e1, e2):
        return "one_floor" if base is not None and abs(base(k1) - base(k2)) <= FLOOR_AGREE else "apart"
    return "double"


def load_census_world(world_dir_, map_path, overlays_dir):
    """The bake's world for the census (bake/side_pieces.stage()'s first steps): the rooms where the game draws them, their floors and the
    miniatures' storeys, so the census reads a key's stretch and "drawn together" by the bake's own rules."""
    from bake.side_pieces import side_miniature as smi_
    from bake.side_pieces import side_pieces as sp
    from bake.coarse_plan import plan_world as pw
    from bake.land import landform_field
    with open(os.path.join(world_dir_, "heights.json"), encoding="utf-8") as handle:
        heights = json.load(handle)
    floors = sp.drawn_floors(heights["rooms"], fixed=heights.get("fixed"))
    table = pw.read_edges(os.path.join(world_dir_, "edges.json.gz"))
    from bake.side_pieces import side_kits
    side_kits.use(table)
    world = pw.load_world(map_path, floors, overlays_dir, table.get("world"), *landform_field.hill_and_dry(world_dir_))
    smi_.load(world, table, overlays_dir)
    world["census_edges"] = {e["key"]: e for e in table["edges"]}
    world["frame_worlds"] = {fid: frame_world(world, frame) for fid, frame in (table.get("frames") or {}).items()}
    return world


def frame_world(world, frame):
    """The census world of a local frame: its rooms where its rows draw them (bake/side_frames.storey_rooms()'s rule: the row's rectangle,
    floor and scale), the miniatures' storeys of the whole world."""
    from bake.side_pieces import side_frames as sf  # noqa: PLC0415
    rooms = {}
    for rid, row in (frame.get("rooms") or {}).items():
        rect = sf.rect_of(row)
        rooms[rid] = {"x": int(math.floor((rect[0] + rect[2]) / 2.0)), "y": int(math.floor((rect[1] + rect[3]) / 2.0)), "z": 0,
                      "floor": float(row[5]), "rect": rect}
        if min(float(row[2]), float(row[3]), float(row[6])) < sf.FULL:
            rooms[rid]["scale"] = min(float(row[6]), 1.0)
    from bake.coarse_plan import plan_world as pw
    pw.decks_of(rooms)
    return {"rooms": rooms, "mini_storeys": world.get("mini_storeys"), "plates": {}, "census_edges": world.get("census_edges")}


def stone_depth(name, facts):
    from bake.side_pieces import side_kits as sk  # noqa: PLC0415
    made = name[4:].partition(":")
    if made[2] not in ("", "m", sk.LINED):
        return None
    if made[0].startswith(sk.LOOK):
        near, far = -sk.depth_of(made[0]), 0.0
    else:
        lo, hi = sk.box(made[0])
        near, far = lo[2], hi[2]
    scale = facts["depth"] * facts.get(sk.FLAT, 1.0)
    return near * scale, far * scale


def stones_meet(one, two):
    (x1, y1, yaw1, depth1), (x2, y2, yaw2, depth2) = one, two
    if depth1 is None or depth2 is None or abs(math.sin(yaw1 - yaw2)) > PARALLEL:
        return True
    ax, ay = math.sin(yaw1), -math.cos(yaw1)
    turned = math.cos(yaw1 - yaw2)
    apart = (x2 - x1) * ax + (y2 - y1) * ay
    lo, hi = sorted(apart + turned * d for d in depth2)
    return min(hi, depth1[1]) - max(lo, depth1[0]) > MEET


def two_key_census(path, examples=12, world=None):
    """{"counts": {class: positions}, "examples": {class: [(key, key, frame, storey, x, y)]}} of side_pieces.bin at `path`: every position
    where closing pieces of two keys stand (TWO_KEY_CLASSES). A way's furniture (OPENING_ROLES) is its door's, never a course. `world`:
    load_census_world()'s, for the bake's own stretches and drawn-together rule (without it, every pair on one line drawn together)."""
    from bake.side_pieces import side_stretches as ss  # noqa: PLC0415
    import numpy as np
    head, rec = read_pieces(path)
    frames = head["frames"]
    worlds = {0: world} if world is not None else {}
    if world is not None:
        worlds.update({i: (world.get("frame_worlds") or {}).get(fid) for i, fid in enumerate(frames) if i})
    togethers = {i: ss.drawn_together(w) for i, w in worlds.items() if w is not None}
    tile = float(head["tile"])
    n = len(rec)
    x, y = np.zeros(n), np.zeros(n)
    frame, storey = np.zeros(n, int), np.zeros(n, int)
    for tx, ty, first, count, fr, st in head["tiles"]:
        x[first:first + count], y[first:first + count] = tx * tile, ty * tile
        frame[first:first + count], storey[first:first + count] = fr, st
    x += rec["x"] / 65535.0 * tile
    y += rec["y"] / 65535.0 * tile
    z0 = rec["z"] / 100.0
    z1 = z0 + rec["h"] / 100.0
    w = rec["w"] / 100.0
    roles = head["roles"]
    way = np.array([r in OPENING_ROLES for r in roles], bool)[rec["role"] & 0x7F]
    kit = np.array([str(m).startswith("kit:") for m in head["meshes"]])[rec["mesh"]]
    keep = np.nonzero((((rec["role"] & 0x80) != 0) | kit) & ~way)[0]
    made = (head.get("kits") or {}).get("meshes") or {}
    depths = [stone_depth(str(m), made[m]) if m in made else None for m in head["meshes"]]
    yaw = rec["yaw"] / 65535.0 * math.tau
    stone = [(x[i], y[i], yaw[i], depths[rec["mesh"][i]]) for i in range(n)]
    keys, inside = head["edges"], head.get("inside_only") or {}
    cells = collections.defaultdict(list)
    for i in keep:
        cells[(int(frame[i]), int(storey[i]), int(math.floor(x[i])), int(math.floor(y[i])))].append(int(i))
    seen = {}
    for (fr, st, cx, cy), ids in cells.items():
        near = [j for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2) for j in cells.get((fr, st, cx + dx, cy + dy), ())]
        for i in ids:
            for j in near:
                if j <= i or rec["edge"][i] == rec["edge"][j]:
                    continue
                if math.hypot(x[i] - x[j], y[i] - y[j]) >= min(w[i], w[j]) / 2.0 or min(z1[i], z1[j]) - max(z0[i], z0[j]) <= 0.0:
                    continue
                k1, k2 = sorted((keys[rec["edge"][i]], keys[rec["edge"][j]]))
                at = (fr, st, round((x[i] + x[j]) / 2.0), round((y[i] + y[j]) / 2.0))
                met = seen.setdefault(at, {})
                met[(k1, k2)] = met.get((k1, k2), False) or stones_meet(stone[i], stone[j])
    spans = {}
    for i in keep:
        for axis, t in (("x", x[i]), ("y", y[i])):
            lo, hi = spans.get((int(frame[i]), int(storey[i]), int(rec["edge"][i]), axis), (t, t))
            spans[(int(frame[i]), int(storey[i]), int(rec["edge"][i]), axis)] = (min(lo, t), max(hi, t))
    index = {k: i for i, k in enumerate(keys)}
    bases = collections.defaultdict(list)
    for i in keep:
        bases[(int(frame[i]), int(storey[i]), int(rec["edge"][i]))].append(float(z0[i]))
    medians = {k: float(np.median(v)) for k, v in bases.items()}
    counts, out, pairs_of = collections.Counter(), collections.defaultdict(list), collections.defaultdict(collections.Counter)
    for at, pairs in sorted(seen.items()):
        classes = {pair_class(k1, k2, inside, lambda k, axis, at=at: spans[(at[0], at[1], index[k], axis)], worlds.get(at[0]), togethers.get(at[0]), lambda k, at=at: medians[(at[0], at[1], index[k])], pairs[(k1, k2)]): (k1, k2) for k1, k2 in sorted(pairs)}
        cls = next(c for c in TWO_KEY_CLASSES if c in classes)        # a position's worst class: a double anywhere in it is a double
        counts[cls] += 1
        pairs_of[cls][classes[cls] + (head["frames"][at[0]], at[1])] += 1
        if len(out[cls]) < examples:
            out[cls].append(classes[cls] + (head["frames"][at[0]], at[1], at[2], at[3]))
    return {"positions": len(seen), "counts": {c: counts[c] for c in TWO_KEY_CLASSES}, "examples": dict(out), "pairs": pairs_of}


class _Stone:       # a closing piece as side_stretches reads it (along(), cover()): its place, role and half length
    __slots__ = ("x", "y", "role", "ar")

    def __init__(self, x, y, ar):
        self.x, self.y, self.role, self.ar = x, y, "core", ar


def held_shared(path, world, examples=12):
    """FIX.793 (the owner rule, ADR 0234): shared_holds() on side_pieces.bin at `path`, the land frame's closing pieces, `world`
    load_census_world()'s. A miniature's land side (held "miniature") is left out: its taker, the miniature's own sides, lays in the pass, and
    two keys of the pass on one stretch are two_key_census()'s."""
    from bake.side_pieces import side_stretches as ss  # noqa: PLC0415
    import numpy as np
    head, rec = read_pieces(path)
    tile = float(head["tile"])
    n = len(rec)
    x, y, frame = np.zeros(n), np.zeros(n), np.zeros(n, int)
    for tx, ty, first, count, fr, _st in head["tiles"]:
        x[first:first + count], y[first:first + count], frame[first:first + count] = tx * tile, ty * tile, fr
    x += rec["x"] / 65535.0 * tile
    y += rec["y"] / 65535.0 * tile
    roles = head["roles"]
    way = np.array([r in OPENING_ROLES for r in roles], bool)[rec["role"] & 0x7F]
    kit = np.array([str(m).startswith("kit:") for m in head["meshes"]])[rec["mesh"]]
    keys = head["edges"]
    stones = collections.defaultdict(list)
    for i in np.nonzero((((rec["role"] & 0x80) != 0) | kit) & ~way & (frame == 0))[0]:
        stones[keys[rec["edge"][i]]].append(_Stone(float(x[i]), float(y[i]), rec["w"][i] / 200.0))
    return shared_holds(world["rooms"], world.get("census_edges") or {}, dict(head.get("held") or {}), stones, ss.drawn_together(world), examples)


def shared_holds(rooms, edges, held, stones, together, examples=12):
    """The keys held for a drawer outside the side pass (side_pieces.OUTSIDE_HELD: a way-in or building model, an instance's icon, a gem) whose
    stretch another key's closing pieces `stones` {key: [piece]} stand on, drawn together with it (`together`), over more than
    side_stretches.LEAST: the outside drawer and that course both close one stretch, a double the two-key census (one frame at a time) cannot
    see. {"counts": {reason: keys}, "examples": [(held key, reason, laying key, lattice length)]}. The owner rule's number is 0
    (side_stretches.plan()'s `outside`)."""
    from bake.side_pieces import side_stretches as ss
    from bake.side_pieces import side_pieces as sp  # noqa: PLC0415
    held = {k: r for k, r in held.items() if r in sp.OUTSIDE_HELD}
    eo = ss.edges_of(edges, dict(stones, **{k: () for k in held}))
    lines = collections.defaultdict(list)
    for k in stones:
        ln = ss.line_of(rooms, eo[k]) if k in eo and k not in held else None
        if ln is not None:
            lines[ln[0]].append((k, ln[1], ln[2]))
    counts, out = collections.Counter(), []
    for key, why in sorted(held.items()):
        ln = ss.line_of(rooms, eo[key]) if key in eo else None
        if ln is None:
            continue
        for k, lo, hi in lines.get(ln[0], ()):
            got = sum(b - a for a, b in ss.islands(ln[0][0], stones[k], max(lo, ln[1]), min(hi, ln[2])))
            if got > ss.LEAST and together(eo[key], eo[k]):
                counts[why] += 1
                if len(out) < examples:
                    out.append((key, why, k, round(float(got), 2)))
                break
    return {"counts": dict(counts), "examples": out}


def run(world, map_path, found_path, ring=False, buildings=False):
    from bake.shared import mapxml
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    found = found_layer.load(found_path)
    rooms = list(mapxml.rooms_of(map_path))
    terrain = {m.id: m.terrain for m in rooms}
    area = {m.id: m.area for m in rooms}
    head, rec = read_pieces(os.path.join(world, "side_pieces.bin"))
    places, of = places_of(table, found, terrain, area, {m.id: (m.x, m.y) for m in rooms})
    rows = census(table, head, piece_spans(head, rec), places, of) + beside(table, head, places, of)
    if buildings:
        return building_census(table, rows, terrain, {m.id: m.name for m in rooms})
    if ring:
        return rows, places, ring_census(table, head, ring_keys(head, rec), rows, places, of, terrain) if "ring" in head else None
    return rows, places


def main(argv=None):
    from bake.shared import mapxml, paths as store_paths
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--world", default="")
    ap.add_argument("--map", default="")
    ap.add_argument("--found", default=found_layer.PATH)
    ap.add_argument("--out", default="")
    ap.add_argument("--examples", type=int, default=6)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--miniatures", action="store_true", help="the miniatures' wall detectors (FEAT.360): four classes of fault at a miniature")
    ap.add_argument("--buildings", action="store_true", help="the buildings' census (FIX.616): every building room's sides with no exit")
    ap.add_argument("--stretches", action="store_true", help="FIX.793 T3: the positions with two keys' pieces, by class (TWO_KEY_CLASSES)")
    ap.add_argument("--overlays", default=os.path.join(store_paths.ROOT, "data", "overlays"))
    ap.add_argument("--pieces", default="", help="with --stretches: a side_pieces.bin other than the world folder's (a trial's)")
    args = ap.parse_args(argv)
    world = world_dir(args.world)
    if args.stretches:
        cw = load_census_world(world, args.map or mapxml.default_map(), args.overlays)
        got = two_key_census(args.pieces or os.path.join(world, "side_pieces.bin"), args.examples, cw)
        shared = held_shared(args.pieces or os.path.join(world, "side_pieces.bin"), cw, args.examples)
        if args.json:
            print(json.dumps({"positions": got["positions"], "counts": got["counts"], "held_shared": shared,
                              "pairs": {c: sorted([list(k) + [n] for k, n in v.items()], key=lambda r: -r[-1]) for c, v in got["pairs"].items()}}, indent=1))
            return 0
        print("two keys' pieces at one position (FIX.793 T3): %d positions; %s" % (got["positions"], ", ".join("%s %d" % kv for kv in got["counts"].items())))
        for c in ("double", "one_floor"):
            for k, n in got["pairs"].get(c, collections.Counter()).most_common(args.examples):
                print("   %-9s %3d  %s + %s  [%s storey %s]" % ((c, n) + k))
        print("held for a drawer outside the pass, laid by another key too (the owner rule: 0): %s" % (", ".join("%s %d" % kv for kv in sorted(shared["counts"].items())) or "none"))
        for row in shared["examples"]:
            print("   %s (%s) + %s  %.2f cells" % row)
        return 0
    if args.miniatures:
        minis, mrows = run_miniatures(world, args.found, args.map)
        if args.rooms:
            want = set(args.rooms.split(","))
            mrows = [r for r in mrows if want & set(r["room"].split(",")) or want & set(faces_of(r["key"]))]
        if args.out:
            os.makedirs(args.out, exist_ok=True)
            with open(os.path.join(args.out, "miniatures.tsv"), "w", encoding="utf-8") as handle:
                cols = ("class", "space", "kind", "display", "family", "room", "dir", "key", "held", "detail")
                handle.write("\t".join(cols) + "\n")
                for r in mrows:
                    handle.write("\t".join(str(r[c]) for c in cols) + "\n")
        if args.json:
            out = {"miniatures": len(minis), "counts": {n: sum(1 for r in mrows if r["class"] == n) for n in MINI_CLASSES},
                   "unnamed": {n: sum(1 for r in mrows if r["class"] == n and not r.get("held")) for n in MINI_CLASSES},
                   "spaces": {n: sorted({r["space"] for r in mrows if r["class"] == n}) for n in MINI_CLASSES},
                   "rooms": {n: sorted({x for r in mrows if r["class"] == n for x in r["room"].split(",") if x}) for n in MINI_CLASSES}}
            if args.rooms:
                out["rows"] = mrows
            print(json.dumps(out, indent=1, sort_keys=True))
            return 0
        if args.rooms:
            for r in mrows:
                print("%(class)s  %(space)s [%(kind)s]  %(room)s %(dir)s  %(key)s  %(detail)s%(held_note)s" % dict(r, held_note="  (held: %s)" % r["held"] if r["held"] else ""))
            return 0
        print("\n".join(miniature_report(minis, mrows, args.examples)))
        if not args.rooms:
            print("\n".join("  " + line for line in bands(mrows)))
        return 0
    if args.buildings:
        brows = run(world, args.map or mapxml.default_map(), args.found, buildings=True)
        if args.out:
            os.makedirs(args.out, exist_ok=True)
            with open(os.path.join(args.out, "buildings.tsv"), "w", encoding="utf-8") as handle:
                cols = ("place", "kind", "room", "name", "dir", "key", "where", "bucket", "verdict", "cause", "why")
                handle.write("\t".join(cols) + "\n")
                for r in brows:
                    handle.write("\t".join(str(r[c]) for c in cols) + "\n")
        if args.json:
            c = collections.Counter((r["verdict"], r["cause"]) for r in brows)
            print(json.dumps({"%s/%s" % k if k[1] else k[0]: n for k, n in sorted(c.items())}, indent=1))
            return 0
        print("\n".join(building_report(brows, args.examples)))
        return 0
    rows, places, ringed = run(world, args.map or mapxml.default_map(), args.found, ring=True)
    if args.rooms:
        want = set(args.rooms.split(","))
        for r in rows:
            if r["room"] in want:
                print("%(room)s %(dir)s  %(where)s  %(bucket)s  gap %(gap)s  %(why)s  [%(place)s]  %(key)s" % r)
        return 0
    s = summary(rows)
    if args.out:
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "census.tsv"), "w", encoding="utf-8") as handle:
            cols = ("place", "kind", "town", "room", "dir", "key", "where", "bucket", "gap", "why")
            handle.write("\t".join(cols) + "\n")
            for r in rows:
                handle.write("\t".join(str(r[c]) for c in cols) + "\n")
        with open(os.path.join(args.out, "summary.json"), "w", encoding="utf-8") as handle:
            json.dump({"world": world, "summary": s, "wrong": ratchet_counts(rows), "ring": ringed[0] if ringed else None, "ring_keys": ringed[1] if ringed else None}, handle, indent=1, sort_keys=True)
    if args.json:
        print(json.dumps({"summary": s, "wrong": ratchet_counts(rows), "ring": ringed[0] if ringed else None}, indent=1, sort_keys=True))
        return 0
    print("place walls census: %d sides with no exit of %d places (%s)" % (len(rows), len(places), world))
    print("%-28s %s" % ("", " ".join("%10s" % b for b in BUCKETS)))
    for name, c in s.items():
        print("%-28s %s" % (name, " ".join("%10d" % c[b] for b in BUCKETS)))
    if ringed:
        count, keys = ringed
        print("\ncity ring (FIX.535, FIX.536): %d settlements %s (%d with no outline); %d sides of their outlines; by kind %s; excepted %s; gates %d; miniatures' ways out %d" % (
            count.get("towns", 0), {k[10:]: n for k, n in sorted(count.items()) if k.startswith("town_kind:")}, count.get("towns_no_outline", 0),
            count.get("outline", 0), {k[5:]: n for k, n in sorted(count.items()) if k.startswith("kind:")},
            {k[9:]: n for k, n in sorted(count.items()) if k.startswith("excepted:")}, count.get("gates", 0), count.get("miniature_exits", 0)))
        for name in RING_WRONG:
            print("   %-18s %4d  %s" % (name, count[name], ", ".join(keys.get(name, ())[:args.examples])))
    else:
        print("\ncity ring: a side_pieces.bin from before FIX.535 (no `ring` in its header)")
    for name, pick in GROUPS:
        for b in WRONG + LISTED:
            sel = [r for r in rows if pick(r) and r["bucket"] == b]
            if not sel:
                continue
            worst = collections.Counter(r["place"] for r in sel).most_common(args.examples)
            print("\n%s / %s: %d; most in %s" % (name, b, len(sel), ", ".join("%s %d" % w for w in worst)))
            for r in sorted(sel, key=lambda r: -r["gap"])[:args.examples]:
                print("   %(key)s  %(where)s  gap %(gap)s  %(why)s  [%(place)s]" % r)
    return 0


if __name__ == "__main__":
    sys.exit(main())
