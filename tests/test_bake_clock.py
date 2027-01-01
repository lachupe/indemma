"""The bake's timing lines (FEAT.207 job 0): parts as durations (seconds a part took), not the time since the stage began; one line per stage;
each part of a second or more with the cores it kept busy (FEAT.223 measure)."""
import os
import subprocess
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import common  # noqa: E402


class ClockTests(unittest.TestCase):
    def test_laps_are_durations_not_since_start(self):
        ticks = iter([100.0, 102.0, 105.5, 105.5])         # made at 100, first part ends 102, second 105.5, line asked at 105.5
        cpu = iter([10.0, 12.0, 22.5, 22.5])               # 2 CPU seconds in 2 s (one core), 10.5 in 3.5 s (three)
        with mock.patch.object(common.time, "monotonic", lambda: next(ticks)), mock.patch.object(common, "cpu_seconds", lambda: next(cpu)):
            clock = common.Clock()
            clock.lap("specs")
            clock.lap("fine.fine_field")
            line = clock.line("fine stamp (real pass)")
        self.assertEqual(clock.parts, {"specs": 2.0, "fine.fine_field": 3.5})      # 3.5, never 5.5 (the time since the start)
        self.assertEqual(line, "  clock fine stamp (real pass): specs 2.0s x1.0, fine.fine_field 3.5s x3.0, total 5.5s x2.3")

    def test_a_part_lapped_twice_adds_up(self):
        ticks = iter([0.0, 1.0, 3.0])
        with mock.patch.object(common.time, "monotonic", lambda: next(ticks)), mock.patch.object(common, "cpu_seconds", lambda: 0.0):
            clock = common.Clock()
            clock.lap("a")
            clock.lap("a")
        self.assertEqual(clock.parts, {"a": 3.0})

    def test_summary_lists_every_part_of_the_stage(self):
        parts = {"context": 1.0, "solve": 31.5, "tiles": 12, "note": "x", "flag": True}
        line = common.durations_line("surface (release; 3 of 9 tiles solved)", parts, 40.0)
        self.assertEqual(line, "  clock surface (release; 3 of 9 tiles solved): context 1.0s, solve 31.5s, tiles 12.0s, total 40.0s")
        self.assertEqual(common.durations_line("x", {}), "  clock x: no parts")

    def test_cores_shown_for_a_second_or_more(self):
        line = common.durations_line("t", {"a": 2.0, "b": 0.4, "c": 4.0}, cpu={"a": 6.0, "b": 0.4})
        self.assertEqual(line, "  clock t: a 2.0s x3.0, b 0.4s, c 4.0s")      # b under a second, c with no CPU known: no cores

    @unittest.skipUnless(os.path.exists("/proc/self/task"), "the process tree's CPU is read from /proc")
    def test_cpu_counts_a_live_child(self):
        read, write = os.pipe()
        pid = os.fork()
        if pid == 0:                                        # a child busy for about 0.4 s of CPU, then waiting to be told to end
            os.close(write)
            end = common.time.process_time() + 0.4
            while common.time.process_time() < end:
                pass
            os.read(read, 1)
            os._exit(0)
        os.close(read)
        began = common.cpu_seconds()
        common.time.sleep(0.8)
        busy = common.cpu_seconds() - began                 # the child alive and not reaped: read through /proc
        os.write(write, b"x")
        os.waitpid(pid, 0)
        self.assertGreater(busy, 0.25)


class StageClocksTests(unittest.TestCase):
    def test_parts_and_timed_print_the_clock_line(self):
        from bake.shared import stage_clocks
        ticks = iter([0.0, 2.0, 2.0, 5.0, 5.0, 6.0])
        said = []
        with mock.patch.object(stage_clocks.time, "monotonic", lambda: next(ticks)), mock.patch.object(stage_clocks, "cpu_seconds", lambda: 0.0):
            parts = stage_clocks.Parts()
            with parts.part("a"):
                pass
            with parts.part("b"):
                pass
            self.assertEqual(stage_clocks.timed(said.append, "t", "p", lambda x: x + 1, 1), 2)
        self.assertEqual(parts.line("after"), "  clock after: a 2.0s x0.0, b 3.0s x0.0")
        self.assertEqual(said, ["  clock t: p 1.0s x0.0"])

    def test_a_process_says_how_long_it_ran_before_its_work_began(self):
        from bake.shared import stage_clocks
        script = "import time; time.sleep(0.6); from bake.shared import stage_clocks; print(stage_clocks.process_age()); print(stage_clocks.begun('of a start'))"
        began = common.time.monotonic()
        age, line = subprocess.run([sys.executable, "-c", script], cwd=ROOT, capture_output=True, text=True, check=True, timeout=120).stdout.splitlines()
        self.assertGreaterEqual(float(age), 0.6)
        self.assertLessEqual(float(age), common.time.monotonic() - began + 0.1)
        self.assertRegex(line, r"^  clock of a start: process and imports [0-9.]+s")
        self.assertGreater(stage_clocks.process_age(), 0.0)


if __name__ == "__main__":
    unittest.main()
