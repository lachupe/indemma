"""A room inside a tree trunk (FEAT.657, fact room.trunk, bake/cave_shell/tone.py trunks_of()): the rules on made-up rooms, and the same
rules held by every trunk the shipped map's words make.

    python3 -m pytest tests/test_cave_shell_trunk.py
"""
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import tone  # noqa: E402


def room(name, desc, exits=None, place=(0.0, 0.0)):
    return name, desc, exits or {}, place


class TrunkWords(unittest.TestCase):
    def hollow(self, name, desc):
        return tone.trunk_of_text(name, desc)[0]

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
        out = tone.trunks_of({"a": room("Inside a Fallen Tree", "Inside this tree, fallen long ago, the wood is soft.", {"north": ["x"], "south": ["y"]}),
                              "b": room("Inside an Oak", "You stand inside the old oak.", {"east": ["z"]})})
        self.assertTrue(out["a"].lying)
        self.assertFalse(out["b"].lying)
        self.assertIsNone(out["b"].axis)

    def test_a_lone_lying_hollow_runs_along_its_level_exits(self):
        out = tone.trunks_of({"a": room("Inside a Fallen Tree", "Inside this tree, fallen long ago.", {"north": ["x"], "south": ["y"], "up": ["u"]})})
        self.assertEqual(out["a"].axis, (0.0, 1.0))

    def test_hollows_joined_by_level_exits_only_lie_along_the_line_of_their_places(self):
        rooms = {"a": room("Inside a Trunk", "Inside the dark trunk.", {"east": ["b"]}, (0.0, 0.0)),
                 "b": room("Inside a Trunk", "Inside the dark trunk.", {"west": ["a"], "east": ["c"]}, (1.0, 1.0)),
                 "c": room("Inside a Trunk", "Inside the dark trunk.", {"west": ["b"]}, (2.0, 2.0))}
        out = tone.trunks_of(rooms)
        self.assertTrue(all(out[k].lying for k in rooms))
        self.assertEqual(out["a"].members, ("a", "b", "c"))
        np.testing.assert_allclose(out["a"].axis, (np.sqrt(0.5), np.sqrt(0.5)))

    def test_hollows_joined_up_and_down_stand_as_one_shaft(self):
        out = tone.trunks_of({"low": room("Inside a Tree", "Inside the tree.", {"up": ["high"], "west": ["out"]}),
                              "high": room("Inside a Tree", "Inside the tree, higher.", {"down": ["low"]})})
        self.assertFalse(out["low"].lying)
        self.assertIs(out["low"], out["high"])
        self.assertEqual(out["high"].members, ("high", "low"))

    def test_the_fall_named_beside_a_lying_trunk_puts_its_root_at_the_other_end(self):
        rooms = {"by": room("By a Fallen Oak", "A huge oak has fallen westwards. Its hollow trunk crosses the crevice.", {"west": ["a"]}, (2.0, 0.0)),
                 "a": room("An Oaken Trunk", "Inside the dark, fallen trunk the air is moist.", {"east": ["by"], "west": ["b"]}, (1.0, 0.0)),
                 "b": room("A Trunk", "Inside the trunk it is tight.", {"east": ["a"]}, (0.0, 0.0))}
        out = tone.trunks_of(rooms)
        self.assertNotIn("by", out)
        self.assertEqual(out["a"].axis, (1.0, 0.0))
        self.assertEqual(out["a"].root, (1.0, 0.0))


class ShippedTrunks(unittest.TestCase):
    def test_every_trunk_of_the_shipped_map_holds_the_rules(self):
        from bake.shared.mapxml import default_map, read_map
        world = read_map(default_map())
        rooms = {k: (r["name"], r["desc"], {d: t for d, t, _ in r["exits"]}, (r["x"], -r["y"])) for k, r in world.items()}
        out = tone.trunks_of(rooms)
        for k, trunk in out.items():
            self.assertIn(k, trunk.members)
            self.assertTrue(tone.trunk_of_text(*rooms[k][:2])[0], k)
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
