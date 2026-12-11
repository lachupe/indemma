"""A named range's rock covers its whole mass (MAPEDIT.162/330, the user 2026-11-12: "One rock tone should cover the whole mountain"):
  - every range of data/overlays/rock_hand.json (`ranges`, read by WorldTerrain.rock_ranges()) names an area whose land states a rock
    (data/overlays/regions.json) and only summits the hand's land layer has, with its reason, author and date;
  - no hand spot of rock reaches a range's summits: a range's tone is its area's, never a circle of hand colour over part of it
    (the Blue Mountains' four bluer spots tinted only round their middles and left the west flank the valley's rock).

    python3 -m unittest tests.test_rock_ranges
"""
import json
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import hand_layers, regions  # noqa: E402

ROCK_HAND = os.path.join(ROOT, "data", "overlays", "rock_hand.json")


def load():
    with open(ROCK_HAND, encoding="utf-8") as handle:
        doc = json.load(handle)
    summits = {str(s.get("id")): s for s in hand_layers.read("land").get("summits") or [] if isinstance(s, dict)}
    return doc, summits


class Ranges(unittest.TestCase):
    def test_a_range_names_an_area_with_a_rock_and_known_summits(self):
        doc, summits = load()
        data = regions.load()
        for rng in doc.get("ranges") or []:
            self.assertTrue(all(str(rng.get(k) or "").strip() for k in ("area", "reason", "author", "made")), rng.get("area"))
            self.assertIn("rock", regions.land_of_area(rng["area"], data), "%s: its area's land names no rock" % rng["area"])
            self.assertTrue(rng.get("summits"), rng["area"])
            for sid in rng["summits"]:
                self.assertIn(sid, summits, "%s: no hand summit %s in land_hand.json" % (rng["area"], sid))

    def test_no_hand_spot_reaches_a_range(self):
        doc, summits = load()
        for rng in doc.get("ranges") or []:
            for sid in rng.get("summits") or []:
                s = summits.get(sid)
                if s is None:
                    continue
                for spot in doc.get("spots") or []:
                    gap = math.dist([float(v) for v in spot["at"]], [float(v) for v in s["at"]])
                    self.assertGreaterEqual(gap, float(s.get("radius", 1.5)) + float(spot["reach"]),
                                            "spot %s tints %s of %s: the range's own rock covers its mass" % (spot.get("id"), sid, rng["area"]))


if __name__ == "__main__":
    unittest.main()
