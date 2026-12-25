"""The `ring_course` a hand states on a town's space (data/overlays/layout_hand.json `spaces`): the list of courses a frame's town ring is laid
on, in place of the outline round its rooms. A course is in the frame's cells, x east and y north, as the frame's rows write them (a cell c's
middle at c; the frame land's lattice and the side pass's plan lattice add 0.5 to both axes). It is walked with the town on the right, so the
way out is always on the left. Its parts are chained end to start: `stone` and `palisade` runs, of the wall and gate their `assembly` names
(bake/inputs/gate_assembly.py; a palisade always names one, a stone part without one is the town's own wall kit), a palisade laid on the side of
the space `beyond` too, and `open` sides where the wall stands none, each with its reason quoted from the rooms. The chain closes, or the course says `open`: the
wall then ends at the water or at a house. An optional `towers` list adds towers beyond those at the corners where two wall runs meet."""
from __future__ import annotations

import json
import math
import os
from itertools import pairwise
from typing import NamedTuple

import numpy as np

from bake.shared import hand_layer_files, meet, space_key

KINDS = ("stone", "palisade", "open")
WALL_KINDS = ("stone", "palisade")
PART_KEYS = ("kind", "points", "reason", "rise", "assembly", "beyond")
COURSE_KEYS = ("parts", "towers", "open")
SIDES = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
AXIS_EPS = 1e-6


class Corner(NamedTuple):
    at: tuple
    outer: bool
    before: dict
    after: dict


class End(NamedTuple):
    at: tuple
    ahead: tuple
    segment: dict


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: [its courses]} of the hand's layout, {} without the file or without a stated course."""
    path = os.path.join(overlays_dir, hand_layer_files.LAYERS["layout"][0])
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        spaces = json.load(handle).get("spaces") or {}
    return {str(space): entry["ring_course"] for space, entry in spaces.items()
            if isinstance(entry, dict) and isinstance(entry.get("ring_course"), list)}


def points(part):
    return [(float(p[0]), float(p[1])) for p in part.get("points") or ()]


def parts(course):
    return list(course.get("parts") or ())


def is_open(course):
    return course.get("open") is True


def chained(course):
    """The points of `course` in the frame's cells along its walk, a closed course's first point not repeated at its end."""
    out = []
    for part in parts(course):
        pts = points(part)
        out.extend(pts[1:] if out and _at(out[-1], pts[0]) else pts)
    if len(out) > 1 and _at(out[0], out[-1]):
        out.pop()
    return out


def segments(course):
    out = []
    for part in parts(course):
        pts = points(part)
        for a, b in pairwise(pts):
            out.append({"kind": str(part.get("kind") or ""), "a": a, "b": b, "reason": str(part.get("reason") or ""),
                        "rise": float(part.get("rise") or 0.0),
                        "assembly": str(part.get("assembly") or ""), "beyond": str(part.get("beyond") or "")})
    return out


def wall_segments(course):
    return [s for s in segments(course) if s["kind"] in WALL_KINDS]


def cliff_segments(course):
    return [s for s in segments(course) if s["kind"] == "open" and s["rise"] > 0.0]


def segments_beyond(course, space):
    return [s for s in wall_segments(course) if s["beyond"] and s["beyond"] == space]


