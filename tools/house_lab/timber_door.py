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
NAME = "timber-door"
HALF_WIDE, HALF_HIGH = 0.55, 1.05
REVEAL_WIDE, POST_WIDE = 0.032, 0.278
BACK = -0.30
REVEAL_FRONT, POST_FRONT, BASE_FRONT, SHOULDER_FRONT, LINTEL_FRONT = 0.055, 0.105, 0.125, 0.132, 0.155
SOFFIT_HIGH, LINTEL_HIGH, LINTEL_OVER = 0.04, 0.26, 0.10
SILL_TOP, SILL_DEEP, SILL_BACK, SILL_FLAT, SILL_FRONT = 0.028, 0.11, 0.006, 0.128, 0.160
BASE_BACK = -0.28
BASE_FOOT, POST_FOOT, REVEAL_FOOT = 0.018, 0.022, 0.025
LONG = {"x": 0, "y": 1, "z": 2}


class Part:
    def __init__(self, seed: str):
        self.rng = random.Random(seed)
        self.rows: list[tuple] = []
        self.faces: list[tuple[int, int, int]] = []

    def prism(self, outline: list[tuple[float, float]], low: float, high: float, grain: str, tone: float = 1.0, fine: bool = False) -> None:
        along = LONG[grain]
        across = [axis for axis in range(3) if axis != along]
        tone *= self.rng.uniform(0.92, 1.0)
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
            self.face([spot(at, corner) for corner in outline], centre, [(corner[1] * 1.6, corner[0] * 1.6) for corner in outline], shift, tone * 0.78, fine)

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
        return packed(NAME, blocks, {"name": "body", "pbrMetallicRoughness": {"baseColorFactor": [0.42, 0.32, 0.22, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}}, {})


def chamfered(left: float, right: float, back: float, front: float, cut: float) -> list[tuple[float, float]]:
    return [(left, back), (right, back), (right, front - cut), (right - cut, front), (left + cut, front), (left, front - cut)]


def door() -> Part:
    made = Part(NAME)
    wide, high = HALF_WIDE, HALF_HIGH
    post_in = wide + REVEAL_WIDE
    outer_edge = post_in + POST_WIDE
    for side in (-1.0, 1.0):
        inner = sorted((side * wide, side * post_in))
        outer = sorted((side * post_in, side * outer_edge))
        base = sorted((side * (post_in - 0.002), side * (outer_edge + 0.015)))
        shoulder = sorted((side * (post_in - 0.002), side * (outer_edge + 0.010)))
        made.prism(chamfered(*inner, BACK, REVEAL_FRONT, 0.010), -high + REVEAL_FOOT, high, "y", 0.76)
        made.prism(chamfered(*outer, BACK, POST_FRONT, 0.008), -high + POST_FOOT, high + SOFFIT_HIGH, "y", 0.96)
        made.prism(chamfered(*base, BASE_BACK, BASE_FRONT, 0.012), -high + BASE_FOOT, -high + 0.24, "y", 0.82)
        made.prism(chamfered(*shoulder, -0.02, SHOULDER_FRONT, 0.010), high - 0.15, high + SOFFIT_HIGH + 0.002, "y", 0.88)
    made.prism(chamfered(high, high + SOFFIT_HIGH, BACK, REVEAL_FRONT, 0.010), -post_in, post_in, "x", 0.76)
    lintel_low = high + SOFFIT_HIGH
    lintel_top = lintel_low + LINTEL_HIGH
    lintel_half = outer_edge + LINTEL_OVER
    lintel_profile = [
        (lintel_low, BACK),
        (lintel_top, BACK),
        (lintel_top, LINTEL_FRONT - 0.020),
        (lintel_top - 0.016, LINTEL_FRONT),
        (lintel_low + 0.014, LINTEL_FRONT),
        (lintel_low, LINTEL_FRONT - 0.014),
    ]
    made.prism(lintel_profile, -lintel_half, lintel_half, "x", 0.94)
    sill_half = outer_edge + 0.02
    sill_profile = [
        (-high - SILL_DEEP, SILL_BACK),
        (-high + SILL_TOP, SILL_BACK),
        (-high + SILL_TOP, SILL_FLAT),
        (-high - 0.004, SILL_FRONT),
        (-high - SILL_DEEP, SILL_FRONT),
    ]
    made.prism(sill_profile, -sill_half, sill_half, "x", 0.74)
    for side in (-1.0, 1.0):
        px = side * (post_in + POST_WIDE * 0.5)
        for py in (lintel_low + 0.075, lintel_low + 0.185):
            peg = [(px + 0.017 * math.cos(math.tau * i / 5), py + 0.017 * math.sin(math.tau * i / 5)) for i in range(5)]
            made.prism(peg, LINTEL_FRONT - 0.01, LINTEL_FRONT + 0.016, "z", 0.50, fine=True)
        cleat = sorted((side * (outer_edge + 0.01), side * (outer_edge + 0.07)))
        made.prism([(lintel_low - 0.06, 0.02), (lintel_low, 0.02), (lintel_low, 0.125)], cleat[0], cleat[1], "x", 0.72, fine=True)
    return made


def main() -> None:
    ask = argparse.ArgumentParser(description="Model the reusable deep timber entrance surround for whole houses")
    ask.add_argument("--out", default=str(FOLDER))
    out = Path(ask.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    (out / f"{NAME}.glb").write_bytes(door().glb())


if __name__ == "__main__":
    main()
