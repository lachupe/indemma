# tier: fast
import json
import unittest

from tools.house_lab import town, town_dump


class TownDump(unittest.TestCase):
    def test_the_dump_is_deterministic(self):
        a = json.dumps(town_dump.build_dump(), sort_keys=True)
        b = json.dumps(town_dump.build_dump(), sort_keys=True)
        self.assertEqual(a, b)

    def test_every_house_street_ring_and_prop_is_dumped(self):
        spec = town.build_town()
        doc = town_dump.build_dump(spec)
        self.assertEqual([h["key"] for h in doc["houses"]], [h.key for h in spec.houses])
        self.assertEqual([s["key"] for s in doc["streets"]], [s.key for s in spec.streets])
        self.assertEqual([r["key"] for r in doc["rings"]], [r.key for r in spec.rings])
        self.assertEqual([p["key"] for p in doc["props"]], [p.key for p in spec.props])
        self.assertEqual([lot["key"] for lot in doc["lots"]], [h.key for h in spec.houses])

    def test_every_house_carries_geometry_and_a_door_foot(self):
        for h in town_dump.build_dump()["houses"]:
            self.assertTrue(h["placements"], h["key"])
            self.assertEqual(len(h["door_foot"]), 3)
            self.assertEqual(len(h["origin"]), 3)

    def test_outer_houses_are_those_off_the_town_streets(self):
        t = town.build_town()
        streets = {s.key for s in t.streets}
        off = {h.key for h in t.houses if h.street not in streets}
        self.assertTrue(off)
        self.assertEqual({h["key"] for h in town_dump.build_dump()["houses"] if h["outer"]}, off)

    def test_lots_without_a_fixture_still_draw_their_design(self):
        lots = [h for h in town_dump.build_dump()["houses"] if not h["real"]]
        self.assertTrue(lots)
        for h in lots:
            self.assertTrue(h["placements"])


if __name__ == "__main__":
    unittest.main()
