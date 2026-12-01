"""Checks tools/faine_order.py: the rows of Faine's lists in his own order, the order FEAT.24's loot icons rank by.

    python3 -m unittest tests.test_faine_order
"""
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import faine_order  # noqa: E402


class FaineOrderTest(unittest.TestCase):
    def test_file_is_what_the_saved_lists_give(self):
        with open(faine_order.OUTPUT, encoding="utf-8") as f:
            written = json.load(f)
        self.assertEqual(written, json.loads(json.dumps(faine_order.document(), ensure_ascii=False)),
                         "data/items/faine_order.json is out of date: run tools/faine_order.py")

    def test_rows_keep_each_lists_own_order(self):
        lists = faine_order.lists()
        # A sword listed for two hands first and again among the slashing weapons keeps its row in each.
        self.assertEqual(lists["Slashing Weapons"][:3], ["black sword", "great black scimitar", "broad elven blade"])
        self.assertEqual(lists["Two-Handed Weapons"][0], "great black scimitar")
        self.assertEqual(lists["Crushing Weapons"][0], "hammer of belegost")
        self.assertEqual(lists["Head"][:2], ["dragonhelm", "silver morion"])
        self.assertEqual(lists["Shields"][0], "tower shield")
        self.assertEqual(lists["Bucklers"][0], "black buckler")
        self.assertNotIn("", lists)


if __name__ == "__main__":
    unittest.main()
