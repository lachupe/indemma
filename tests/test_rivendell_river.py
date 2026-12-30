import json
import os
import unittest

from bake.shared import land_samples
from bake.shared.world_io import as_folder
from tools.house_lab import rivendell_small

CELL = land_samples.CELL
EMBED = 0.2
STEP = 0.6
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

    def test_both_ends_of_the_bridge_stand_on_the_baked_land(self):
        path = os.path.join(ROOT, "data", "world")
        world = as_folder(path) if os.path.isdir(path) else None
        if world is None or not world.exists("height_fine.bin"):
            self.skipTest("no baked land")
        if abs(world.load("heights.json")["rooms"]["6969"]["floor"] - self.level["6969"]) > 0.05:
            self.skipTest("the shipped land is older than the hand's river: it waits for the next bake")
        spec, (east, north) = rivendell_small.BRIDGE, self.gem["cells"][0]
        deck = self.gem["level"] + spec["end"]
        for end, inward in ((spec["z0"], 1.0), (spec["z1"], -1.0)):
            for x in (spec["x"] - spec["half"], spec["x"] + spec["half"]):
                place = (east + (self.gem["offset"][0] + x) / CELL, north + (self.gem["offset"][1] - end - inward * EMBED) / CELL)
                land = land_samples.sample(world.fine, world.box, *place)
                self.assertGreater(land, deck - spec["end_thick"], (end, x))
                self.assertLess(land, deck + STEP, (end, x))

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
