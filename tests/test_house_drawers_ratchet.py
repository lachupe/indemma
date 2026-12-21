import json
import math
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

    def test_the_old_share_of_each_family_only_falls(self):
        found = house_drawers.shares(self.rows)
        self.assertEqual(set(found), set(self.ceiling))
        for family, most in self.ceiling.items():
            for part, share in found[family].items():
                self.assertLessEqual(share, most[part], "%s, %s: tools/house_drawers.py names the places; the kit takes new houses" % (family, part))

    def test_what_stays_says_why(self):
        for each in self.rows:
            stays = house_drawers.DRAWERS[each["drawer"]][0] == house_drawers.STAYS
            self.assertEqual(bool(each["reason"]), stays, each["place"])

    def test_every_drawn_room_has_one_roof(self):
        covered = [room for row in house_drawers.roofs(self.world) for room in row["rooms"]]
        self.assertEqual(len(covered), len(set(covered)))
        self.assertEqual(set(covered), {str(room) for cluster in self.world.clusters.values() if house_drawers.drawn(cluster) for room in cluster["rooms"]})


class HouseDrawersRules(unittest.TestCase):
    def test_a_partly_planned_building_splits_by_room(self):
        plain = {"smial": False, "house": {}}
        world = type("World", (), {"rooms": {"1": {"text": "a kitchen . "}, "2": {"text": "a hall . "}}, "words": house_drawers.Baked.words})()
        self.assertEqual(list(house_drawers.split(world, ["1", "2"], plain, "mannish", {"1"}, set())), [("kit_crown", ["1"]), ("roof_older", ["2"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), set())), [("roof_stays", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), {"1"})), [("roof_older", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], dict(plain, house={"model": "m"}), "mannish", set(), set())), [("roof_model", ["1"])])

    def test_a_covered_cluster_draws_only_by_its_model(self):
        plain = {"cells": [1, 2], "capped": [True, True], "roof": {"house": {}}}
        self.assertFalse(house_drawers.drawn(plain))
        self.assertTrue(house_drawers.drawn(dict(plain, capped=[True, False])))
        self.assertTrue(house_drawers.drawn(dict(plain, roof={"house": {"model": "m"}})))

    def test_a_new_house_or_a_rename_does_not_move_the_ratchet(self):
        rows = [{"drawer": "kit_crown"}] * 100 + [{"drawer": "roof_older"}] * 800 + [{"drawer": "roof_stays"}] * 100
        ceiling = {part: held(share) for part, share in house_drawers.shares(rows)["roofs"].items()}
        for changed in (rows + [{"drawer": "roof_older"}], rows[:-1] + [{"drawer": "roof_older"}]):
            found = house_drawers.shares(changed)["roofs"]
            self.assertTrue(all(found[part] <= most for part, most in ceiling.items()))
        renamed = house_drawers.shares(rows[:-101] + [{"drawer": "roof_stays"}] * 101)["roofs"]
        self.assertEqual(renamed["old_and_stays"], house_drawers.shares(rows)["roofs"]["old_and_stays"])


def held(share):
    return math.ceil(share + 0.5)


def lower():
    with open(CEILING, encoding="utf-8") as handle:
        record = json.load(handle)
    found = {family: {part: held(share) for part, share in parts.items()} for family, parts in
             house_drawers.shares(house_drawers.census(house_drawers.Baked())).items()}
    for family, parts in found.items():
        for part, share in parts.items():
            if share > record["old"][family][part]:
                raise SystemExit("risen, not written: %s, %s" % (family, part))
    rows = ",\n".join('  "%s": %s' % (family, json.dumps(now)) for family, now in found.items())
    with open(CEILING, "w", encoding="utf-8") as handle:
        handle.write('{\n "about": %s,\n "old": {\n%s\n }\n}\n' % (json.dumps(record["about"]), rows))


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        lower()
    else:
        unittest.main()
