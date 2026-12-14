"""The found tool's review in Python (bake/layout_py/found_review.py) writes what the Godot tool writes: tests/data/found_review holds a
found.json, a run's next file and diff and a hand's spaces layer, and under godot/ the bytes tools/found.gd wrote for `accept --all` and
for `reject 1 2 3 5 9 13`. Beside the bytes, the rules of a decision: a stale diff, a closed entry and a file that does not check are
refused, and nothing is written then."""
import os
import shutil
import tempfile
import unittest

from bake.layout_py import found_fresh, found_review

FIXTURE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data", "found_review")
GODOT = os.path.join(FIXTURE, "godot")
ON = "2026-12-14"


class Decide(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="found-review-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.dir = os.path.join(self.tmp, "fixture")
        shutil.copytree(FIXTURE, self.dir, ignore=shutil.ignore_patterns("godot"))
        self.found = os.path.join(self.dir, "found.json")
        self.spaces = os.path.join(self.dir, "spaces.json")
        self.work = os.path.join(self.dir, "work")
        self.record()

    def record(self):
        found_review.write_text(os.path.join(self.work, "found.run.json"),
                                '{\n\t"found": "%s",\n\t"md5": "%s"\n}\n' % (self.found, found_fresh.file_md5(self.found)))

    def decide(self, verb, numbers, **options):
        return found_review.decide(verb, numbers, options, self.found, self.spaces, self.work, on=ON)

    def read(self, path):
        with open(path, encoding="utf-8") as handle:
            return handle.read()

    def assert_as_godot(self, case, files):
        for name, path in files.items():
            self.assertEqual(self.read(path), self.read(os.path.join(GODOT, case, name)), name)

    def test_accept_all_writes_what_godot_writes(self):
        said = self.decide("accept", [], all=True)
        self.assertTrue(said.endswith("; 0 open entries left\n"), said)
        self.assert_as_godot("accept_all", {"found.json": self.found, "found.diff.json": os.path.join(self.work, "found.diff.json")})
        self.assertEqual(found_fresh.stale_reason(self.found, self.work), "", "the run's record names the file as written")

    def test_reject_writes_what_godot_writes(self):
        self.decide("reject", [1, 2, 3, 5, 9, 13], why="the hand's name stays")
        self.assert_as_godot("reject", {"found.json": self.found, "spaces.json": self.spaces,
                                        "found.diff.json": os.path.join(self.work, "found.diff.json")})

    def test_a_closed_or_unknown_entry_and_a_stale_diff_are_refused_and_nothing_is_written(self):
        self.decide("accept", [13])
        before = self.read(self.found)
        for numbers in ([13], [99]):
            with self.assertRaises(found_review.Refused):
                self.decide("accept", numbers)
        with open(self.found, "a", encoding="utf-8") as handle:
            handle.write("\n")
        with self.assertRaises(found_review.Refused):
            self.decide("accept", [12])
        self.assertEqual(self.read(self.found), before + "\n")

    def test_nothing_named_is_a_usage_error(self):
        with self.assertRaises(ValueError):
            self.decide("accept", [])
        self.assertEqual(found_review.main(["accept", "--found=" + self.found, "--dir=" + self.work]), found_review.USAGE)

    def test_a_file_that_would_not_check_is_refused(self):
        diff = os.path.join(self.work, "found.diff.json")
        found_review.write_text(diff, self.read(diff).replace('"value": "house"', '"value": 7'))
        with self.assertRaises(found_review.Refused):
            self.decide("accept", [14])

    def test_review_lists_the_open_entries_flagged_and_by_type(self):
        text = found_review.review(self.found, self.work, {})
        self.assertTrue(text.startswith("added:\n   1  space:d-new 2 rooms  why 1\n   2  space:e-new 1 rooms [maze]  why 2\n"), text)
        self.assertIn("14 open entries", text)
        self.assertEqual(found_review.review(self.found, self.work, {"type": "sky", "json": True}).count('"type":"sky"'), 2)


if __name__ == "__main__":
    unittest.main()
