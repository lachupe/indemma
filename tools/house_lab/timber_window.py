from __future__ import annotations

import argparse
import math
import random
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.log_parts import packed

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets" / "house_parts"
NAME, INNER = "timber-window", "timber-window-inner"
INNER_HALF_WIDE, INNER_HALF_HIGH, INNER_SIDE, INNER_UNDER = 0.6, 0.625, 0.3, 0.3
ROOM_FACE = -1.0
HALF_WIDE, HALF_HIGH = 0.4, 0.425
FRAME_WIDE, CASING_WIDE = 0.09, 0.11
BACK, FRAME_FRONT, CASING_FRONT, LINTEL_FRONT, APRON_FRONT = -0.3, 0.04, 0.085, 0.075, 0.06
GLASS = -0.14
LINTEL_HIGH, SILL_HIGH, APRON_HIGH = 0.3, 0.08, 0.22
HOOD_HALF, HOOD_OUT = 0.66, 0.175
LONG = {"x": 0, "y": 1, "z": 2}


class Part:
    def __init__(self, seed: str):
        self.name = seed
        self.rng = random.Random(seed)
        self.rows: list[tuple] = []
        self.faces: list[tuple[int, int, int]] = []

    def prism(self, outline: list[tuple[float, float]], low: float, high: float, grain: str, tone: float = 1.0, fine: bool = False) -> None:
        along = LONG[grain]
        across = [axis for axis in range(3) if axis != along]
        tone *= self.rng.uniform(0.9, 1.0)
        shift = self.rng.uniform(0.0, 3.0), self.rng.uniform(0.0, 3.0)

        def spot(at: float, corner: tuple[float, float]) -> np.ndarray:
            out = np.zeros(3)
            out[along], out[across[0]], out[across[1]] = at, corner[0], corner[1]
            return out

        centre = spot((low + high) / 2, tuple(np.mean(outline, axis=0)))
        walked = 0.0
        for a, b in pairwise([*outline, outline[0]]):
            step = math.dist(a, b)
            self.face([spot(low, a), spot(high, a), spot(high, b), spot(low, b)], centre, [(low, walked), (high, walked), (high, walked + step), (low, walked + step)], shift, tone, fine)
            walked += step
        for at in (low, high):
            self.face([spot(at, corner) for corner in outline], centre, [(corner[0], corner[1]) for corner in outline], shift, tone * 0.85, fine)

    def face(self, points: list[np.ndarray], centre: np.ndarray, uvs: list[tuple[float, float]], shift: tuple[float, float], tone: float, fine: bool) -> None:
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        if np.dot(normal, points[0] - centre) < 0:
            points, uvs, normal = points[::-1], uvs[::-1], -normal
        normal = normal / np.linalg.norm(normal)
        first = len(self.rows)
        for point, uv in zip(points, uvs, strict=True):
            self.rows.append((*point, *normal, tone, tone, tone, 0.0 if fine else 1.0, uv[0] + shift[0], uv[1] + shift[1]))
        self.faces.extend((first, first + i, first + i + 1) for i in range(1, len(points) - 1))

    def glb(self) -> bytes:
        rows = np.array(self.rows, float)
        pos = rows[:, 0:3].astype("<f4")
        blocks = [("POSITION", pos, 5126, "VEC3", {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}),
                  ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}), ("COLOR_0", np.round(rows[:, 6:10] * 255).astype("u1"), 5121, "VEC4", {"normalized": True}),
                  ("TEXCOORD_0", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {}), ("", np.array(self.faces, "<u4").reshape(-1), 5125, "SCALAR", {})]
        return packed(self.name, blocks, {"name": "body", "pbrMetallicRoughness": {"baseColorFactor": [0.42, 0.32, 0.22, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}}, {})


def chamfered(left: float, right: float, back: float, front: float, cut: float) -> list[tuple[float, float]]:
    return [(left, back), (right, back), (right, front - cut), (right - cut, front), (left + cut, front), (left, front - cut)]


def window() -> Part:
    made = Part(NAME)
    wide, high = HALF_WIDE, HALF_HIGH
    sill_low = -high - SILL_HIGH
    for side in (-1.0, 1.0):
        inner = sorted((side * wide, side * (wide + FRAME_WIDE)))
        outer = sorted((side * (wide + FRAME_WIDE), side * (wide + FRAME_WIDE + CASING_WIDE)))
        made.prism(chamfered(*inner, BACK, FRAME_FRONT, 0.018), -high, high, "y", 0.82)
        made.prism(chamfered(*outer, BACK, CASING_FRONT, 0.014), sill_low, high, "y")
    half = wide + FRAME_WIDE + CASING_WIDE
    made.prism(chamfered(high, high + LINTEL_HIGH, BACK, LINTEL_FRONT, 0.022), -half, half, "x")
    top = high + LINTEL_HIGH
    made.prism([(top, -0.02), (top, HOOD_OUT), (top + 0.032, HOOD_OUT), (top + 0.095, -0.02)], -HOOD_HALF, HOOD_HALF, "x", 0.9)
    made.prism([(-high, BACK), (-high, GLASS), (-high - 0.032, 0.16), (sill_low, 0.16), (sill_low, BACK)], -0.57, 0.57, "x")
    made.prism(chamfered(sill_low - APRON_HIGH, sill_low, BACK, APRON_FRONT, 0.016), -half, half, "x", 0.9)
    made.prism(chamfered(-0.02, 0.02, GLASS - 0.03, GLASS + 0.03, 0.01), -high, high, "y", 0.85)
    for x in (-0.545, 0.545):
        made.prism([(top - 0.11, LINTEL_FRONT), (top, LINTEL_FRONT), (top, LINTEL_FRONT + 0.07)], x - 0.03, x + 0.03, "x", 0.75, fine=True)
        for y in (high + 0.08, high + 0.2):
            peg = [(x + 0.018 * math.cos(math.tau * i / 5), y + 0.018 * math.sin(math.tau * i / 5)) for i in range(5)]
            made.prism(peg, LINTEL_FRONT - 0.01, LINTEL_FRONT + 0.012, "z", 0.55, fine=True)
    return made


def inner_window() -> Part:
    made = Part(INNER)
    wide, high = INNER_HALF_WIDE, INNER_HALF_HIGH
    low, top = -high - INNER_UNDER, high + LINTEL_HIGH
    for side in (-1.0, 1.0):
        made.prism(chamfered(*sorted((side * wide, side * (wide + INNER_SIDE))), BACK, 0.1, 0.02), low, top, "y")
    made.prism(chamfered(high, top, BACK, 0.1, 0.02), -wide, wide, "x")
    made.prism(chamfered(low, -high, BACK, 0.1, 0.02), -wide, wide, "x")
    face = ROOM_FACE
    for side in (-1.0, 1.0):
        made.prism(roomward(*sorted((side * wide, side * (wide + 0.1))), face + 0.01, face - 0.035, 0.012), -high, high, "y")
    made.prism(roomward(high, high + 0.11, face + 0.01, face - 0.04, 0.012), -wide - 0.1, wide + 0.1, "x")
    made.prism(roomward(-high - 0.045, -high + 0.012, GLASS - 0.1, face - 0.07, 0.012), -wide, wide, "x")
    for side in (-1.0, 1.0):
        made.prism(roomward(-high - 0.045, -high + 0.012, face + 0.01, face - 0.07, 0.012), *sorted((side * wide, side * (wide + 0.13))), "x", fine=True)
    made.prism(roomward(-high - 0.14, -high - 0.045, face + 0.01, face - 0.025, 0.01), -wide - 0.08, wide + 0.08, "x", 0.9, fine=True)
    made.prism(chamfered(-0.02, 0.02, GLASS - 0.135, GLASS - 0.08, 0.01), -high, high, "y", 0.85)
    for x in (-wide - 0.05, wide + 0.05):
        peg = [(x + 0.016 * math.cos(math.tau * i / 5), high + 0.055 + 0.016 * math.sin(math.tau * i / 5)) for i in range(5)]
        made.prism(peg, face - 0.052, face - 0.03, "z", 0.55, fine=True)
    return made


def roomward(left: float, right: float, wall: float, front: float, cut: float) -> list[tuple[float, float]]:
    return [(left, wall), (right, wall), (right, front + cut), (right - cut, front), (left + cut, front), (left, front + cut)]


def main() -> None:
    ask = argparse.ArgumentParser(description="Model the deep timber window of the ordinary whole houses")
    ask.add_argument("--out", default=str(FOLDER))
    out = Path(ask.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for made in (window(), inner_window()):
        (out / f"{made.name}.glb").write_bytes(made.glb())


if __name__ == "__main__":
    main()
