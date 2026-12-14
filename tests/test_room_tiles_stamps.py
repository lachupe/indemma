import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.room_tiles import kinds  # noqa: E402
from bake.tiles import pack  # noqa: E402


class StampRows(unittest.TestCase):
    def test_every_code_stamp_of_the_tree_packs_into_a_stamp_row(self):
        for name, value in kinds.code_stamp().items():
            with self.subTest(name):
                self.assertEqual(len(pack.stamp_sha(name, value)), 32)

    def test_a_view_sum_packs_as_its_sha(self):
        self.assertEqual(pack.stamp_sha("found", "read:" + "ab" * 32), bytes.fromhex("ab" * 32))

    def test_anything_else_is_refused(self):
        for value in ("missing", "read:xyz", "ab" * 31, "AB" * 32):
            with self.subTest(value), self.assertRaises(ValueError):
                pack.stamp_sha("x", value)


if __name__ == "__main__":
    unittest.main()
