from __future__ import annotations

import argparse
import math
import random
from collections.abc import Callable
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, srgb_hex, write_glb

OUT_DIR = ROOT / "assets" / "house_parts" / "mine"
GENERATOR = "tools/house_lab/mine_things.py"
TIMBER = tuple(srgb_hex(tone) for tone in ("#6e5237", "#78593b", "#644a31", "#705338"))
BEAM, POST, END = srgb_hex("#5c442d"), srgb_hex("#543e2a"), srgb_hex("#8a6c4a")
IRON, IRON_WORN, HEMP = srgb_hex("#45464a"), srgb_hex("#6a6b6e"), srgb_hex("#a48c62")
HOLE = (0.90, 0.80)
FENCE = (1.95, 2.05, 1.55)
OPEN = 1.20
FENCE_TALL, POST_HALF = 1.12, 0.085
DECK_HALF, DECK_THICK, DECK_BACK = 1.08, 0.05, 2.55
SLOT, HUNG = 0.60, 0.8
ROPE_AT = (0.77, -0.28)
SHEAVE_HIGH, BEAM_HIGH = 2.52, 2.40


def log(mesh: WatertightMesh, start: tuple[float, float, float], end: tuple[float, float, float], half: float, tone: np.ndarray, sides: int = 6) -> None:
    mesh.add_tube([np.array(start), np.array(end)], [half, half * 0.94], sides, lambda _ring, k: tone * (0.92 + 0.08 * (k % 2)))


def turned(mesh: WatertightMesh, middle: tuple[float, float, float], axis: str, outline: list[tuple[float, float]], sides: int, tone: Callable[[int, int], np.ndarray]) -> None:
    def place(radius: float, turn: float, at: float) -> np.ndarray:
        u, v = radius * math.cos(turn), radius * math.sin(turn)
        point = np.array([at, v, u]) if axis == "x" else np.array([u, at, v])
        return np.array(middle) + point

    mesh.add_loft([[place(r, math.tau * k / sides, at) for k in range(sides)] for r, at in outline], tone)


def bucket(mesh: WatertightMesh, foot: tuple[float, float, float], lot: random.Random, size: float = 1.0, axis: str = "y") -> None:
    shade = lot.uniform(0.85, 1.15)
    outline = [(0.125, 0.0), (0.142, 0.10), (0.150, 0.10), (0.153, 0.13), (0.145, 0.13), (0.170, 0.31), (0.182, 0.31), (0.182, 0.34), (0.162, 0.34), (0.118, 0.02)]
    turned(mesh, foot, axis, [(radius * size, at * size) for radius, at in outline], 14, lambda ring, _k: IRON_WORN * shade if ring in (1, 2, 5, 6, 7) else IRON * shade * (0.55 if ring >= 8 else 1.0))


def bail(mesh: WatertightMesh, foot: tuple[float, float, float], tall: float, size: float) -> None:
    x, y, z = foot
    points = [np.array([x + 0.178 * size * math.cos(math.pi * k / 10), y + 0.315 * size + tall * math.sin(math.pi * k / 10), z]) for k in range(11)]
    mesh.add_tube(points, [0.009] * 11, 5, lambda _ring, _k: IRON)


def shaft_fence() -> WatertightMesh:
    mesh, lot = WatertightMesh(), random.Random("shaft fence")
    side, front, back = FENCE
    runs = [[(-OPEN, -front), (-side, -front)], [(-side, -front), (-side, -0.25), (-side, back)], [(-side, back), (0.0, back), (side, back)],
            [(side, back), (side, -0.25), (side, -front)], [(side, -front), (OPEN, -front)]]
    for x, z in sorted({spot for run in runs for spot in run}):
        tall = FENCE_TALL + lot.uniform(-0.03, 0.05)
        half = POST_HALF * lot.uniform(0.95, 1.1)
        mesh.add_box(x - half, 0.0, z - half, x + half, tall, z + half, POST * lot.uniform(0.9, 1.1), END)
        mesh.add_box(x - half - 0.012, tall - 0.20, z - half - 0.012, x + half + 0.012, tall - 0.15, z + half + 0.012, IRON)
    for run in runs:
        for (ax, az), (bx, bz) in pairwise(run):
            for high in (0.30, 0.62, 0.94):
                one, two = high + lot.uniform(-0.025, 0.025), high + lot.uniform(-0.025, 0.025)
                log(mesh, (ax, one, az), (bx, two, bz), lot.uniform(0.047, 0.057), TIMBER[lot.randrange(4)])
    return mesh


def boards(mesh: WatertightMesh, spans: list[tuple[float, float, float, float]], lot: random.Random) -> None:
    for x0, x1, z0, z1 in spans:
        mesh.add_box(x0, 0.0, z0, x1, DECK_THICK - lot.uniform(0.0, 0.008), z1, TIMBER[lot.randrange(4)] * lot.uniform(0.88, 1.1))


