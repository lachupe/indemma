"""The elanor and niphredil clumps of Galadriel's Garden: cupped blooms, buds, stems and leaves in the muted colours of the city."""
from __future__ import annotations

import argparse
import math
import random
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, srgb_hex, write_glb

FOLDER = ROOT / "assets" / "house_parts" / "lorien_rooms"
ELANOR_HEART, ELANOR_INNER, ELANOR_TIP = srgb_hex("#8d6f2c"), srgb_hex("#b29238"), srgb_hex("#d8c374")
NIPHREDIL_INNER, NIPHREDIL_TIP, NIPHREDIL_GREEN = srgb_hex("#c3d3b0"), srgb_hex("#eceee4"), srgb_hex("#86a066")
STEM, LEAF_LOW, LEAF_HIGH, LEAF_PALE = srgb_hex("#55703c"), srgb_hex("#46622f"), srgb_hex("#6f8c49"), srgb_hex("#87995c")
UP = np.array((0.0, 1.0, 0.0))
BACK = 0.0015


def unit(way: np.ndarray) -> np.ndarray:
    return way / max(float(np.linalg.norm(way)), 1e-9)


class Bed:
    def __init__(self, name: str):
        self.rng, self.mesh = random.Random(name), WatertightMesh()

    def face(self, points, tones, out: np.ndarray) -> None:
        a, b, c = points
        flat = np.cross(b - a, c - a)
        if flat @ out < 0:
            b, c, flat, tones = c, b, -flat, (tones[0], tones[2], tones[1])
        normal = unit(unit(flat) + 0.7 * UP)
        for point, tone in zip((a, b, c), tones, strict=True):
            self.mesh.indices.append(len(self.mesh.verts))
            self.mesh.verts.append(tuple(float(v) for v in point))
            self.mesh.norms.append(tuple(float(v) for v in normal))
            self.mesh.uvs.append((0.0, 0.0))
            self.mesh.cols.append((*(float(v) for v in tone), 1.0))

    def sheet(self, points, tones, out: np.ndarray) -> None:
        self.face(points, tones, out)
        self.face([p - unit(out) * BACK for p in points], [t * 0.82 for t in tones], -out)

    def stem(self, a: np.ndarray, b: np.ndarray, wide: float, tone: np.ndarray) -> None:
        ahead = unit(b - a)
        side = unit(np.cross(ahead, (0.31, 0.12, 0.94)))
        over = np.cross(ahead, side)
        ring = [side * math.cos(math.tau * k / 3) + over * math.sin(math.tau * k / 3) for k in range(3)]
        for first, second in pairwise([*ring, ring[0]]):
            out = first + second
            low, high = (a + first * wide, a + second * wide), (b + first * wide * 0.6, b + second * wide * 0.6)
            self.face((low[0], low[1], high[1]), (tone, tone, tone), out)
            self.face((low[0], high[1], high[0]), (tone, tone, tone), out)

    def bud(self, at: np.ndarray, way: np.ndarray, long: float, wide: float, low: np.ndarray, high: np.ndarray) -> None:
        way = unit(way)
        side = unit(np.cross(way, (0.31, 0.12, 0.94)))
        over = np.cross(way, side)
        waist = [at + way * long * 0.4 + (side * math.cos(math.tau * k / 3) + over * math.sin(math.tau * k / 3)) * wide for k in range(3)]
        for first, second in pairwise([*waist, waist[0]]):
            out = (first + second) / 2 - (at + way * long * 0.4)
            self.face((at, first, second), (low, low, low), out - way)
            self.face((first, at + way * long, second), (low, high, low), out + way)

    def petals(self, heart: np.ndarray, axis: np.ndarray, count: int, long: float, wide: float, rise: float, inner: np.ndarray, tip: np.ndarray, turn: float, hung: bool = False) -> None:
        axis = unit(axis)
        first = unit(np.cross(axis, (0.31, 0.12, 0.94)))
        second = np.cross(axis, first)
        for k in range(count):
            angle = turn + math.tau * k / count
            out = first * math.cos(angle) + second * math.sin(angle)
            aside = np.cross(axis, out)
            reach = long * self.rng.uniform(0.9, 1.08)
            base = heart + out * reach * 0.12
            end = heart + out * reach * (0.62 if hung else 1.0) + axis * reach * rise
            belly = heart + out * reach * 0.62 + axis * reach * rise * (0.45 if hung else 0.72)
            left, right = belly + aside * wide, belly - aside * wide
            middle = inner * 0.5 + tip * 0.5
            face = out if hung else axis
            self.sheet((base, right, end), (inner, middle, tip), face)
            self.sheet((base, end, left), (inner, tip, middle), face)

    def leaf(self, foot: np.ndarray, turn: float, reach: float, tall: float, wide: float) -> None:
        out, aside = np.array((math.cos(turn), 0.0, math.sin(turn))), np.array((-math.sin(turn), 0.0, math.cos(turn)))
        low = LEAF_LOW * self.rng.uniform(0.85, 1.15)
        high = (LEAF_HIGH if self.rng.random() < 0.7 else LEAF_PALE) * self.rng.uniform(0.9, 1.1)
        near = foot + out * reach * 0.35 + UP * tall * 0.8
        far = foot + out * reach * 0.72 + UP * tall
        end = foot + out * reach + UP * tall * self.rng.uniform(0.55, 0.9)
        near_left, near_right = near + aside * wide + UP * wide * 0.5, near - aside * wide + UP * wide * 0.5
        far_left, far_right = far + aside * wide * 0.6 + UP * wide * 0.3, far - aside * wide * 0.6 + UP * wide * 0.3
        self.sheet((foot, near_right, near_left), (low, low, low), UP)
        self.sheet((near_left, near_right, far_right), (low, low, high), UP)
        self.sheet((near_left, far_right, far_left), (low, high, high), UP)
        self.sheet((far_left, far_right, end), (high, high, high), UP)

    def spot(self, k: int, count: int, spread: float) -> np.ndarray:
        angle = k * 2.39996 + self.rng.uniform(-0.3, 0.3)
        far = spread * math.sqrt((k + 0.5) / count) * self.rng.uniform(0.85, 1.1)
        return np.array((far * math.cos(angle), 0.0, far * math.sin(angle)))

    def elanor(self, at: np.ndarray, tall: float) -> None:
        lean = np.array((at[0], 0.0, at[2])) * 0.9 + np.array((self.rng.uniform(-0.1, 0.1), 0.0, self.rng.uniform(-0.1, 0.1)))
        head = at * 1.12 + UP * tall
        self.stem(at * 0.55, head, 0.0045, STEM)
        axis = unit(UP + lean)
        self.petals(head, axis, 6, self.rng.uniform(0.038, 0.05), 0.0115, 0.5, ELANOR_INNER, ELANOR_TIP, self.rng.uniform(0, math.tau))
        first = unit(np.cross(axis, (0.31, 0.12, 0.94)))
        second = np.cross(axis, first)
        ring = [head + (first * math.cos(math.tau * k / 3) + second * math.sin(math.tau * k / 3)) * 0.01 + axis * 0.003 for k in range(3)]
        for a, b in pairwise([*ring, ring[0]]):
            self.face((head + axis * 0.012, a, b), (ELANOR_INNER, ELANOR_HEART, ELANOR_HEART), axis)

    def niphredil(self, at: np.ndarray, tall: float) -> None:
        turn = self.rng.uniform(0, math.tau)
        nod = np.array((math.cos(turn), 0.0, math.sin(turn)))
        crest = at * 1.05 + UP * tall
        neck = crest + nod * 0.028 - UP * 0.013
        self.stem(at * 0.6, crest, 0.0038, STEM)
        self.stem(crest, neck, 0.0035, STEM)
        self.bud(neck + UP * 0.006, -UP, 0.016, 0.008, NIPHREDIL_GREEN, NIPHREDIL_GREEN)
        heart, axis = neck - UP * 0.009, unit(-UP + nod * 0.25)
        start = self.rng.uniform(0, math.tau)
        self.petals(heart, axis, 3, 0.046, 0.0135, 0.85, NIPHREDIL_INNER, NIPHREDIL_TIP, start, True)
        self.petals(heart, axis, 3, 0.033, 0.0095, 0.9, NIPHREDIL_GREEN, NIPHREDIL_TIP, start + math.pi / 3, True)

    def closed(self, at: np.ndarray, tall: float, low: np.ndarray, high: np.ndarray) -> None:
        head = at * 1.1 + UP * tall
        self.stem(at * 0.6, head, 0.0045, STEM)
        self.bud(head, UP + at, 0.034, 0.0095, low, high)


