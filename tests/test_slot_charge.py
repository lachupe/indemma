"""tools/lib/slot_charge.py: a command's slot charge is its own measured peak."""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "lib"))
import slot_charge  # noqa: E402


class SlotCharge(unittest.TestCase):
    def test_a_command_never_measured_is_charged_the_default(self):
        self.assertEqual(slot_charge.charge({}, "tests/a_smoke.gd", 8.0), 8.0)

    def test_the_charge_is_the_largest_kept_peak_with_the_margin(self):
        peaks = {"tests/a_smoke.gd": [4000, 10000, 6000]}
        self.assertEqual(slot_charge.charge(peaks, "tests/a_smoke.gd", 8.0), 11.3)

    def test_only_the_last_runs_are_kept(self):
        peaks = {}
        for mb in (20000, 1000, 1000, 1000, 1000, 1000):
            peaks = slot_charge.kept_after(peaks, "k", mb)
        self.assertEqual(len(peaks["k"]), slot_charge.KEPT)
        self.assertNotIn(20000, peaks["k"])

    def test_history_keeps_passed_runs_only(self):
        lines = [
            "2026-12-05T10:00:00 waited=0.1 ran=7.3 code=0 peak=3000 wt=w sha=s cmd=tests/a_smoke.gd",
            "2026-12-05T10:01:00 waited=0.1 ran=7.3 code=1 peak=500 wt=w sha=s cmd=tests/a_smoke.gd",
            "2026-12-05T10:02:00 waited=0.1 ran=2 code=124 peak=900 wt=w sha=s cmd=tests/b_smoke.gd",
            "2026-12-05T10:03:00 waited=0.1 ran=- code=75 peak=- wt=w sha=s cmd=tests/c_smoke.gd",
        ]
        self.assertEqual(slot_charge.from_runs(lines), {"tests/a_smoke.gd": [3000]})

    def test_note_and_seed_write_one_record(self):
        with tempfile.TemporaryDirectory() as folder:
            record = str(Path(folder) / "peaks.json")
            runs = Path(folder) / "runs.log"
            runs.write_text("2026-12-05T10:00:00 waited=0 ran=1 code=0 peak=3000 wt=w sha=s cmd=tests/a_smoke.gd\n")
            self.assertEqual(slot_charge.main(["x", "note", record, "tests/b_smoke.gd", "1200"]), 0)
            self.assertEqual(slot_charge.main(["x", "seed", record, str(runs)]), 0)
            self.assertEqual(json.loads(Path(record).read_text()), {"tests/a_smoke.gd": [3000], "tests/b_smoke.gd": [1200]})

    def test_a_start_fits_the_budget_and_what_is_really_left(self):
        self.assertEqual(slot_charge.admit([], 13.0, 24.0, 8.0, 22.0), "")
        self.assertIn("budget", slot_charge.admit([(13.0, 13.0)], 11.6, 24.0, 8.0, 30.0))
        self.assertEqual(slot_charge.admit([(10.0, 10.0)], 5.0, 24.0, 8.0, 14.0), "")
        self.assertIn("still owed", slot_charge.admit([(10.0, 2.0)], 5.0, 24.0, 8.0, 14.0))
        self.assertIn("still owed", slot_charge.admit([(4.0, 4.0)], 5.0, 24.0, 8.0, 12.0))

    def test_a_holder_gone_or_unknown_counts_the_default_with_nothing_grown(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "charge.0").write_text("999999999 1 3.0\n")
            self.assertEqual(slot_charge.holder(folder, "0", 8.0), (8.0, 0.0))
            self.assertEqual(slot_charge.holder(folder, "1", 8.0), (8.0, 0.0))
            me = os.getpid()
            Path(folder, "charge.2").write_text(f"{me} {slot_charge.start_time(me)} 3.0\n")
            charge, grown = slot_charge.holder(folder, "2", 8.0)
            self.assertEqual(charge, 3.0)
            self.assertGreater(grown, 0.0)


if __name__ == "__main__":
    unittest.main()
