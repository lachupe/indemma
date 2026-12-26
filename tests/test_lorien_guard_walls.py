from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from bake.layout_py import overlay_check  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from bake.side_pieces import side_kits  # noqa: E402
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
        self.assertEqual(openings["house_parts/lorien/guard-gate"], {"depth": 0.76, "height": 3.4, "shape": "square", "width": 2.8})

    def test_guard_hand_wear_overrides_legacy_timber(self):
        w = World({"1": {"wall_kit": "lorien_guard", "materials": {"walls": "timber"}}, "2": {}}, terrains={"1": "CITY", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "lorien_guard")

    def test_lorien_crest_makes_are_registered_in_python_and_gdscript(self):
        schema_gd = (ROOT / "src/shared/map/overlay_schema.gd").read_text(encoding="utf-8")
        for make, expected_glb in (
            ("lorien_rail", "assets/house_parts/lorien/flet-rail.glb"),
            ("lorien_screen", "assets/house_parts/lorien/screen-slits.glb"),
        ):
            self.assertIn(make, overlay_check.RAIL_MAKES)
            self.assertIn('"%s"' % make, schema_gd)
            self.assertIn(make, side_kits.CRESTS)
            self.assertTrue((ROOT / expected_glb).is_file(), expected_glb)

    def test_directional_platform_openings_and_garden_isolation(self):
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertNotIn("mume:6757525", lh)
        spec = json.loads((ROOT / "tools/place_by_hand/lorien_guard_walls.json").read_text(encoding="utf-8"))
        self.assertNotIn("map:21958", [r["room"] for r in spec["rooms"]])

        p22043 = lh["mume:4910039"]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22043.items()},
                         {"south": "lorien_screen", "east": "lorien_screen", "north": "lorien_rail"})
        self.assertNotIn("west", p22043)

        p22044 = lh["mume:11674173"]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22044.items()},
                         {"south": "lorien_rail", "north": "lorien_rail"})
        self.assertNotIn("east", p22044)
        self.assertNotIn("west", p22044)

        p22045 = lh["mume:6757524"]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22045.items()},
                         {"south": "lorien_screen", "west": "lorien_screen", "north": "lorien_rail"})
        self.assertNotIn("east", p22045)

        for mk in ("mume:4910039", "mume:11674173", "mume:6757524"):
            self.assertEqual(overlay_check.patch_error({"side_kinds": lh[mk]["side_kinds"]}), "")

    def test_22046_tower_roof_crown_and_lamps_clear_down_stairs(self):
        crowns = json.loads((ROOT / "data/house_kit/roof_crowns.json").read_text(encoding="utf-8"))["crowns"]
        plan = crowns["22046"]
        self.assertEqual(plan["frame"], "space:lorien")
        self.assertEqual(plan["rooms"], ["22046"])
        self.assertEqual(plan["size"], [1, 1])
        self.assertAlmostEqual(plan["wall_top"], lorien_guard_parts.HIGH)
        self.assertGreaterEqual(len(plan["placements"]), 30)
        for placement in plan["placements"]:
            y_min = placement["origin"][1] - placement["size"][1] / 2.0
            self.assertGreaterEqual(y_min, lorien_guard_parts.HIGH - 1e-4, placement["key"])

        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        lamps = [h for h in readings["mume:2851768"].get("hand", []) if "lorien_flet_lamp" in h.get("pieces", [])]
        self.assertEqual(len(lamps), 3)
        for lamp in lamps:
            self.assertEqual(lamp["anchor"], "ceiling")
            x, y = lamp["at"]
            in_stair = 0.59 <= x <= 5.04 and 3.95 <= y <= 6.35
            self.assertFalse(in_stair, (x, y))


if __name__ == "__main__":
    unittest.main()
