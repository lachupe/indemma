# tier: fast
from __future__ import annotations

import re
import unittest
from pathlib import Path

from bake.room_rules import aloft_tree
from bake.side_pieces import side_canopy, side_city

ROOT = Path(__file__).resolve().parent.parent
MODEL = "a_tree"


def cells(table):
    return lambda rid: table.get(rid)


def nowhere(rid):
    return "the Road to Grey Havens"


class LoneTreeRoom(unittest.TestCase):
    PLACES = {"lone": (0, 0, 1), "west": (10, 0, 1), "east": (11, 0, 1), "corner": (1, 1, 1), "over": (10, 1, 2), "low": (20, 0, 1), "high": (20, 0, 2), "elsewhere": (40, 40, 0)}
    ALOFT = {"lone", "west", "east", "corner", "over", "low", "high"}

    def test_a_room_up_a_tree_with_none_beside_is_lone(self):
        at = cells(self.PLACES)
        self.assertTrue(aloft_tree.lone("lone", self.ALOFT, at))
        self.assertTrue(aloft_tree.lone("over", self.ALOFT, at))

    def test_a_room_up_a_tree_beside_another_is_not(self):
        at = cells(self.PLACES)
        self.assertFalse(aloft_tree.lone("west", self.ALOFT, at))
        self.assertFalse(aloft_tree.lone("east", self.ALOFT, at))

    def test_two_rooms_stacked_up_one_tree_are_not_lone(self):
        at = cells(self.PLACES)
        self.assertFalse(aloft_tree.lone("low", self.ALOFT, at))
        self.assertFalse(aloft_tree.lone("high", self.ALOFT, at))

    def test_a_room_on_the_ground_or_unplaced_is_never_a_tree(self):
        self.assertFalse(aloft_tree.lone("elsewhere", self.ALOFT, cells(self.PLACES)))
        self.assertFalse(aloft_tree.lone("lone", self.ALOFT, cells({})))

    def test_only_a_lone_room_gets_the_model_and_only_an_installed_one(self):
        at = cells(self.PLACES)
        self.assertEqual(aloft_tree.tree_model("lone", self.ALOFT, at, nowhere, MODEL, frozenset()), MODEL)
        self.assertEqual(aloft_tree.tree_model("west", self.ALOFT, at, nowhere, MODEL, frozenset()), "")
        self.assertEqual(aloft_tree.tree_model("lone", self.ALOFT, at, nowhere, "", frozenset()), "")

    def test_a_lone_room_in_a_kept_area_keeps_its_own_look(self):
        at = cells(self.PLACES)
        self.assertEqual(aloft_tree.tree_model("lone", self.ALOFT, at, lambda rid: "a wood of elves", MODEL, frozenset({"a wood of elves"})), "")
        self.assertEqual(aloft_tree.tree_model("lone", self.ALOFT, at, lambda rid: "", MODEL, frozenset({"a wood of elves"})), MODEL)

    def test_a_tree_model_carries_its_platform_height_and_no_model_none(self):
        self.assertGreater(aloft_tree.platform_of(MODEL), 0.0)
        self.assertEqual(aloft_tree.platform_of(""), 0.0)

    def test_lorien_keeps_the_mallorn(self):
        self.assertTrue({"Lorien", "the Lorien Surroundings"} <= aloft_tree.kept_areas())

    def test_a_model_not_installed_draws_nothing(self):
        data = aloft_tree.settings()
        name = data["model"]
        self.assertEqual(aloft_tree.installed_model(pieces={}), "")
        self.assertEqual(aloft_tree.installed_model(pieces={name: {"path": "res://a.glb"}}), name)
        self.assertGreater(float(data["platform"]), 0.0)

    def test_the_named_model_is_installed_with_its_platform_inside_it(self):
        from bake.shared import keyed_table
        name = aloft_tree.installed_model()
        self.assertTrue(name, "data/props/aloft_tree.json names a model that is installed")
        piece = keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"][name]
        self.assertLess(aloft_tree.platform_of(name), float(piece["height"]))


