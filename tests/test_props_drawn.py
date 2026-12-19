import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from tools import props_drawn  # noqa: E402


class PropsDrawnTest(unittest.TestCase):
    def sample_table(self):
        return {
            "schema": 2,
            "room_ids": {"mume:1": "115709", "mume:2": "108350"},
            "rooms": {
                "mume:1": [
                    {"id": "baked:bones#0", "prop": "bones", "asked": 32, "placed": 32, "fate": "drawn", "slot": "scatter", "why_not": ""},
                    {"id": "baked:crate#0", "prop": "crate", "asked": 4, "placed": 2, "fate": "partial", "slot": "scatter", "why_not": "no free place in the room"},
                ],
                "mume:2": [
                    {"id": "baked:corpse#0", "prop": "corpse:body", "asked": 4, "placed": 0, "fate": "dropped", "slot": "none", "why_not": "no free place in the room"},
                ],
            },
        }

    def test_fate_classification_and_summary(self):
        table = self.sample_table()
        self.assertEqual(props_drawn.fate_of({"asked": 5, "placed": 5}), "drawn")
        self.assertEqual(props_drawn.fate_of({"asked": 5, "placed": 2}), "partial")
        self.assertEqual(props_drawn.fate_of({"asked": 5, "placed": 0}), "dropped")
        self.assertEqual(props_drawn.silent_drops(table), [])
        summary = props_drawn.summarize(table)
        self.assertEqual(summary["rooms"], 2)
        self.assertEqual(summary["items"], 3)
        self.assertEqual(summary["drawn"], 1)
        self.assertEqual(summary["partial"], 1)
        self.assertEqual(summary["dropped"], 1)
        self.assertEqual(summary["silent"], 0)
        self.assertEqual(summary["reasons"], {"no free place in the room": 2})

    def test_silent_drops_caught(self):
        table = {
            "schema": 2,
            "room_ids": {"mume:9": "999"},
            "rooms": {
                "mume:9": [
                    {"id": "a", "prop": "bones", "asked": 10, "placed": 0, "why_not": ""},
                    {"id": "b", "prop": "corpse", "asked": 4, "placed": 0, "why_not": "not laid, and build() gave no reason"},
                    {"id": "c", "prop": "crate", "asked": 2, "placed": 1, "why_not": ""},
                    {"id": "d", "prop": "barrel", "asked": 2, "placed": 1, "why_not": "no free place in the room"},
                ],
            },
        }
        faults = props_drawn.silent_drops(table)
        self.assertEqual([f["id"] for f in faults], ["a", "b", "c"])
        self.assertEqual(props_drawn.summarize(table)["silent"], 3)

    def test_room_lookup_and_cli_check(self):
        table = self.sample_table()
        self.assertEqual(len(props_drawn.room_rows(table, "115709")), 2)
        self.assertEqual(len(props_drawn.room_rows(table, "mume:2")), 1)
        with tempfile.TemporaryDirectory() as stage:
            good = os.path.join(stage, "good.json.gz")
            with gzip.open(good, "wt", encoding="utf-8") as handle:
                json.dump(table, handle)
            self.assertEqual(props_drawn.main(["--dump=" + good, "--room=115709", "--check"]), 0)
            bad_table = self.sample_table()
            bad_table["rooms"]["mume:2"][0]["why_not"] = ""
            bad = os.path.join(stage, "bad.json")
            with open(bad, "w", encoding="utf-8") as handle:
                json.dump(bad_table, handle)
            self.assertEqual(props_drawn.main(["--dump=" + bad, "--check"]), 1)


if __name__ == "__main__":
    unittest.main()
