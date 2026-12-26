from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402
from tools.house_lab import lorien_guard_parts, part_mesh  # noqa: E402


class LorienGuardWallsTest(unittest.TestCase):
    def test_all_five_mallorn_guard_glbs_exist_and_have_valid_bounds(self):
        folder = ROOT / "assets/house_parts/lorien"
        for name in lorien_guard_parts.PARTS:
            path = folder / f"{name}.glb"
            self.assertTrue(path.is_file(), path)
            low, high = part_mesh.bounds(part_mesh.read(path))
            self.assertGreater(high[0] - low[0], 0.5, name)
            self.assertGreater(high[1] - low[1], 4.0, name)
            self.assertGreater(high[2] - low[2], 0.5, name)

    def test_lorien_guard_kit_and_opening_are_registered(self):
        self.assertIn("lorien_guard", wall_kits.kits())
        row = wall_kits.row("lorien_guard")
        self.assertTrue(wall_kits.windowed("lorien_guard"))
        for piece in ("wall", "wall_half", "wall_detail", "gate", "corner"):
            rel = wall_kits.kit_path(row["files"][piece]).replace("res://", "")
            self.assertTrue((ROOT / rel).is_file(), rel)
        openings = json.loads((ROOT / "data/doorway_openings.json").read_text(encoding="utf-8"))["openings"]
        self.assertEqual(openings["house_parts/lorien/guard-gate"], {"depth": 0.7, "height": 3.41, "shape": "square", "width": 2.8})

    def test_peleryn_spec_and_hand_wear_override_legacy_timber(self):
        spec = json.loads((ROOT / "tools/place_by_hand/lorien_guard_walls.json").read_text(encoding="utf-8"))
        applied = json.loads((ROOT / "tools/place_by_hand/applied/lorien-guard-walls.json").read_text(encoding="utf-8"))
        self.assertEqual(len(spec["rooms"]), 6)
        self.assertEqual(len(applied), 6)
        rooms = {row["room"] for row in spec["rooms"]}
        self.assertEqual(rooms, {"map:21957", "map:21958", "map:22043", "map:22044", "map:22045", "map:22046"})
        w = World({"1": {"wall_kit": "lorien_guard", "materials": {"walls": "timber"}}, "2": {}}, terrains={"1": "CITY", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "lorien_guard")


if __name__ == "__main__":
    unittest.main()