def outward(a, b):
    """The unit normal of the walk a->b pointing out of the town: its left."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy) or 1.0
    return (0.0 - dy / length, dx / length)


def walls_at(courses, row, side):
    x0, y0, x1, y1 = float(row[0]), float(row[1]), float(row[0]) + float(row[2]), float(row[1]) + float(row[3])
    out = SIDES[side]
    axis = 0 if out[0] else 1
    line = {"north": y1, "south": y0, "east": x1, "west": x0}[side]
    lo, hi = (y0, y1) if axis == 0 else (x0, x1)
    standing = []
    for course in courses or ():
        for s in wall_segments(course):
            a, b = s["a"], s["b"]
            if outward(a, b)[axis] * out[axis] > 0.5 and meet.on_one_line(a[axis], line) \
                    and min(max(a[1 - axis], b[1 - axis]), hi) - max(min(a[1 - axis], b[1 - axis]), lo) > AXIS_EPS:
                standing.append(s)
    return standing


def assembly_at(courses, row, side):
    return next((s["assembly"] for s in walls_at(courses, row, side) if s["assembly"]), "")


def frame_rooms(frames):
    out = {}
    for space, frame in (frames or {}).items():
        for rid, row in (frame.get("rooms") or {}).items():
            out.setdefault(str(rid), (space, row))
    return out


def walls_on_face(courses, space, row, side):
    if side not in SIDES or (len(row) > 4 and int(row[4]) != 0):
        return []
    own = walls_at((courses or {}).get(space) or (), row, side)
    if own:
        return own
    x0, y0, x1, y1 = float(row[0]), float(row[1]), float(row[0]) + float(row[2]), float(row[1]) + float(row[3])
    out = SIDES[side]
    axis = 0 if out[0] else 1
    line = {"north": y1, "south": y0, "east": x1, "west": x0}[side]
    lo, hi = (y0, y1) if axis == 0 else (x0, x1)
    standing = []
    for town_courses in (courses or {}).values():
        for course in town_courses:
            for s in segments_beyond(course, space):
                a, b = s["a"], s["b"]
                if outward(a, b)[axis] * out[axis] < -0.5 and meet.on_one_line(a[axis], line) \
                        and min(max(a[1 - axis], b[1 - axis]), hi) - max(min(a[1 - axis], b[1 - axis]), lo) > AXIS_EPS:
                    standing.append(s)
    return standing


def hung_faces(row, on_wall):
    if not row or not on_wall or (row.get("leaf") or {}).get("kind", "none") in ("none", ""):
        return ()
    faces = row.get("faces") or {}
    first = next(iter(on_wall.values()))
    active = {f: on_wall.get(f, first) for f in faces if not faces[f].get("leafless")}
    return tuple(sorted(active)) if active and all(active.values()) else ()


def gate_faces(row, room_rows, courses):
    if not row or not room_rows or not courses or (row.get("leaf") or {}).get("kind", "none") in ("none", ""):
        return ()
    on_wall = {}
    for f, face in (row.get("faces") or {}).items():
        info = room_rows.get(str(face.get("room", "")))
        if not info:
            continue
        segs = walls_on_face(courses, info[0], info[1], str(face.get("dir", "")).lower())
        if segs:
            on_wall[f] = any(s["assembly"] for s in segs)
    return hung_faces(row, on_wall)


def on_side(segment, point):
    return _on_segment(segment["a"], segment["b"], point)


def beside(segment, rects):
    a, b = lattice(segment["a"]), lattice(segment["b"])
    axis = 0 if abs(a[0] - b[0]) <= AXIS_EPS else 1
    lo, hi = sorted((a[1 - axis], b[1 - axis]))
    return sorted(rid for rid, rect in rects.items()
                  if (meet.on_one_line(rect[axis], a[axis]) or meet.on_one_line(rect[axis + 2], a[axis]))
                  and min(rect[3 - axis], hi) - max(rect[1 - axis], lo) > AXIS_EPS)


def stands_outside(segment, rect):
    """Whether the room of lattice rectangle `rect` stands against `segment` on the way out of the town."""
    a, n = lattice(segment["a"]), outward(segment["a"], segment["b"])
    near = min((x - a[0]) * n[0] + (y - a[1]) * n[1] for x, y in ((rect[0], rect[1]), (rect[2], rect[3])))
    return near >= -meet.MEET_WITHIN and bool(beside(segment, {"": rect}))


def walked(course):
    """{point: how far along the walk it lies} of the ends of `course`'s sides, in cells; a closed course's first point is its last."""
    out, far = {}, 0.0
    for s in segments(course):
        far += math.dist(s["a"], s["b"])
        out[s["b"]] = far
    return out


def town_level(levels):
    ordered = sorted(levels)
    return ordered[len(ordered) // 2]


def lattice(point):
    return (float(point[0]) + 0.5, float(point[1]) + 0.5)


def lattice_points(seq):
    return [lattice(p) for p in seq]


def _at(a, b):
    return abs(a[0] - b[0]) <= AXIS_EPS and abs(a[1] - b[1]) <= AXIS_EPS


def _axis_aligned(a, b):
    return abs(a[0] - b[0]) <= AXIS_EPS or abs(a[1] - b[1]) <= AXIS_EPS


def turning(points_):
    """Twice the area the walk through `points_` and straight back to its first encloses, under 0 when it goes clockwise (the town on its right)."""
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points_, points_[1:] + points_[:1], strict=True))


def fault(courses):
    """Why a space's list of courses is refused ("" when sound)."""
    if not isinstance(courses, list) or not courses:
        return "ring_course is not a list of courses"
    return next((why for why in map(course_fault, courses) if why), "")


