"""The near rule of a building front's model (FIX.797 slice 2, ADR 0215 section 1, bake/planes/building_size.py): rules any model satisfies, on
made-up bounds and the shipped catalogue; no room lists, no recorded sizes."""
from __future__ import annotations

import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import building_size as bs  # noqa: E402
from bake.inputs import folk  # noqa: E402

MADE = [(1.0, 1.0, 1.0), (10.4, 11.1, 8.7), (7.2, 5.52, 5.64), (0.5, 2.0, 0.4), (12.8, 4.4, 6.1), (30.0, 8.0, 2.0)]


class Near(unittest.TestCase):
    def test_uniform_and_within_the_plot_the_storeys_and_the_door(self):
        for made in MADE:
            for door in (None, 1.0, 2.5):
                for storeys in (1, 2, 3):
                    for word in ("", "hobbit", "elven", "troll"):
                        for plot in (bs.PLOT, (8.0, 16.0), (16.0, 6.0)):
                            w, d, h = bs.near_size(made, door, storeys, word, plot)
                            s = w / made[0]
                            self.assertAlmostEqual(d / made[2], s, delta=0.01 / min(made[2], 1.0) + 0.01, msg="never stretched")
                            self.assertAlmostEqual(h / made[1], s, delta=0.01 / min(made[1], 1.0) + 0.01)
                            self.assertLessEqual(w, bs.NEAR_SHARE * plot[0] + 0.01, "0.8 of the plot along")
                            self.assertLessEqual(d, bs.NEAR_SHARE * plot[1] + 0.01, "0.8 of the plot beyond")
                            size = folk.size_of(word)
                            self.assertLessEqual(h, min(bs.TALLEST, storeys * size["storey"] + size["rise"]) + 0.01, "its storeys' height")
                            if door:
                                self.assertLessEqual(door * s, size["door_tall"][1] + 0.01, "no door taller than its folk's")

    def test_a_folk_sizes_the_same_model_differently(self):
        made, door = (7.2, 5.5, 5.6), 2.3
        self.assertLess(bs.near_size(made, door, 1, "hobbit")[0], bs.near_size(made, door, 1, "")[0])
        self.assertLess(bs.near_size(made, door, 1, "")[0], bs.near_size(made, door, 1, "troll")[0])

    def test_storeys_by_how_tall_the_model_stands_over_its_door(self):
        self.assertEqual(bs.storeys_over_door(5.5, 2.3), 1)
        self.assertEqual(bs.storeys_over_door(11.1, 3.0), 2)
        self.assertEqual(bs.storeys_over_door(12.0, 1.8), 3)
        self.assertEqual(bs.storeys_over_door(12.0, None), 1, "no door: one storey, never taller than today")

    def test_the_plot_is_the_door_rooms_side(self):
        plates = {"1": {"part": [8.0, 12.0]}}
        self.assertEqual(bs.plot_of({"room": "1", "side": "n"}, plates), (8.0, bs.PLOT[1]))
        self.assertEqual(bs.plot_of({"room": "1", "side": "e"}, plates), (12.0, bs.PLOT[1]))
        self.assertEqual(bs.plot_of({"room": "2", "side": "e"}, plates), bs.PLOT)

    def test_every_catalogued_house_reads(self):
        # every house piece of the catalogue has the facts the rule needs; a measured file at another size keeps its door's share
        for name, rec in bs._records().items():
            if "/meshy-houses/" not in str(rec.get("path", "")):
                continue
            facts = bs.facts_of(name)
            self.assertTrue(facts, name)
            big = tuple(v * 2.0 for v in facts["made"])
            self.assertEqual(bs.near_of(facts, "", bs.PLOT, big), bs.near_of(facts, "", bs.PLOT), "%s: a file made twice as large is drawn the same" % name)
            self.assertTrue(not facts["folk"] or folk.folk_of(facts["folk"]), "%s: its folk is a row of the table" % name)


if __name__ == "__main__":
    unittest.main()
