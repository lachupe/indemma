"""bake/shared/slot_charge.py: a command's slot charge is its own measured peak."""
import contextlib
import io
import json
import os
import tempfile
import unittest
from pathlib import Path

from bake.shared import slot_charge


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
            self.assertEqual(slot_charge.main(["x", "note", record, "tests/b_smoke.gd", "1200", "0", "4.5"]), 0)
            self.assertEqual(slot_charge.main(["x", "seed", record, str(runs)]), 0)
            self.assertEqual(json.loads(Path(record).read_text()), {"tests/a_smoke.gd": [3000], "tests/b_smoke.gd": [1200]})

    def test_a_start_fits_the_budget_and_what_is_really_left(self):
        self.assertEqual(slot_charge.admit([], 13.0, 24.0, 8.0, 22.0), "")
        self.assertIn("budget", slot_charge.admit([(13.0, 13.0)], 11.6, 24.0, 8.0, 30.0))
        self.assertEqual(slot_charge.admit([(10.0, 10.0)], 5.0, 24.0, 8.0, 14.0), "")
        self.assertIn("still owed", slot_charge.admit([(10.0, 2.0)], 5.0, 24.0, 8.0, 14.0))
        self.assertIn("still owed", slot_charge.admit([(4.0, 4.0)], 5.0, 24.0, 8.0, 12.0))

    def test_alone_the_budget_does_not_refuse_but_free_memory_does(self):
        self.assertEqual(slot_charge.admit([], 9.2, 4.5, 8.0, 25.0), "")
        self.assertIn("under this 9.2 GB", slot_charge.admit([], 9.2, 4.5, 8.0, 12.0))

    def test_memory_the_holders_have_is_told_from_memory_others_have(self):
        self.assertTrue(slot_charge.held_elsewhere([], 12.0, 8.0, 12.0))
        self.assertFalse(slot_charge.held_elsewhere([(10.0, 9.0)], 12.0, 8.0, 12.0))
        self.assertTrue(slot_charge.held_elsewhere([(10.0, 9.0)], 12.0, 8.0, 10.0))
        self.assertTrue(slot_charge.held_elsewhere([(10.0, 9.0)], 12.0, 8.0, 12.0, [(3.0, 0.0)]))

    def test_a_charge_the_machine_can_never_offer_is_told_apart(self):
        with tempfile.TemporaryDirectory() as folder:
            meminfo = Path(folder, "meminfo")
            meminfo.write_text("MemTotal: 31457280 kB\nMemAvailable: 10485760 kB\n")
            for own, reserve, code in (("2", "8", 0), ("10", "8", 4), ("10", "0", 0), ("22.1", "8", 4), ("30", "8", 4), ("30.1", "8", 3), ("30.1", "0", 3)):
                out = io.StringIO()
                with contextlib.redirect_stdout(out):
                    got = slot_charge.main(["x", "admit", folder, own, "24", reserve, "4.5", str(meminfo)])
                self.assertEqual(got, code, f"{own} GB, {reserve} kept: {out.getvalue()}")
            self.assertIn("never", out.getvalue())

    def charged(self, record, key="k", default="4.5"):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            slot_charge.main(["x", "charge", record, key, default])
        return float(out.getvalue())

    def test_a_failed_run_only_raises_the_charge(self):
        with tempfile.TemporaryDirectory() as folder:
            record = str(Path(folder) / "peaks.json")
            slot_charge.note(record, "k", 8000, True, 4.5)
            self.assertEqual(self.charged(record), 9.0)
            slot_charge.note(record, "k", 500, False, 4.5)
            self.assertEqual(self.charged(record), 9.0)
            slot_charge.note(record, "k", 20000, False, 4.5)
            self.assertEqual(self.charged(record), 22.5)
            slot_charge.note(record, "new", 3000, False, 4.5)
            self.assertEqual(self.charged(record, "new"), 4.5)
            slot_charge.note(record, "new", 8000, False, 4.5)
            self.assertEqual(self.charged(record, "new"), 9.0)

    def test_the_charge_a_failed_run_raised_falls_after_five_passed_runs(self):
        with tempfile.TemporaryDirectory() as folder:
            record = str(Path(folder) / "peaks.json")
            for mb in (8000, 7000, 6000, 5000, 4000):
                slot_charge.note(record, "k", mb, True, 4.5)
            slot_charge.note(record, "k", 16000, False, 4.5)
            charges = []
            for _ in range(slot_charge.KEPT):
                charges.append(self.charged(record))
                slot_charge.note(record, "k", 4000, True, 4.5)
            self.assertEqual(charges, [18.0] * slot_charge.KEPT)
            self.assertEqual(slot_charge.load(record)["k"], [4000] * slot_charge.KEPT, "the failed peak took no passed run's place")
            self.assertEqual(self.charged(record), 4.5)

    def test_the_charge_a_failed_run_raised_falls_though_nothing_can_start(self):
        with tempfile.TemporaryDirectory() as folder:
            record = str(Path(folder) / "peaks.json")
            slot_charge.note(record, "k", 8000, True, 4.5)
            slot_charge.note(record, "k", 26000, False, 4.5)
            for left in (4, 3, 2, 1, 0):
                self.assertEqual(self.charged(record), 29.2)
                said = slot_charge.gave_up(record, "k", 4.5)
                self.assertIn("26000 MB in a failed run", said)
                self.assertIn(f"{left} more tries", said)
            self.assertEqual(self.charged(record), 9.0)
            self.assertIn("8000 MB in a passed run", slot_charge.gave_up(record, "k", 4.5))
            self.assertEqual(self.charged(record), 9.0, "giving up never lowers what passed runs needed")

    def test_locked_slots_keep_the_default_charge_without_a_live_record(self):
        with tempfile.TemporaryDirectory() as folder:
            stale = Path(folder, "charge.0")
            stale.write_text("999999999 1 3.0\n")
            me = os.getpid()
            active = Path(folder, "charge.2")
            active.write_text(f"{me} {slot_charge.start_time(me)} 3.0\n")
            *defaults, measured = slot_charge.holders(folder, ["0", "1", "2"], 8.0)
            self.assertEqual(defaults, [(8.0, 0.0), (8.0, 0.0)])
            self.assertFalse(stale.exists())
            self.assertTrue(active.exists())
            charge, grown = measured
            self.assertEqual(charge, 3.0)
            self.assertGreater(grown, 0.0)


if __name__ == "__main__":
    unittest.main()
