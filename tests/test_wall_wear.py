import os
import sys
import types
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.room_rules.room_facts import look, wear  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD  # noqa: E402


class Catalogue:
    def __init__(self, terrains):
        self.terrains = terrains

    def field(self, rid, name, fallback):
        return self.terrains.get(rid, fallback) if name == "terrain" else fallback


class Sky:
    def __init__(self, skies):
        self.skies = skies

    def look_sky(self, rid):
        return self.skies.get(rid, "open")


class People:
    def kit_culture(self, rid):
        return ""


class Layout:
    def __init__(self, houses, spaces):
        self.houses, self.spaces = houses, spaces

    def house(self, rid):
        for rooms in self.houses:
            if rid in rooms:
                return list(rooms)
        return []

    def space_of(self, rid):
        for space, rooms in self.spaces.items():
            if rid in rooms:
                return space
        return WORLD

    def space_rooms(self, space):
        return list(self.spaces.get(space, ()))

    def space_walls(self, rid):
        return ""


class World:
    def __init__(self, patches, houses=(), spaces=None, terrains=None, skies=None, hand=None):
        self.patches = patches
        self.overlay = types.SimpleNamespace(data={"rooms": hand or {}})
        self.catalogue = Catalogue(terrains or {r: "INDOORS" for r in patches})
        self.sky = Sky(skies or {r: "roofed" for r in patches})
        self.people = People()
        self.layout = Layout(houses, spaces or {})
        self._wears = {}

    def resolve(self, rid):
        return self.patches[rid]

    def up_a_tree(self, rid):
        return bool(self.patches[rid].get("up_a_tree", False))


def timber():
    return {"materials": {"walls": "timber"}}


def stone(tone=""):
    return {"wall_kit": "mannish", "materials": {"walls": "stone", **({"tone": tone} if tone else {})}}


def worn(w):
    return {rid: (got["kit"], got["look"], got["from"]) for rid, got in
            ((rid, wear.of(w, rid, w.resolve(rid), wear.family_of(w, rid, w.resolve(rid)))) for rid in w.patches)}


class OneBuildingOneWear(unittest.TestCase):
    def test_every_room_of_a_building_wears_one_kit_and_one_look(self):
        w = World({"1": timber(), "2": {}, "3": stone(), "4": timber()}, houses=[("1", "2", "3", "4")])
        got = worn(w)
        self.assertEqual(len({(kit, look) for kit, look, _ in got.values()}), 1)
        self.assertEqual(len({source for _, _, source in got.values()}), 1)

    def test_a_room_with_no_reading_takes_the_buildings_reading_never_the_default(self):
        w = World({"1": {}, "2": timber()}, houses=[("1", "2")])
        self.assertEqual(worn(w)["1"][:2], ("", "timber"))

    def test_a_building_with_no_reading_keeps_the_default(self):
        w = World({"1": {}, "2": {}}, houses=[("1", "2")])
        got = worn(w)
        self.assertEqual({kit for kit, _, _ in got.values()}, {look.INDOOR_KIT})

    def test_the_tint_comes_from_one_room(self):
        w = World({"1": stone("dark"), "2": stone("dark"), "3": stone("pale")}, houses=[("1", "2", "3")])
        self.assertEqual({source for _, _, source in worn(w).values()}, {"1"})

    def test_roofed_cavern_and_tunnel_in_a_building_share_its_worked_wear(self):
        w = World({"1": timber(), "2": {}, "3": {}}, houses=[("1", "2", "3")],
                  terrains={"1": "INDOORS", "2": "CAVERN", "3": "TUNNEL"},
                  skies={"1": "roofed", "2": "roofed", "3": "roofed"})
        got = worn(w)
        self.assertEqual({(kit, wall_look) for kit, wall_look, _ in got.values()}, {("", "timber")})

    def test_a_tunnel_up_a_tree_wears_no_building(self):
        w = World({"1": timber(), "2": {"up_a_tree": True}}, houses=[("1", "2")],
                  terrains={"1": "INDOORS", "2": "TUNNEL"}, skies={"1": "roofed", "2": "roofed"})
        self.assertEqual(wear.family_of(w, "2", w.resolve("2")), "natural")
        self.assertEqual(worn(w)["2"], ("", "", "2"))


class OneSpaceOneWear(unittest.TestCase):
    def test_the_rooms_of_a_space_outside_its_buildings_wear_one_kit(self):
        w = World({"1": timber(), "2": {}, "3": stone(), "4": stone(), "5": timber()},
                  houses=[("5",)], spaces={"space:s": ("1", "2", "3", "4", "5")})
        got = worn(w)
        self.assertEqual({got[r][:2] for r in "1234"}, {("mannish", "")})
        self.assertEqual(got["5"][:2], ("", "timber"))

    def test_another_masonry_family_is_never_pulled_in(self):
        w = World({"1": {"masonry": "natural"}, "2": stone(), "3": stone()}, spaces={"space:s": ("1", "2", "3")},
                  terrains={"1": "CAVERN", "2": "INDOORS", "3": "INDOORS"})
        self.assertEqual(worn(w)["1"][2], "1")

    def test_a_room_of_the_world_in_no_building_keeps_its_own(self):
        w = World({"1": timber(), "2": stone()})
        got = worn(w)
        self.assertEqual((got["1"][2], got["2"][2]), ("1", "2"))


class TheHandWins(unittest.TestCase):
    def test_a_hands_kit_wins_over_any_count_of_readings(self):
        hand = {"4": {"wall_kit": "dwarven"}}
        w = World({"1": stone(), "2": stone(), "3": stone(), "4": dict(stone(), wall_kit="dwarven")}, houses=[("1", "2", "3", "4")], hand=hand)
        got = worn(w)
        self.assertEqual({kit for kit, _, _ in got.values()}, {"dwarven"})
        self.assertEqual({source for _, _, source in got.values()}, {"4"})

    def test_a_hands_room_keeps_its_kit_whatever_its_group_says(self):
        hand = {"1": {"wall_kit": "elven"}, "2": {"wall_kit": "dwarven"}}
        w = World({"1": {"wall_kit": "elven"}, "2": {"wall_kit": "dwarven"}, "3": timber()}, houses=[("1", "2", "3")], hand=hand)
        got = worn(w)
        self.assertEqual((wear.open_kit(got["1"][0]), wear.open_kit(got["2"][0])), ("elven", "dwarven"))


class EachRoomKeepsItsRoof(unittest.TestCase):
    def test_the_chosen_kit_stands_under_each_rooms_own_roof(self):
        w = World({"1": {"wall_kit": "elven"}, "2": {"wall_kit": "elven"}, "3": {}}, houses=[("1", "2", "3")],
                  skies={"1": "open", "2": "open", "3": "roofed"}, terrains={"1": "CITY", "2": "CITY", "3": "INDOORS"})
        got = worn(w)
        self.assertEqual((got["1"][0], got["3"][0]), ("elven", "elven_house"))


if __name__ == "__main__":
    unittest.main()
