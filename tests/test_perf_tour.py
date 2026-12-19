"""The load test tour's table (tools/perf_tour.py, PERF.1): a run's TOUR lines become one row a leg and its total, and
compare applies the rule decided by Fable (2026-11-21): a deciding number counts beyond max(2 x noise, 5 %) with the legs
agreeing in sign, a rerun between 1x and 2x noise, no matter under 1x.

    python3 -m unittest tests.test_perf_tour
"""
import contextlib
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

    def add(self, label: str, stay: list[float], commit: str, method: str = "forward_plus", display: str = "cage") -> None:
        path = os.path.join(self.dir.name, label + ".txt")
        with open(path, "w") as file:
            file.write(run_text(label, stay))
        args = SimpleNamespace(run=path, commit=commit, machine="m", mode="gpu", preset="laptop", caches="warm",
                               method=method, display=display, table=self.table)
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

    def test_a_tour_that_read_models_after_play_fails(self) -> None:
        path = os.path.join(self.dir.name, "late.txt")
        with open(path, "w") as file:
            file.write(run_text("late", [20.0]) + "MODELS_LATE late read_after_play=2 ready=true\n")
        args = SimpleNamespace(run=path, commit="c", machine="m", mode="gpu", preset="laptop", caches="warm",
                               method="forward_plus", display="cage", table=self.table)
        with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(perf_tour.add(args), 1)
        self.assertFalse(os.path.exists(self.table))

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

    def test_two_renderers_are_not_compared(self) -> None:
        # PERF.50: a Mobile run against a Forward+ one measures the renderer, not the change.
        self.add("before", [20, 20, 20, 20, 20], "aaa", method="mobile")
        self.add("after", [15, 15, 15, 15, 15], "bbb")
        self.assertEqual(self.verdicts("before", "after"), {})
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[-1]["method"], "forward_plus")
        self.assertEqual(perf_tour.method_of({"method": ""}), "mobile")   # a row from before the column

    def test_two_displays_are_not_compared(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa", display="xvfb")
        self.add("after", [15, 15, 15, 15, 15], "bbb")
        self.assertEqual(self.verdicts("before", "after"), {})
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[-1]["display"], "cage")

    def test_legs_that_disagree_ask_for_a_rerun(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa")
        self.add("after", [5, 5, 5, 25, 25], "bbb")
        self.assertEqual(self.verdicts("before", "after")["stay_median"], "rerun")


if __name__ == "__main__":
    unittest.main()


class PerfTourHeld(unittest.TestCase):
    """PERF.50: the held columns are added at the end; a table written before them keeps its rows, gains the header,
    and its old rows read with those cells empty."""

    def test_an_older_table_gains_the_held_columns(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            table = os.path.join(folder, "results.md")
            old = perf_tour.COLUMNS[:perf_tour.COLUMNS.index("held_median")]
            row = ["2026-11-21", "aaa", "before", "m", "gpu", "full", "warm", "total"] + ["1"] * (len(old) - 8)
            with open(table, "w") as file:
                file.write(perf_tour.HEADER + "| " + " | ".join(old) + " |\n|" + "---|" * len(old) + "\n"
                           + "| " + " | ".join(row) + " |\n")
            run = os.path.join(folder, "after.txt")
            with open(run, "w") as file:
                file.write("TOUR after leg=total start=- rooms=10 stay_median=9 held_median=4.0 held_p99=20.0 "
                           "held_worst=120.0 held_over15=3 held_over33=2 held_over100=1 owners=-\n")
            args = SimpleNamespace(run=run, table=table, commit="bbb", machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual(len(read), 2)
            self.assertEqual(read[0]["held_over100"], "")
            self.assertEqual(read[1]["held_over100"], "1")
            with open(table) as file:
                self.assertEqual(file.read().count("| date |"), 1)
            self.assertIn("held_over100 |", open(table).read().splitlines()[len(perf_tour.HEADER.splitlines())])


class PerfTourDelay(unittest.TestCase):
    def test_a_run_s_delay_columns_reach_the_table(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            table = os.path.join(folder, "results.md")
            run = os.path.join(folder, "after.txt")
            with open(run, "w") as file:
                file.write("TOUR after leg=total start=- rooms=10 stay_median=9 send_n=4 send_median=0.2 send_p95=0.9 "
                           "send_worst=1.5 send_late=0 show_n=30 show_median=6.0 show_p95=14.0 show_worst=41.0 owners=-\n")
            args = SimpleNamespace(run=run, table=table, commit="bbb", machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual((read[0]["send_p95"], read[0]["show_p95"], read[0]["send_late"]), ("0.9", "14.0", "0"))
