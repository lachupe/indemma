"""The hand's layers: rivers, summits, ledges, land extras and statements read from data/overlays, the water's floors and
the rivers carved and checked on the land (carve_rivers(), rivers_rising()).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import collections
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter, ImageMath

from bake.land_blend import wander
from bake import hand_layers
from bake.shared.world_io import read_coarse
from bake.shared.common import f16_at_least, f16_at_most, flow_order, log
from bake.fine import natural_places, water_of_the_land
from bake.shared.grid import east_cells, north_cells, rects_touch
from bake.room_heights import RIVER_TOLERANCE
from bake.rect_points import rect_of
from bake.story import STORY_LEVEL_TOLERANCE, STORY_TOLERANCE


# --- Baking ------------------------------------------------------------------------------------


def read_hand_rivers(path=None):
    """The hand's river courses (round 3: a river with no room in it, drawn as water on the grid): [{"id", "points" (cells, upstream
    first, [x, y] in MMapper cells of the world's frame as the client draws them), "width" (cells), "reason", "author", "made"}].
    A course missing its reason, author or date is refused (listed by the bake's log), as a height statement is."""
    data = hand_layers.read(path or "rivers")
    courses = []
    for raw in data.get("courses") or []:
        if not isinstance(raw, dict) or len(raw.get("points") or []) < 2:
            continue
        if not hand_layers.provenance_ok(raw):
            log("  hand river %s refused: no reason, author or date" % raw.get("id"))
            continue
        course = {"id": str(raw.get("id", "")), "points": [(float(x), float(y)) for x, y in raw["points"]], "width": float(raw.get("width", 0.5))}
        if isinstance(raw.get("canyon"), dict):
            course["canyon"] = {k: float(v) for k, v in raw["canyon"].items() if k in ("depth", "half", "wall")}
        else:       # (a river's line is a curve, never the hand's polyline: its corners were the water's steps, FIX.372)
            course["hand_points"], course["points"] = course["points"], smooth_line(course["points"])
        if raw.get("from_lake"):
            course["from_lake"] = str(raw["from_lake"])
        courses.append(course)
    return courses


## A hand course's curve: a sample this far apart (cells) along each stretch between two of the hand's points.
CURVE_STEP = 0.25


def smooth_line(points, step=CURVE_STEP):
    """The centripetal Catmull-Rom curve through `points` ((x, y) cells, two or more), sampled about every `step` cells: it passes through
    every point the hand gave, its ends included, with no corner at them and no loop between them (centripetal: alpha 0.5)."""
    pts = [tuple(map(float, p)) for p in points]
    if len(pts) < 3:
        return pts
    ext = [(2 * pts[0][0] - pts[1][0], 2 * pts[0][1] - pts[1][1])] + pts + [(2 * pts[-1][0] - pts[-2][0], 2 * pts[-1][1] - pts[-2][1])]
    out = [pts[0]]
    for k in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[k - 1], ext[k], ext[k + 1], ext[k + 2]
        t0 = 0.0
        t1 = t0 + max(math.hypot(p1[0] - p0[0], p1[1] - p0[1]), 1e-6) ** 0.5
        t2 = t1 + max(math.hypot(p2[0] - p1[0], p2[1] - p1[1]), 1e-6) ** 0.5
        t3 = t2 + max(math.hypot(p3[0] - p2[0], p3[1] - p2[1]), 1e-6) ** 0.5
        n = max(int(math.ceil(math.hypot(p2[0] - p1[0], p2[1] - p1[1]) / step)), 1)
        for m in range(1, n + 1):
            t = t1 + (t2 - t1) * m / n

            def lerp(a, b, ta, tb):
                w = (t - ta) / (tb - ta)
                return (a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w)
            a1, a2, a3 = lerp(p0, p1, t0, t1), lerp(p1, p2, t1, t2), lerp(p2, p3, t2, t3)
            b1, b2 = lerp(a1, a2, t0, t2), lerp(a2, a3, t1, t3)
            out.append(lerp(b1, b2, t1, t2))
    out[-1] = pts[-1]
    return out


def course_texels(course, box, res):
    """The texels (column, row, t) of a hand river course at `res` to a cell, rows north to south as the box's images have them: those
    whose middle lies within half the course's width of its line, t the length along the line from its start in cells."""
    points = course["points"]
    half = course["width"] / 2.0
    found = {}
    along = 0.0
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        if length <= 0:
            continue
        lo_x, hi_x = min(x0, x1) - half - 1.0 / res, max(x0, x1) + half + 1.0 / res
        lo_y, hi_y = min(y0, y1) - half - 1.0 / res, max(y0, y1) + half + 1.0 / res
        i_from, i_to = int(math.floor((lo_x - box["west"] + 0.5) * res)), int(math.ceil((hi_x - box["west"] + 0.5) * res))
        j_from, j_to = int(math.floor((box["north"] + 0.5 - hi_y) * res)), int(math.ceil((box["north"] + 0.5 - lo_y) * res))
        for j in range(j_from, j_to + 1):
            for i in range(i_from, i_to + 1):
                cx = east_cells(box, i, res)
                cy = north_cells(box, j, res)
                u = ((cx - x0) * (x1 - x0) + (cy - y0) * (y1 - y0)) / (length * length)
                u = min(max(u, 0.0), 1.0)
                if math.hypot(cx - (x0 + u * (x1 - x0)), cy - (y0 + u * (y1 - y0))) <= half:
                    t = along + u * length
                    if (i, j) not in found or t < found[(i, j)]:
                        found[(i, j)] = t
        along += length
    return sorted(((i, j, t) for (i, j), t in found.items()), key=lambda item: item[2])


def read_hand_summits(path=None):
    """The hand's summits: land with no room in it (land_hand.json, MAPEDIT.53): [{"id", "at" ([x, y] cells), "height", "radius" (cells),
    "steep" (None, or {"toward": degrees, 0 = east, 90 = north, "radius"}), "reason", "author", "made"}]. Refused without reason, author, date."""
    data = hand_layers.read(path or "land")
    summits = []
    for raw in data.get("summits") or []:
        if not isinstance(raw, dict) or len(raw.get("at") or []) != 2 or "height" not in raw:
            continue
        if not hand_layers.provenance_ok(raw):
            log("  hand summit %s refused: no reason, author or date" % raw.get("id"))
            continue
        summits.append({"id": str(raw.get("id", "")), "at": (float(raw["at"][0]), float(raw["at"][1])), "height": float(raw["height"]),
                        "radius": float(raw.get("radius", 1.5)), "steep": raw.get("steep")})
    return summits


def planned_ledges(path):
    """The courses a bake/steps/ledge_input.gd file holds, broken ones too ([] without one): what the planner found, before read_ledges()
    leaves the broken ones to ladders."""
    if not path:
        return []
    with open(path) as handle:
        return json.load(handle).get("ledges", [])


def read_ledges(path):
    """The ledges' courses of a bake/steps/ledge_input.gd file ([] without one): [{"rooms", "course": [[x, y, z], ...]}], world units."""
    ledges = planned_ledges(path)
    # A course with a stretch between two lane points steeper than a lane may be is no zigzag: the planner found no face there (110245:
    # 3.7 up in one stretch); bake/steps/ledge_input.gd says so in each course's "whole" (GroundLedges.ledge_whole(), the one owner of the rule).
    # It is neither notched nor shipped, and the client climbs that face by a ladder (GroundWays.between(): no shipped ledge, a ladder) -- fix10 round 4, the user at 115322: "zigzag floor is quite broken".
    for ledge in ledges:
        if "whole" not in ledge:
            raise ValueError("a ledge_input.gd file with no `whole` on a course: planned by an older ledge_input.gd, plan the ledges again")
    kept = [{"rooms": ledge["rooms"], "course": ledge["course"]} for ledge in ledges if ledge["whole"]]
    if len(kept) < len(ledges):
        log("  ledges: %d of %d courses kept, %d with a stretch steeper than a lane left to ladders" % (len(kept), len(ledges), len(ledges) - len(kept)))
    return kept


def read_land_extras(path=None):
    """land_hand.json's other lists: `lakes` ({id, rooms, shore, step, reason, ...}: a lake raised as high as its neighbours allow, review 22),
    `open_water_sides` ({room: [sides]}: sides that open on water, D3) and `ridges` ({id, rooms, toward, cells, grade, reason}: land raised behind
    rooms, D1) and `not_canyon` ({id, room, reason, ...}: a room that is never a canyon member whatever its words, MAPEDIT.1146; read by
    tools/land_compile.py into land_trench.trenches(); out: the room ids), `not_crest` ({id, room, reason, ...}: a room that is never a
    crest room whatever its words, so its ridge lays no knife faces, MAPEDIT.1307; read by tools/land_compile.py into land_crest.crests();
    out: the room ids) and `walks` ({id, rooms [a, b], grade, reason, ...}: the walked way
    between two rooms at most `grade` steep, walk_grades()). Entries without reason, author and date are refused as the summits are."""
    data = hand_layers.read(path or "land")
    out = {"lakes": [], "open_water_sides": {}, "ridges": [], "not_canyon": [], "not_crest": [], "walks": []}
    for raw in data.get("walks") or []:
        ok = isinstance(raw, dict) and len(raw.get("rooms") or []) == 2 and isinstance(raw.get("grade"), (int, float)) and 0.0 < float(raw["grade"]) <= 1.0
        if ok and hand_layers.provenance_ok(raw):
            out["walks"].append(dict(raw, rooms=[str(r) for r in raw["rooms"]], grade=float(raw["grade"])))
        else:
            log("  hand walk refused: two rooms, a grade over 0 and at most 1, reason, author and date: %s" % (raw.get("id") if isinstance(raw, dict) else raw))
    for key in ("not_canyon", "not_crest"):
        for raw in data.get(key) or []:
            if hand_layers.provenance_ok(raw) and raw.get("room") is not None:
                out[key].append(str(raw["room"]))
            else:
                log("  hand %s entry refused: no room, reason, author or date: %s" % (key, raw.get("id") if isinstance(raw, dict) else raw))
    for key in ("lakes", "ridges"):
        for raw in data.get(key) or []:
            if hand_layers.provenance_ok(raw):
                out[key].append(raw)
            else:
                log("  hand %s entry refused: no reason, author or date: %s" % (key, raw.get("id") if isinstance(raw, dict) else raw))
    for room, sides in (data.get("open_water_sides") or {}).items():
        if room != "_comment":
            out["open_water_sides"][str(room)] = [str(side) for side in sides]
    return out


## The hand's walks (land_hand.json `walks`, read_land_extras()): the way between two rooms walked at most `grade` (rise over run) steep, softer than
## its rooms' class allows (MAPEDIT.1303, the user, 2026-11-29: "change the slope of the exit going down to the lower room. Make it softer"). One
## reader for every stage: the surface's corridor (surface_corridors.corridor()) and the side land's band (side_land.grade_way()).
def walk_grades(walks):
    """{frozenset({a, b}): grade} of the hand's walks (read_land_extras()["walks"]); the gentlest where a pair is named twice."""
    out = {}
    for row in walks or ():
        key = frozenset(str(r) for r in row["rooms"])
        out[key] = min(out.get(key, math.inf), float(row["grade"]))
    return out


def read_at_statements(path, rooms):
    """The hand's absolute floors (heights_hand.json, kind `at`: {id, kind "at", rooms [X], height, reason, author, made}): a floor the hand states in
    units, applied after the story's solve, before the fine grid is stamped (review 20: 8260 a peak). Returns (valid entries, refused rows).
    The ids are checked once for the whole file, every kind (hand_layers.read())."""
    valid, refused = [], []
    for raw in hand_layers.statements(path):
        if not isinstance(raw, dict) or raw.get("kind") != "at":
            continue
        entry = {"id": str(raw.get("id", "")), "kind": "at", "rooms": [str(r) for r in (raw.get("rooms") or [])], "height": raw.get("height"),
                 "reason": str(raw.get("reason") or ""), "author": str(raw.get("author") or ""), "made": str(raw.get("made") or ""), "request": str(raw.get("request") or "")}
        why = None
        if len(entry["rooms"]) != 1 or not isinstance(entry["height"], (int, float)):
            why = "malformed"
        elif not hand_layers.provenance_ok(entry):
            why = "no reason"
        elif entry["rooms"][0] not in rooms:
            why = "no such room"
        if why:
            refused.append(dict(entry, held=False, why=why))
        else:
            valid.append(entry)
    return valid, refused


def read_top_statements(path, rooms):
    """FIX.798 step 5: the hand's tops (heights_hand.json, kind `top`: {id, kind "top", rooms [X], by_at_least B, reason, author, made}): room X stands
    over every room round it (the rooms whose rects touch its own) by at least B, the ask "the local top" that an `at` number met only on the day
    it was written (HS.756: held, and its neighbour passed it). Returns (valid entries, refused rows)."""
    valid, refused = [], []
    for raw in hand_layers.statements(path):
        if not isinstance(raw, dict) or raw.get("kind") != "top":
            continue
        entry = {"id": str(raw.get("id", "")), "kind": "top", "rooms": [str(r) for r in (raw.get("rooms") or [])], "by_at_least": raw.get("by_at_least"),
                 "reason": str(raw.get("reason") or ""), "author": str(raw.get("author") or ""), "made": str(raw.get("made") or ""), "request": str(raw.get("request") or "")}
        why = None
        if len(entry["rooms"]) != 1 or not isinstance(entry["by_at_least"], (int, float)) or entry["by_at_least"] < 0:
            why = "malformed"
        elif not hand_layers.provenance_ok(entry):
            why = "no reason"
        elif entry["rooms"][0] not in rooms:
            why = "no such room"
        if why:
            refused.append(dict(entry, held=False, why=why))
        else:
            valid.append(entry)
    return valid, refused


def top_floors(specs, tops, pinned=()):
    """Each hand top's room raised to the highest of the rooms round it (rects touching) plus its `by_at_least`; never lowered, and no neighbour
    moved (a top asks of its own room). A top whose room is pinned (an `at` floor) and short is listed, held false. `specs` changed in place.
    Rows for heights.json `hand_floors`: {id, kind "top", rooms, by_at_least, neighbours, was, now, held[, why]}."""
    by_id = {spec["id"]: spec for spec in specs}
    rows = []
    for entry in tops:
        room = entry["rooms"][0]
        spec = by_id.get(room)
        if spec is None:
            rows.append(dict(entry, held=False, why="not on storey 0 of the world frame"))
            continue
        near = sorted(other["id"] for other in specs if other["id"] != room and rects_touch(spec["rect"], other["rect"]))
        if not near:
            rows.append(dict(entry, held=False, why="no room round it"))
            continue
        want = f16_at_least(max(by_id[n]["f"] for n in near) + float(entry["by_at_least"]))
        was = spec["f"]
        if was < want and room in pinned:
            rows.append(dict(entry, neighbours=near, was=round(was, 3), now=was, held=False, why="its floor is an `at` floor"))
            continue
        spec["f"] = max(was, want)
        rows.append(dict(entry, neighbours=near, was=round(was, 3), now=spec["f"], held=True))
    return rows


def flows_let_down(specs, flows):
    """The FLOW exits from the springs down: each stamped room no higher than the room upstream of it (float16). Returns how many were let down."""
    by_floor = {spec["id"]: spec for spec in specs}
    upstream = collections.defaultdict(list)
    for up, down in flows:
        upstream[down].append(up)
    order, _ = flow_order(flows)
    lowered = 0
    for i in order:
        if i not in by_floor:
            continue
        for up in upstream[i]:
            if up in by_floor and by_floor[i]["f"] > by_floor[up]["f"]:
                by_floor[i]["f"] = by_floor[up]["f"]
                lowered += 1
    return lowered


def water_floors(specs, rooms, realised, fixed, deathtraps, land_extras, falls, sea=None, held=None, offsets=None):
    """The floors of the rooms of water the surface plates (not realised on storey 0 but on their ground, no deathtrap, no marsh by its name): each no higher than its
    reach's level as the water stage finds it (water_bake.water_levels(); a fall's top is raised there, never here, its foot let down its drop). `sea` (FIX.271):
    {rooms (the hand's rooms of the sea), level, held (rooms never moved), water, raised}: the reaches of the sea stand at its level
    (water_bake.sea_reaches()), their rooms go into `water`, and the land beside them is raised over the sea (water_bake.sea_shore_floors(),
    {room: the floor it had} into `raised`). `held`: the rooms the hand's floors hold (no reach takes them down, water_bake.room_reaches()).
    `offsets`: the realised rooms' offsets from their space's ground (fine.water_of_the_land(): a room of water on it is levelled here).
    Returns how many floors of water moved."""
    from bake import surface_bake, water_bake
    natural = natural_places(rooms)
    # a realised room of storey 0 is its miniature's floor, but a room of water on its space's ground (`offsets` found.json `levels`): the water's
    on_storey0 = {i for i, r in realised.items() if int(r[4]) == 0} - water_of_the_land(rooms, realised, offsets or {})
    water = {}
    for spec in specs:
        i = spec["id"]
        room = rooms.get(i)
        if room is None or i in on_storey0 or i in deathtraps:
            continue
        if natural.get(i, room["terrain"]) not in water_bake.WATER_TERRAINS or surface_bake.MARSH_WORDS.search(room.get("name", "")):
            continue
        w, s_, ww, hh = spec["rect"]
        water[i] = {"rect": tuple(spec["rect"]), "cx": w + ww / 2.0, "cy": s_ + hh / 2.0, "name": room.get("name", ""), "terrain": room["terrain"],
                    "exits": room.get("exits") or []}
    bridges = {}
    for i, e in fixed.items():
        if e.get("kind") == "bridge" and i in rooms and i not in water:
            w, s_, ww, hh = rect_of(rooms[i])
            bridges[i] = {"rect": (w, s_, ww, hh), "cx": w + ww / 2.0, "cy": s_ + hh / 2.0}
    by_id = {spec["id"]: spec for spec in specs}
    hand = {m for lake in land_extras.get("lakes") or [] for m in lake.get("rooms") or []}
    moved = 0
    pairs, drops = water_bake.fall_pairs(falls, water)
    plated = {}
    for spec in specs:
        i = spec["id"]
        room = rooms.get(i)
        if room is None or i in deathtraps:
            continue
        w, s_, ww, hh = spec["rect"]
        plated[i] = {"rect": tuple(spec["rect"]), "cx": w + ww / 2.0, "cy": s_ + hh / 2.0, "f": spec["f"], "realised": i in on_storey0,
                     "terrain": natural.get(i, room["terrain"]), "name": room.get("name", "")}
    land = water_bake.land_beside(plated, water)
    sea_water = set()
    levels = water_bake.water_levels(water, {i: by_id[i]["f"] for i in water}, bridges, hand, pairs, land,
                                     (sea["rooms"], sea["level"]) if sea else None, sea_water, drops, held)
    for i, level in levels.items():
        if level < by_id[i]["f"]:
            by_id[i]["f"] = level
            moved += 1
    if sea is not None:
        sea["water"].update(sea_water)
        shore = {i: r for i, r in land.items() if i not in on_storey0 and i not in deathtraps}
        for i, f in water_bake.sea_shore_floors(water, shore, sea_water, sea["level"], sea.get("held") or ()).items():
            sea["raised"][i] = by_id[i]["f"]
            by_id[i]["f"] = f
    return moved


def hand_floors(specs, rooms, statements_path, land_extras):
    """Applies the hand's absolute floors and the lakes to the specs (floors as float16), before the fine grid is stamped. A lake stands as high as its
    neighbours allow: its level is the lowest floor of the world's rooms that touch it less `step`, its shore room just above (review 22).
    Returns heights.json's `hand_floors`: rows {id, kind, rooms, was, now, held}."""
    by_id = {spec["id"]: spec for spec in specs}
    rows = []
    valid, refused = read_at_statements(statements_path, rooms)
    rows.extend(refused)
    for entry in valid:
        room = entry["rooms"][0]
        spec = by_id.get(room)
        if spec is None:
            rows.append(dict(entry, held=False, why="not on storey 0 of the world frame"))
            continue
        was = spec["f"]
        spec["f"] = float(np.float16(entry["height"]))
        rows.append(dict(entry, was=round(was, 3), now=spec["f"], held=True))
    tops, refused_tops = read_top_statements(statements_path, rooms)
    rows.extend(refused_tops)
    rows.extend(top_floors(specs, tops, {entry["rooms"][0] for entry in valid}))
    from bake import horns as horns_
    hand_horns = horns_.read_hand_horns()        # (a horn's seat stands its room at its height: 38005 on Celebdil's, FEAT.227 Ridges B)
    rows.extend(summit_floors(specs, read_hand_summits() + horns_.seat_summits(hand_horns)))
    for lake in land_extras.get("lakes") or []:
        members = [r for r in lake["rooms"] if r in by_id]
        shore = [r for r in lake.get("shore") or [] if r in by_id]
        if not members:
            continue
        near = []
        for spec in specs:
            if spec["id"] in members or spec["id"] in shore:
                continue
            if any(rects_touch(spec["rect"], by_id[m]["rect"]) for m in members):
                near.append((spec["f"], spec["id"]))
        if not near:
            continue
        step = float(lake.get("step", 2.0))
        level = float(np.float16(min(f for f, _ in near) - step))
        was = by_id[members[0]]["f"]
        for m in members:
            by_id[m]["f"] = level
        for sh in shore:
            by_id[sh]["f"] = float(np.float16(level + 0.4375))
        rows.append({"id": lake["id"], "kind": "lake", "rooms": members, "shore": shore, "was": round(was, 3), "now": level, "limited_by": sorted(near)[0][1],
                     "neighbours": sorted(i for _, i in near), "held": True})
    return rows


def summit_floors(specs, summits):
    """A hand summit whose point lies on a room (LH.18 on the Crown of Weathertop 4951) stands at the room's floor: the plates are final, so
    hold_summits() never raises the land a plate stands on, and the summit's top is that floor. The room (the smallest whose rect holds the
    point) is raised to the summit's height where it stands lower (FEAT.226: the hills' rule dropped the old terrain lift and left 4951 at
    16.39 under LH.18's 17.0); never lowered. `specs` (floors `f`, rects [west, south, width, height] in cells) changed in place. Returns
    rows for heights.json `hand_floors`: {id, kind "summit", rooms, was, now, held}."""
    rows = []
    for summit in summits or ():
        x, y = summit["at"]
        under = [spec for spec in specs if spec["rect"][0] < x < spec["rect"][0] + spec["rect"][2] and spec["rect"][1] < y < spec["rect"][1] + spec["rect"][3]]
        if not under:
            continue
        spec = min(under, key=lambda sp: (sp["rect"][2] * sp["rect"][3], str(sp["id"])))
        top = float(np.float16(summit["height"]))
        if top < summit["height"]:
            top = float(np.nextafter(np.float16(top), np.float16(np.inf)))
        if spec["f"] < top:
            was = spec["f"]
            spec["f"] = top
            rows.append({"id": summit["id"], "kind": "summit", "rooms": [str(spec["id"])], "height": summit["height"], "was": round(was, 3), "now": top, "held": True})
    return rows


def keep_statements(specs, fixed, edges, unions, pinned=(), steps=(), anchors=(), caps=None):
    """The hand's statements have the last word over the floors (the user, 2026-10-17: "Just move whatever is needed wherever needed, esp if I
    asked to do so"): the story solves them, but later passes move floors again (the settle's bridges between their banks, the coarse land's
    change, the rivers' let-down), so after them every `above` statement (x, y, by) that is short moves a free end by what it lacks: x up,
    or, where x is pinned (a bridge or a deck the settle stood at its banks, an `at` floor, a lake), y down; a `level` group short of
    STORY_LEVEL_TOLERANCE goes to its pinned member's floor, or to its middle. A bridge keeps meeting its banks (it is never moved), and
    a room only moves the way its statement asks. `specs` (floors `f`) are changed in place. Returns rows for heights.json `hand_floors`:
    {id, kind "kept", room, was, now} and {id, kind "kept", held False, why} where both ends are pinned.
    `steps` ((upper, lower, need): the ways up and down the story enforces): a room a statement lowers takes the rooms under it by those ways
    down with it as far as their steps need (HS.9: the ledge 8207 lowered under the deck takes its river 8194 down, so the way up from the
    water keeps its step; the rivers' let-down after it keeps the water from rising downstream), never a pinned room.
    FIX.798 step 5: `anchors` (the rooms a `level` statement names to stay) hold their group's level as a pinned member does; `caps` ({statement
    id: by_at_most}) bound an `above` from over: x more than that over y comes down to it (or y up, where x is pinned)."""
    by_id = {spec["id"]: spec for spec in specs}
    pinned = set(pinned) | set(fixed)

    def floor(room):
        if room in by_id:
            return by_id[room]["f"]
        entry = fixed.get(room)
        return float(entry["floor"]) if entry else None

    moved, stuck = {}, {}
    under = collections.defaultdict(list)
    for upper, lower, need in steps:
        under[upper].append((lower, need))

    def carry(sid, room, depth=0):
        for lower, need in under.get(room, ()):
            if depth >= 4 or lower not in by_id or lower in pinned or by_id[room]["f"] - by_id[lower]["f"] >= need - STORY_TOLERANCE:
                continue
            moved.setdefault((sid, lower), by_id[lower]["f"])
            by_id[lower]["f"] = f16_at_most(by_id[room]["f"] - need)
            carry(sid, lower, depth + 1)

    for _ in range(20):
        changed = False
        for x, y, by, sid in edges:
            fx, fy = floor(x), floor(y)
            most = (caps or {}).get(sid)
            if fx is not None and fy is not None and most is not None and fx - fy > float(most) + STORY_TOLERANCE:
                if x in by_id and x not in pinned:
                    room, now = x, f16_at_most(fy + float(most))
                elif y in by_id and y not in pinned:
                    room, now = y, f16_at_least(fx - float(most))
                else:
                    stuck[sid] = {"id": sid, "kind": "kept", "rooms": [x, y], "held": False, "why": "both ends pinned"}
                    continue
                moved.setdefault((sid, room), by_id[room]["f"])
                by_id[room]["f"] = now
                changed = True
                continue
            if fx is None or fy is None or fx - fy >= by - STORY_TOLERANCE:
                continue
            if x in by_id and x not in pinned:
                room, now = x, f16_at_least(fy + by)
            elif y in by_id and y not in pinned:
                room, now = y, f16_at_most(fx - by)
            else:
                stuck[sid] = {"id": sid, "kind": "kept", "rooms": [x, y], "held": False, "why": "both ends pinned"}
                continue
            moved.setdefault((sid, room), by_id[room]["f"])
            by_id[room]["f"] = now
            if room == y:
                carry(sid, y)
            changed = True
        for group in unions:
            values = [floor(r) for r in group]
            if any(v is None for v in values) or max(values) - min(values) <= STORY_LEVEL_TOLERANCE:
                continue
            held = [floor(r) for r in group if r in pinned or r not in by_id] + [floor(r) for r in group if r in set(anchors)]
            level = float(np.float16(held[0] if held else (max(values) + min(values)) / 2.0))
            for r in group:
                if r in by_id and r not in pinned and by_id[r]["f"] != level:
                    moved.setdefault(("level:" + ",".join(group), r), by_id[r]["f"])
                    by_id[r]["f"] = level
                    changed = True
        if not changed:
            break
    rows = [{"id": sid, "kind": "kept", "room": room, "was": round(was, 3), "now": by_id[room]["f"], "held": True} for (sid, room), was in moved.items()]
    return rows + list(stuck.values())


def stamp_hand_summits(surface, summits, box, texels, width, rows, avoid=()):
    """Raises the land to each summit: the height at its point, falling away to the land that is there over `radius` cells (smoothly, the
    edge wandering by noise, so that it is no cone and no box; flat within a third of a cell of its point); the texels of the cells in `avoid` (the cells of rooms: a room's floor is its own, and the land of its cell must not move it) are left alone; on the `steep` side the radius is shorter, so that side is steeper. Never
    lowers the land. Returns the number of texels raised."""
    raised = 0
    for summit in summits:
        x0, y0 = summit["at"]
        reach = max(summit["radius"], (summit.get("steep") or {}).get("radius", 0.0)) * 1.3 + 1.0
        steep = summit.get("steep")
        for j in range(max(0, int((box["north"] + 0.5 - (y0 + reach)) * texels)), min(rows, int((box["north"] + 0.5 - (y0 - reach)) * texels) + 1)):
            for i in range(max(0, int((x0 - reach - box["west"] + 0.5) * texels)), min(width, int((x0 + reach - box["west"] + 0.5) * texels) + 1)):
                cx = east_cells(box, i, texels)
                cy = north_cells(box, j, texels)
                dx, dy = cx - x0, cy - y0
                d = math.hypot(dx, dy)
                radius = summit["radius"]
                if steep and d > 0:
                    facing = (dx * math.cos(math.radians(steep["toward"])) + dy * math.sin(math.radians(steep["toward"]))) / d
                    if facing > 0:
                        radius = summit["radius"] + (steep["radius"] - summit["radius"]) * min(1.0, facing * 1.4)
                radius *= 1.0 + 0.25 * wander(cx, cy, 1.1, 53)
                if (int(round(cx)), int(round(cy))) in avoid:
                    continue
                u = 1.0 - max(0.0, d - 0.35) / max(radius - 0.35, 0.1)
                if u <= 0:
                    continue
                w = u * u * (3 - 2 * u)
                index = j * width + i
                new = surface[index] + (summit["height"] - surface[index]) * w
                if new > surface[index]:
                    surface[index] = new
                    raised += 1
    return raised


SUMMIT_HELD = 0.35      # cells round a hand summit's point held at its height (stamp_hand_summits(): flat within a third of a cell)
SUMMIT_HELD_FADE = 0.35  # cells past that over which the hold eases out


def hold_summits(fine, box, summits, per_cell, keep=None):
    """Each hand summit's top on the fine grid `fine` (rows north to south, `per_cell` points a cell; changed in place) held at its
    height: within SUMMIT_HELD cells of its point, easing out over SUMMIT_HELD_FADE. Never lowers the land. The land's detail and the
    stages after the stamp (the mountains' field, the planes) shaved a sharp horn's top (MAPEDIT.126, LH.3 Caradhras: 225.9 of 230);
    applied with the doors' hold as the last steps that write the land, so that `--verify` reads the top the hand states. Returns the
    number of points raised. `keep` (bool, the grid's shape): the points a plate stands on (bake/pits.py held_mask()), never raised: the plates
    are final (water track 4b), so a summit's skirt rises round a room's floor, not under it; the value of a summit's `height` is its top
    on free land, as before."""
    raised = 0
    rows, columns = fine.shape
    for summit in summits:
        x0, y0 = summit["at"]
        reach = SUMMIT_HELD + SUMMIT_HELD_FADE
        i0 = max(0, int((x0 - reach - box["west"] + 0.5) * per_cell))
        i1 = min(columns, int((x0 + reach - box["west"] + 0.5) * per_cell) + 1)
        j0 = max(0, int((box["north"] + 0.5 - (y0 + reach)) * per_cell))
        j1 = min(rows, int((box["north"] + 0.5 - (y0 - reach)) * per_cell) + 1)
        if i0 >= i1 or j0 >= j1:
            continue
        east = east_cells(box, np.arange(i0, i1), per_cell)
        north = north_cells(box, np.arange(j0, j1), per_cell)
        d = np.hypot(east[None, :] - x0, north[:, None] - y0)
        u = np.clip(1.0 - (d - SUMMIT_HELD) / SUMMIT_HELD_FADE, 0.0, 1.0)
        w = u * u * (3.0 - 2.0 * u)
        h = fine[j0:j1, i0:i1].astype(np.float64)
        new = np.maximum(h, h + w * (float(summit["height"]) - h))
        if keep is not None:
            new = np.where(keep[j0:j1, i0:i1], h, new)
        raised += int((new > h + 1e-3).sum())
        fine[j0:j1, i0:i1] = new.astype(fine.dtype)
    return raised


def level_hand_rivers(surface, courses, box, texels, width, rows):
    """The land along each hand river course never rises downstream (round 1's rule for the rivers, applied to a course with no room): per
    texel's length along the line the mean of the land across it, each texel let down to the lowest mean upstream of it. Returns how many
    texels were let down."""
    changed = 0
    for course in courses:
        cells = course_texels(course, box, texels)
        step = 1.0 / texels
        bins = collections.OrderedDict()
        for i, j, t in cells:
            if 0 <= i < width and 0 <= j < rows:
                bins.setdefault(int(t / step), []).append(j * width + i)
        cap = math.inf
        for key in sorted(bins):
            members = bins[key]
            mean = sum(surface[m] for m in members) / len(members)
            for m in members:
                if surface[m] > cap + 1e-6:
                    surface[m] = cap
                    changed += 1
            cap = min(cap, mean if mean < cap else cap)
    return changed


def carve_rivers(surface, width, rows, water, below, deepest=6.0):
    """The rivers painted from Arda's (the classes' blue: rivers about 200, the sea and lakes 255) let
    down to stand `below` under the lowest dry ground within a room of them, so that a river runs in
    its bed rather than along a ridge the coarse heightmap put it on -- but never more than `deepest`
    down: a river the warp laid across a mountainside is not cut into a gorge."""
    if water.size != (width, rows):
        water = water.resize((width, rows), Image.BILINEAR)
    level = Image.new("F", (width, rows))
    level.putdata(surface)
    river = water.point(lambda v: 255 if 150 <= v < 240 else 0).convert("F").point(lambda v: v / 255.0)
    wet = water.point(lambda v: 255 if v >= 150 else 0).convert("F").point(lambda v: v / 255.0)
    dry = ImageMath.lambda_eval(lambda a: a["s"] * (1 - a["w"]) + 1000000.0 * a["w"], s=level, w=wet)
    banks = dry.filter(ImageFilter.MinFilter(5))
    carved = ImageMath.lambda_eval(
        lambda a: a["s"] - a["r"] * a["min"](a["max"](a["s"] - (a["b"] - below), 0.0), deepest),
        s=level, b=banks, r=river)
    result = list(carved.get_flattened_data() if hasattr(carved, "get_flattened_data") else carved.getdata())
    changed = sum(1 for a, b in zip(surface, result) if b < a - 0.001)
    return result, changed


def rivers_rising(folder, flagged, rooms):
    """The FLOW exits (`flagged`: (up, down)) that still rise by more than RIVER_TOLERANCE on the world written in `folder`, read as the
    client reads them (the retired world_surface_smoke's river_level()): a room's heights.json floor, else the mean of its cell in height.bin.
    Run on the world as shipped, after every pass that changes the floors (the planes-and-faces stage), so that the list world.json
    gives (heights.rivers.on_the_land.rising) is what the client sees, not what the land was before the stage."""
    meta = json.load(open(os.path.join(folder, "world.json")))
    box, spec = meta["box"], meta["height"]
    texels = int(spec["texels_per_room"])
    coarse = read_coarse(folder, meta)
    hdoc = json.load(open(os.path.join(folder, "heights.json")))
    floors = {str(k): float(v["floor"]) for k, v in (hdoc.get("rooms") or {}).items() if "floor" in v}

    def level(i):
        if i in floors:
            return floors[i]
        i0, j0 = (rooms[i]["x"] - box["west"]) * texels, (box["north"] - rooms[i]["y"]) * texels
        return float(coarse[j0:j0 + texels, i0:i0 + texels].astype(np.float64).mean())
    out = []
    for up, down in flagged:
        rise = level(down) - level(up)
        if rise > RIVER_TOLERANCE:
            out.append({"from": up, "to": down, "names": [rooms[up]["name"], rooms[down]["name"]], "by": round(rise, 3),
                        "cells": [[rooms[up]["x"], rooms[up]["y"]], [rooms[down]["x"], rooms[down]["y"]]]})
    return sorted(out, key=lambda row: -row["by"])


def relist_rising(folder, flagged, rooms):
    """world.json's heights.rivers.on_the_land.rising made again from the world as shipped (rivers_rising()); the list before is kept
    beside it as `rising_before_the_stage`. Returns the new list."""
    path = os.path.join(folder, "world.json")
    meta = json.load(open(path))
    land = meta["heights"]["rivers"]["on_the_land"]
    rising = rivers_rising(folder, flagged, rooms)
    if "rising_before_the_stage" not in land:
        land["rising_before_the_stage"] = land.get("rising", [])
    land["rising"] = rising
    land["what"] = ("MMapper's FLOW exits read on the land as shipped, as the client reads them (a room's heights.json floor, else the mean of "
                    "its cell in height.bin), after every pass that changes the floors: how many exits still lead to a room standing higher "
                    "by more than the tolerance, each listed")
    with open(path, "w") as handle:
        json.dump(meta, handle, indent="\t", ensure_ascii=False)
        handle.write("\n")
    return rising
