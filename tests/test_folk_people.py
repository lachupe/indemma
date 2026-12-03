"""bake/folk.py people (facts.json place.people, O1, ADR 0231): one people per room, decided once by the chain.

    python3 -m unittest tests/test_folk_people.py
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import folk  # noqa: E402

LAYERS_EMPTY = {"layout_hand.json": {}, "readings_materials.json": {}, "readings.json": {}, "place_culture.json": {}}
REGIONS = {"areas": {"the Shire": {"region": "shire"}, "Bree": {"region": "bree"}}, "regions": {"bree": {"culture": "mannish"}}}


def room(area="", server=None):
    out = {"name": "Room", "area": area, "terrain": "FIELD", "exs": {}, "at": [0, 0, 0]}
    if server:
        out["server"] = server
    return out


def people(mm, sites=None, gathered=(), layers=None):
    got, _census, ids = folk.build_people(mm, sites or {"sites": {}}, list(gathered), layers=dict(LAYERS_EMPTY, **(layers or {})),
                                          regions_doc=REGIONS)
    return ids


class Chain(unittest.TestCase):
    def test_the_first_word_wins_and_natural_ends_the_chain(self):
        self.assertEqual(folk.decide([("hand", ""), ("room reading", "Numenorean"), ("region", "mannish")]), ("dunedain", "room reading"))
        self.assertEqual(folk.decide([("site", "natural"), ("region", "mannish")]), ("", "site"))
        self.assertEqual(folk.decide([]), ("", ""))

    def test_a_hobbit_outside_the_shire_is_mens_unless_the_hand_says(self):
        self.assertEqual(folk.decide([("site", "hobbit")], "bree")[0], "mannish")
        self.assertEqual(folk.decide([("site", "hobbit")], "shire")[0], "hobbit")
        self.assertEqual(folk.decide([("hand", "hobbit")], "bree")[0], "hobbit")
        self.assertEqual(folk.decide([("room reading", "mannish")], "shire")[0], "hobbit", "the Shire's dwellings are its own")
        self.assertEqual(folk.decide([("hand", "dwarven")], "shire")[0], "dwarven", "the hand says otherwise")

    def test_distinct_people_keep_their_word_and_size_as_their_row(self):
        for word, sized in (("silvan", "elven"), ("rohan", "mannish"), ("beorning", "mannish")):
            self.assertEqual(folk.people_word(word), word)
            self.assertEqual(folk.size_as(word), sized)
            self.assertEqual(folk.size_of(word)["folk"], word)
            self.assertEqual(folk.size_of(word)["door_tall"], folk.size_of(sized)["door_tall"])

    def test_the_room_speaks_before_its_place_and_the_region_last(self):
        mm = {1: room("Bree", "1"), 2: room("Bree", "2"), 3: room("Bree", "3")}
        sites = {"sites": {"space:inn": [{"type": "inn", "by": "reading", "culture": "dwarven", "rooms": ["mume:1", "mume:2"]}]}}
        layers = {"readings_materials.json": {"rooms": {"mume:1": {"materials": {"culture": "elven"}}}}}
        got = people(mm, sites, layers=layers)
        self.assertEqual(got, {"1": "elven", "2": "dwarven", "3": "mannish"})

    def test_a_camp_or_a_lair_never_names_its_rooms_builders(self):
        mm = {1: room("Bree", "1")}
        for typ in ("orc_camp", "cave", "barrow", "lair"):
            sites = {"sites": {"space:x": [{"type": typ, "by": "hand", "culture": "orc", "rooms": ["mume:1"]}]}}
            self.assertEqual(people(mm, sites), {"1": "mannish"}, typ)

    def test_the_smallest_place_speaks_where_places_nest(self):
        mm = {1: room("", "1"), 2: room("", "2")}
        gathered = [{"space": "space:city", "members": [1, 2]}, {"space": "space:cellar", "members": [2]}]
        sites = {"sites": {"space:city": [{"type": "city", "by": "hand", "culture": "dunedain"}],
                           "space:cellar": [{"type": "cellar", "by": "hand", "culture": "mannish"}]}}
        self.assertEqual(people(mm, sites, gathered), {"1": "dunedain", "2": "mannish"})


if __name__ == "__main__":
    unittest.main()
