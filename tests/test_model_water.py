# tier: python
# guards: data/props/imported_pieces.json assets/house_parts src/runtime/rooms/model_water.gd
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tests.test_roofs_seen_from_below import crossings, spots  # noqa: E402
from tools.house_lab import part_mesh  # noqa: E402


def watered() -> dict[str, dict]:
    pieces = json.loads((ROOT / "data" / "props" / "imported_pieces.json").read_text())["pieces"]
    return {name: row for name, row in pieces.items() if "water" in row}


class ModelWater(unittest.TestCase):
    def test_every_pool_lies_over_the_floor_of_its_basin_and_under_the_rim(self) -> None:
        for name, row in watered().items():
            surfaces = part_mesh.read(ROOT / row["path"].removeprefix("res://"))
            for level, radius in row["water"]["pools"]:
                beds = [any(y < level and way > 0 for y, way in crossings(surfaces, x, z)) for x, z in spots(radius * 0.98)]
                self.assertTrue(all(beds), (name, level))
                outside = [any(y > level for y, _ in crossings(surfaces, x * 1.06, z * 1.06)) for x, z in spots(radius) if x * x + z * z > (0.96 * radius) ** 2]
                self.assertTrue(outside and all(outside), (name, level))

    def test_water_falls_down_and_into_a_pool_of_the_same_model(self) -> None:
        for name, row in watered().items():
            pools = row["water"]["pools"]
            for lip, start, foot, end, strands, half in row["water"].get("falls", []):
                self.assertGreater(lip, foot, name)
                self.assertGreaterEqual(end, start, name)
                self.assertTrue(strands >= 1 and half > 0, name)
                self.assertTrue(any(level == foot and end < radius for level, radius in pools), (name, foot))


if __name__ == "__main__":
    unittest.main()