def course_fault(course):
    """Why `course` is refused ("" when sound): its parts' kinds, reasons and points, axis-aligned sides, a whole chain that closes or says it is
    open, a wall, a closed one's town on the right of the walk (an open one may bend either way round: city_ring.check_course() holds its side)."""
    if not isinstance(course, dict):
        return "ring_course has a course that is not an object"
    if any(key not in COURSE_KEYS for key in course):
        return "ring_course has a key other than %s" % ", ".join(COURSE_KEYS)
    if "open" in course and course["open"] is not True:
        return "ring_course open is said only as true"
    raw = course.get("parts")
    if not isinstance(raw, list) or not raw:
        return "ring_course parts is not a list of parts"
    if not any(isinstance(p, dict) and p.get("kind") in WALL_KINDS for p in raw):
        return "ring_course has no wall part"
    made = []
    for part in raw:
        if not isinstance(part, dict) or any(key not in PART_KEYS for key in part):
            return "ring_course part is not {%s}" % ", ".join(PART_KEYS)
        if part.get("kind") not in KINDS:
            return "ring_course part kind %r is not one of %s" % (part.get("kind"), ", ".join(KINDS))
        if not isinstance(part.get("reason"), str) or not part["reason"].strip():
            return "ring_course %s part has no reason" % part["kind"]
        rise = part.get("rise", 1.0)
        if isinstance(rise, bool) or not isinstance(rise, (int, float)) or not math.isfinite(float(rise)) or rise <= 0.0:
            return "ring_course %s rise is not a height over 0" % part["kind"]
        if "rise" in part and part["kind"] != "open":
            return "ring_course %s part has a rise, which only an open side has" % part["kind"]
        if part["kind"] == "palisade":
            if "assembly" not in part:
                return "ring_course palisade part names no assembly"
        elif "beyond" in part:
            return "ring_course %s part has a beyond, which only a palisade has" % part["kind"]
        if "assembly" in part and (part["kind"] not in WALL_KINDS or not isinstance(part["assembly"], str) or not part["assembly"]):
            return "ring_course %s part names no assembly a wall could have" % part["kind"]
        if "beyond" in part and not space_key.names_space(part["beyond"]):
            return "ring_course palisade beyond is no space"
        pts = part.get("points")
        if not isinstance(pts, list) or len(pts) < 2 or any(
                not isinstance(p, list) or len(p) != 2 or not all(isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(float(v)) for v in p)
                for p in pts):
            return "ring_course %s points is not a list of [x, y] pairs" % part["kind"]
        pts = [(float(p[0]), float(p[1])) for p in pts]
        for a, b in pairwise(pts):
            if _at(a, b) or not _axis_aligned(a, b):
                return "ring_course %s side %s-%s is not a straight axis side" % (part["kind"], a, b)
        made.append((str(part["kind"]), pts))
    if is_open(course) and _at(made[0][1][0], made[-1][1][-1]):
        return "ring_course is said open and closes"
    for i, (kind, pts) in enumerate(made[:-1] if is_open(course) else made):
        nxt_kind, nxt = made[(i + 1) % len(made)]
        if not _at(pts[-1], nxt[0]):
            return "ring_course parts are not chained: %s ends at %s, %s starts at %s" % (kind, pts[-1], nxt_kind, nxt[0])
    if not is_open(course) and turning(chained(course)) > -AXIS_EPS:
        return "ring_course is walked the wrong way round: the town lies on the right of the walk"
    towers = course.get("towers", [])
    if not isinstance(towers, list):
        return "ring_course towers is not a list"
    for tower in towers:
        if not isinstance(tower, dict) or any(key not in ("at", "reason") for key in tower):
            return "ring_course tower is not {at, reason}"
        at = tower.get("at")
        if not isinstance(at, list) or len(at) != 2 or not all(isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(float(v)) for v in at):
            return "ring_course tower at is not [x, y]"
        if not isinstance(tower.get("reason"), str) or not tower["reason"].strip():
            return "ring_course tower has no reason"
    return ""


