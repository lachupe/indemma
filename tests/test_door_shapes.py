"""FIX.448: bake/tools/door_shapes_check.py judge() holds a door's leaf to its frame's shape and to a material; rules over made-up entrances."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tools import door_shapes_check as ck  # noqa: E402


def faults(frame, leaf, material="timber"):
    return ck.judge({"frame": frame, "leaf": leaf, "material": material})


class DoorShapes(unittest.TestCase):
    def test_matching_shapes_pass(self):
        for frame, leaf in (("kit_doorway", "kit"), ("kit_doorway", "pair"), ("kit_doorway", "iron_gate"), ("posts_lintel", "plank"),
                            ("posts", "field_gate"), ("recess", "boulder"), ("none", "plank"), ("arch", "none")):
            self.assertEqual(faults(frame, leaf), [], (frame, leaf))

    def test_square_leaf_in_an_arch_and_arched_leaf_in_a_square_frame_fail(self):
        self.assertTrue(faults("arch", "plank"))
        self.assertTrue(faults("kit_doorway", "slab"))
        self.assertTrue(faults("posts_lintel", "kit"))
        self.assertTrue(faults("recess", "pair"))

    def test_no_material_or_unknown_leaf_is_grey_or_generic(self):
        self.assertTrue(faults("none", "plank", ""))
        self.assertTrue(faults("none", "grey_slab"))


if __name__ == "__main__":
    unittest.main()
