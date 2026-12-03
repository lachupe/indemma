"""bake/folk.py people (facts.json place.people, O1, ADR 0231): one people per room, decided once by the chain, before the edge bake,
from stage 0-2 inputs only; its readers refuse a missing or stale record.

    python3 -m unittest tests/test_folk_people.py
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import folk, manifest, stale  # noqa: E402

REGIONS = {"areas": {"the Shire": {"region": "shire"}, "Bree": {"region": "bree"}},
           "regions": {"bree": {"culture": "mannish"}}}


def room(area="", server=None):
    out = {"name": "Room", "area": area, "terrain": "FIELD", "exs": {}, "at": [0, 0, 0]}
    if server:
        out["server"] = server
    return out


def reading(typ, culture, rooms, conf=0.7):
    return {"type": typ, "conf": conf, "culture": culture, "sites": [{"site": 1, "type": typ, "rooms": rooms}]}


def people(mm, docs=None, space_rooms=None):
    docs = dict({"data/overlays/regions.json": REGIONS}, **(docs or {}))
    return folk.build_people(mm, docs, space_rooms or {})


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
        self.assertEqual(folk.decide([], "shire")[0], "hobbit", "a Shire room no word names is the hobbits'")
        self.assertEqual(folk.decide([("site", "natural")], "shire")[0], "", "a natural place in the Shire has no builders")

    def test_distinct_people_keep_their_word_and_size_as_their_row(self):
        for word, sized in (("silvan", "elven"), ("rohan", "mannish"), ("beorning", "mannish")):
            self.assertEqual(folk.people_word(word), word)
            self.assertEqual(folk.size_as(word), sized)
            self.assertEqual(folk.size_of(word)["folk"], word)
            self.assertEqual(folk.size_of(word)["door_tall"], folk.size_of(sized)["door_tall"])


class Owner(unittest.TestCase):
    def test_the_room_speaks_before_its_place_and_the_region_last(self):
        mm = {1: room("Bree", "1"), 2: room("Bree", "2"), 3: room("Bree", "3")}
        docs = {"data/overlays/readings_instances.json": {"rows": {"space:inn": reading("inn", "dwarven", ["mume:1", "mume:2"])}},
                "data/overlays/readings_materials.json": {"rooms": {"mume:1": {"materials": {"culture": "elven"}}}}}
        self.assertEqual(people(mm, docs)["ids"], {"1": "elven", "2": "dwarven", "3": "mannish"})

    def test_a_camp_or_a_lair_never_names_its_rooms_builders(self):
        mm = {1: room("Bree", "1")}
        for typ in ("orc_camp", "cave", "barrow", "lair"):
            docs = {"data/overlays/readings_instances.json": {"rows": {"space:x": reading(typ, "orc", ["mume:1"])}}}
            self.assertEqual(people(mm, docs)["ids"], {"1": "mannish"}, typ)

    def test_a_reading_the_bake_would_not_take_names_no_one(self):
        mm = {1: room("", "1")}
        docs = {"data/overlays/readings_instances.json": {"rows": {"space:x": reading("house", "dwarven", ["mume:1"], conf=0.2)}}}
        self.assertEqual(people(mm, docs)["ids"], {})

    def test_the_smallest_place_speaks_where_places_nest(self):
        mm = {1: room("", "1"), 2: room("", "2")}
        hand = {"spaces": {"space:city": {"type": "city", "culture": "dunedain"}, "space:cellar": {"type": "cellar", "culture": "mannish"}}}
        got = people(mm, {"data/overlays/instances_hand.json": hand}, {"space:city": ["mume:1", "mume:2"], "space:cellar": ["mume:2"]})
        self.assertEqual(got["ids"], {"1": "dunedain", "2": "mannish"})

    def test_the_hand_site_speaks_before_the_site_reading(self):
        mm = {1: room("", "1")}
        docs = {"data/overlays/instances_hand.json": {"spaces": {"space:x": {"sites": [{"type": "house", "culture": "dwarven"}]}}},
                "data/overlays/readings_instances.json": {"rows": {"space:x": reading("house", "elven", ["mume:1"])}}}
        self.assertEqual(people(mm, docs, {"space:x": ["mume:1"]})["ids"], {"1": "dwarven"})

    def test_a_hand_site_speaks_over_its_space_never_its_readings_rooms(self):
        # the hand often overrules its space's reading (a-hollow-ridge, MAPEDIT.693: "the stored village reading of this space no longer
        # describes it"): its word goes to the space's own rooms (the found layer's), the reading keeps the rest
        mm = {1: room("", "1"), 2: room("", "2")}
        docs = {"data/overlays/instances_hand.json": {"spaces": {"space:x": {"type": "cave", "culture": "natural"}}},
                "data/overlays/readings_instances.json": {"rows": {"space:x": reading("village", "elven", ["mume:1", "mume:2"])}}}
        self.assertEqual(people(mm, docs, {"space:x": ["mume:1"]})["ids"], {"2": "elven"})

    def test_a_hand_line_no_room_takes_is_reported_never_dropped_silently(self):
        mm = {1: room("", "1")}
        docs = {"data/overlays/instances_hand.json": {"spaces": {"space:nowhere": {"type": "house", "culture": "dwarven"}}},
                "data/overlays/layout_hand.json": {"rooms": {"mume:99": {"culture": "elven"}, "mume:1": {"culture": "gnomish"}}}}
        unseated = people(mm, docs)["unseated"]
        self.assertEqual(len(unseated), 3, unseated)
        self.assertTrue(any("space:nowhere" in line for line in unseated))
        self.assertTrue(any("mume:99" in line for line in unseated))
        self.assertTrue(any("gnomish" in line for line in unseated))


class Freshness(unittest.TestCase):
    def test_the_step_runs_before_godot_and_its_record_is_a_held_input(self):
        self.assertEqual(manifest.ARGUMENT_INPUTS["people"], "read")
        self.assertEqual(stale.CODE_STAGE["people"], "facts")
        self.assertEqual(stale.stage_of("arg:people"), "read")
        for rel in folk.INPUTS:
            self.assertIn(rel, manifest.INPUTS, rel)
            self.assertEqual(stale.stage_of(rel), "read", rel)

    def test_a_reader_refuses_a_missing_or_stale_record(self):
        with tempfile.TemporaryDirectory() as tmp:
            map_path, record = os.path.join(tmp, "map.xml"), os.path.join(tmp, "people.json")
            with open(map_path, "w") as handle:
                handle.write("<map/>")
            with self.assertRaises(folk.PeopleStale):
                folk.load_record(record, map_path)
            with open(record, "w") as handle:
                json.dump({"inputs": folk.input_sums(map_path), "people": {"mume:1": "elven"}, "ids": {"1": "elven"}}, handle)
            self.assertEqual(folk.load_record(record, map_path)["people"], {"mume:1": "elven"})
            with open(map_path, "w") as handle:
                handle.write("<map moved='1'/>")
            with self.assertRaises(folk.PeopleStale):
                folk.load_record(record, map_path)


if __name__ == "__main__":
    unittest.main()