def corners(course):
    """The corners of `course` where two wall runs meet, in the walk's order; `outer` where the walk turns right, round the town."""
    row = segments(course)
    out = []
    for before, after in pairwise(row if is_open(course) else [*row, row[0]]):
        turn = _turn(before, after)
        if before["kind"] in WALL_KINDS and after["kind"] in WALL_KINDS and abs(turn) > 0.5:
            out.append(Corner(before["b"], turn < 0.0, before, after))
    return out


def ends(course):
    """Where the wall of an open course starts and stops: the point, the way on past it, its last segment there."""
    if not is_open(course):
        return []
    first, last = segments(course)[0], segments(course)[-1]
    out = [End(first["a"], _heading(first["b"], first["a"]), first), End(last["b"], _heading(last["a"], last["b"]), last)]
    return [end for end in out if end.segment["kind"] in WALL_KINDS]


def _heading(a, b):
    length = math.dist(a, b)
    return ((b[0] - a[0]) / length, (b[1] - a[1]) / length)


def _turn(before, after):
    (ax, ay), (bx, by) = _heading(before["a"], before["b"]), _heading(after["a"], after["b"])
    return ax * by - ay * bx


def towers(course):
    """The extra towers `course` states (beyond its corners), in layout coordinates."""
    return [(float(t["at"][0]), float(t["at"][1])) for t in course.get("towers") or ()]


def inside(points_, x, y):
    """Whether (x, y) lies inside the polygon `points_` (even-odd) or on its boundary."""
    xs, ys = np.asarray(x, float), np.asarray(y, float)
    if xs.ndim or ys.ndim:
        shape = np.broadcast_shapes(xs.shape, ys.shape)
        xs, ys = np.broadcast_to(xs, shape), np.broadcast_to(ys, shape)
        hit = np.zeros(shape, bool)
        edge = np.zeros(shape, bool)
        n = len(points_)
        for i in range(n):
            ax, ay = points_[i]
            bx, by = points_[(i + 1) % n]
            edge |= _on_segment_arrays(ax, ay, bx, by, xs, ys)
            if abs(ay - by) > AXIS_EPS:
                hit ^= ((ay > ys) != (by > ys)) & (xs < ax + (ys - ay) * (bx - ax) / (by - ay))
        return hit | edge
    n = len(points_)
    hit = False
    for i in range(n):
        ax, ay = points_[i]
        bx, by = points_[(i + 1) % n]
        if _on_segment((ax, ay), (bx, by), (x, y)):
            return True
        if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay):
            hit = not hit
    return hit


def _on_segment_arrays(ax, ay, bx, by, x, y):
    if abs(ax - bx) <= AXIS_EPS:
        return (np.abs(x - ax) <= AXIS_EPS) & (y >= min(ay, by) - AXIS_EPS) & (y <= max(ay, by) + AXIS_EPS)
    if abs(ay - by) <= AXIS_EPS:
        return (np.abs(y - ay) <= AXIS_EPS) & (x >= min(ax, bx) - AXIS_EPS) & (x <= max(ax, bx) + AXIS_EPS)
    return np.zeros(np.shape(x), bool)


def _on_segment(a, b, p):
    if not _axis_aligned(a, b):
        return False
    if abs(a[0] - b[0]) <= AXIS_EPS:
        return abs(p[0] - a[0]) <= AXIS_EPS and min(a[1], b[1]) - AXIS_EPS <= p[1] <= max(a[1], b[1]) + AXIS_EPS
    return abs(p[1] - a[1]) <= AXIS_EPS and min(a[0], b[0]) - AXIS_EPS <= p[0] <= max(a[0], b[0]) + AXIS_EPS
