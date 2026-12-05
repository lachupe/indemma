"""FIX.925 (ADR 0212): what an exit of the map is, one rule in both languages. bake/exit_rule.py, through bake/mapxml.py's reading of
the made-up map tests/fixtures/parity/exit_rule.xml (one exit for each flag MMapper writes), answers every exit as
tests/fixtures/parity/exit_rule.json says; tests/exit_rule_smoke.gd holds ExitRule and MapCatalogue to the same rows.

    python3 -m unittest tests.test_exit_rule
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import exit_rule, mapxml, side_record  # noqa: E402
from tools import mm2_xml  # noqa: E402

FOLDER = os.path.join(ROOT, "tests", "fixtures", "parity")


def fixture():
    with open(os.path.join(FOLDER, "exit_rule.json"), encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc, os.path.join(FOLDER, doc["map"])


class ExitRuleParity(unittest.TestCase):
    def setUp(self):
        self.doc, self.map = fixture()
        self.rooms = mapxml.read_map(self.map)

    def exits(self):
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                yield "%s:%s" % (rid, direction), to, flags

    def test_every_exit_of_the_map_is_a_row(self):
        self.assertEqual(sorted(key for key, _to, _flags in self.exits()), sorted(self.doc["rows"]))

    def test_rows(self):
        for key, to, flags in self.exits():
            row = self.doc["rows"][key]
            self.assertEqual(flags, row["flags"], key)
            self.assertEqual(exit_rule.is_exit(flags), row["exit"], key)
            self.assertEqual(exit_rule.unlisted(flags), row["unlisted"], key)
            self.assertEqual(exit_rule.targets(flags, to, self.rooms), row["targets"], key)

    def test_the_map_holds_each_exit_flag(self):
        """Every flag MMapper writes (tools/mm2_xml.py; EXIT written inverted, as NO_EXIT) is on some exit of the map."""
        written = {"NO_EXIT" if flag == "EXIT" else flag for flag in mm2_xml.EXIT_FLAGS}
        held = {flag for row in self.doc["rows"].values() for flag in row["flags"]}
        self.assertEqual(written - held, set())

    def test_the_side_letters_ask_the_rule(self):
        """side_record.exit_targets() (heights.json's side letters) travels every exit the rule calls one, but a door it leaves to the
        exit-features layer (a hidden one); a NO_MATCH way is walked (FIX.925)."""
        for rid, room in self.rooms.items():
            for direction, to, flags in room["exits"]:
                if "DOOR" in flags:
                    continue
                self.assertEqual(side_record.exit_targets((direction, to, flags, [])), exit_rule.targets(flags, to), (rid, direction))
        self.assertEqual(side_record.exit_kind([("north", ["2"], ["NO_MATCH"], [])], "n"), "walk")


if __name__ == "__main__":
    unittest.main()
