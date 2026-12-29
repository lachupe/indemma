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
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")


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

    def test_a_group_has_two_rooms_none_twice(self):
        self.assertTrue(overlay_check.valid_room_groups([["mume:1", "mume:2"]]))
        for wrong in ([], [["mume:1"]], [["mume:1", "mume:1"]], ["mume:1", "mume:2"], [["map:1", "map:2"]]):
            self.assertFalse(overlay_check.valid_room_groups(wrong), wrong)

    @unittest.skipUnless(os.path.exists(EDGES), "no baked world")
    def test_no_shipped_group_holds_two_rooms_only_a_hidden_way_links(self):
        hidden, open_ = set(), set()
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            for edge in json.load(handle)["edges"]:
                if edge.get("b") is None:
                    continue
                said = edge.get("discovery") or {}
                secret = any(said.get(word) for word in ("hidden", "secret", "secret_a", "secret_b"))
                (hidden if secret else open_).add(frozenset((str(edge["a"]), str(edge["b"]))))
        with open(SPEC, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        for space, entry in spaces.items():
            if not isinstance(entry["one_roof"], list):
                continue
            for group in entry["one_roof"]:
                ids = {key.removeprefix("map:") for key in group}
                self.assertFalse([sorted(pair) for pair in hidden - open_ if pair <= ids], space)


if __name__ == "__main__":
    unittest.main()
