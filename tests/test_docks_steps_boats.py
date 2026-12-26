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

    def test_far_ways_wharf_water_side_drop_is_a_general_rule(self):
        src = (ROOT / "src/runtime/features/far_ways.gd").read_text(encoding="utf-8")
        self.assertIn('BakedRooms.flag(window.catalogue, id, "wharf")', src)
        self.assertIn('BakedRooms.record(window.catalogue, id, "waterfront").get("water_sides", [])', src)
        self.assertNotIn("119659", src)

    def test_waterfront_boat_mooring_rule_checks_clearance_and_falls_back(self):
        mp = (ROOT / "src/runtime/rooms/map_props.gd").read_text(encoding="utf-8")
        self.assertIn('kind == "boat" and not room.deck_front.is_empty()', mp)
        self.assertIn('!= "vessel"', mp)
        self.assertIn('"boat_ashore"', mp)
        self.assertIn("if slot.is_empty():", mp)
        ps = (ROOT / "src/runtime/rooms/prop_slots.gd").read_text(encoding="utf-8")
        self.assertIn("func _water_clear(", ps)
        self.assertIn("if _water_clear(candidate, spec, taken):", ps)


if __name__ == "__main__":
    unittest.main()