class TreeRoomInASpace(unittest.TestCase):
    class Layout:
        WORLD = ""

        def __init__(self, rooms):
            self.rooms = rooms

        def frame_of(self, rid):
            return self.rooms[rid][0]

        def cell_of(self, rid):
            return self.rooms[rid][1]

        def frame_rooms(self, frame):
            return [rid for rid, (at, _) in self.rooms.items() if at == frame]

    class Catalogue:
        def field(self, rid, key):
            return "the Road to Grey Havens"

    def facts(self, rooms, aloft):
        from types import SimpleNamespace
        from unittest import mock
        from bake.room_rules.room_facts import presentation
        w = SimpleNamespace(layout=self.Layout(rooms), catalogue=self.Catalogue())
        with mock.patch.object(presentation, "stands_aloft", lambda world, rid: rid in aloft), \
                mock.patch.object(aloft_tree, "found_aloft", lambda: frozenset()), \
                mock.patch.object(aloft_tree, "model_now", lambda: MODEL), \
                mock.patch.object(aloft_tree, "kept_areas", lambda: frozenset()):
            return {rid: presentation.tree_model(w, rid) for rid in rooms}

    def test_a_lone_room_up_a_tree_in_a_space_is_the_tree_model(self):
        rooms = {"perch": ("space:perch", (0, 0, 0)), "foot": ("", (0, 0, 0))}
        self.assertEqual(self.facts(rooms, {"perch"}), {"perch": MODEL, "foot": ""})

    def test_two_rooms_up_one_tree_in_a_space_keep_their_canopy(self):
        rooms = {"low": ("space:tall", (0, 0, 0)), "high": ("space:tall", (0, 0, 1)), "elsewhere": ("space:other", (0, 0, 1))}
        self.assertEqual(self.facts(rooms, {"low", "high", "elsewhere"}), {"low": "", "high": "", "elsewhere": MODEL})


class CanopyOfATreeRoom(unittest.TestCase):
    def world(self):
        rooms = {"lone": {"x": 0, "y": 0, "z": 1, "floor": 4.6, "area": "the Road to Grey Havens"}, "field": {"x": 1, "y": 0, "z": 0, "floor": 0.0},
                 "west": {"x": 10, "y": 0, "z": 1, "floor": 4.6}, "east": {"x": 11, "y": 0, "z": 1, "floor": 4.6}}
        return {"rooms": rooms, "aloft": {"lone", "west", "east"}}

    def test_a_lone_room_side_is_its_tree_model(self):
        world = self.world()
        faces = [("field", world["rooms"]["field"], "W"), ("lone", world["rooms"]["lone"], "E")]
        self.assertEqual(side_canopy.tree_of(world, faces, MODEL), MODEL)

    def test_a_lone_room_in_lorien_keeps_its_canopy(self):
        world = self.world()
        world["rooms"]["lone"]["area"] = "Lorien"
        faces = [("field", world["rooms"]["field"], "W"), ("lone", world["rooms"]["lone"], "E")]
        self.assertEqual(side_canopy.tree_of(world, faces, MODEL), "")

    def test_a_side_of_two_rooms_up_trees_keeps_its_canopy(self):
        world = self.world()
        faces = [("west", world["rooms"]["west"], "E"), ("east", world["rooms"]["east"], "W")]
        self.assertEqual(side_canopy.tree_of(world, faces, MODEL), "")

    def test_a_frames_room_up_a_tree_keeps_its_canopy(self):
        world = dict(self.world(), framed=True)
        faces = [("field", world["rooms"]["field"], "W"), ("lone", world["rooms"]["lone"], "E")]
        self.assertEqual(side_canopy.tree_of(world, faces, MODEL), "")

    def test_a_flet_of_the_citys_kit_has_no_canopy(self):
        flet = sorted(aloft_tree.kit_flets())[0]
        for framed in (True, False):
            world = {"aloft": {flet}, "framed": framed, "rooms": {}}
            self.assertEqual(side_canopy.tree_of(world, [(flet, {"floor": 4.6}, "north")], ""), aloft_tree.FLET)
        self.assertEqual(side_canopy.lay(None, None, None, {"tree": aloft_tree.FLET}, None), [])

    def test_the_screened_flets_are_the_ones_the_client_closes_with_screens(self):
        self.assertIn("22020", aloft_tree.screened_flets())
        self.assertLess(aloft_tree.screened_flets(), aloft_tree.kit_flets())

    def test_a_room_the_city_draws_itself_gets_no_piece_on_any_side(self):
        laid = sorted(aloft_tree.laid_rooms())[0]
        edges = [{"key": "a", "a": laid, "b": "far"}, {"key": "b", "a": "far", "b": laid}, {"key": "c", "a": "far", "b": None}]
        self.assertEqual(side_city.laid_keys(edges, aloft_tree.laid_rooms()), {"a", "b"})

    def test_the_canopy_lays_no_leaves_where_the_tree_model_stands(self):
        self.assertEqual(side_canopy.lay(None, None, None, {"tree": MODEL, "platform": 4.6}, None), [])


class OneCrownWriter(unittest.TestCase):
    def test_the_game_builds_no_leaves_in_code_round_a_room_up_a_tree(self):
        found = []
        for path in sorted((ROOT / "src").rglob("*.gd")):
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if re.search(r"\bbuild_tree_crown\b|\"TreeCrown\"|\"TreeLeaves\"", line):
                    found.append("%s:%d" % (path.relative_to(ROOT), number))
        self.assertEqual(found, [], "the leaves round a room up a tree are the bake's side canopy, and its roof a whole tree model")


if __name__ == "__main__":
    unittest.main()
