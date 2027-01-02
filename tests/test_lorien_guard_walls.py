from __future__ import annotations

import json
import math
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


def _room_keys(wanted: set[str]) -> dict[str, str]:
    found: dict[str, str] = {}
    for path in sorted((ROOT / "data/map/rooms").glob("*.txt")):
        text = path.read_text(encoding="utf-8")
        for block in text.split("\nroom ")[1:]:
            lines = block.split("\n")
            if not lines:
                continue
            key = lines[0].strip()
            rid = next((row[3:].strip() for row in lines if row.startswith("id ")), "")
            if rid in wanted:
                found[rid] = key
    return found


class LorienGuardWallsTest(unittest.TestCase):
    def test_all_five_mallorn_guard_glbs_exist_and_have_valid_bounds(self):
        folder = ROOT / "assets/house_parts/lorien"
        for name in lorien_guard_parts.PARTS:
            path = folder / f"{name}.glb"
            self.assertTrue(path.is_file(), path)
            low, high = part_mesh.bounds(part_mesh.read(path))
            self.assertGreater(high[0] - low[0], 0.5, name)
            min_h = {"guard-rail": 0.95, "door-leaf": 3.3}.get(name, 4.0)
            self.assertGreater(high[1] - low[1], min_h, name)
            self.assertAlmostEqual(low[1], 0.0, places=2, msg=name)

    def test_lorien_guard_kit_opening_and_exterior_slit_frequency(self):
        self.assertIn("lorien_guard", wall_kits.kits())
        row = wall_kits.row("lorien_guard")
        self.assertTrue(wall_kits.windowed("lorien_guard"))
        for piece in ("wall", "wall_half", "wall_detail", "gate", "corner"):
            rel = wall_kits.kit_path(row["files"][piece]).replace("res://", "")
            self.assertTrue((ROOT / rel).is_file(), rel)
        openings = json.loads((ROOT / "data/doorway_openings.json").read_text(encoding="utf-8"))["openings"]
        self.assertEqual(openings["house_parts/lorien/guard-gate"], {"depth": 0.76, "height": 3.4, "shape": "square", "width": 2.8})

        side_kits.use({"edges": [], "kit_table": {"lorien_guard": {"front": row["front"], "share": row["detail_share"]}}})
        bays = [side_kits.front_module({"front": True}, {"kit": "lorien_guard"}, u, 16.0) for u in (2.0, 6.0, 10.0, 14.0)]
        self.assertEqual(bays, [side_kits.WALL, side_kits.DETAIL, side_kits.DETAIL, side_kits.WALL])
        self.assertEqual(bays.count(side_kits.DETAIL), 2)

    def test_guard_hand_wear_overrides_legacy_timber(self):
        w = World({"1": {"wall_kit": "lorien_guard", "materials": {"walls": "timber"}}, "2": {}}, terrains={"1": "CITY", "2": "CITY"})
        self.assertEqual(wear.of(w, "1", w.resolve("1"), "worked")["kit"], "lorien_guard")

    def test_lorien_crest_makes_are_valid_in_overlay_and_side_kits(self):
        for make, expected_glb in (
            ("lorien_rail", "assets/house_parts/lorien/guard-rail.glb"),
            ("lorien_screen", "assets/house_parts/lorien/screen-slits.glb"),
        ):
            self.assertIn(make, side_kits.CRESTS)
            self.assertEqual(overlay_check.patch_error({"side_kinds": {"south": {"kind": "railing", "make": make, "evidence": "test"}}}), "")
            self.assertTrue((ROOT / expected_glb).is_file(), expected_glb)
            low, high = part_mesh.bounds(part_mesh.read(ROOT / expected_glb))
            self.assertLessEqual(low[1], 0.01, make)
            self.assertGreaterEqual(high[1], 0.95, make)

    def test_directional_platform_openings_and_garden_isolation(self):
        keys = _room_keys({"21958", "22043", "22044", "22045", "22046"})
        self.assertEqual(keys["21958"], "mume:6532217")
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        self.assertFalse({"side_kinds", "wall_kit"} & set(lh.get(keys["21958"], {})))
        spec = json.loads((ROOT / "tools/place_by_hand/lorien_guard_walls.json").read_text(encoding="utf-8"))
        self.assertNotIn("map:21958", [r["room"] for r in spec["rooms"]])

        p22043 = lh[keys["22043"]]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22043.items()},
                         {"south": "lorien_screen", "east": "lorien_screen", "north": "lorien_rail"})
        self.assertNotIn("west", p22043)

        p22044 = lh[keys["22044"]]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22044.items()},
                         {"south": "lorien_rail", "north": "lorien_rail"})
        self.assertNotIn("east", p22044)
        self.assertNotIn("west", p22044)

        p22045 = lh[keys["22045"]]["side_kinds"]
        self.assertEqual({k: v["make"] for k, v in p22045.items()},
                         {"south": "lorien_screen", "west": "lorien_screen", "north": "lorien_rail"})
        self.assertNotIn("east", p22045)

        for rid in ("22043", "22044", "22045"):
            self.assertEqual(overlay_check.patch_error({"side_kinds": lh[keys[rid]]["side_kinds"]}), "")

    def test_22046_tower_roof_crown_cap_and_lit_lamps_clear_down_stairs(self):
        keys = _room_keys({"22046"})
        crowns = json.loads((ROOT / "data/house_kit/roof_crowns.json").read_text(encoding="utf-8"))["crowns"]
        plan = crowns["22046"]
        self.assertEqual(plan["frame"], "space:lorien")
        self.assertEqual(plan["rooms"], ["22046"])
        self.assertEqual(plan["size"], [1, 1])
        self.assertAlmostEqual(plan["wall_top"], lorien_guard_parts.HIGH)
        by_key = {p["key"]: p for p in plan["placements"]}
        for placement in plan["placements"]:
            y_min = placement["origin"][1] - placement["size"][1] / 2.0
            self.assertGreaterEqual(y_min, lorien_guard_parts.HIGH - 1e-4, placement["key"])

        cap = by_key["dome/cap"]
        finial = by_key["spire/finial"]
        cap_top = cap["origin"][1] + cap["size"][1] / 2.0
        cap_bot = cap["origin"][1] - cap["size"][1] / 2.0
        finial_bot = finial["origin"][1] - finial["size"][1] / 2.0
        cap_inradius = (cap["size"][0] / 2.0) * math.cos(math.pi / 8.0)
        self.assertGreater(cap_inradius, 0.7)
        self.assertLessEqual(cap_bot, 8.95)
        self.assertGreaterEqual(cap_top, finial_bot)

        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        hand = readings[keys["22046"]].get("hand", [])
        lamps = [h for h in hand if "lorien_flet_lamp" in h.get("pieces", [])]
        crystals = [h for h in hand if "lorien_flet_crystal" in h.get("pieces", [])]
        self.assertEqual(len(lamps), 3)
        self.assertEqual(len(crystals), 3)
        self.assertEqual({tuple(h["at"]) for h in lamps}, {tuple(h["at"]) for h in crystals})
        for item in lamps + crystals:
            self.assertEqual(item["anchor"], "ceiling")
            x, y = item["at"]
            in_stair = 0.59 <= x <= 5.04 and 3.95 <= y <= 6.35
            self.assertFalse(in_stair, (x, y))


if __name__ == "__main__":
    unittest.main()
