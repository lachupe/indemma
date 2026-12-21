from __future__ import annotations

import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORNOST_PATH = os.path.join(ROOT, "data", "house_kit", "fornost_crowns.json")


class CityCrownsTest(unittest.TestCase):
    def _check_city(self, path: str, min_buildings: int, expected_anchors: tuple[str, ...]) -> dict:
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-crowns-1")
        crowns = doc.get("crowns") or {}
        room_groups = doc.get("room_groups") or {}
        self.assertGreaterEqual(len(crowns), min_buildings)
        for anchor in expected_anchors:
            self.assertIn(anchor, crowns)
        for anchor, entry in crowns.items():
            placements = entry.get("placements") or []
            self.assertTrue(placements, f"empty crown for {anchor}")
            plinths = [p for p in placements if p.get("part") == "plinth"]
            glass = [p for p in placements if p.get("part") == "blind_glass"]
            self.assertGreater(len(plinths), 0, f"missing plinths for {anchor}")
            self.assertGreater(len(glass), 0, f"missing blind_glass for {anchor}")
            for rid in entry.get("rooms") or []:
                self.assertIn(rid, room_groups)
            for p in placements:
                self.assertIn("origin", p)
                self.assertIn("size", p)
                self.assertIn("shape", p)
                if p["shape"] == "hull":
                    self.assertIn("points", p)
                    self.assertIn("faces", p)
        return doc

    def test_ring_houses_are_sealed_and_use_the_city_plan(self) -> None:
        from bake.side_pieces import city_ring
        from tools.house_lab import city_crowns
        with open(os.path.join(ROOT, "data", "house_kit", "ring_houses.json"), encoding="utf-8") as handle:
            designs = json.load(handle)
        self.assertEqual(designs, city_crowns.ring_houses())
        for entries in city_ring.RING_HOUSES.values():
            for _, _, _, design in entries:
                house = designs[design]
                self.assertFalse(house["rooms"])
                parts = {p["part"] for p in house["placements"]}
                self.assertTrue({"roof_plane", "base_course", "blind_glass"} <= parts)
                self.assertFalse(any("door" in part for part in parts))

    def test_sealed_storeys_meet_across_the_whole_footprint(self) -> None:
        from tools.house_lab import city_crowns
        for levels in (1, 2, 3):
            fixture, origin = city_crowns._build_fixture("sample", "Sample", [(0, 0)], levels, "x", "gable",
                                                         "shingle", 39, door_side="", old=True)
            cover = city_crowns._extract_crown(fixture, origin, [])
            floors = [p for p in cover["placements"] if p["part"] == "ceiling"]
            self.assertEqual(len(floors), levels - 1)
            for i, floor in enumerate(sorted(floors, key=lambda p: p["origin"][1])):
                x, y, z = floor["origin"]
                w, h, d = floor["size"]
                self.assertEqual((x, z), (0, 0))
                self.assertEqual((w, d), fixture.size)
                self.assertAlmostEqual(y - h / 2, float((i - 1) * city_crowns.P.LEVEL + city_crowns.P.STOREY))
                self.assertAlmostEqual(y + h / 2, float(i * city_crowns.P.LEVEL))

    def test_requested_street_plots_have_sealed_fronts(self) -> None:
        from tools.house_lab import city_crowns
        with open(os.path.join(ROOT, "data", "house_kit", "street_plots.json"), encoding="utf-8") as handle:
            plots = json.load(handle)
        designs = city_crowns.ring_houses()
        for key in ("mume:12905908", "mume:3061762", "mume:7826068"):
            self.assertEqual(plots[key]["side"], "north")
            house = designs[plots[key]["design"]]
            self.assertFalse(house["rooms"])
            parts = {p["part"] for p in house["placements"]}
            self.assertTrue({"roof_plane", "base_course", "blind_glass"} <= parts)
            self.assertFalse(any("door" in part for part in parts))

    def test_fornost_crowns_valid(self) -> None:
        doc = self._check_city(FORNOST_PATH, 13, ("3914", "3888", "3858", "3929"))
        crowns = doc["crowns"]
        self.assertNotIn("3926", crowns)
        self.assertNotIn("3916", crowns)
        has_parapet = any(
            p.get("part") == "roof_parapet"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        has_thatch = any(
            p.get("material") == "thatch"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        self.assertTrue(has_parapet)
        self.assertTrue(has_thatch)


if __name__ == "__main__":
    unittest.main()
