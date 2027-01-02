# reads: world
import json
import os
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import patch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import old_kit  # noqa: E402

from tests.old_bake_support import needs_bake  # noqa: E402

EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
BARE_LIDS = {"plain_lids": {"of": {}, "roofs": {}}, "plain_frames": {}, "room_crowns": {}}


@unittest.skipUnless(os.path.exists(EDGES), "no baked world")
class OldPlacesOfThisWorld(unittest.TestCase):
    @classmethod
    @needs_bake
    def setUpClass(cls):
        cls.now, _ = old_kit.census(ROOT)
        cls.listed = old_kit.listed_in(ROOT)

    def test_no_place_is_drawn_old_that_is_not_on_the_list(self):
        self.assertEqual(old_kit.grown(self.now, self.listed), {}, "a new or changed building needs a plan or a whole model, never an old drawer (ADR 0616)")

    def test_every_place_on_the_list_is_still_drawn_old(self):
        self.assertEqual(old_kit.outdated(self.now, self.listed), [], "converted places leave the list: python3 tools/old_kit.py --write")


class OldPlacesList(unittest.TestCase):
    def test_the_front_of_a_place_is_charged_to_its_rooms_without_a_whole_house(self):
        for whole, want in ((set(), ["1", "2"]), ({"1"}, ["2"]), ({"1", "2"}, ["1", "2"])):
            with self.subTest(whole=whole):
                self.assertEqual(old_kit.still_old(["1", "2"], whole), want, "a front that only whole houses are left to answer for stays on the list")

    def test_no_whole_house_is_on_the_list(self):
        with open(os.path.join(ROOT, "data", "house_kit", "whole_houses.json"), encoding="utf-8") as handle:
            whole = {str(room) for house in json.load(handle)["houses"] for room in house["rooms"]}
        self.assertEqual(sorted(whole & old_kit.listed_in(ROOT).keys()), [])

    def test_a_place_leaves_the_list_and_never_joins_it(self):
        row = {"group": "houses", "draws": ["house_walls", "roof_older"]}
        listed = {"1": row, "2": {"group": "forts", "draws": ["roof_stays"]}}
        self.assertEqual(old_kit.grown({"1": row}, listed), {})
        self.assertEqual(old_kit.outdated({"1": row}, listed), ["2"])
        self.assertEqual(old_kit.grown({"3": row}, listed), {"3": ["house_walls", "roof_older"]})
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["stone_walls"])}, listed), {}, "another panel on the same wall is the same exception")
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["house_walls", "icon_code"])}, listed), {"1": ["icon_code"]})
        self.assertEqual(old_kit.grown({"2": {"group": "forts", "draws": ["roof_older"]}}, listed), {"2": ["roof_older"]})
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["house_walls", "roof_stays"])}, listed), {})

    def test_the_command_writes_less_and_refuses_more(self):
        rows = {str(room): {"group": "houses", "draws": ["house_walls"]} for room in (1, 2, 10)}
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, old_kit.LIST)
            os.makedirs(os.path.dirname(path))

            def after(now, listed):
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(old_kit.text(listed))
                with patch.object(old_kit, "ROOT", root), patch.object(old_kit, "census", return_value=(now, None)), \
                        patch.object(old_kit, "report", return_value=""), patch.object(sys, "argv", ["old_kit.py", "--write"]), patch("builtins.print"):
                    old_kit.main()
                return old_kit.listed_in(root)

            fewer = {"10": rows["10"]}
            self.assertEqual(after(fewer, rows), fewer)
            with self.assertRaises(SystemExit):
                after(rows, fewer)
            self.assertEqual(old_kit.listed_in(root), fewer)

    def test_the_list_holds_room_numbers_known_kinds_and_known_groups_only(self):
        with open(os.path.join(ROOT, old_kit.LIST), encoding="utf-8") as handle:
            held = handle.read()
        rooms = json.loads(held)["rooms"]
        self.assertEqual(held, old_kit.text(rooms))
        for room, row in rooms.items():
            self.assertTrue(room.isdigit(), room)
            self.assertEqual(set(row), {"group", "draws"}, room)
            self.assertIn(row["group"], old_kit.GROUPS)
            self.assertTrue(row["draws"] and set(row["draws"]) <= set(old_kit.KINDS), room)

    def test_this_branch_adds_no_place_by_hand(self):
        def git(*args):
            return subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True, check=False)

        base = git("merge-base", "HEAD", "origin/main").stdout.strip()
        held = git("show", "%s:%s" % (base, old_kit.LIST.replace(os.sep, "/"))) if base else None
        if held is None or held.returncode:
            self.skipTest("main holds no list yet")
        self.assertEqual(old_kit.grown(old_kit.listed_in(ROOT), json.loads(held.stdout)["rooms"]), {})

    def test_the_kind_of_a_wall_is_read_from_its_piece(self):
        for file, kind in (("house_parts/bree/board-wall.glb", "house_walls"), ("house_parts/dwarven/hewn-wall.glb", "hewn_walls"),
                           ("house_parts/dwarven/gate-cave-rock.glb", "cave_walls"), ("house_parts/dwarven/wall-band.glb", "dwarven_walls"),
                           ("look/canvas/wall_half", "tent_walls"), ("wallkits/elven/wall.glb", "old_file_walls"), ("house_parts/bree_line/hedge-a.glb", ""),
                           ("house_parts/town_finish/black-rock-wall.glb", "smooth_rock_walls"), ("house_parts/town_finish/black-stone-wall.glb", "house_walls")):
            with self.subTest(file=file):
                self.assertEqual(old_kit.family(file), kind)

    def test_a_neighbour_of_a_whole_house_keeps_his_own_wall_on_the_list(self):
        walls = object.__new__(old_kit.Walls)
        walls.gates = {}
        walls.sky = {"1": "roofed", "2": "roofed", "3": "open"}
        for shell, whole, edge, want in ((set(), {"1"}, "1:east|2:west", ["2"]), ({"2"}, {"1"}, "1:east|2:west", ["2"]), (set(), {"1"}, "1:south|3:north", []),
                                         (set(), {"1", "2"}, "1:east|2:west", []), (set(), set(), "1:east|2:west", ["1", "2"]), ({"2"}, set(), "1:east|2:west", ["1"])):
            walls.shell = shell
            with self.subTest(shell=shell, whole=whole, edge=edge):
                self.assertEqual(walls.owners(edge, whole), want)

    def test_a_gate_between_shell_rooms_belongs_to_the_end_that_supplies_it(self):
        edge = "1:east|2:west"
        import numpy as np

        hall = {"kit": "dwarven_hall", "family": "worked"}
        rock = {"kit": "", "family": "natural"}
        row = {"a": "1", "b": "2", "key": edge, "doorway": dict(hall, of="gate_hewn"), "kit_a": rock, "kit_b": hall}
        head = {"kits": {"meshes": {}}, "meshes": ["kit:arch", "kit:panel"], "roles": ["kit_door", "kit_wall", "kit_mouth"], "edges": [edge]}

        def owners(side, roles=(0, 1), shell=frozenset("12")):
            record = {"role": np.array(roles), "mesh": np.minimum(roles, 1), "edge": np.zeros(len(roles), dtype=int)}
            world = types.SimpleNamespace(rooms={key: {"sky": "underground"} for key in "12"}, edges=[side])
            with patch.object(old_kit.place_walls_census, "read_pieces", return_value=(head, record)), patch.object(old_kit, "laid_shell", return_value=shell):
                return old_kit.Walls(world, "").owners(edge)

        self.assertEqual(owners(row), ["2"])
        self.assertEqual(owners(dict(row, kit_a=hall, kit_b=rock)), ["1"])
        self.assertEqual(owners(row, shell={"2"}), ["1"])
        self.assertEqual(owners(row, roles=(0, 1, 2)), ["1", "2"])
        for side in (dict(row, kit_a=hall), dict(row, kit_b=rock), dict(row, kit_a=dict(rock, kit="hewn")),
                     dict(row, doorway=dict(hall, of="gate")), dict(row, kit_a=None)):
            self.assertEqual(owners(side), ["1", "2"])

    def test_a_lower_storey_is_roofed_old_when_the_one_above_is_not_shown(self):
        rooms = {room: {"look": {}, "culture": "elven", "people": "", "sky": "roofed", "exits": {}} for room in "123"}
        cells = [(0, 0, 0), (0, 0, 1), (5, 0, 0)]
        roof = {"smial": False, "culture_around": "elven", "house": {}, "ways": ()}
        house = {"rooms": ["1", "2"], "cells": cells[:2], "capped": [True, False], "roof": roof}
        lone = {"rooms": ["3"], "cells": cells[2:], "capped": [False], "roof": roof}
        modelled = {"rooms": ["3"], "cells": cells[2:], "capped": [False], "roof": dict(roof, house={"model": "a.glb"})}
        with patch.object(old_kit.house_drawers, "roof_reason", return_value=""):
            for clusters, towers, lids, want in ((house, {}, {"2": {}}, {"1": "roof_older"}), (house, {}, {"1": {}, "2": {}}, {}), (lone, {}, {}, {"3": "roof_older"}),
                                                 (lone, {"3": {"placements": [1]}}, {}, {}), (modelled, {}, {}, {})):
                world = types.SimpleNamespace(rooms=rooms, clusters={"a": clusters}, towers=towers, lids=lids, homes={}, fornost={}, bree={}, plot_rooms=set(), **BARE_LIDS)
                with self.subTest(rooms=clusters["rooms"], lids=lids, towers=towers):
                    self.assertEqual(old_kit.old_lids(world), want)

    def test_a_whole_house_that_does_not_fit_its_rooms_is_no_house(self):
        plan = {"size": [1, 1], "offsets": [[0, 0], [1, 0]]}
        rows = {"1": [4, 4, 1, 1, 0, 0.0, 1.0], "2": [5, 4, 1, 1, 0, 0.0, 1.0]}

        def stands(sky="roofed", **moved):
            rooms = {room: {"sky": sky} for room in rows}
            world = types.SimpleNamespace(rooms=rooms, plain_frames={"space:a": {"rooms": {**rows, **{room[1:]: row for room, row in moved.items()}}}})
            return old_kit.fits(world, ["1", "2"], plan, "roofed")

        self.assertTrue(stands())
        self.assertFalse(stands(sky="open"))
        for row in ([5, 5, 1, 1, 0, 0.0, 1.0], [5, 4, 0.5, 1, 0, 0.0, 1.0], [5, 4, 1, 1, 1, 0.0, 1.0], [5, 4, 1, 1, 0, 2.3, 1.0], [5, 4, 1, 1, 0, 0.0, 0.5]):
            self.assertFalse(stands(_2=row), row)

    def test_a_farmhouse_lid_stands_on_an_elven_building_only_beside_its_elven_roof(self):
        rooms = {"1": {"look": {}, "culture": "elven", "people": "", "sky": "roofed", "exits": {}}, "2": {"look": {}, "culture": "mannish", "people": "", "sky": "roofed", "exits": {}}}
        house = {"rooms": ["1", "2"], "cells": [(0, 0, 0), (1, 0, 0)], "capped": [False, False], "roof": {"smial": False, "culture_around": "mannish", "house": {}, "ways": ()}}
        frames = {"f": {"rooms": {"1": [0, 0, 1, 1], "2": [1, 0, 1, 1]}}}
        lid = {"frame": "f", "block": "2", "at": {"2": [0, 0, 1, 1]}, "bare": ["1"]}
        with patch.object(old_kit.house_drawers, "roof_reason", return_value=""):
            for lids, want in (({"1": {}}, {}), ({}, {"1": "roof_older", "2": "roof_older"})):
                world = types.SimpleNamespace(rooms=rooms, clusters={"a": house}, towers={}, lids=lids, homes={}, fornost={}, bree={}, plot_rooms=set(), room_crowns={},
                                              plain_lids={"of": {"2": "k"}, "roofs": {"k": lid}}, plain_frames=frames)
                self.assertEqual(old_kit.old_lids(world), want)


if __name__ == "__main__":
    unittest.main()
