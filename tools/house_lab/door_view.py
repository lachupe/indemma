"""What of a house's roof stands before a doorway, seen level from the path."""
from __future__ import annotations

import math
from typing import NamedTuple

import numpy as np

from tools.house_lab.whole_openings import SIDES

BOX = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
TRIM = ("gable_beam", "gable_post")
FRAME_OVER = 0.02


class Doorway(NamedTuple):
    key: str
    side: str
    low: float
    high: float
    opening: float
    head: float
    face: float


def turn_of(row: dict) -> np.ndarray:
    pitch, yaw, roll = (np.radians(row.get(name, 0.0)) for name in ("pitch", "yaw", "roll"))
    about_x = np.array([[1, 0, 0], [0, np.cos(pitch), -np.sin(pitch)], [0, np.sin(pitch), np.cos(pitch)]])
    about_y = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]])
    about_z = np.array([[np.cos(roll), -np.sin(roll), 0], [np.sin(roll), np.cos(roll), 0], [0, 0, 1]])
    return about_y @ about_x @ about_z


def faces_of(row: dict) -> list[np.ndarray]:
    if row["shape"] in ("hull", "prism") and "points" in row:
        points, faces = np.array(row["points"], float), row["faces"]
    else:
        half = np.array(row["size"]) / 2
        points, faces = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * half, BOX
    points = points @ turn_of(row).T + np.array(row["origin"])
    return [points[face] for face in faces]


def beyond(poly: np.ndarray, axis: int, bound: float, sign: float) -> np.ndarray:
    found = []
    for a, b in zip(poly, np.roll(poly, -1, axis=0), strict=True):
        start, end = (a[axis] - bound) * sign, (b[axis] - bound) * sign
        if start >= 0:
            found.append(a)
        if (start < 0) != (end < 0):
            found.append(a + (b - a) * start / (start - end))
    return np.array(found).reshape(-1, 3)


def doorways(rows: list[dict]) -> list[Doorway]:
    """Every doorway with its casing; the frame laid at an anchored bay stands a little over its lintel. Under a cross gable of its own only the width of the opening counts: the rakes come down beside it."""
    gabled = any(row["layer"] == "roof" and "/hood-" in row["key"] for row in rows)
    found = []
    for lintel in rows:
        if lintel["part"] not in ("door", "gate") or not lintel["key"].endswith("/lintel"):
            continue
        bay = lintel["key"].rpartition("/")[0]
        side = next(word for word in bay.split("/") if word in SIDES)
        wall = lintel["key"].partition(f"{side}/")[0] + side
        along = 0 if SIDES[side][0] == "z" else 2
        frame = [lintel, *(row for row in rows if row["key"].startswith(f"{bay}/jamb-") or (row["key"].startswith(f"{wall}/") and row["key"].endswith("-door/beam")))]
        across = [lintel] if gabled else frame
        over = FRAME_OVER if any(row["key"] == f"{bay}/anchor" for row in rows) else 0.0
        found.append(Doorway(bay, side, min(row["origin"][along] - row["size"][0] / 2 for row in across), max(row["origin"][along] + row["size"][0] / 2 for row in across),
                             round(lintel["origin"][1] - lintel["size"][1] / 2, 4), round(max(row["origin"][1] + row["size"][1] / 2 for row in frame) + over, 4), lintel["origin"][2 - along]))
    return found


def eave(rows: list[dict], door: Doorway) -> float:
    """The lowest edge of the roof out before the casing, or the sky."""
    along, sign = (0 if SIDES[door.side][0] == "z" else 2), SIDES[door.side][1]
    lowest = float("inf")
    for row in rows:
        if row["layer"] != "roof" or row["shape"] == "anchor" or row["part"] in TRIM:
            continue
        for poly in faces_of(row):
            for axis, bound, way in ((along, door.low, 1.0), (along, door.high, -1.0), (2 - along, door.face, sign)):
                poly = beyond(poly, axis, bound, way)
            if len(poly):
                lowest = min(lowest, float(poly[:, 1].min()))
    return round(lowest, 4)


def lack(rows: list[dict]) -> float:
    """By how much the whole wall plate has to rise before every casing stands clear below the eaves, in centimetres rounded up."""
    wanted = [door.head - eave(rows, door) for door in doorways(rows)]
    return max(0.0, math.ceil((max(wanted, default=0.0) - 0.0005) * 100) / 100)
