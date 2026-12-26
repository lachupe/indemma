from __future__ import annotations

import argparse
import json
import math
import random
from collections.abc import Callable
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb
from tools.house_lab.rivendell_northern_open import MARBLE_LIT, MARBLE_MID, MARBLE_SHADE, build_marble_harp

FOLDER = ROOT / "assets" / "house_parts" / "lorien_rooms"
BARK = tuple(srgb_hex(code) for code in ("#8f9088", "#a3a49b", "#7f8078"))
LEAF = tuple(srgb_hex(code) for code in ("#b59a45", "#a08a3c", "#c4ab58", "#8d8f4a"))
BRONZE, BRONZE_DARK = srgb_hex("#94713f"), srgb_hex("#6b5030")
CORD = srgb_hex("#8a7d62")
BASE_HIGH = 0.32


def at(x: float, y: float, z: float) -> np.ndarray:
    return np.array((x, y, z), dtype=float)


def one(tone: np.ndarray) -> Callable:
    return lambda _s, _i: tone


def turned(mesh: WatertightMesh, x: float, z: float, rings, sides: int, tone: Callable) -> None:
    mesh.add_loft([[at(x + r * math.cos(math.tau * k / sides), y, z + r * math.sin(math.tau * k / sides)) for k in range(sides)] for r, y in rings], tone, closed_caps=True)


def marble_harp() -> WatertightMesh:
    return build_marble_harp(herbs=False)


def harp_statue() -> WatertightMesh:
    mesh = build_marble_harp(herbs=False)
    mesh.verts = [(x, y + BASE_HIGH, z) for x, y, z in mesh.verts]
    mesh.add_prism(regular_ring(0.0, 0.0, 0.95, 12), 0.0, BASE_HIGH / 2, MARBLE_SHADE, MARBLE_MID)
    mesh.add_prism(regular_ring(0.0, 0.0, 0.72, 12), BASE_HIGH / 2, BASE_HIGH, MARBLE_MID, MARBLE_LIT)
    return mesh


def bell(mesh: WatertightMesh, x: float, z: float, hung: float, size: float) -> None:
    drop = hung - 0.28
    mesh.add_tube([at(x, hung, z), at(x, drop, z)], [0.012, 0.012], 4, one(CORD))
    rings = [(share * size, drop - down * size) for share, down in ((0.18, 0.0), (0.46, 0.16), (0.56, 0.5), (0.64, 1.1), (0.8, 1.55), (1.0, 1.85))]
    turned(mesh, x, z, rings, 10, lambda s, _i: BRONZE_DARK if s in (0, 4) else BRONZE)
    turned(mesh, x, z, [(0.12 * size, drop - 1.75 * size), (0.2 * size, drop - 2.0 * size), (0.08 * size, drop - 2.2 * size)], 6, one(BRONZE_DARK))


def bronze_bells() -> WatertightMesh:
    mesh, rng = WatertightMesh(), random.Random("bronze-bells")
    bark = lambda s, i: BARK[(s + i) % 3]
    trunk = [at(0.0, 0.0, 0.0), at(0.05, 0.5, 0.0), at(0.12, 1.7, 0.04), at(0.04, 3.0, 0.0), at(-0.12, 4.3, -0.05), at(-0.1, 5.3, 0.0)]
    mesh.add_tube(trunk, [0.3, 0.17, 0.145, 0.125, 0.08, 0.025], 8, bark, up_hint=at(1.0, 0.0, 0.0))
    bough = [at(0.02, 2.9, 0.0), at(0.7, 3.35, 0.05), at(1.6, 3.5, 0.0), at(2.6, 3.62, -0.05)]
    mesh.add_tube(bough, [0.1, 0.08, 0.06, 0.02], 6, bark)
    others = ([at(0.0, 3.7, 0.0), at(-0.8, 4.2, 0.35), at(-1.4, 4.4, 0.6)], [at(-0.08, 4.1, 0.0), at(0.3, 4.6, -0.6), at(0.5, 4.9, -1.1)])
    for limb in others:
        mesh.add_tube(limb, [0.07, 0.045, 0.02], 5, bark)
    for x, y, size in ((0.95, 3.4, 0.17), (1.55, 3.49, 0.14), (2.1, 3.56, 0.115)):
        bell(mesh, x, 0.0, y, size)
    spots = [(-1.3, 4.35, 0.55, 8), (-0.75, 4.2, 0.3, 4), (0.45, 4.85, -1.0, 8), (0.2, 4.5, -0.5, 4), (-0.1, 5.25, 0.0, 9), (-0.12, 4.7, 0.0, 6), (2.45, 3.58, 0.0, 5), (1.5, 3.52, 0.0, 4), (0.8, 3.42, 0.0, 3)]
    for x, y, z, count in spots:
        for _ in range(count):
            here = at(x + rng.uniform(-0.38, 0.38), y + rng.uniform(0.0, 0.22), z + rng.uniform(-0.38, 0.38))
            mesh.add_tube([at(x, y - 0.04, z), here], [0.012, 0.006], 3, bark)
            mesh.add_octa_cluster(here, rng.uniform(0.22, 0.36), rng.uniform(0.1, 0.18), rng.uniform(0.2, 0.34), rng.choice(LEAF), yaw=rng.uniform(0.0, math.pi))
    return mesh


PARTS = {"marble-harp": (marble_harp, 0.45), "harp-statue": (harp_statue, 0.4), "bronze-bells": (bronze_bells, 0.7)}


def main() -> None:
    parser = argparse.ArgumentParser(description="Models the single pieces of rooms of Caras Galadhon (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, (make, rough) in PARTS.items():
        mesh = make()
        write_glb(out / f"{name}.glb", mesh, name, "indemma-lorien-rooms", roughness=rough)
        spots = np.array(mesh.verts)
        print(f"lorien_rooms: {name} {len(mesh.indices) // 3} triangles {json.dumps([np.round(spots.min(0), 3).tolist(), np.round(spots.max(0), 3).tolist()])}")


if __name__ == "__main__":
    main()
