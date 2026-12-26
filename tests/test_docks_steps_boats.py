from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.layout_py import overlay_check

ROOT = Path(__file__).resolve().parents[1]


class DocksStepsAndBoatsRuleTest(unittest.TestCase):
    def test_overlay_schema_accepts_boolean_boat_ashore_flag(self):
        self.assertEqual(overlay_check.patch_error({"boat_ashore": True, "note": "beached"}), "")
        self.assertNotEqual(overlay_check.patch_error({"boat_ashore": "yes"}), "")
        gd_schema = (ROOT / "src/shared/map/overlay_schema.gd").read_text(encoding="utf-8")
        self.assertIn('"boat_ashore": "flag"', gd_schema)

    def test_explicit_ashore_rows_have_unique_keys_and_word_evidence(self):
        raw = (ROOT / "data/overlays/readings.json").read_text(encoding="utf-8")
        rooms = json.loads(raw)["rooms"]
        for key in ("mume:2069703", "mume:14925782"):
            self.assertEqual(raw.count(f'"{key}":'), 1, key)
            row = rooms[key]
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertIs(row.get("boat_ashore"), True, key)
            self.assertIn('"', row.get("note", ""), key)

    def test_vessel_room_suppresses_second_boat_on_deck(self):
        rooms = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        row = rooms["mume:11697272"]
        self.assertIn("boat", row.get("suppress", []))
        self.assertEqual(len(row.get("hand", [])), 1)
        self.assertEqual(row["hand"][0]["pieces"], ["havens_furled_sail"])


if __name__ == "__main__":
    unittest.main()
