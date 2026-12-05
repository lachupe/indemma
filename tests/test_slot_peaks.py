"""tools/slot_peaks.py reads the peak= column of godot-slots/runs.log (PERF.51 slot rule B)."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import slot_peaks  # noqa: E402


class SlotPeaks(unittest.TestCase):
    LINES = [
        "2026-12-04T10:00:00 waited=0.1 ran=7.3 code=0 wt=w sha=s cmd=tests/a_smoke.gd",
        "2026-12-05T10:00:00 waited=0.1 ran=7.3 code=0 peak=3000 wt=w sha=s cmd=tests/a_smoke.gd",
        "2026-12-05T10:01:00 waited=0.1 ran=7.3 code=1 peak=5000 wt=w sha=s cmd=tests/a_smoke.gd",
        "2026-12-05T10:02:00 waited=0.1 ran=- code=75 peak=- wt=w sha=s cmd=tests/b_smoke.gd",
        "2026-12-05T10:03:00 waited=0.1 ran=2 code=0 peak=12 exclusive=1 wt=w sha=s cmd=import",
    ]

    def test_only_lines_with_a_figure_count(self):
        self.assertEqual(slot_peaks.peaks(self.LINES), {"tests/a_smoke.gd": [3000, 5000], "import": [12]})

    def test_since_drops_older_lines(self):
        self.assertEqual(slot_peaks.peaks(self.LINES, "2026-12-05T10:01"), {"tests/a_smoke.gd": [5000], "import": [12]})

    def test_the_table_has_a_row_per_command_and_one_for_every_script(self):
        rows = slot_peaks.table(slot_peaks.peaks(self.LINES), 10)
        self.assertEqual(len(rows), 4)
        self.assertTrue(rows[1].endswith("tests/a_smoke.gd"))
        self.assertIn("5000", rows[1])
        self.assertTrue(rows[-1].endswith("every --script run"))


if __name__ == "__main__":
    unittest.main()
