from __future__ import annotations

import math

import numpy as np

BEARINGS = 32


def radius_toward(rim, angle):
    count = len(rim)
    turns = math.fmod(angle, math.tau)
    if turns < 0.0:
        turns += math.tau
    turns /= math.tau / count
    first = int(math.floor(turns)) % count
    t = turns - math.floor(turns)
    return rim[first] + (rim[(first + 1) % count] - rim[first]) * t


HOLE_MARGIN = 0.5
STUB_RADIUS = 6.0
GRID_SIZE = 16.0


def plate_from(entry, centre):
    radii = (entry or {}).get("rim") or []
    at = (entry or {}).get("c") or []
    if len(radii) == BEARINGS and len(at) == 2:
        middle = entry.get("middle") or [centre[0], centre[1]]
        c = (np.float32(float(at[0]) - float(middle[0])) * np.float32(GRID_SIZE), np.float32(float(at[1]) - float(middle[1])) * np.float32(GRID_SIZE))
        return {"r": [float(np.float32(r)) for r in radii], "c": c}
    return {"r": [STUB_RADIUS] * BEARINGS, "c": (np.float32(0.0), np.float32(0.0))}


def angle_of(x, y):
    return float(np.float32(math.atan2(float(y), float(x))))


def opening_on(plate, outline):
    ax, ay = outline[0], outline[1]
    bx, by = outline[0] + outline[2], outline[1] + outline[3]
    half = np.float32(0.5)
    cx, cy = plate["c"]
    for px, py in ((ax, ay), (bx, ay), (bx, by), (ax, by), ((ax + bx) * half, ay), (bx, (ay + by) * half), ((ax + bx) * half, by),
                   (ax, (ay + by) * half)):
        ex, ey = px - cx, py - cy
        size = float(np.float32(math.sqrt(float(np.float32(ex * ex + ey * ey)))))
        if size + HOLE_MARGIN > radius_toward(plate["r"], angle_of(ex, ey)):
            return False
    return True
