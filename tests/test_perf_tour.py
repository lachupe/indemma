"""The load test tour's table (tools/perf_tour.py, PERF.1): a run's TOUR lines become one row a leg and its total, and
compare applies the rule decided by Fable (2026-11-21): a deciding number counts beyond max(2 x noise, 5 %) with the legs
agreeing in sign, a rerun between 1x and 2x noise, no matter under 1x.

    python3 -m unittest tests.test_perf_tour
"""
import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from types import SimpleNamespace

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import perf_tour  # noqa: E402


def run_text(label: str, stay: list[float]) -> str:
    lines = ["STAMP %s start temp_c=50 cpu_mhz=2000 ac=on load=1.0" % label]
    for index, value in enumerate(stay):
        lines.append("TOUR %s leg=leg%d start=1 rooms=20 walk_fps=30 stay_median=%.1f gpu_ms=10 owners=draw:100" % (label, index, value))
    lines.append("TOUR %s leg=total start=- rooms=100 walk_fps=30 stay_median=%.1f gpu_ms=10 owners=draw:500" % (label, sum(stay) / len(stay)))
    lines.append("STAMP %s end temp_c=60 cpu_mhz=2000 ac=on load=1.0" % label)
    return "\n".join(lines) + "\n"


class PerfTourTable(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.table = os.path.join(self.dir.name, "results.md")

    def tearDown(self) -> None:
        self.dir.cleanup()

    def add(self, label: str, stay: list[float], commit: str) -> None:
        path = os.path.join(self.dir.name, label + ".txt")
        with open(path, "w") as file:
            file.write(run_text(label, stay))
        args = SimpleNamespace(run=path, commit=commit, machine="m", mode="gpu", preset="laptop", caches="warm", table=self.table)
        with redirect_stdout(io.StringIO()):
            self.assertEqual(perf_tour.add(args), 0)

    def verdicts(self, before: str, after: str) -> dict[str, str]:
        out = io.StringIO()
        with redirect_stdout(out):
            perf_tour.compare(SimpleNamespace(before=before, after=after, machine="", noise=5.0, table=self.table))
        found = {}
        for line in out.getvalue().splitlines()[1:]:
            words = line.split()
            found[words[0]] = words[-1] if words[-1] != "matter" else "no matter"
        return found

    def test_one_row_a_leg_and_the_total(self) -> None:
        self.add("PERF.9-before", [20, 20, 20, 20, 20], "aaa")
        rows = perf_tour.rows(perf_tour.Path(self.table))
        self.assertEqual([row["leg"] for row in rows], ["leg0", "leg1", "leg2", "leg3", "leg4", "total"])
        self.assertEqual(rows[-1]["stamp"], "50>60 ac=on")
        self.assertEqual(rows[0]["owners"], "draw:100")

    def test_a_clear_move_counts_and_a_small_one_does_not(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa")
        self.add("after", [15, 15, 15, 15, 21], "bbb")
        self.assertEqual(self.verdicts("before", "after")["stay_median"], "better")
        self.add("same", [20.2, 20.2, 20.2, 20.2, 20.2], "ccc")
        self.assertEqual(self.verdicts("before", "same")["stay_median"], "no matter")

    def test_legs_that_disagree_ask_for_a_rerun(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa")
        self.add("after", [5, 5, 5, 25, 25], "bbb")
        self.assertEqual(self.verdicts("before", "after")["stay_median"], "rerun")


if __name__ == "__main__":
    unittest.main()
