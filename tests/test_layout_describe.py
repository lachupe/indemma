import unittest

from bake.layout import layout_spaces, space_describe
from bake.layout.map_state import MapState
from bake.tools.room_facts_fixture import catalogue_of

SETTINGS = {"space_cut": 3, "give_way": 0.8, "model_cells": 2, "storey_levels": 8, "detached_rooms": 6, "raised_reach": 3}


def room(at, exits=None, name="Room", terrain="INDOORS", align=""):
    fields = {"terrain": [terrain]}
    if align:
        fields["align"] = [align]
    return {"name": name, "map_position_enu": list(at), "fields": fields,
            "exits": {d: {"outgoing": [t], "flags": []} for d, t in (exits or {}).items()}}


def described(rooms, members, front_terrain="FIELD", **entry):
    rooms = dict(rooms)
    first = members[0]
    rooms["out"] = room((-1, 0, 0), {"east": first}, name="Outside", terrain=front_terrain)
    rooms[first]["exits"]["west"] = {"outgoing": ["out"], "flags": []}
    state = MapState(catalogue_of({"rooms": rooms}), None, dict(SETTINGS))
    layout_spaces.apply_spaces(state, {"space:a": dict({"rooms": members, "front": "out east"}, **entry)}, {})
    record = state.spaces["space:a"]
    space_describe.describe(state, record)
    return record


def line(n, name="Hall", terrain="INDOORS"):
    rooms = {}
    for i in range(n):
        exits = {}
        if i > 0:
            exits["west"] = str(i - 1)
        if i < n - 1:
            exits["east"] = str(i + 1)
        rooms[str(i)] = room((i, 0, 0), exits, name=name, terrain=terrain)
    return rooms, [str(i) for i in range(n)]


class IconGuess(unittest.TestCase):
    def test_three_narrow_storeys_are_a_tower(self):
        rooms = {"0": room((0, 0, 0), {"up": "1"}), "1": room((0, 0, 1), {"down": "0", "up": "2"}), "2": room((0, 0, 2), {"down": "1"})}
        self.assertEqual(described(rooms, ["0", "1", "2"])["icon"], "tower")

    def test_rooms_mostly_underground_are_a_cave(self):
        rooms, members = line(3, terrain="TUNNEL")
        self.assertEqual(described(rooms, members)["icon"], "cave")

    def test_twelve_rooms_on_one_level_are_a_gate_and_fewer_a_house(self):
        self.assertEqual(described(*line(12))["icon"], "gate")
        self.assertEqual(described(*line(3))["icon"], "house")

    def test_a_village_name_names_a_house_over(self):
        rooms, members = line(2, name="The Village Square")
        self.assertEqual(described(rooms, members)["icon"], "village")


class HandAndFamily(unittest.TestCase):
    def test_the_hand_icon_and_a_settlement_family_come_first(self):
        rooms, members = line(2)
        self.assertEqual(described(rooms, members, icon="tower")["icon_by"], "hand")
        self.assertEqual(described(*line(2), family="town")["icon"], "town")


class Forest(unittest.TestCase):
    def test_a_way_in_from_the_wood_is_a_thicket_over_the_rooms_guess(self):
        rooms, members = line(2, name="Among the Trees", terrain="FOREST")
        record = described(rooms, members, front_terrain="FOREST")
        self.assertEqual((record["icon"], record["icon_rooms"], record["variant"]), ("thicket", "house", "thicket"))

    def test_built_words_keep_the_house(self):
        rooms, members = line(2, name="The Old Fort", terrain="FOREST")
        self.assertEqual(described(rooms, members, front_terrain="FOREST")["icon"], "house")


class Legend(unittest.TestCase):
    def test_a_legend_home_shows_its_door_and_a_garden_looks_like_one(self):
        rooms, members = line(2, name="A Quiet Garden")
        record = described(rooms, members, display="legendhome")
        space_describe.legend_placed(record)
        space_describe.take_kind(record, record["display"])
        self.assertEqual((record["icon"], record["door_look"], record["outside"], record["inside"]), ("legend_home", "garden", "none", True))


class Dark(unittest.TestCase):
    def test_an_evil_room_or_a_dark_name_makes_the_space_dark(self):
        rooms, members = line(2)
        rooms["1"]["fields"]["align"] = ["EVIL"]
        self.assertTrue(described(rooms, members)["dark"])
        self.assertFalse(described(*line(2))["dark"])
        self.assertTrue(described(*line(2, name="Black Hall"))["dark"])


if __name__ == "__main__":
    unittest.main()
