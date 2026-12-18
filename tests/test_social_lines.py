"""The mapper's social table and data/socials/socials.json stay one (FIX.361): tools/social_lines.py makes the table from
socials.json, and the table in the indemma-libs checkout is what it makes."""
import copy
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import social_lines  # noqa: E402

TABLE = {"socials": [
    {"name": "bow", "lines": [{"form": "alone", "text": "{actor} bows deeply."},
                              {"form": "other", "text": "{actor} bows before {target}."}]},
    {"name": "say", "lines": [{"form": "you", "text": "{actor} says \"hi\" to you."}]},
]}


class Synthetic(unittest.TestCase):
    def test_the_table_made_reads_back_as_the_rows(self):
        text = social_lines.render(TABLE)
        self.assertEqual(social_lines.table_rows(text), social_lines.rows(TABLE))
        self.assertEqual(social_lines.difference(TABLE, text), "")

    def test_a_social_reworded_on_one_side_is_a_difference(self):
        text = social_lines.render(TABLE)
        changed = copy.deepcopy(TABLE)
        changed["socials"][0]["lines"][1]["text"] = "{actor} bows to {target}."
        self.assertIn("row 2", social_lines.difference(changed, text))

    def test_a_social_added_on_one_side_is_a_difference(self):
        text = social_lines.render(TABLE)
        added = copy.deepcopy(TABLE)
        added["socials"].append({"name": "wave", "lines": [{"form": "alone", "text": "{actor} waves."}]})
        self.assertIn("4 rows, the table has 3", social_lines.difference(added, text))


class Shipped(unittest.TestCase):
    def test_the_mappers_table_is_what_socials_json_makes(self):
        path = social_lines.libs_table()
        if not os.path.exists(path):
            self.skipTest("no indemma-libs checkout")
        with open(social_lines.SOCIALS, encoding="utf-8") as handle:
            table = json.load(handle)
        with open(path, encoding="utf-8") as handle:
            said = social_lines.difference(table, handle.read())
        self.assertEqual(said, "", "%s; run python3 tools/social_lines.py write and commit the table in indemma-libs" % said)


if __name__ == "__main__":
    unittest.main()