def clump(name: str, wide: float, deep: float, tall: float, elanor: int, niphredil: int, buds: int, leaves: int) -> WatertightMesh:
    bed = Bed(name)
    rng = bed.rng
    spread = min(wide, deep) / 2
    total = elanor + niphredil
    for k in range(total):
        golden = (k * elanor) // total != ((k + 1) * elanor) // total
        at = bed.spot(k, total, spread * 0.82)
        height = tall * rng.uniform(0.58, 1.0) * (1.0 - 0.18 * float(np.linalg.norm(at)) / spread)
        (bed.elanor if golden else bed.niphredil)(at, height)
    for k in range(buds):
        golden = elanor > 0 and (niphredil == 0 or k % 2 == 0)
        bed.closed(bed.spot(k * 2 + 1, buds * 2, spread * 0.85), tall * rng.uniform(0.45, 0.7), *((STEM, ELANOR_INNER) if golden else (NIPHREDIL_GREEN, NIPHREDIL_TIP)))
    for k in range(leaves):
        foot = bed.spot(k, leaves, spread * 0.55)
        turn = math.atan2(foot[2], foot[0]) + rng.uniform(-1.9, 1.9)
        bed.leaf(foot, turn, spread * rng.uniform(0.4, 0.62), tall * rng.uniform(0.28, 0.6), rng.uniform(0.017, 0.027))
    spots = np.array(bed.mesh.verts)
    low, high = spots.min(axis=0), spots.max(axis=0)
    scale = np.array((wide, tall, deep)) / (high - low)
    middle = np.array(((low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2))
    bed.mesh.verts = [tuple(float(v) for v in row) for row in (spots - middle) * scale]
    return bed.mesh


PARTS = {"flowers-elanor": (0.80, 0.76, 0.40, 11, 0, 2, 13), "flowers-niphredil": (0.60, 0.58, 0.35, 0, 8, 1, 17), "flowers-mixed": (1.22, 1.17, 0.35, 7, 5, 1, 5)}


def made(name: str) -> WatertightMesh:
    return clump(name, *PARTS[name])


def main():
    parser = argparse.ArgumentParser(description="Models the flower clumps of Galadriel's Garden (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    for name in PARTS:
        said = write_glb(out / f"{name}.glb", made(name), name, "indemma-lorien-flowers", roughness=0.85)
        print("lorien_flowers: %s %d triangles %s %s" % (name, said["triangles"], said["size"], said["sha256_16"]))


if __name__ == "__main__":
    main()
