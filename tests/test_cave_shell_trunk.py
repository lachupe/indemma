"""A room inside a tree trunk (FEAT.657, fact room.trunk, bake/room_rules/trunks.py trunks_of()): the rules on made-up rooms, and the same
rules held by every trunk the shipped map's words make.

    python3 -m pytest tests/test_cave_shell_trunk.py
"""
import os
import sys
import unittest
from typing import ClassVar

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import tone  # noqa: E402
from bake.room_rules import trunks  # noqa: E402


def room(name, desc, exits=None, place=(0.0, 0.0)):
    return name, desc, exits or {}, place


class TrunkWords(unittest.TestCase):
    def hollow(self, name, desc):
        return trunks.trunk_of_text(name, desc)[0]

    def test_inside_within_hollowed_or_the_belly_of_a_tree_is_a_trunk_hollow(self):
        self.assertTrue(self.hollow("Inside a Tree", "A small space smells of resin."))
        self.assertTrue(self.hollow("Den", "You stand within this old oak, its wood dark and damp."))
        self.assertTrue(self.hollow("Shelter", "You are in a small room of a hollowed out tree trunk."))
        self.assertTrue(self.hollow("Rot", "You are inside the belly of a very old tree."))
        self.assertTrue(self.hollow("Hollow", "Huge on the outside, the tree is totally hollow from the inside."))

    def test_something_built_in_it_is_no_trunk_hollow(self):
        self.assertFalse(self.hollow("In a Tree House", "Several wooden planks and walls have been erected to form a small house within this large tree."))
        self.assertFalse(self.hollow("Hideout", "A small cabin has been built inside a massive, hollowed out trunk."))

    def test_on_or_up_in_a_tree_is_no_trunk_hollow(self):
        self.assertFalse(self.hollow("Small Flet", "This flet sits within the great mallorn tree."))
        self.assertFalse(self.hollow("Up in a Tree", "Perched within the folds of the lonely tree, thin branches spread out."))
        self.assertFalse(self.hollow("Crown", "A white talan rests inside the crown of the tree."))

    def test_a_hollow_tree_seen_from_outside_is_no_trunk_hollow(self):
        self.assertFalse(self.hollow("At a Hollow Tree", "Flowers cluster around the hollow tree that grows here."))
        self.assertFalse(self.hollow("Woods", "Shadows allow only glimpses inside this tight mass of tree trunks."))
        self.assertFalse(self.hollow("Hill", "Ants emerge from within its trunk."))

    def test_every_trunk_hollow_without_rock_has_wooden_walls(self):
        self.assertEqual(tone.tree_of_text("Inside a Huge Willow", "This once noble willow bears many scars."), ("wood", "wood"))


class Trunks(unittest.TestCase):
    def test_a_fallen_trunk_lies_and_a_lone_hollow_stands(self):
        out = trunks.trunks_of({"a": room("Inside a Fallen Tree", "Inside this tree, fallen long ago, the wood is soft.", {"north": ["x"], "south": ["y"]}),
                              "b": room("Inside an Oak", "You stand inside the old oak.", {"east": ["z"]})})
        self.assertTrue(out["a"].lying)
        self.assertFalse(out["b"].lying)
        self.assertIsNone(out["b"].axis)

    def test_a_lone_lying_hollow_runs_along_its_level_exits(self):
        out = trunks.trunks_of({"a": room("Inside a Fallen Tree", "Inside this tree, fallen long ago.", {"north": ["x"], "south": ["y"], "up": ["u"]})})
        self.assertEqual(out["a"].axis, (0.0, 1.0))

    def test_hollows_joined_by_level_exits_only_lie_along_the_line_of_their_places(self):
        rooms = {"a": room("Inside a Trunk", "Inside the dark trunk.", {"east": ["b"]}, (0.0, 0.0)),
                 "b": room("Inside a Trunk", "Inside the dark trunk.", {"west": ["a"], "east": ["c"]}, (1.0, 1.0)),
                 "c": room("Inside a Trunk", "Inside the dark trunk.", {"west": ["b"]}, (2.0, 2.0))}
        out = trunks.trunks_of(rooms)
        self.assertTrue(all(out[k].lying for k in rooms))
        self.assertEqual(out["a"].members, ("a", "b", "c"))
        np.testing.assert_allclose(out["a"].axis, (np.sqrt(0.5), np.sqrt(0.5)))

    def test_hollows_joined_up_and_down_stand_as_one_shaft(self):
        out = trunks.trunks_of({"low": room("Inside a Tree", "Inside the tree.", {"up": ["high"], "west": ["out"]}),
                              "high": room("Inside a Tree", "Inside the tree, higher.", {"down": ["low"]})})
        self.assertFalse(out["low"].lying)
        self.assertIs(out["low"], out["high"])
        self.assertEqual(out["high"].members, ("high", "low"))

    def test_the_fall_named_beside_a_lying_trunk_puts_its_root_at_the_other_end(self):
        rooms = {"by": room("By a Fallen Oak", "A huge oak has fallen westwards. Its hollow trunk crosses the crevice.", {"west": ["a"]}, (2.0, 0.0)),
                 "a": room("An Oaken Trunk", "Inside the dark, fallen trunk the air is moist.", {"east": ["by"], "west": ["b"]}, (1.0, 0.0)),
                 "b": room("A Trunk", "Inside the trunk it is tight.", {"east": ["a"]}, (0.0, 0.0))}
        out = trunks.trunks_of(rooms)
        self.assertNotIn("by", out)
        self.assertEqual(out["a"].axis, (1.0, 0.0))
        self.assertEqual(out["a"].root, (1.0, 0.0))


