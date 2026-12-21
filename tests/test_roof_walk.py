"""Tharbad roof prototype. Check the actual map exits including the airborne legs."""
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "data"


class RoofWalk(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.profiles = json.loads((ROOT / "house_kit/roof_walks.json").read_text())
        cls.layout = json.loads((ROOT / "overlays/layout_hand.json").read_text())["rooms"]
        source = ROOT / "map/rooms/011.txt"
        if not source.exists():
            raise unittest.SkipTest("local map export unavailable")
        cls.rooms = {int(i): (key, body) for key, i, body in re.findall(
            r"^room (\S+)\nid (\d+)\n(.*?)(?=^room |\Z)", source.read_text(), re.M | re.S)}

    def test_positions(self):
        for i, point in {11579: [214, -190, 2], 11581: [214, -189, 2], 11582: [215, -189, 2],
                         11584: [215, -190, 2], 11583: [217, -189, 2], 11586: [217, -188, 3],
                         11585: [216, -188, 3], 11587: [218, -188, 3], 11588: [217, -187, 3]}.items():
            key = self.rooms[i][0]
            self.assertIn(key, self.profiles)
            self.assertEqual(self.layout[key]["local"]["at"], point, i)

    def test_falls(self):
        for i, direction, dest in [(11581, "west", 11539), (11584, "east", 11527),
                                   (11585, "down", 11529), (11587, "down", 11846), (11588, "down", 12063)]:
            key, text = self.rooms[i]
            leg = text.split("exit " + direction + "\n")[1].split("\nexit ")[0]
            self.assertIn(f"to {dest}\n", leg)
            self.assertIn("exitflag FALL", leg)
            self.assertIn("exitflag DAMAGE", leg)
            if direction == "down":
                self.assertEqual(self.profiles[key], "air")

    def test_links(self):
        for i, side, dest in [(11584, "down", 11580), (11582, "east", 11583), (11583, "west", 11582),
                              (11583, "up", 11586), (11586, "down", 11583), (11586, "north", 11588),
                              (11586, "east", 11587), (11586, "west", 11585)]:
            self.assertIn(f"exit {side}\n  to {dest}\n", self.rooms[i][1])
