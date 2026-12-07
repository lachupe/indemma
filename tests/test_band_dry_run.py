"""The band dry run (bake/tools/band_dry_run.py): verify limits a package changed, judged on today's shipped world before its bake.

    python3 -m unittest tests/test_band_dry_run.py
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.tools import band_dry_run  # noqa: E402

ROW = {"base": 10, "basis": "landed", "side": "most", "warn": 0, "fail": 0, "why": "x"}


class BandDryRunTest(unittest.TestCase):
    def test_only_new_or_changed_rows(self):
        old = {"a": dict(ROW), "b": dict(ROW)}
        new = {"a": dict(ROW), "b": dict(ROW, base=5), "c": dict(ROW), "d": dict(ROW, why="new words only")}
        old["d"] = dict(ROW)
        self.assertEqual(sorted(band_dry_run.changed_rows(old, new)), ["b", "c"])

    def test_a_base_lowered_below_todays_count_warns(self):
        changed = {"b": (dict(ROW), dict(ROW, base=5))}
        kinds = [k for k, _n, _l in band_dry_run.findings(changed, {"b": 8})]
        self.assertEqual(kinds, ["warn"])
        self.assertIn("base 5 set below today's world count 8", band_dry_run.findings(changed, {"b": 8})[0][2])

    def test_a_lowered_base_today_already_meets_is_quiet(self):
        self.assertEqual(band_dry_run.findings({"b": (dict(ROW), dict(ROW, base=5))}, {"b": 4}), [])

    def test_a_claimed_lowering_is_a_note(self):
        changed = {"b": (dict(ROW), dict(ROW, base=0, lowers="route A removes the cause"))}
        self.assertEqual([k for k, _n, _l in band_dry_run.findings(changed, {"b": 8})], ["note"])

    def test_least_side_and_new_rows(self):
        changed = {"c": (None, dict(ROW, side="least", base=100))}
        found = band_dry_run.findings(changed, {"c": 90})
        self.assertEqual(found[0][0], "warn")
        self.assertIn("above", found[0][2])

    def test_rows_without_a_count_are_named_unmeasured(self):
        self.assertEqual(band_dry_run.findings({"x": (None, dict(ROW))}, {})[0][0], "unmeasured")


if __name__ == "__main__":
    unittest.main()
