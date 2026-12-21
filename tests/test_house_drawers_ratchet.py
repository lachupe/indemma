import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import house_drawers  # noqa: E402

CEILING = os.path.join(ROOT, "tests", "house_drawers_ratchet.json")


class HouseDrawersRatchet(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = house_drawers.Baked()
        cls.rows = house_drawers.census(cls.world)
        with open(CEILING, encoding="utf-8") as handle:
            cls.ceiling = json.load(handle)["old"]

    def test_no_place_or_room_joins_an_old_drawer(self):
        found = house_drawers.old_totals(self.rows)
        self.assertEqual(set(found), set(self.ceiling))
        for drawer, most in self.ceiling.items():
            for count in ("places", "rooms"):
                self.assertLessEqual(found[drawer][count], most[count], "%s holds more %s: tools/house_drawers.py names them; the kit takes new houses" % (drawer, count))

    def test_every_covered_room_has_one_roof(self):
        covered = [room for row in house_drawers.roofs(self.world) for room in row["rooms"]]
        self.assertEqual(len(covered), len(set(covered)))
        self.assertEqual(set(covered), {str(room) for cluster in self.world.clusters.values() for room in cluster["rooms"]})


class HouseDrawersRules(unittest.TestCase):
    def test_a_partly_planned_building_splits_by_room(self):
        plain = {"smial": False, "house": {}}
        world = type("World", (), {"rooms": {"1": {"text": "a kitchen . "}, "2": {"text": "a hall . "}}, "words": house_drawers.Baked.words})()
        self.assertEqual(list(house_drawers.split(world, ["1", "2"], plain, "mannish", {"1"}, set())), [("kit_crown", ["1"]), ("roof_older", ["2"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), set())), [("roof_stays", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), {"1"})), [("roof_older", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], dict(plain, house={"model": "m"}), "mannish", set(), set())), [("roof_model", ["1"])])


def lower():
    with open(CEILING, encoding="utf-8") as handle:
        record = json.load(handle)
    found = house_drawers.old_totals(house_drawers.census(house_drawers.Baked()))
    risen = [(drawer, count) for drawer, now in found.items() for count, n in now.items() if n > record["old"][drawer][count]]
    if risen:
        raise SystemExit("risen, not written: %s" % risen)
    rows = ",\n".join('  "%s": %s' % (drawer, json.dumps(now)) for drawer, now in found.items())
    with open(CEILING, "w", encoding="utf-8") as handle:
        handle.write('{\n "about": %s,\n "old": {\n%s\n }\n}\n' % (json.dumps(record["about"]), rows))


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        lower()
    else:
        unittest.main()
