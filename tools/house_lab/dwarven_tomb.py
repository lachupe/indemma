from math import cos, radians, sin
from pathlib import Path

import numpy as np

from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, srgb_hex, write_glb

OUT = ROOT / "assets/house_parts/dwarven_tomb/open-coffin.glb"
OAK = srgb_hex("806043")
EDGE = srgb_hex("aa8b64")
HEART = srgb_hex("513f32")
PLAN = np.array([[-.84, -.235], [-.50, -.405], [.84, -.245], [.84, .245], [-.50, .405], [-.84, .235]])


def coffin() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_prism(PLAN.tolist(), 0, .065, OAK, HEART)
    inner = PLAN * [.94, .875]
    for i, end in enumerate(PLAN):
        board = [PLAN[i - 1], end, inner[i], inner[i - 1]]
        for layer in range(3):
            y = .065 + .137 * layer
            wood = OAK * (.82 + .09 * ((i + layer) % 4))
            mesh.add_prism(np.asarray(board).tolist(), y, y + .137, wood, EDGE)
        mesh.add_prism((np.asarray(board) * [1.01, 1.025]).tolist(), .476, .5, HEART, EDGE)

    angle = radians(12)

    def lid(points, low, high, colour):
        plan = [(.22 + x * cos(angle) - z * sin(angle), 1.025 + x * sin(angle) + z * cos(angle)) for x, z in points]
        mesh.add_prism(plan, low, high, colour)

    lid(PLAN, 0, .06, OAK)
    for x, width in ((-.5, .37), (.59, .25)):
        lid([(x - .055, -width), (x + .055, -width), (x + .055, width), (x - .055, width)], .06, .105, HEART)
        for z in (-width * .79, width * .79):
            lid([(x - .019, z), (x, z - .019), (x + .019, z), (x, z + .019)], .105, .11, EDGE)
    for z in (-.11, .11):
        lid([(-.84, z), (.84, z), (.84, z + .006), (-.84, z + .006)], .06, .061, HEART)
    centre = (np.min(mesh.verts, axis=0) + np.max(mesh.verts, axis=0)) * [.5, 0, .5]
    mesh.verts = [tuple(v) for v in np.asarray(mesh.verts) - centre]
    return mesh


def generate(path: Path = OUT) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    write_glb(path, coffin(), "Looted wooden coffin", "indemma-dwarven-tomb", .92)


if __name__ == "__main__":
    generate()
