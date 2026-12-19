from __future__ import annotations

import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORNOST_PATH = os.path.join(ROOT, "data", "house_kit", "fornost_crowns.json")
THARBAD_PATH = os.path.join(ROOT, "data", "house_kit", "tharbad_crowns.json")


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

    def test_fornost_crowns_valid(self) -> None:
        doc = self._check_city(FORNOST_PATH, 20, ("3926", "3916", "3914", "3863", "3888"))
        crowns = doc["crowns"]
        self.assertEqual(crowns["3926"]["rooms"], ["3926", "102616"])
        self.assertEqual(crowns["3916"]["rooms"], ["3916", "3917", "95679"])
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

    def test_tharbad_crowns_valid(self) -> None:
        doc = self._check_city(THARBAD_PATH, 12, ("11560", "11532", "11537", "11493"))
        crowns = doc["crowns"]
        self.assertEqual(crowns["11560"]["rooms"], ["11560", "11561"])
        self.assertEqual(crowns["11532"]["rooms"], ["11532", "11533"])
        has_parapet = any(
            p.get("part") == "roof_parapet"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        has_shingle = any(
            p.get("material") == "shingle"
            for entry in crowns.values()
            for p in entry["placements"]
        )
        self.assertFalse(has_parapet)
        self.assertTrue(has_shingle)


if __name__ == "__main__":
    unittest.main()
