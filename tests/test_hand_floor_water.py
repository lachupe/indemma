# reads: world
import json
import math
import os
import unittest

from bake.land.water_rules import BANK_DROP_MOST
from bake.shared import world_io

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
HAND = os.path.join(ROOT, "data", "overlays", "heights_hand.json")
BESIDE_CELLS = 1.3


class NoStatedFloorUnderItsWater(unittest.TestCase):
    def test_every_at_floor(self):
        world = world_io.WorldFolder(WORLD)
        water = world.load("water.json")
        plates = world.load("surface.json")["plates"]
        levels = {reach["id"]: reach["level"] for reach in water["reaches"]}
        wet = [(room, plates[room]["c"], levels[reach]) for room, reach in water["rooms"].items()
               if reach and plates.get(room, {}).get("c")]
        with open(HAND, encoding="utf-8") as file:
            statements = json.load(file)["statements"]
        under = []
        for statement in (s for s in statements if s["kind"] == "at"):
            for room in (str(r) for r in statement["rooms"]):
                at = plates.get(room, {}).get("c")
                if at is None or water["rooms"].get(room):
                    continue
                under += ["%s holds %s at %.3f, %s beside it stands at %.3f" % (statement["id"], room, statement["height"], beside, level)
                          for beside, cell, level in wet
                          if math.dist(at, cell) <= BESIDE_CELLS and level - statement["height"] > BANK_DROP_MOST]
        self.assertEqual(under, [])


if __name__ == "__main__":
    unittest.main()
