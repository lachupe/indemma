"""B7 (bake/tools/ground_census.py): the walks the census reads are the exits on the level with a fixed partner; a one-way RANDOM or SPECIAL
exit leads nowhere fixed and is no walk on the land (bake/edges/doorways.py NO_WALK)."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tools import ground_census as gc  # noqa: E402


class LevelExits(unittest.TestCase):
    def test_a_random_one_way_is_no_walk(self):
        edges = [{"a": "1", "b": "2", "passage": "level", "dir_a": "east"},
                 {"a": "3", "b": "4", "passage": "level", "dir_a": "north", "one_way": True, "one_way_kind": "random-or-special"},
                 {"a": "5", "b": "6", "passage": "level", "dir_a": "south", "one_way": True, "one_way_kind": "far-jump"},
                 {"a": "2", "b": "1", "passage": "level", "dir_a": "west"}]
        self.assertEqual(gc.level_exits(edges), [("1", "e", "2"), ("5", "s", "6")])


if __name__ == "__main__":
    unittest.main()