class TrunkOutside(unittest.TestCase):
    LOG: ClassVar[dict] = {"path": "res://log.glb", "width": 36.0, "depth": 8.0, "height": 6.0, "entrance": {"looks": ["fallen_trunk"], "root": -1, "body": 3.0}}
    TREE: ClassVar[dict] = {"path": "res://tree.glb", "width": 10.0, "depth": 10.0, "height": 8.0, "entrance": {"looks": ["tree", "trunk"]}}

    def setUp(self):
        import tempfile
        self.root = tempfile.mkdtemp()
        for name in ("log.glb", "tree.glb"):
            open(os.path.join(self.root, name), "w").close()
        self.recs = {"log": self.LOG, "tree": self.TREE}

    def place(self, trunk, rid, cells, exits):
        from bake.room_rules import trunk_outside
        return trunk_outside.outside(trunk, rid, lambda r: cells[r], lambda r: exits.get(r, {}), recs=self.recs, root=self.root)

    def model_root(self, rec):
        yaw = rec["yaw"]
        return (-np.cos(yaw), -np.sin(yaw))

    def test_a_lying_trunk_is_one_log_along_its_axis_spanning_its_rooms_root_at_the_root_end(self):
        trunk = trunks.Trunk(True, (1.0, 0.0), (-1.0, 0.0), ("a", "b", "c"))
        cells = {"a": (0, 0, 0), "b": (1, 0, 0), "c": (2, 0, 0)}
        recs = [self.place(trunk, k, cells, {}) for k in "abc"]
        self.assertTrue(all(r == recs[0] for r in recs))
        rec = recs[0]
        self.assertEqual(rec["piece"], "log")
        self.assertEqual(rec["drawer"], "b")
        self.assertEqual(rec["rooms"], ["a", "b", "c"])
        self.assertAlmostEqual(rec["size"][0], 48.0)
        self.assertAlmostEqual(rec["at"][0], 0.0)
        np.testing.assert_allclose(self.model_root(rec), (-1.0, 0.0), atol=1e-3)

    def test_a_log_turns_to_a_north_south_axis_and_its_root_end_follows_the_words(self):
        trunk = trunks.Trunk(True, (0.0, 1.0), (0.0, 1.0), ("a",))
        rec = self.place(trunk, "a", {"a": (5, 5, 0)}, {})
        np.testing.assert_allclose(self.model_root(rec), (0.0, 1.0), atol=1e-3)
        self.assertAlmostEqual(rec["size"][0], 16.0)

    def test_a_log_is_never_thinner_than_its_hollow(self):
        from bake.room_rules import trunk_outside
        rec = self.place(trunks.Trunk(True, (1.0, 0.0), None, ("a",)), "a", {"a": (0, 0, 0)}, {})
        self.assertGreaterEqual(rec["size"][1] * self.LOG["entrance"]["body"] / self.LOG["height"], trunk_outside.HOLLOW - 1e-6)

    def test_rooms_of_one_trunk_apart_on_the_map_are_each_their_own_log(self):
        trunk = trunks.Trunk(True, (1.0, 0.0), None, ("a", "b"))
        cells = {"a": (0, 0, 0), "b": (8, 0, 0)}
        self.assertEqual(self.place(trunk, "a", cells, {})["rooms"], ["a"])
        self.assertEqual(self.place(trunk, "b", cells, {})["drawer"], "b")

    def test_a_lying_trunk_with_no_axis_draws_nothing_yet(self):
        self.assertEqual(self.place(trunks.Trunk(True, None, None, ("a",)), "a", {"a": (0, 0, 0)}, {}), {})

    def test_a_standing_trunk_stands_round_its_shaft_its_opening_to_the_way_out(self):
        trunk = trunks.Trunk(False, None, None, ("low", "high"))
        cells = {"low": (3, 3, 0), "high": (3, 3, 1)}
        exits = {"low": {"up": ["high"], "east": ["out"]}, "high": {"down": ["low"]}}
        rec = self.place(trunk, "high", cells, exits)
        self.assertEqual(rec, self.place(trunk, "low", cells, exits))
        self.assertEqual(rec["piece"], "tree")
        self.assertGreaterEqual(rec["size"][1], 2 * 4.6)
        self.assertAlmostEqual(rec["at"][1], -4.6 if rec["drawer"] == "high" else 0.0)
        np.testing.assert_allclose((np.sin(rec["yaw"]), -np.cos(rec["yaw"])), (1.0, 0.0), atol=1e-3)

    def test_no_installed_model_of_the_look_draws_nothing(self):
        self.recs = {}
        self.assertEqual(self.place(trunks.Trunk(False, None, None, ("a",)), "a", {"a": (0, 0, 0)}, {}), {})


class ShippedTrunks(unittest.TestCase):
    def test_every_trunk_of_the_shipped_map_holds_the_rules(self):
        from bake.shared.mapxml import default_map, read_map
        world = read_map(default_map())
        rooms = {k: (r["name"], r["desc"], {d: t for d, t, _ in r["exits"]}, (r["x"], -r["y"])) for k, r in world.items()}
        out = trunks.trunks_of(rooms)
        for k, trunk in out.items():
            self.assertIn(k, trunk.members)
            self.assertTrue(trunks.trunk_of_text(*rooms[k][:2])[0], k)
            self.assertTrue(all(out[m] is trunk for m in trunk.members), k)
            if trunk.lying and trunk.axis:
                self.assertAlmostEqual(float(np.hypot(*trunk.axis)), 1.0, msg=k)
                if trunk.root:
                    self.assertAlmostEqual(abs(trunk.root[0] * trunk.axis[0] + trunk.root[1] * trunk.axis[1]), 1.0, msg=k)
            if not trunk.lying or not trunk.axis:
                self.assertIsNone(trunk.root, k)
            if not trunk.lying:
                self.assertIsNone(trunk.axis, k)


if __name__ == "__main__":
    unittest.main()
