import json
import os
import unittest

from bake.inputs.hand_readers import read_land_extras
from bake.planes import canyon_planes, planes_faces
from tools.house_lab import rivendell_small

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def overlay(name):
    with open(os.path.join(ROOT, "data", "overlays", name), encoding="utf-8") as handle:
        return json.load(handle)


class RivendellRiver(unittest.TestCase):
    """MAPEDIT.1617-1619: the miniature's bridge spans the Bruinen and lands on both banks."""

    @classmethod
    def setUpClass(cls):
        cls.gem = next(r for r in overlay("gems_hand.json")["gems"] if r["id"] == "gem.rivendell-house")
        cls.level = {r["rooms"][0]: r["height"] for r in overlay("heights_hand.json")["statements"] if r["kind"] == "at" and len(r["rooms"]) == 1}
        cls.halves = canyon_planes.bed_halves([{"rooms": {"6969": {"bed_half": 5.0}, "6945": {"bed_half": 5.0}}}], read_land_extras()["bed_half"])
        cls.half, _depth, cls.rise = canyon_planes.channel(["6969"], cls.halves, planes_faces.CANYON, None)
        cls.north = cls.gem["offset"][1] - rivendell_small.BRIDGE["z0"]
        cls.south = rivendell_small.BRIDGE["z1"] - cls.gem["offset"][1]

    def test_both_ends_are_off_the_water(self):
        self.assertGreater(self.north, self.half)
        self.assertGreater(self.south, self.half)

    def test_the_south_bank_may_reach_the_bridge_end(self):
        bank = self.level["6969"] - 0.2 + self.rise * (self.south - self.half)
        self.assertGreaterEqual(bank, self.gem["level"] + rivendell_small.BRIDGE["end"])

    def test_the_water_stands_close_under_the_house(self):
        self.assertLessEqual(self.gem["level"] - self.level["6969"], 4.0)

    def test_the_river_runs_down_and_the_falls_agree(self):
        stretch = ["7135", "6969", "6945", "6944", "6941", "6940", "6304", "6303"]
        levels = [self.level[i] for i in stretch]
        self.assertEqual(levels, sorted(levels, reverse=True))
        falls = next(r for r in overlay("landmarks_hand.json")["landmarks"] if r["id"] == "LM.rivendell-falls")["facts"]
        for fall in falls:
            if fall["foot"] in ("6969", "6945"):
                self.assertAlmostEqual(self.level[fall["top"]] - fall["drop"], self.level[fall["foot"]])


if __name__ == "__main__":
    unittest.main()
