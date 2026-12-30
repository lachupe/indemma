from __future__ import annotations

import json
import math

from bake.inputs import hand_layers
from bake.shared.common import log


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


def read_hand_rivers(path=None):
    """The hand's river courses (round 3: a river with no room in it, drawn as water on the grid): [{"id", "points" (cells, upstream
    first, [x, y] in MMapper cells of the world's frame in the frame the client draws), "width" (cells), "reason", "author", "made"}].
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
        else:
            course["hand_points"], course["points"] = course["points"], smooth_line(course["points"])
        if raw.get("from_lake"):
            course["from_lake"] = str(raw["from_lake"])
        courses.append(course)
    return courses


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


def read_land_extras(path=None):
    """land_hand.json's other lists: `lakes` ({id, rooms, shore, step, reason, ...}: a lake raised as high as its neighbours allow, review 22),
    `open_water_sides` ({room: [sides]}: sides that open on water, D3) and `ridges` ({id, rooms, toward, cells, grade, reason}: land raised behind
    rooms, D1) and `not_canyon` ({id, room, reason, ...}: a room that is never a canyon member whatever its words, MAPEDIT.1146; read by
    bake/surface/land_compile.py into land_trench.trenches(); out: the room ids), `not_crest` ({id, room, reason, ...}: a room that is never a
    crest room whatever its words, so its ridge lays no knife faces, MAPEDIT.1307; read by bake/surface/land_compile.py into land_crest.crests();
    out: the room ids), `not_hill` ({id, room, reason, ...}: a room that is never a hill member whatever its words, FIX.1385; read by
    bake/surface/land_compile.py into land_hills.hills(); out: the room ids), `level_floor` ({id, room, reason, ...}: a room whose floor the hand
    holds level, whatever tilt its ground may take, MAPEDIT.941; read by bake/planes/planes_faces_stage.py into room_planes.solve() and
    planes_region.level_core(), which keeps the whole floor flat to its edges; out: the room ids), `bed_half` ({room, half, reason, ...}: the half width in
    units of the river's bed through a canyon room, in place of its words' class, MAPEDIT.1619; out: {room id: half}) and `walks` ({id, rooms [a, b], grade, reason, ...}: the walked way
    between two rooms at most `grade` steep, walk_grades()). Entries without reason, author and date are refused as the summits are."""
    data = hand_layers.read(path or "land")
    out = {"lakes": [], "open_water_sides": {}, "ridges": [], "not_canyon": [], "not_crest": [], "not_hill": [], "level_floor": [], "bed_half": {}, "walks": []}
    for raw in data.get("walks") or []:
        ok = isinstance(raw, dict) and len(raw.get("rooms") or []) == 2 and isinstance(raw.get("grade"), (int, float)) and 0.0 < float(raw["grade"]) <= 1.0
        if ok and hand_layers.provenance_ok(raw):
            out["walks"].append(dict(raw, rooms=[str(r) for r in raw["rooms"]], grade=float(raw["grade"])))
        else:
            log("  hand walk refused: two rooms, a grade over 0 and at most 1, reason, author and date: %s" % (raw.get("id") if isinstance(raw, dict) else raw))
    for key in ("not_canyon", "not_crest", "not_hill", "level_floor"):
        for raw in data.get(key) or []:
            if hand_layers.provenance_ok(raw) and raw.get("room") is not None:
                out[key].append(str(raw["room"]))
            else:
                log("  hand %s entry refused: no room, reason, author or date: %s" % (key, raw.get("id") if isinstance(raw, dict) else raw))
    for raw in data.get("bed_half") or []:
        ok = hand_layers.provenance_ok(raw) and raw.get("room") is not None and isinstance(raw.get("half"), (int, float)) and float(raw["half"]) > 0.0
        if ok:
            out["bed_half"][str(raw["room"])] = float(raw["half"])
        else:
            log("  hand bed_half entry refused: no room, half, reason, author or date: %s" % raw)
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


def read_ground_patches(path=None):
    """land_hand.json's `ground_patches` (FEAT.733): ground a person approved as it stood on a trial, {id, rooms, at {cell [x, y],
    point [column, row]}, heights, held, water, reason, author, made, request}. `at` is the patch's north-west point: its cell of the map and
    the point in the cell from the west and the north. One string or list per row from north to south, two units a point: `heights` in
    units, `held` "1" where the bake keeps the height, `water` "." dry or the place in `rooms` (from 1) of the room whose water it is.
    A patch without reason, author and date, or not whole, is refused."""
    out = []
    for raw in hand_layers.read(path or "land").get("ground_patches") or []:
        if hand_layers.provenance_ok(raw) and _whole_patch(raw):
            out.append(raw)
        else:
            log("  hand ground patch refused: no reason, author or date, or its rows do not fit: %s" % raw.get("id"))
    return out


def _whole_patch(raw):
    at, rooms = raw.get("at") or {}, raw.get("rooms") or []
    rows = [raw.get(name) or [] for name in ("heights", "held", "water")]
    if not rows[0] or len({len(r) for r in rows}) != 1 or len({len(line) for r in rows for line in r}) != 1:
        return False
    marks = {str(n + 1) for n in range(len(rooms))} | {"."}
    return (all(len(at.get(name) or ()) == 2 for name in ("cell", "point")) and len(rooms) < 10 and set("".join(rows[1])) <= {"0", "1"}
            and set("".join(rows[2])) <= marks)


def walk_grades(walks):
    """{frozenset({a, b}): grade} of the hand's walks (read_land_extras()["walks"]); the gentlest where a pair is named twice."""
    out = {}
    for row in walks or ():
        key = frozenset(str(r) for r in row["rooms"])
        out[key] = min(out.get(key, math.inf), float(row["grade"]))
    return out
