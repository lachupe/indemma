"""What of a house's roof stands before a doorway, seen level from the path."""
from __future__ import annotations

import math
from collections.abc import Callable, Iterable
from typing import NamedTuple

import numpy as np

from tools.house_lab.whole_openings import SIDES

BOX = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
TRIM = ("gable_beam", "gable_post")
FRAME_OVER = 0.02
CUT_SHARE = 0.2
CLEAR = 0.002
LIFTS = 4
FRAME_NEAR = 0.6
THROUGH = 0.05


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


def is_casing(row: dict, side: str) -> bool:
    if row["shape"] == "anchor":
        return False
    last = row["key"].rpartition("/")[2]
    return (row["part"] in ("door", "gate") and last.startswith(("lintel", "jamb-"))) or any(f"/door/{side}/{word}/" in f"/{row['key']}" for word in ("post", "lintel"))


def cased(rows: list[dict], side: str, middle: float, wide: float, high: float, face: float) -> Doorway:
    """The doorway of a house whose frame is laid as posts and a beam or as jambs and a lintel; one without a frame is its bare opening."""
    along = 0 if SIDES[side][0] == "z" else 2
    low, far, head = middle - wide / 2, middle + wide / 2, high
    for row in rows:
        if not is_casing(row, side):
            continue
        points = np.concatenate(faces_of(row))
        if abs(points[:, 2 - along].mean() - face) <= FRAME_NEAR and points[:, along].max() >= middle - wide / 2 - FRAME_NEAR and points[:, along].min() <= middle + wide / 2 + FRAME_NEAR:
            low, far, head = min(low, float(points[:, along].min())), max(far, float(points[:, along].max())), max(head, float(points[:, 1].max()))
    return Doorway(side, side, low, far, high, round(head, 4), face - SIDES[side][1] * THROUGH)


def lowest(polys: Iterable[np.ndarray], door: Doorway) -> float:
    """The lowest edge of these faces out before the casing, or the sky."""
    along, sign = (0 if SIDES[door.side][0] == "z" else 2), SIDES[door.side][1]
    least = float("inf")
    for poly in polys:
        for axis, bound, way in ((along, door.low, 1.0), (along, door.high, -1.0), (2 - along, door.face, sign)):
            poly = beyond(poly, axis, bound, way)
        if len(poly):
            least = min(least, float(poly[:, 1].min()))
    return round(least, 4)


def eave(rows: list[dict], door: Doorway) -> float:
    """The lowest edge of the roof out before the casing, or the sky."""
    return lowest((poly for row in rows if row["layer"] == "roof" and row["shape"] != "anchor" and row["part"] not in TRIM for poly in faces_of(row)), door)


def lacking(rows: list[dict], doors: list[Doorway]) -> float:
    """By how much the eaves have to stand higher before every casing is clear below them, in whole centimetres; an eave less than CLEAR above a casing looks as if it lay on it."""
    wanted = max((round(door.head - eave(rows, door), 4) for door in doors), default=-CLEAR)
    return 0.0 if wanted <= -CLEAR else max(1, math.ceil(wanted * 100 - 0.05)) / 100


def lack(rows: list[dict]) -> float:
    return lacking(rows, doorways(rows))


def most_cut(reach: float) -> float:
    """How far an eave that stands out by `reach` may be cut back, in whole centimetres."""
    return math.floor(reach * CUT_SHARE * 100 + 1e-6) / 100


def cleared[Laid](lay: Callable[[float, float], Laid], lack_of: Callable[[Laid], float], reach: float) -> tuple[Laid, float, float]:
    """The house laid so that no eave hangs before a doorway or its casing: `lay` takes what the eaves are cut back by and what the wall plate rises by. The eaves give way first, all round and no further than it needs; the plate rises by what is still lacking."""
    made = lay(0.0, 0.0)
    lacked = lack_of(made)
    if lacked <= 0:
        return made, 0.0, 0.0
    cut, most = 0.0, most_cut(reach)
    trimmed = lay(most, 0.0) if most > 0 else made
    if lack_of(trimmed) < lacked:
        made, cut = trimmed, most
        low, high = 0, round(most * 100)
        while lack_of(made) <= 0 and high - low > 1:
            middle = (low + high) // 2
            tried = lay(middle / 100, 0.0)
            if lack_of(tried) <= 0:
                made, cut, high = tried, middle / 100, middle
            else:
                low = middle
    lift = 0.0
    for _ in range(LIFTS):
        if lack_of(made) > 0:
            lift = math.ceil((lift + lack_of(made)) * 100 - 1e-6) / 100
            made = lay(cut, lift)
    if lack_of(made) > 0:
        raise ValueError(f"an eave still hangs {lack_of(made):.2f} m into a doorway with the wall plate {lift:.2f} m higher")
    return made, cut, lift
