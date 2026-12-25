"""The reads recorder's tokens for what is not a room (bake/room_rules/room_facts/reads.py): a Keyed dict's reads name its piece kind's
key, and a Checked source's reads are kept by value, asked again and found moved only where the value now differs.

    python3 -m unittest tests.test_read_tokens
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.room_rules.room_facts import reads  # noqa: E402


def read(fn):
    reads.begin()
    try:
        fn()
    finally:
        found = reads.end()
    return found


class Keyed(unittest.TestCase):
    def test_every_read_by_key_names_the_kind_and_key(self):
        held = reads.Keyed("land_answer:", {"a": 1})
        self.assertEqual(read(lambda: (held.get("a"), "b" in held, held["a"])), {"land_answer:a", "land_answer:b"})

    def test_a_copy_still_reads(self):
        held = reads.Keyed("k:", {"a": 1}).copy()
        self.assertEqual(read(lambda: held.get("a")), {"k:a"})


class Checked(unittest.TestCase):
    def test_a_value_read_moves_only_when_its_source_answers_other(self):
        values = {"x": 1, "y": 2}
        first = reads.Checked({"v": values.get})
        kept = first.digests({"v:x", "v:y", "7"})
        self.assertEqual(set(kept), {"v:x", "v:y"})
        values["y"] = 3
        self.assertEqual(reads.Checked({"v": values.get}).moved(kept), {"v:y"})

    def test_a_read_of_no_source_raises(self):
        with self.assertRaises(reads.UnknownSource):
            reads.Checked({}).moved({"gone:1": "0"})

    def test_asking_a_source_again_reads_nothing(self):
        checked = reads.Checked({"v": lambda key: read(lambda: reads.touch("inner"))})
        self.assertEqual(read(lambda: checked.digests({"v:x"})), set())


class LandReads(unittest.TestCase):
    def laid(self, height):
        land = type("Land", (), {"at": lambda self, x, z: height, "plates": {}, "fixed": {}, "water_rooms": {}})()
        index = {(0, 0, 0): ["1"]}
        return land_layout.LandLayout({"1": {}}, {"1": {}}, {"_world_cells": index}, land, {"1": (0, 0, 0)})

    def test_the_land_and_a_world_cell_are_read_by_value(self):
        laid = self.laid(1.0)
        found = read(lambda: (laid.at(16.0, -8.0), laid.index_of("").get((0, 0, 0)), laid.is_fixed("1")))
        self.assertEqual(found, {"land_at:16.0,-8.0", "cell_rooms:|0,0,0", "land_fixed:1"})
        kept = reads.Checked(laid.sources()).digests(found)
        self.assertEqual(reads.Checked(self.laid(1.0).sources()).moved(kept), set())
        self.assertEqual(reads.Checked(self.laid(2.0).sources()).moved(kept), {"land_at:16.0,-8.0"})

    def test_a_room_that_goes_up_a_tree_wakes_who_asked(self):
        laid = self.laid(1.0)
        kept = reads.Checked(laid.sources()).digests(read(lambda: laid.is_aloft("1")))
        self.assertEqual(set(kept), {"land_aloft:1"})
        up = self.laid(1.0)
        up.land.fixed = {"1": {"floor": 5.0, "kind": "aloft"}}
        self.assertEqual(reads.Checked(up.sources()).moved(kept), {"land_aloft:1"})


if __name__ == "__main__":
    unittest.main()
