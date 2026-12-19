from __future__ import annotations

import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CROWNS_PATH = os.path.join(ROOT, "data", "house_kit", "bree_crowns.json")


class BreeCrownsTest(unittest.TestCase):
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
