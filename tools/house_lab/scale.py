from __future__ import annotations

import json
import math
from dataclasses import dataclass
from pathlib import Path

DIAL = Path(__file__).resolve().parents[2] / "data" / "render" / "distance_dial.json"


@dataclass(frozen=True)
class Dial:
    on: bool
    distance: tuple[float, float]
    zoom: tuple[float, float]
    structure_far: float


def dial() -> Dial:
    data = json.loads(DIAL.read_text(encoding="utf-8"))
    classes = data.get("classes", {})
    numbers = classes.get("structure", {})
    follows = numbers.get("follows", "")
    if follows:
        numbers = classes.get(follows, {})
    return Dial(bool(data.get("on", True)), tuple(data.get("distance", [16.0, 96.0])), tuple(data.get("zoom", [40.0, 300.0])),
                float(numbers.get("size_far", 1.0)))


def structure_at(d: Dial, t: float) -> float:
    if not d.on or t <= 0.0:
        return 1.0
    far = min(max(d.structure_far, 0.0), 1.0)
    return min(max(1.0 + (far - 1.0) * min(max(t, 0.0), 1.0), far), 1.0)


def zoom_of(d: Dial, size: float, first_person: bool) -> float:
    if first_person:
        return 0.0
    a, b = d.zoom
    return min(max(math.log(max(size, 0.001) / a) / math.log(b / a), 0.0), 1.0)


def t_of(d: Dial, away: float) -> float:
    a, b = d.distance
    return min(max((away - a) / max(b - a, 0.001), 0.0), 1.0)


def structure_t(d: Dial, near: tuple[list[float], list[float]], focus: list[float], zoom: float) -> float:
    lo, hi = near
    nx = min(max(focus[0], lo[0]), hi[0])
    nz = min(max(focus[2], lo[2]), hi[2])
    return max(t_of(d, math.hypot(nx - focus[0], nz - focus[2])), zoom)


Matrix = tuple[tuple[float, ...], ...]


def stood(yaw_deg: float, at: list[float]) -> Matrix:
    a = math.radians(yaw_deg)
    c, s = math.cos(a), math.sin(a)
    return ((c, 0.0, s, at[0]), (0.0, 1.0, 0.0, at[1]), (-s, 0.0, c, at[2]))


def apply(m: Matrix, p: list[float]) -> list[float]:
    return [m[i][0] * p[0] + m[i][1] * p[1] + m[i][2] * p[2] + m[i][3] for i in range(3)]


def sized(near: Matrix, foot: list[float], factor: float) -> Matrix:
    out = []
    for i in range(3):
        row = [near[i][j] * factor for j in range(3)]
        shift = [foot[j] - foot[j] * factor for j in range(3)]
        row.append(near[i][0] * shift[0] + near[i][1] * shift[1] + near[i][2] * shift[2] + near[i][3])
        out.append(tuple(row))
    return tuple(out)


def door_foot(doc: dict) -> list[float]:
    feet = [d["foot"] for d in doc["doors"] if d.get("exterior")]
    return feet[0] if feet else next(m["at"] for m in doc["markers"] if m["key"] == "pivot")


def near_box(doc: dict) -> tuple[list[float], list[float]]:
    lo, hi = [math.inf] * 3, [-math.inf] * 3
    for p in doc["placements"]:
        if p["role"] in ("anchor", "clear", "reserve"):
            continue
        r = max(p["size"]) / 2
        for i in range(3):
            lo[i] = min(lo[i], p["origin"][i] - r)
            hi[i] = max(hi[i], p["origin"][i] + r)
    return lo, hi
