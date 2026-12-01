"""tools/pick_tests.py --covers / --index and tools/test_cache.py --slowest (T5); no Godot.

    python3 -m unittest tests.test_tests_index
"""
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import pick_tests  # noqa: E402
import test_cache  # noqa: E402


class Index(unittest.TestCase):
    def test_index_is_deterministic_and_has_both_tables(self):
        text = pick_tests.render_index()
        self.assertEqual(text, pick_tests.render_index())
        self.assertIn("## Tests", text)
        self.assertIn("## Source file to tests", text)

    def test_durations_table_lists_every_smoke(self):
        rows = pick_tests.durations_table().splitlines()
        self.assertEqual(rows[0].split("\t")[:3], ["test", "tier", "last_seconds"])
        self.assertEqual(len(rows) - 1, len(pick_tests.smoke_names()))


class Covers(unittest.TestCase):
    def test_a_directly_named_file_is_covered_one_step_away(self):
        direct, reverse = pick_tests.index_data()
        target = next(f for f, tests in reverse.items() if tests)
        found, methods = pick_tests.covers(target)
        names = {t for t, _, _ in found}
        self.assertTrue(set(reverse[target]) <= names)
        self.assertTrue(methods)
        steps = {t: s for t, _, s in found}
        for t in reverse[target]:
            if steps[t] >= 0:
                self.assertEqual(steps[t], 1)
        self.assertEqual(found, sorted(found, key=lambda x: (x[2], x[0])))

    def test_unknown_file_covers_nothing(self):
        self.assertEqual(pick_tests.covers("src/no_such_file.gd")[0], [])


class Slowest(unittest.TestCase):
    def test_orders_by_seconds_and_skips_junk(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "test-durations"
            path.write_text("a 5\nb 50\nc x\nd 50\nbad line here\ne 1\n")
            got = test_cache.slowest(path, 3)
        self.assertEqual(got, [("b", 50), ("d", 50), ("a", 5)])


if __name__ == "__main__":
    unittest.main()
