"""Checks the hand's one_roof inside an instance (FEAT.896, fact building.one_roof).

    python3 -m unittest tests/test_one_building_rule.py
"""
import gzip
import json
import os
import sys
import types
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, ROOT)
from bake.layout_py import overlay_check, overlay_load, space_nesting  # noqa: E402

SPEC = os.path.join(ROOT, "tools", "place_by_hand", "hand_feat896_one_house.json")
ROOMS = os.path.join(ROOT, "data", "world", "rooms.json.gz")


def houses(groups):
    found = []
    for group in groups:
        house = set(group)
        for other in [other for other in found if other & house]:
            house |= other
            found.remove(other)
        found.append(house)
    return found


def open_ways(rooms):
    return {room: {str(target) for way in (held.get("exits") or {}).values() if "hidden" not in (way.get("flag_words") or ())
                   for target in way.get("targets") or ()} for room, held in rooms.items()}


def openly_reached(ways, house):
    reached = {target for room, targets in ways.items() if room not in house for target in targets if target in house}
    queue = list(reached)
    while queue:
        for target in ways.get(queue.pop(), ()):
            if target in house and target not in reached:
                reached.add(target)
                queue.append(target)
    return reached


def layout_of(entry):
    return types.SimpleNamespace(frames=types.SimpleNamespace(spaces={"space:s": {"entry": entry}}))


class OneRoof(unittest.TestCase):
    def test_true_joins_every_pair_and_nothing_said_joins_none(self):
        self.assertTrue(space_nesting.one_roof(layout_of({"one_roof": True}), "space:s", "1", "2"))
        self.assertFalse(space_nesting.one_roof(layout_of({}), "space:s", "1", "2"))

    def test_a_list_joins_only_the_rooms_of_one_group(self):
        layout = layout_of({"one_roof": [["1", "2"], ["3", "4"]]})
        self.assertTrue(space_nesting.one_roof(layout, "space:s", "2", "1"))
        self.assertTrue(space_nesting.one_roof(layout, "space:s", "3", "4"))
        self.assertFalse(space_nesting.one_roof(layout, "space:s", "2", "3"))

    def test_the_groups_keys_are_translated_like_the_space_s_rooms(self):
        entry = overlay_load.space_keys({"one_roof": [["mm:1", "mm:2"]]}, lambda key: key.split(":")[1])
        self.assertEqual(entry["one_roof"], [["1", "2"]])

    def test_mume_keys_in_a_group_are_bound_to_the_map_s_rooms(self):
        catalogue = types.SimpleNamespace(server_ids={"701": "1", "702": "2"}, room_of_key=lambda key, own=False: "")
        layer = {"spaces": {"space:s": {"one_roof": [["mume:701", "mume:702"]]}}}
        overlay_load.bind_spaces(layer, catalogue)
        layout = layout_of(layer["spaces"]["space:s"])
        self.assertTrue(space_nesting.one_roof(layout, "space:s", "1", "2"))

    def test_the_rooms_a_space_names_keep_their_mume_keys(self):
        catalogue = types.SimpleNamespace(server_ids={"701": "1"}, room_of_key=lambda key, own=False: "")
        layer = {"spaces": {"space:s": {"rooms": ["mume:701"], "add": ["mume:701"]}}}
        overlay_load.bind_spaces(layer, catalogue)
        self.assertEqual(layer["spaces"]["space:s"], {"rooms": ["mume:701"], "add": ["mume:701"]})

    def test_a_group_has_two_rooms_none_twice(self):
        self.assertTrue(overlay_check.valid_room_groups([["mume:1", "mume:2"]]))
        for wrong in ([], [["mume:1"]], [["mume:1", "mume:1"]], ["mume:1", "mume:2"], [["map:1", "map:2"]]):
            self.assertFalse(overlay_check.valid_room_groups(wrong), wrong)

    def test_lists_that_share_a_room_make_one_house(self):
        self.assertEqual(houses([["1", "2"], ["3", "4"], ["2", "3"], ["5", "6"]]), [{"1", "2", "3", "4"}, {"5", "6"}])

    def test_a_room_behind_a_hidden_way_is_not_reached(self):
        rooms = {"1": {"exits": {"east": {"targets": ["2"]}}}, "2": {"exits": {"east": {"targets": ["3"], "flag_words": ["hidden"]}}},
                 "3": {"exits": {"west": {"targets": ["2"]}}}}
        self.assertEqual(openly_reached(open_ways(rooms), {"2", "3"}), {"2"})

    @unittest.skipUnless(os.path.exists(ROOMS), "no baked world")
    def test_no_shipped_house_holds_both_open_rooms_and_rooms_behind_a_hidden_way(self):
        with gzip.open(ROOMS, "rt", encoding="utf-8") as handle:
            ways = open_ways(json.load(handle)["rooms"])
        with open(SPEC, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        for space, entry in spaces.items():
            if not isinstance(entry["one_roof"], list):
                continue
            self.assertEqual(len(houses(entry["one_roof"])), len(entry["one_roof"]), f"{space}: one house is one list")
            for house in houses(entry["one_roof"]):
                ids = {key.removeprefix("map:") for key in house}
                reached = openly_reached(ways, ids)
                self.assertFalse(reached and sorted(ids - reached), space)


if __name__ == "__main__":
    unittest.main()