def hoist_platform() -> WatertightMesh:
    mesh, lot = WatertightMesh(), random.Random("hoist")
    count, rim = 9, -HOLE[1]
    wide = 2 * DECK_HALF / count
    spans = []
    for k in range(count):
        x0, x1 = -DECK_HALF + k * wide + 0.006, -DECK_HALF + (k + 1) * wide - 0.006
        reach = -0.12 if x1 <= -SLOT else rim + 0.10
        spans.append((x0, x1, -DECK_BACK + lot.uniform(-0.04, 0.04), reach + lot.uniform(-0.03, 0.03)))
    boards(mesh, spans, lot)
    at = rim - 0.22
    for x in (-DECK_HALF - 0.11, DECK_HALF + 0.11):
        mesh.add_box(x - 0.10, 0.0, at - 0.10, x + 0.10, BEAM_HIGH, at + 0.10, POST, END)
        log(mesh, (x, 0.05, at - 1.15), (x, 1.55, at - 0.04), 0.06, BEAM)
        mesh.add_box(x - 0.13, 0.0, at - 1.30, x + 0.13, 0.12, at + 0.16, BEAM * 0.9)
    mesh.add_box(-DECK_HALF - 0.36, BEAM_HIGH - 0.10, at - 0.09, DECK_HALF + 0.36, BEAM_HIGH + 0.08, at + 0.09, BEAM)
    x, z = ROPE_AT
    for off in (-0.10, 0.10):
        mesh.add_box(x + off - 0.045, BEAM_HIGH + 0.08, at - 0.75, x + off + 0.045, BEAM_HIGH + 0.20, z + 0.22, BEAM * 1.06, None, None)
    turned(mesh, (x, SHEAVE_HIGH + 0.02, z - 0.13), "x", [(0.13, -0.045), (0.13, -0.03), (0.10, -0.015), (0.10, 0.015), (0.13, 0.03), (0.13, 0.045)], 14, lambda _ring, _k: IRON)
    mesh.add_tube([np.array([x - 0.14, SHEAVE_HIGH + 0.02, z - 0.13]), np.array([x + 0.14, SHEAVE_HIGH + 0.02, z - 0.13])], [0.02, 0.02], 6, lambda _ring, _k: IRON_WORN)
    drum_x, drum_y, drum_z = 1.50, 0.62, -1.42
    for px in (drum_x - 0.24, drum_x + 0.24):
        mesh.add_box(px - 0.045, 0.0, drum_z - 0.09, px + 0.045, drum_y + 0.14, drum_z + 0.09, POST, END)
        mesh.add_box(px - 0.055, 0.0, drum_z - 0.34, px + 0.055, 0.09, drum_z + 0.34, BEAM)
    turned(mesh, (drum_x, drum_y, drum_z), "x", [(0.10, -0.20), (0.10, 0.20)], 12, lambda _ring, _k: BEAM)
    for k in range(7):
        mesh.add_tube([np.array([drum_x - 0.165 + 0.055 * k + 0.02 * math.sin(math.tau * j / 14), drum_y + 0.122 * math.sin(math.tau * j / 14), drum_z + 0.122 * math.cos(math.tau * j / 14)]) for j in range(15)],
                      [0.024] * 15, 5, lambda ring, _k: HEMP * (0.9 + 0.1 * (ring % 2)))
    turned(mesh, (drum_x - 0.24, drum_y, drum_z), "x", [(0.018, -0.10), (0.018, 0.58)], 6, lambda _ring, _k: IRON)
    log(mesh, (drum_x + 0.32, drum_y, drum_z), (drum_x + 0.32, drum_y + 0.27, drum_z - 0.08), 0.017, IRON)
    sheave = np.array([x, SHEAVE_HIGH + 0.02, z - 0.13])
    lead = [np.array([drum_x - 0.12, drum_y + 0.12, drum_z]), sheave + np.array([0.0, 0.06, -0.10])]
    over = [sheave + np.array([0.0, 0.118 * math.sin(a), -0.118 * math.cos(a)]) for a in (0.9, 1.4, 1.9, 2.5, math.pi)]
    fall = [np.array([x, 0.95, z - 0.012])]
    rope = [*lead, *over, *fall]
    mesh.add_tube(rope, [0.018] * len(rope), 6, lambda ring, _k: HEMP * (0.9 + 0.1 * (ring % 2)))
    foot = (x, 0.36, z - 0.012)
    bucket(mesh, foot, lot, HUNG)
    bail(mesh, foot, 0.33, HUNG)
    for k in range(4):
        ring = 0.20 - 0.012 * k
        mesh.add_tube([np.array([-0.80 + ring * math.cos(math.tau * j / 16), DECK_THICK + 0.022 + 0.036 * k, -2.18 + ring * math.sin(math.tau * j / 16)]) for j in range(17)],
                      [0.021] * 17, 5, lambda ring_, _k: HEMP * (0.86 + 0.1 * (ring_ % 2)))
    return mesh


def ore_buckets() -> WatertightMesh:
    mesh, lot = WatertightMesh(), random.Random("buckets")
    for x, z, count in ((-0.62, 0.12, 5), (-0.20, 0.16, 6), (0.22, 0.10, 4), (-0.42, -0.26, 3), (0.02, -0.24, 2)):
        for k in range(count):
            bucket(mesh, (x + lot.uniform(-0.008, 0.008), 0.095 * k, z + lot.uniform(-0.008, 0.008)), lot)
    bucket(mesh, (0.50, 0.183, -0.22), lot, axis="x")
    return mesh


SPECS: tuple[tuple[str, str, Callable[[], WatertightMesh]], ...] = (
    ("mine_shaft_fence", "shaft-fence.glb", shaft_fence),
    ("mine_hoist_platform", "hoist-platform.glb", hoist_platform),
    ("mine_ore_buckets", "ore-buckets.glb", ore_buckets),
)


def generate(out_dir: Path = OUT_DIR) -> list[dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    return [write_glb(out_dir / file, build(), key, GENERATOR, roughness=0.62 if "bucket" in key else 0.9) | {"key": key, "file": file} for key, file, build in SPECS]


def main() -> None:
    parser = argparse.ArgumentParser(description="What the words of the mines' entrance name and no pack has")
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    for row in generate(parser.parse_args().out):
        print(row["key"], row["triangles"], [round(v, 4) for v in row["size"]])


if __name__ == "__main__":
    main()
