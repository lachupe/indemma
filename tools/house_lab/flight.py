from __future__ import annotations

import json
import math
import re
from itertools import pairwise
from pathlib import Path

from tools.house_lab import hull as H

ROOT = Path(__file__).resolve().parents[2]
TABLE_PATH = ROOT / "data" / "house_kit" / "dwarven_stairs.json"


def table() -> dict:
    return json.loads(TABLE_PATH.read_text(encoding="utf-8"))


def width_of(words: str, side: float, spec: dict) -> float:
    said = [spec["words"][word] for word in re.findall(r"[a-z]+", words.lower()) if word in spec["words"]]
    wide = spec["widths"][said[0] if said else "ordinary"]
    return min(wide, side) if wide else side


def shares(length: float, unit: float) -> list[tuple[float, float]]:
    count = max(1, math.ceil(length / (unit * 1.1) - 1e-9))
    return [(-length / 2 + (i + 0.5) * length / count, length / count) for i in range(count)]


def bonded(length: float, unit: float, course: int) -> list[tuple[float, float]]:
    whole = shares(length, unit)
    if course % 2 == 0 or len(whole) < 2:
        return whole
    size = whole[0][1]
    edges = [-length / 2] + [at for at, _ in whole] + [length / 2]
    return [((a + b) / 2, b - a) for a, b in pairwise(edges) if b - a > size / 4]


def _steps(rise: float, spec: dict) -> int:
    return max(1, round(rise / spec["step"]["rise"]))


def _most(run: float, spec: dict) -> int:
    return max(1, math.floor(run / spec["step"]["tread"] + 1e-9))


def flights(rise: float, run: float, spec: dict) -> tuple[int, list[int]]:
    steps, most = _steps(rise, spec), _most(run, spec)
    if steps <= most:
        return steps, [steps]
    first = min(math.ceil(steps / 2), most)
    if steps - first > most:
        raise ValueError(f"{rise} m needs {steps} steps, two flights of {run} m hold {2 * most}")
    return steps, [first, steps - first]


def rows(rise: float, width: float, run: float, spec: dict, open_sides: tuple[int, ...] = (-1, 1), broken: tuple[int, ...] = ()) -> list[dict]:
    tread, unit = spec["step"]["tread"], spec["step"]["unit"]
    count, legs = flights(rise, run if _steps(rise, spec) <= _most(run, spec) else run - width, spec)
    high = rise / count
    out: list[dict] = []

    def put(part: str, at: tuple, size: tuple, yaw: float, roll: float = 0.0) -> None:
        out.append({"part": part, "file": spec["parts"][part], "origin": [round(v, 4) for v in at], "size": [round(v, 4) for v in size],
                    "yaw": yaw, "roll": round(roll, 3)})

    def mass(poly: list, plane: tuple) -> None:
        points, faces = H.column(poly, (0.0, 0.0, 0.0), [plane])
        out.append({"part": "mass", "points": [[round(v, 4) for v in p] for p in points], "faces": faces})

    done, x, z, way = 0, 0.0, 0.0, 1
    for leg, steps in enumerate(legs):
        base = done * high
        for i in range(steps):
            for along, wide in bonded(width, unit, done + i):
                at = (x + along, base + (i + 1) * high, z + way * (i + 0.5) * tread)
                put("broken" if done + i in broken and abs(along) < unit else "step", at, (wide, high, tread), 180.0 if way > 0 else 0.0)
        ends, slope = sorted((z, z + way * steps * tread)), way * high / tread
        mass(H.rect(x - width / 2, x + width / 2, *ends), (base - slope * z - 0.6 * high, 0.0, slope))
        length, angle = math.hypot(steps * tread, steps * high), math.degrees(math.atan2(high, tread))
        for side in open_sides:
            edge = x + side * (width / 2 + spec["cheek"]["wide"] / 2)
            for along, long in shares(length, spec["cheek"]["unit"]):
                share = along / length + 0.5
                put("cheek", (edge, base + share * steps * high + spec["cheek"]["over"], z + way * share * steps * tread), (long, 0.68, spec["cheek"]["wide"]),
                    -90.0 if way > 0 else 90.0, angle)
            put("newel", (edge, base, z - way * 0.2), (0.5, 1.16, 0.5), 0.0)
        done += steps
        z += way * steps * tread
        if leg + 1 < len(legs):
            deep, wide = width, 2 * width + (spec["cheek"]["wide"] if open_sides else 0.0)
            shift = (wide - width) / 2
            mass(H.rect(x + shift - wide / 2, x + shift + wide / 2, *sorted((z, z + way * deep))), (done * high - spec["landing"]["thick"] + 0.01, 0.0, 0.0))
            for ax, sx in shares(wide, spec["landing"]["unit"]):
                for az, sz in shares(deep, spec["landing"]["unit"]):
                    put("landing", (x + shift + ax, done * high, z + way * (deep / 2 + az)), (sx, spec["landing"]["thick"], sz), 0.0)
            x, way = x + wide - width, -way
    return out
