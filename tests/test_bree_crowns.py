from __future__ import annotations

import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CROWNS_PATH = os.path.join(ROOT, "data", "house_kit", "bree_crowns.json")


class BreeCrownsTest(unittest.TestCase):
    def test_ground_walls_start_at_the_room_floor_or_on_a_base_course(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        for anchor, crown in crowns.items():
            ground = crown["miniature_ground"]
            feet = [p for p in ground if p["part"] == "plinth"]
            walls = [p for p in ground if p["part"] in ("wall", "wall_half")]
            self.assertTrue(feet and walls, anchor)
            for foot in feet:
                self.assertLess(foot["origin"][1] - foot["size"][1] / 2, 0, anchor)
                self.assertGreater(foot["origin"][1] + foot["size"][1] / 2, 0, anchor)
            for wall in walls:
                self.assertGreaterEqual(round(wall["origin"][1] - wall["size"][1] / 2, 4), 0, anchor)

    def test_playable_ground_has_one_wall_and_door_owner(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        with open(os.path.join(ROOT, "data", "house_kit", "materials.json"), encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        for crown in doc["crowns"].values():
            for rid in crown["rooms"]:
                self.assertNotIn(rid, doc.get("room_groups", {}))
                self.assertIn(doc["wall_finishes"][rid]["material"], materials)
            self.assertGreater(crown["wall_top"], 0)
            upper = [p for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
            if upper:
                self.assertAlmostEqual(min(p["origin"][1] - p["size"][1] / 2 for p in upper),
                                       crown["wall_top"], places=4)
            for piece in crown["placements"]:
                self.assertFalse(piece.get("ground"), piece["key"])
                self.assertNotIn(piece["part"], ("door_leaf", "threshold", "plinth"))

    def test_crowns_file_has_prancing_pony_and_valid_pieces(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-crowns-1")
        crowns = doc.get("crowns") or {}
        self.assertGreaterEqual(len(crowns), 40)
        self.assertIn("117079", crowns)
        self.assertGreater(len(crowns["117079"]["placements"]), 100)
        for anchor, entry in crowns.items():
            self.assertTrue(entry["placements"], f"empty crown for {anchor}")
            for p in entry["placements"]:
                self.assertIn("origin", p)
                self.assertIn("size", p)
                self.assertIn("shape", p)
                if p["shape"] == "hull":
                    self.assertIn("points", p)
                    self.assertIn("faces", p)


if __name__ == "__main__":
    unittest.main()
