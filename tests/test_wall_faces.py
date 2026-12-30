# reads: tree
import json
import unittest
from pathlib import Path

import numpy as np

from tools.doorway_openings import triangles

ROOT = Path(__file__).resolve().parents[1]
WALLS = ("wall", "wall_half", "wall_detail")


def house_walls():
    kits = json.loads((ROOT / "data/props/wall_kits.json").read_text())["kits"].values()
    files = {f for row in kits for part in WALLS for f in [row.get("files", {}).get(part), *row.get("variants", {}).get(part, [])] if f}
    named = {ROOT / "assets/wallkits" / (f + ".glb") for f in files if f.startswith("../house_parts/")}
    return sorted({path.resolve() for path in named | set((ROOT / "assets/house_parts/earth_walls").glob("wall*.glb"))})


def flat_share(path, way):
    corners = np.array(triangles(str(path)), float).reshape(-1, 3, 3)
    across = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    area = np.linalg.norm(across, axis=1)
    facing = across[:, 2] * way > 0.5 * area
    edge = corners[..., 2].max() if way > 0 else corners[..., 2].min()
    flat = facing & (np.abs(corners[..., 2] - edge).max(axis=1) < 0.004)
    return area[flat].sum() / max(area[facing].sum(), 1e-9)


class WallFaces(unittest.TestCase):
    def test_a_wall_never_shows_its_owner_room_a_flat_back(self):
        walls = house_walls()
        self.assertGreater(len(walls), 20)
        turned = [str(path.relative_to(ROOT)) for path in walls if flat_share(path, -1.0) > 0.6 and flat_share(path, 1.0) < 0.5]
        self.assertEqual(turned, [], "a wall's finished face is at -Z, its back on Z = 0")


if __name__ == "__main__":
    unittest.main()
