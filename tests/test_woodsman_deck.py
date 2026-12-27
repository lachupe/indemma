# tier: fast
from __future__ import annotations

import json
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "assets" / "house_parts" / "woodsman"
CATALOGUE = json.loads((ROOT / "data" / "props" / "imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
FINISHES = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["pieces"]
HALF, INSIDE, WALKED, STEP, SLACK = 8.0, 0.04, 2.2, 0.1, 0.04


def boards(path: Path) -> list[np.ndarray]:
    out = []
    for surface in part_mesh.read(path):
        points = surface["vertices"]
        for corners in np.asarray(surface["triangles"]).reshape(-1, 3):
            face = points[corners]
            if np.all(np.abs(face[:, 1]) < 0.02):
                out.append(face[:, [0, 2]])
    return out


def floor_at(faces: np.ndarray, at: np.ndarray) -> bool:
    edges = np.roll(faces, -1, axis=1) - faces
    offs = at - faces
    turns = edges[..., 0] * offs[..., 1] - edges[..., 1] * offs[..., 0]
    return bool(np.any(np.all(turns >= -1e-7, axis=1) | np.all(turns <= 1e-7, axis=1)))


class WoodsmanDeck(unittest.TestCase):
    def outlines(self) -> list[Path]:
        found = sorted(FOLDER.glob("deck-*.glb"))
        self.assertTrue(found)
        return found

    def test_boards_reach_the_edge_where_a_way_leaves(self):
        along = np.arange(-WALKED, WALKED + STEP / 2, STEP)
        for path in self.outlines():
            faces = np.array(boards(path))
            for axis in (0, 1):
                for sign in (-1.0, 1.0):
                    for place in along:
                        spots = []
                        for off in (0.0, -SLACK, SLACK):
                            spot = np.zeros(2)
                            spot[axis] = sign * (HALF - INSIDE)
                            spot[1 - axis] = place + off
                            spots.append(spot)
                        self.assertTrue(any(floor_at(faces, spot) for spot in spots), "%s: no board at %s" % (path.name, spots[0]))

    def test_no_board_leaves_the_cell(self):
        for path in self.outlines():
            low, high = part_mesh.bounds(part_mesh.read(path))
            self.assertTrue(max(-low[0], -low[2], high[0], high[2]) <= HALF + 0.001, path.name)

    def test_each_part_of_the_set_is_whole(self):
        near = [path.stem for path in self.outlines() if not path.stem.endswith("-far")]
        parts = near + [name + "-far" for name in near] + ["rail", "rail-post"]
        listed = {row["path"] for row in CATALOGUE.values()}
        for name in parts:
            path = FOLDER / (name + ".glb")
            self.assertTrue(path.is_file(), name)
            self.assertIn("res://" + path.relative_to(ROOT).as_posix(), listed)
            self.assertIn(part_mesh.read(path)[0]["surface"].split("_")[0], FINISHES)


if __name__ == "__main__":
    unittest.main()
