"""The `ring_course` a hand states on a town's space (data/overlays/layout_hand.json `spaces`): a frame's town ring laid on the
course the row gives in place of the outline round its rooms. The course is in the frame's cells, x east and y north, as the frame's
rows write them (a cell c's middle at c; the frame land's lattice and the side pass's plan lattice add 0.5 to both axes). Its parts are
chained end to start and close: `stone` runs, `palisade` runs of the wall and gate their `assembly` names (bake/inputs/gate_assembly.py),
laid on the side of the space `beyond` too, and `open` sides where the wall stands none, each with its reason quoted from the rooms; an optional `towers` list adds towers beyond those at the corners where two wall runs meet."""
from __future__ import annotations

import json
import math
import os
from itertools import pairwise

import numpy as np

from bake.shared import hand_layer_files

KINDS = ("stone", "palisade", "open")
WALL_KINDS = ("stone", "palisade")
PART_KEYS = ("kind", "points", "reason", "rise", "assembly", "beyond")
AXIS_EPS = 1e-6


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its ring_course} of the hand's layout, {} without the file or without a stated course."""
    path = os.path.join(overlays_dir, hand_layer_files.LAYERS["layout"][0])
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        spaces = json.load(handle).get("spaces") or {}
    return {str(space): entry["ring_course"] for space, entry in spaces.items()
            if isinstance(entry, dict) and isinstance(entry.get("ring_course"), dict)}


def points(part):
    return [(float(p[0]), float(p[1])) for p in part.get("points") or ()]


def parts(course):
    return list(course.get("parts") or ())


def chained(course):
    """`course`'s parts as a closed chain of points: every part's last point is the next part's first and the last returns to the first."""
    out = []
    for part in parts(course):
        pts = points(part)
        if not out:
            out = list(pts)
            continue
        out.extend(pts[1:] if _at(out[-1], pts[0]) else pts)
    if len(out) > 1 and _at(out[0], out[-1]):
        out.pop()
    return out


def outline(course):
    """The polygon of `course` in the frame's cells (layout coordinates), closing from the last point to the first."""
    return chained(course)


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


def beside(segment, rects):
    a, b = lattice(segment["a"]), lattice(segment["b"])
    axis = 0 if abs(a[0] - b[0]) <= AXIS_EPS else 1
    lo, hi = sorted((a[1 - axis], b[1 - axis]))
    return sorted(rid for rid, rect in rects.items()
                  if min(abs(rect[axis] - a[axis]), abs(rect[axis + 2] - a[axis])) <= AXIS_EPS
                  and min(rect[3 - axis], hi) - max(rect[1 - axis], lo) > AXIS_EPS)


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


def _corner_ok(a, b):
    return (abs(a[0] - b[0]) <= AXIS_EPS) != (abs(a[1] - b[1]) <= AXIS_EPS)


def fault(course):
    """Why `course` is refused ("" when sound): its parts kinds, reasons and points, axis-aligned sides, a closed chain, a stone wall."""
    if not isinstance(course, dict):
        return "ring_course is not an object"
    if any(key not in ("parts", "towers") for key in course):
        return "ring_course has a key other than parts and towers"
    raw = course.get("parts")
    if not isinstance(raw, list) or not raw:
        return "ring_course parts is not a list of parts"
    if not any(isinstance(p, dict) and p.get("kind") == "stone" for p in raw):
        return "ring_course has no stone wall part"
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
            if not isinstance(part.get("assembly"), str) or not part["assembly"]:
                return "ring_course palisade part names no assembly"
        elif "assembly" in part or "beyond" in part:
            return "ring_course %s part has an assembly or a beyond, which only a palisade has" % part["kind"]
        if "beyond" in part and not (isinstance(part["beyond"], str) and part["beyond"].startswith("space:")):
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
    for i, (kind, pts) in enumerate(made):
        nxt_kind, nxt = made[(i + 1) % len(made)]
        if not _at(pts[-1], nxt[0]):
            return "ring_course parts are not chained: %s ends at %s, %s starts at %s" % (kind, pts[-1], nxt_kind, nxt[0])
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
    """The corners of `course` where two wall runs meet, in layout coordinates, in a stable order."""
    out = []
    for part in parts(course):
        kind = str(part.get("kind") or "")
        pts = points(part)
        if kind not in WALL_KINDS:
            continue
        for pt in pts[1:-1]:
            out.append(pt)
    raw = parts(course)
    for i, part in enumerate(raw):
        nxt = raw[(i + 1) % len(raw)]
        if part.get("kind") in WALL_KINDS and nxt.get("kind") in WALL_KINDS and _at(points(part)[-1], points(nxt)[0]):
            out.append(points(part)[-1])
    return _unique(out)


def towers(course):
    """The extra towers `course` states (beyond its corners), in layout coordinates."""
    return [(float(t["at"][0]), float(t["at"][1])) for t in course.get("towers") or ()]


def tower_points(course):
    """Every tower of `course`: its wall corners and its stated extra towers, in layout coordinates."""
    return _unique(corners(course) + towers(course))


def _unique(seq):
    out = []
    for pt in seq:
        if not any(_at(pt, q) for q in out):
            out.append(pt)
    return out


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


def inside_course(course, x, y):
    return inside(chained(course), x, y)


def outward(course, a, b):
    """The unit normal of segment a->b pointing out of the course."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = (dx * dx + dy * dy) ** 0.5 or 1.0
    for n in ((dy / length, -dx / length), (-dy / length, dx / length)):
        mid = ((a[0] + b[0]) / 2.0 + n[0] * 0.25, (a[1] + b[1]) / 2.0 + n[1] * 0.25)
        if not inside(chained(course), mid[0], mid[1]):
            return n
    return (dy / length, -dx / length)
