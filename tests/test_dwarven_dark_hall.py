"""Dark Hall crossings carry their own torches and leave both aisles open."""
import json
import unittest
from pathlib import Path

from bake.layout_py.overlay_check import hand_error

DATA = Path(__file__).resolve().parents[1] / "data"


class DarkHall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms = json.loads((DATA / "overlays/readings.json").read_text())["rooms"]

    def test_pier_lines_keep_both_crossings_clear(self):
        kit = json.loads((DATA / "props/wall_kits.json").read_text())["kits"]["dwarven"]
        for key in ("mm:13166", "mm:13170"):
            self.assertIn(key, kit["fitted_rooms"]["space:a-dark-hall"])
            patch = self.rooms[key]
            self.assertEqual(hand_error(patch["hand"]), "")
            self.assertEqual(patch["ceiling_rise"], 4.0)
            self.assertNotIn("ceiling_hall", patch)
            self.assertIn("column", patch["suppress"])
            pillars = [p for p in patch["hand"] if p["prop"] == "column"]
            self.assertCountEqual([p["at"] for p in pillars], [[x, y] for x in (-4, 4) for y in (-4, 4)])
            for pillar in pillars:
                self.assertNotIn("pieces", pillar)  # Runtime fits the shaft and aligns the rib.

    def test_each_mural_wing_has_its_own_continuous_vault(self):
        for a, b in ((13167, 13171), (13168, 13169)):
            for room in (a, b):
                patch = self.rooms[f"mm:{room}"]
                self.assertEqual(patch["ceiling_hall"], f"h{a}")
                self.assertEqual(patch["ceiling_rise"], 6.0)

    def test_each_bracket_faces_the_aisle_and_seats_on_a_shaft(self):
        rules = json.loads((DATA / "props/rules.json").read_text())
        model, = rules["kinds"]["torch"]["appearances"]["dwarven"]["pieces"]
        piece = json.loads((DATA / "props/imported_pieces.json").read_text())["pieces"][model["piece"]]
        # MapProps offsets a hung model by its larger half-extent plus the wall gap.
        back = 0.05 + (max(piece["width"], piece["depth"]) - piece["depth"]) * model["height"] / piece["height"] / 2
        face = 1.1 * 0.82 / 2  # Single-cell column width and shaft fraction in DwarvenHall.
        for key in ("mm:13166", "mm:13170"):
            patch = self.rooms[key]
            self.assertIn("torch", patch["suppress"])
            lights = [p for p in patch["hand"] if p["prop"] == "torch:dwarven"]
            self.assertCountEqual([p["facing"] for p in lights], [90, 270])
            for light in lights:
                x, y = light["at"]
                self.assertEqual(light["facing"], 90 if x < 0 else 270)
                self.assertIn([4 if x > 0 else -4, y], [p["at"] for p in patch["hand"] if p["prop"] == "column"])
                contact = face - (4 - abs(x) + back)
                self.assertTrue(0 <= contact <= 0.025)
                self.assertGreater(abs(x) - back - piece["depth"], 2)
