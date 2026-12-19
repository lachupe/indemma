"""A model that is a room's way (`way_head`) says where it opens into the way (`mouth`, shares of its box), so the way's lid lies over that
opening on the model and never over the built way's footprint beside it (FIX.1092).

    python3 -m unittest tests.test_way_head_mouths
"""
# reads: none
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class WayHeadMouths(unittest.TestCase):
    def test_every_way_head_says_where_it_opens(self):
        with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        heads = {name: row for name, row in pieces.items() if row.get("way_head")}
        self.assertTrue(heads)
        for name, row in heads.items():
            with self.subTest(piece=name):
                mouth = row.get("mouth")
                self.assertIsInstance(mouth, dict, "a way head without a mouth")
                at, size, rim = mouth["at"], mouth["size"], float(mouth["rim"])
                self.assertEqual((len(at), len(size)), (2, 2))
                for middle, wide in zip(at, size):
                    self.assertGreater(float(wide), 0.0)
                    self.assertGreaterEqual(float(middle) - float(wide) / 2.0, 0.0)
                    self.assertLessEqual(float(middle) + float(wide) / 2.0, 1.0)
                self.assertTrue(0.0 <= rim <= 1.0)


if __name__ == "__main__":
    unittest.main()
