"""bake/inputs/folk.py people (facts.json place.people, O1, ADR 0231): one people per room, decided once by the chain, before the edge bake,
from stage 0-2 inputs only; its readers refuse a missing record.

    python3 -m unittest tests/test_folk_people.py
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import needs
from bake.inputs import folk
from bake import bake_inputs  # noqa: E402
from bake.room_rules.room_facts.people import KIT_CULTURES  # noqa: E402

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

    def test_a_hobbit_home_outside_the_shire_stays_the_hobbits(self):
        self.assertEqual(folk.decide([("site", "hobbit")], "bree", home=True)[0], "hobbit")
        self.assertEqual(folk.decide([("site", "mannish")], "bree", home=True)[0], "mannish")
        self.assertEqual(folk.decide([], "angmar", home=True)[0], "")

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

    def test_a_hand_culture_row_in_the_room_readings_makes_an_orc_room_and_its_furniture_orcish(self):
        mm = {1: room("Bree", "1"), 2: room("Bree", "2")}
        docs = {"data/overlays/readings.json": {"rooms": {"mume:1": {"culture": "orcish", "note": "an orc crouches here"}}}}
        made = people(mm, docs)
        self.assertEqual(made["ids"], {"1": "orc", "2": "mannish"})
        self.assertEqual(KIT_CULTURES[made["ids"]["1"]], "orcish")

    def test_a_room_or_site_named_a_hobbit_hole_is_the_hobbits_outside_the_shire(self):
        mm = {1: dict(room("Bree", "1"), name="Inside a Dim Hobbit Hole"), 2: dict(room("Bree", "2"), name="A Simple Bedroom"),
              3: dict(room("Bree", "3"), name="A Rabbit Burrow"), 4: dict(room("Bree", "4"), name="A Dark Hole"),
              5: dict(room("Bree", "5"), name="Josie's Smial")}
        home = dict(reading("house", "hobbit", ["mume:1", "mume:2"]), name="Inside a Dim Hobbit Hole")
        burrow = dict(reading("house", "hobbit", ["mume:3", "mume:4"]), name="A Rabbit Burrow")
        docs = {"data/overlays/readings_instances.json": {"rows": {"space:home": home, "space:burrow": burrow}},
                "data/overlays/readings_materials.json": {"rooms": {"mume:5": {"materials": {"culture": "hobbit"}}}}}
        self.assertEqual(people(mm, docs)["ids"], {"1": "hobbit", "2": "hobbit", "3": "mannish", "4": "mannish", "5": "hobbit"})

    def test_a_room_whose_own_words_name_its_people_speaks_before_the_site_reading(self):
        mm = {1: room("", "1"), 2: room("", "2")}
        words = {"culture": "elven", "materials": {"culture": "elven", "how": {"culture": "desc"}}}
        place = {"culture": "elven", "note": "its place reads elven"}
        docs = {"data/overlays/readings_instances.json": {"rows": {"space:x": reading("house", "mannish", ["mume:1", "mume:2"])}},
                "data/overlays/place_culture.json": {"rooms": {"mume:1": words, "mume:2": place}}}
        got = people(mm, docs)
        self.assertEqual(got["ids"], {"1": "elven", "2": "mannish"})
        self.assertEqual(got["by"], {"mume:1": "room words", "mume:2": "site"})

    def test_a_site_of_a_people_built_as_the_rooms_word_keeps_its_closer_word(self):
        mm = {1: room("", "1"), 2: room("", "2")}
        words = {"culture": "mannish", "materials": {"culture": "mannish", "how": {"culture": "desc"}}}
        docs = {"data/overlays/readings_instances.json": {"rows": {"space:x": reading("house", "beorning", ["mume:1"]), "space:y": reading("house", "elven", ["mume:2"])}},
                "data/overlays/place_culture.json": {"rooms": {"mume:1": words, "mume:2": words}}}
        self.assertEqual(people(mm, docs)["ids"], {"1": "beorning", "2": "mannish"})

    def test_a_site_of_a_people_with_sizes_of_its_own_never_silences_the_rooms_word(self):
        words = {"materials": {"culture": "mannish", "how": {"culture": "desc"}}}
        for site in ("elven", "dunedain", "dunland", "nobody-knows", ""):
            self.assertEqual(folk._own_words(words, site), "mannish", site)

    def test_the_hand_site_still_speaks_before_the_words_of_a_room(self):
        mm = {1: room("", "1")}
        words = {"culture": "elven", "materials": {"culture": "elven", "how": {"culture": "desc"}}}
        docs = {"data/overlays/instances_hand.json": {"spaces": {"space:x": {"sites": [{"type": "house", "culture": "dwarven"}]}}},
                "data/overlays/place_culture.json": {"rooms": {"mume:1": words}}}
        self.assertEqual(people(mm, docs, {"space:x": ["mume:1"]})["ids"], {"1": "dwarven"})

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

    def test_a_legend_home_with_no_people_inherits_its_front_rooms_people(self):
        mm = {1: room("Rivendell", "1"), 2: room("", "2"), 3: room("the Shire", "3"), 4: room("", "4"), 5: room("", "5")}
        regions = {"areas": {"Rivendell": {"culture": "elven"}, "the Shire": {"region": "shire"}}, "regions": {}}
        hand_spaces = {
            "space:old-hive": {"family": "legend", "front": "mume:1 south", "rooms": ["mume:2"]},
            "space:pine-grove": {"family": "legend", "front": "mume:3 east", "rooms": ["mume:4"]},
            "space:natural-home": {"family": "legend", "front": "mume:1 west", "rooms": ["mume:5"]},
        }
        docs = {
            "data/overlays/regions.json": regions,
            "data/overlays/layout_hand.json": {"spaces": hand_spaces, "rooms": {"mume:5": {"culture": "natural"}}},
        }
        got = folk.build_people(mm, docs, {})
        self.assertEqual(got["ids"], {"1": "elven", "2": "elven", "3": "hobbit", "4": "hobbit"})
        self.assertEqual(got["by"]["mume:2"], "legend front")
        self.assertEqual(got["by"]["mume:4"], "legend front")
        self.assertNotIn("5", got["ids"])

    def test_an_empty_area_component_inherits_shire_only_when_every_named_border_is_shire(self):
        mm = {
            1: dict(room("the Shire", "1"), exs={"south": [2]}),
            2: dict(room("", "2"), exs={"north": [1], "south": [3], "east": [7]}),
            3: dict(room("", "3"), exs={"north": [2]}),
            7: dict(room("", "7"), exs={"west": [2]}),
            4: dict(room("the Shire", "4"), exs={"east": [5]}),
            5: dict(room("", "5"), exs={"west": [4], "east": [6]}),
            6: dict(room("Bree", "6"), exs={"west": [5]}),
        }
        docs = {
            "data/overlays/readings_instances.json": {
                "rows": {
                    "space:church": reading("temple", "mannish", ["mume:2", "mume:3"]),
                    "space:border": reading("house", "mannish", ["mume:5"]),
                }
            },
            "data/overlays/readings_materials.json": {
                "rooms": {"mume:7": {"materials": {"culture": "elven"}}}
            },
        }
        got = people(mm, docs)
        self.assertEqual(got["ids"]["2"], "hobbit")
        self.assertEqual(got["ids"]["3"], "hobbit")
        self.assertEqual(got["ids"]["7"], "elven")
        self.assertEqual(got["ids"]["5"], "mannish")

    def test_transform_people_wakes_empty_area_room_across_one_way_link_to_named_room(self):
        from types import SimpleNamespace
        from bake.people import transform_people
        mm = {
            1: dict(room("", "1"), exs={"south": [2]}),
            2: dict(room("the Shire", "2"), exs={}),
        }
        got = SimpleNamespace(
            mm_rr=mm,
            keys={1: "mume:1", 2: "mume:2"},
            by_key={"mume:1": 1, "mume:2": 2},
            project=folk.PROJECT,
        )
        woken = transform_people.wakes([("room.rr", "mume:2")], None, got)
        self.assertIn("mume:1", woken)
        self.assertIn("mume:2", woken)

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
        self.assertEqual(bake_inputs.ARGUMENT_INPUTS["people"], "read")
        for rel in folk.INPUTS:
            self.assertIn(rel, bake_inputs.INPUTS, rel)
            self.assertIn("people", needs.readers(rel), rel)

    def test_a_reader_refuses_a_missing_record_and_the_record_carries_no_stamps(self):
        with tempfile.TemporaryDirectory() as tmp:
            record = os.path.join(tmp, "people.json")
            with self.assertRaises(folk.PeopleStale):
                folk.load_record(record)
            with open(record, "w") as handle:
                json.dump({"people": {"mume:1": "elven"}, "ids": {"1": "elven"}}, handle)
            self.assertEqual(folk.load_record(record)["people"], {"mume:1": "elven"})
        self.assertFalse(hasattr(folk, "input_sums"), "people.json's freshness is bake/needs.py's one answer (D2)")

if __name__ == "__main__":
    unittest.main()
