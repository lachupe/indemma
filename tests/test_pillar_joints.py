import json
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import joint_caps as J
from tools.meshy_kit.drop_floaters import read_accessor, read_glb

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"


def pillar_sets():
    table = json.loads((ROOT / "data/props/wall_kits.json").read_text())
    found = set()
    for row in table.get("kits", table).values():
        if not isinstance(row, dict):
            continue
        for parts in [row.get("pillar_parts"), *row.get("pillar_parts_of", {}).values()]:
            if parts:
                found.add((parts["foot"], parts["shaft"], parts["head"]))
    return sorted(found)


def model(named):
    where = ASSETS / named.removeprefix("../") if named.startswith("../") else ASSETS / "wallkits" / named
    document, binary = read_glb(where.with_name(where.name + ".glb"))
    points, triangles, count = [], [], 0
    for mesh in document["meshes"]:
        for primitive in mesh["primitives"]:
            positions = read_accessor(document, binary, primitive["attributes"]["POSITION"]).astype(float)
            points.append(positions)
            triangles.append(read_accessor(document, binary, primitive["indices"]).reshape(-1, 3).astype(np.int64) + count)
            count += len(positions)
    return np.concatenate(points), np.concatenate(triangles)


class PillarJointTest(unittest.TestCase):
    def test_shaft_and_head_start_where_the_piece_below_ends(self):
        for names in pillar_sets():
            for named in names[1:]:
                if "dwarven" in named or not named.startswith("../house_parts/"):
                    continue
                with self.subTest(named):
                    self.assertAlmostEqual(float(model(named)[0][:, 1].min()), 0.0, delta=0.01)

    def test_no_joint_face_of_a_house_part_pillar_is_open(self):
        checked = 0
        for names in pillar_sets():
            for named in names:
                if "dwarven" in named or not named.startswith("../house_parts/"):
                    continue
                positions, triangles = model(named)
                for level, _ in J.joints_of(named, positions):
                    with self.subTest(named, level=level):
                        self.assertEqual(J.open_rim(positions, triangles, level)[0], [])
                        checked += 1
        self.assertGreater(checked, 0)


if __name__ == "__main__":
    unittest.main()
