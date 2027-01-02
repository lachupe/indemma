"""tests/shared_split.py reads the shared runner's log line by line and keeps at most KEEP_BYTES of a test's own log
(FIX.894: a spewing test wrote 24.8 GB and a whole read took 20.8 GB of memory); a run stopped at the cap (exit 141)
fails its test as RUNAWAY."""
import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("shared_split", HERE / "shared_split.py")
shared_split = importlib.util.module_from_spec(spec)
spec.loader.exec_module(shared_split)


def run(log_text: str, names: list[str], code: int, keep: int = 1 << 20) -> Path:
    out = Path(tempfile.mkdtemp())
    log = out / "run.log"
    log.write_text(log_text)
    listing = out / "list.txt"
    listing.write_text("".join(n + "\n" for n in names))
    old_keep, old_argv = shared_split.KEEP_BYTES, sys.argv
    shared_split.KEEP_BYTES = keep
    sys.argv = ["shared_split.py", str(log), str(listing), str(code), str(out)]
    try:
        shared_split.main()
    finally:
        shared_split.KEEP_BYTES, sys.argv = old_keep, old_argv
    return out


class SharedSplit(unittest.TestCase):
    def test_tests_get_their_logs_and_results(self):
        text = ("banner\n@@shared begin a\nline a\n@@shared end a 0 1.2 5\n"
                "drain\n@@shared begin b\nline b\n@@shared end b 1 2.0 7 3 1\n")
        out = run(text, ["a", "b"], 0)
        self.assertEqual((out / "a.log").read_text(), "banner\nline a\n")
        self.assertEqual((out / "b.log").read_text(), "banner\nline b\n")
        self.assertEqual((out / "results.txt").read_text(), "a 0 1s\nb 1 2s errors=3 late=1\n")
        self.assertEqual((out / "shared-between.log").read_text(), "drain\n")
        self.assertEqual((out / "list.txt").read_text(), "")

    def test_a_spewing_test_keeps_only_the_cap(self):
        spew = "SCRIPT ERROR: Stack overflow.\n" * 20000
        out = run("@@shared begin a\n" + spew, ["a", "b"], 141, keep=4096)
        kept = (out / "a.log").read_text()
        self.assertLess(len(kept), 4096 + 300)
        self.assertIn("the rest is not kept", kept)
        self.assertIn("exit 141", kept)
        self.assertEqual((out / "results.txt").read_text(), "a 141 0s RUNAWAY\n")
        self.assertEqual((out / "list.txt").read_text(), "b\n")

    def test_the_log_is_never_read_whole(self):
        source = (HERE / "shared_split.py").read_text()
        self.assertNotIn(".read_text(errors", source)
        self.assertNotIn("readlines()", source)

    def test_the_resident_size_after_each_test_is_kept(self):
        text = "@@shared begin a\n@@shared end a 0 1.0 5 0 0 3120\n@@shared begin b\n@@shared end b 0 1.0 5\n"
        out = run(text, ["a", "b"], 0)
        self.assertEqual((out / "rss.txt").read_text(), "a 3120\n")

    def test_a_clean_stop_between_tests_leaves_the_rest_for_the_next_start(self):
        text = "@@shared begin a\n@@shared end a 1 1.0 5 0 0 9500\n@@shared restart rss over 9000 MB after a\n"
        out = run(text, ["a", "b", "c"], 0)
        self.assertEqual((out / "results.txt").read_text(), "a 1 1s\n")
        self.assertEqual((out / "list.txt").read_text(), "b\nc\n")

    def test_a_runner_cut_off_before_the_engine_started_is_starved_not_timed_out(self):
        out = run("godot_slot.sh: waiting, 2 ahead\n", ["a", "b"], 124)
        self.assertEqual((out / "results.txt").read_text(), "a 75 0s NOSLOT STARVED\nb 75 0s NOSLOT STARVED\n")
        self.assertEqual((out / "list.txt").read_text(), "")

    def test_a_test_cut_off_after_the_engine_started_is_a_timeout(self):
        out = run("Godot Engine v4.7.2\n@@shared begin a\nwaiting\n", ["a", "b"], 124)
        self.assertEqual((out / "results.txt").read_text(), "a 124 0s TIMEOUT\n")

    def ends(self, name, code=0):
        return f"@@shared begin {name}\n@@shared end {name} {code} 1.0 5 0 0 9500\n"

    def assert_closing(self, out, last, code, mark, left):
        self.assertEqual((out / "results.txt").read_text().splitlines()[-1], f"{last} {code} 1s {mark}")
        said = (out / f"{last}.log").read_text()
        self.assertIn(f"FAILED: shared_split: the runner's process ended while closing, after {last} had ended", said)
        self.assertEqual((out / "list.txt").read_text(), "".join(n + "\n" for n in left))

    def test_a_crash_after_a_restart_is_asked_is_the_last_tests_and_the_rest_start_again(self):
        text = "Godot Engine v4.7.2\n" + self.ends("a") + "@@shared restart rss over 9000 MB after a\ndumped core\n"
        out = run(text, ["a", "b", "c"], 134)
        self.assert_closing(out, "a", 134, "CRASH-AT-CLOSE", ["b", "c"])
        self.assertFalse((out / "b.log").exists())

    def test_a_crash_between_two_tests_fails_no_test_that_never_began(self):
        text = "Godot Engine v4.7.2\n" + self.ends("a") + self.ends("b")
        out = run(text, ["a", "b", "c"], 139)
        self.assert_closing(out, "b", 139, "CRASH-AT-CLOSE", ["c"])
        self.assertEqual((out / "results.txt").read_text().splitlines()[0], "a 0 1s")

    def test_a_crash_after_the_last_test_is_red(self):
        out = run("Godot Engine v4.7.2\n" + self.ends("a") + self.ends("b"), ["a", "b"], 134)
        self.assert_closing(out, "b", 134, "CRASH-AT-CLOSE", [])

    def test_a_crash_after_a_failed_last_test_keeps_its_code(self):
        out = run("Godot Engine v4.7.2\n" + self.ends("a", 1), ["a"], 134)
        self.assert_closing(out, "a", 1, "CRASH-AT-CLOSE", [])

    def test_an_exit_of_1_with_no_failed_test_is_red(self):
        out = run("Godot Engine v4.7.2\n" + self.ends("a"), ["a"], 1)
        self.assert_closing(out, "a", 1, "CRASH-AT-CLOSE", [])

    def test_the_exit_of_a_run_with_a_failed_test_is_no_crash(self):
        out = run("Godot Engine v4.7.2\n" + self.ends("a", 1) + self.ends("b"), ["a", "b"], 1)
        self.assertEqual((out / "results.txt").read_text(), "a 1 1s\nb 0 1s\n")

    def test_an_end_from_outside_between_tests_is_not_called_a_crash(self):
        for code, mark in ((124, "TIMEOUT"), (143, "KILLED-AT-CLOSE"), (141, "RUNAWAY")):
            with self.subTest(code=code):
                out = run("Godot Engine v4.7.2\n" + self.ends("a"), ["a", "b"], code)
                self.assert_closing(out, "a", code, mark, ["b"])

    def test_a_process_that_dies_before_its_first_test_fails_that_test(self):
        out = run("Godot Engine v4.7.2\ndumped core\n", ["a", "b"], 134)
        self.assertEqual((out / "results.txt").read_text(), "a 134 0s\n")
        self.assertEqual((out / "list.txt").read_text(), "b\n")


if __name__ == "__main__":
    unittest.main()
