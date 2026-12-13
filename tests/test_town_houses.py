"""No small cottages in cities (FEAT.116, ADR 0128; bake/side_pieces/town_houses.py) on synthetic maps: rules any correct map satisfies.

The contract: a city is a settlement of at least CITY_MIN street rooms joined by exits (and the rooms of its area off those streets); in a city no
builder stands a cottage: the frontage (bake/props/decide.py) stands its people's town house or nothing, a settlement's row (bake/side_pieces/side_houses.py)
is never laid there, and a people with no town house has a row in docs/model-requests.md.

    python3 -m unittest tests.test_town_houses
"""
# reads: world
import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

from bake.side_pieces import side_houses as sh  # noqa: E402
from bake.side_pieces import town_houses as th  # noqa: E402

FRONTAGE_KINDS = ("hut", "barn", "stable", "house")


def street(n, area="Bree", start=1):
    """n CITY rooms in a row, joined east-west, of `area` (room_reading's shape: int ids, `exs`)."""
    rooms = {}
    for i in range(start, start + n):
        exs = {}
        if i > start:
            exs["w"] = [i - 1]
        if i < start + n - 1:
            exs["e"] = [i + 1]
        rooms[i] = {"name": "A Street", "desc": "", "terrain": "CITY", "area": area, "exs": exs, "xf": {}}
    return rooms


def off(rooms, rid, at, area="Bree", terrain="FIELD", name="A Garden", desc=""):
    """Room `rid` north of `at`, joined both ways."""
    rooms[rid] = {"name": name, "desc": desc, "terrain": terrain, "area": area, "exs": {"s": [at]}, "xf": {}}
    rooms[at]["exs"]["n"] = [rid]
    return rooms


class Cities(unittest.TestCase):
    def test_a_settlement_of_city_min_street_rooms_is_a_city(self):
        self.assertEqual(set(th.cities(street(th.CITY_MIN))), set(range(1, th.CITY_MIN + 1)))
        self.assertEqual(th.cities(street(th.CITY_MIN - 1)), {})            # a village keeps its cottages (the user's word on villages is open)

    def test_the_citys_own_rooms_off_its_streets_are_the_citys(self):
        rooms = off(off(street(th.CITY_MIN), 500, 3), 501, 4, area="the Old East Road")
        got = th.cities(rooms)
        self.assertEqual(got.get(500), ("Bree", "bree"))
        self.assertNotIn(501, got)                                          # a room of another area beside the city is the land's

    def test_the_people_by_the_citys_area(self):
        self.assertEqual(set(th.cities(street(th.CITY_MIN, area="Rivendell")).values()), {("Rivendell", "elven")})
        self.assertEqual(set(th.cities(street(th.CITY_MIN, area="Nowhere")).values()), {("Nowhere", th.DEFAULT_PEOPLE)})

    def test_str_ids_and_mapxml_exits(self):
        rooms = {str(i): {"terrain": "CITY", "area": "Bree", "exits": [("e", [str(i + 1)], set())] if i < th.CITY_MIN else []}
                 for i in range(1, th.CITY_MIN + 1)}
        self.assertEqual(len(th.cities(rooms)), th.CITY_MIN)


class TownHouses(unittest.TestCase):
    def test_a_town_house_is_installed_and_no_cottage(self):
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        for people, house in th.TOWN_HOUSES.items():
            self.assertIn(house["piece"], pieces, people)
            self.assertFalse(th.is_cottage(pieces[house["piece"]]["path"]), people)
            self.assertFalse(th.is_cottage(house["file"]), people)

    def test_every_people_has_a_town_house_or_a_model_request(self):
        with open(os.path.join(ROOT, "docs", "model-requests.md"), encoding="utf-8") as handle:
            requests = handle.read()
        for people in set(th.CITY_PEOPLE.values()) | {th.DEFAULT_PEOPLE}:
            if th.town_house(people) is None:
                self.assertIn("`%s`" % th.MODEL_GAPS[people], requests, people)

    def test_the_frontage_looks_of_a_town_house_draw_it(self):
        with open(os.path.join(ROOT, "data", "props", "rules.json"), encoding="utf-8") as handle:
            kinds = json.load(handle)["kinds"]
        for people, house in th.TOWN_HOUSES.items():
            for kind in FRONTAGE_KINDS:
                look = kinds[kind]["appearances"].get("town_" + people)
                self.assertIsNotNone(look, "%s has no town_%s look" % (kind, people))
                self.assertEqual(look.get("piece"), house["piece"])


class InACity(unittest.TestCase):
    def setUp(self):
        from bake.props import decide as props_bake
        self.pb = props_bake
        # the made-up city's people: its own record, never the shipped data/world/people.json (bake/inputs/folk.py, place.people, O1)
        saved = props_bake.PEOPLE
        props_bake.PEOPLE = {}
        self.addCleanup(setattr, props_bake, "PEOPLE", saved)
        self.rooms = off(street(th.CITY_MIN), 500, 3, desc="Two small wooden houses stand on the eastern end.")

    def frontage(self, rooms, kind="house", rid=500):
        p = {"kind": kind, "what": "two small wooden houses", "where": "on the eastern end"}
        return self.pb.frontage(p, rooms[rid], rooms, {}, "", None, kind, "mume:1", rid)

    def test_a_city_frontage_is_its_town_house_never_a_cottage(self):
        # a people with a town house (none is installed today: Bree's waits for building:town-house-bree-frontage)
        with mock.patch.dict(th.TOWN_HOUSES, {"bree": {"piece": "a_town_house", "file": "props/x/A_Town_House", "height": 8.4}}):
            self._frontage_is_the_town_house()

    def test_bree_has_no_frontage_until_its_town_house(self):
        self.assertIn("skip", self.frontage(self.rooms))

    def _frontage_is_the_town_house(self):
        for kind in FRONTAGE_KINDS:
            got = self.frontage(self.rooms, kind)
            self.assertNotIn("skip", got, kind)
            self.assertEqual(got["look"], "town_bree", kind)
            self.assertFalse(got["several"], kind)                   # it stands alone on its side

    def test_no_frontage_in_a_city_whose_people_have_no_town_house(self):
        rooms = off(street(th.CITY_MIN, area="Fornost"), 500, 3, area="Fornost")
        self.assertIn("skip", self.frontage(rooms))

    def test_outside_a_city_the_frontage_keeps_its_look(self):
        rooms = off(street(th.CITY_MIN - 1), 500, 3)
        got = self.frontage(rooms)
        self.assertNotIn("skip", got)
        self.assertFalse(got["look"].startswith("town_"))

    def test_no_row_of_houses_in_a_city(self):
        world = {"rooms": {"t": {"terrain": "CITY", "name": "A Street", "text": "a street between houses"}}, "town_rows": {"city": {"t"}},
                 "town_edge": ({"t": "Bree"}, {})}
        self.assertEqual(sh.people_of(world, "t"), "")
        world["town_rows"]["city"] = set()
        self.assertEqual(sh.people_of(world, "t"), "mannish")


if __name__ == "__main__":
    unittest.main()
