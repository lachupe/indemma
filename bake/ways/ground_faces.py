"""The faces of a ground way's profile (GroundWays.faces_of, face_of, climb_measure): runs of samples steeper than a face's grade,
gentle gaps of a few samples bridged, rising at least a face's least."""
from __future__ import annotations

from bake.shared.common import CLIMB_RISE_LEAST

FACE_GRADE = 1.6
FLAT = 0.3
SAMPLE = 0.5
FACE_GAP = 3


def _steep(section, i):
    return i < len(section) - 1 and abs(section[i + 1][1] - section[i][1]) / SAMPLE > FACE_GRADE


def faces_of(section):
    result = []
    start, gentle = -1, 0
    count = len(section)
    for i in range(count):
        if _steep(section, i):
            if start < 0:
                start = i
            gentle = 0
            continue
        if start < 0:
            continue
        ahead = any(_steep(section, k) for k in range(i, min(i + FACE_GAP, count - 1)))
        if ahead and i < count - 1:
            gentle += 1
            continue
        last = i - gentle
        if abs(section[last][1] - section[start][1]) >= CLIMB_RISE_LEAST:
            result.append([start, last])
        start, gentle = -1, 0
    return result


def face_of(section, any_face):
    best, best_rise = [], 0.0
    start, gentle = -1, 0
    count = len(section)
    for i in range(count):
        steep = _steep(section, i)
        if not steep and start >= 0 and i < count - 1:
            if any(_steep(section, k) for k in range(i + 1, min(i + FACE_GAP + 1, count - 1))):
                gentle += 1
                continue
        if steep:
            gentle = 0
        if steep and start < 0:
            start = i
        elif not steep and start >= 0:
            rise = abs(section[i][1] - section[start][1])
            if rise > best_rise:
                best_rise, best = rise, [start, i]
            start = -1
    if best_rise >= CLIMB_RISE_LEAST or (any_face and best):
        return best
    if any_face and count >= 2:
        return [0, count - 1]
    return []


def climb_measure(way):
    section = way.get("profile") or []
    faces = list(way.get("faces") or [])
    if not faces and len(way.get("face") or []) == 2:
        faces = [way["face"]]
    highest = steepest = 0.0
    top = max(len(section) - 1, 0)
    for face in faces:
        first = min(max(int(face[0]), 0), top)
        last = min(max(int(face[1]), first), top)
        if last <= first:
            continue
        rise = abs(section[last][1] - section[first][1])
        highest = max(highest, rise)
        steepest = max(steepest, rise / max((last - first) * SAMPLE, SAMPLE))
    if highest == 0.0:
        highest = abs(float(way.get("rise", 0.0)))
    return highest, steepest
