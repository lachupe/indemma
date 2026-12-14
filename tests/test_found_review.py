"""The found tool's review in Python (bake/layout_py/found_review.py) writes what the Godot tool writes: tests/data/found_review holds a
found.json, a run's next file and diff and a hand's spaces layer, and under godot/ the bytes tools/found.gd wrote for `accept --all` and
for `reject 1 2 3 5 9 13`. Beside the bytes, the rules of a decision: a stale diff, a closed entry and a file that does not check are
refused, and nothing is written then."""
import json
import os
import re
import shutil
import tempfile
import unittest

from bake.layout_py import found_fresh, found_review
from bake.shared import found_layer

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
        self.decide("reject", [1, 2, 3, 5, 9, 13, 15, 17, 19, 20], why="the hand's name stays")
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
        self.assertIn("20 open entries", text)
        self.assertEqual(found_review.review(self.found, self.work, {"type": "sky", "json": True}).count('"type":"sky"'), 2)

    def test_partial_accept_holds_header_until_all_entries_decided(self):
        before = found_review.read_found(self.found)["found"]
        self.decide("accept", [13])
        mid = found_review.read_found(self.found)["found"]
        self.assertEqual(mid["made"], before["made"])
        self.assertEqual(mid["layers"], before["layers"])
        self.decide("accept", [], all=True)
        after = found_review.read_found(self.found)["found"]
        self.assertEqual(after["made"], "2026-12-13T09:00:00")
        self.assertEqual(after["layers"]["layout_inputs"], "dddddddddddd")

    def test_all_fact_families_accept_reject_and_validate(self):
        next_doc = found_review.read_found(os.path.join(self.work, "found.next.json"))
        next_doc["facts"] = {
            "aloft": ["mm:20"],
            "chamber": [],
            "masonry": {"mm:10": {"cut_kit": "", "drawer": "shell", "finish": "natural", "hewn": False, "masonry": "natural"}},
            "maze": ["mm:3", "mm:5"],
            "sky": {"mm:101339": "underground"},
        }
        found_review.write_text(os.path.join(self.work, "found.next.json"), found_review.layout_found.layout_text(next_doc))
        entries = [
            {"after": next_doc["facts"]["masonry"]["mm:10"], "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "aaaaaaaaaaaaaaaa", "id": "mm:10", "n": 1, "rule_id": "", "type": "masonry",
             "value": next_doc["facts"]["masonry"]["mm:10"]},
            {"after": True, "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "bbbbbbbbbbbbbbbb", "id": "mm:3", "n": 2, "rule_id": "", "type": "maze", "value": True},
            {"after": None, "before": True, "evidence": "", "flags": [], "hand": [],
             "hash": "cccccccccccccccc", "id": "mm:5", "n": 3, "rule_id": "", "type": "maze", "value": None},
            {"after": True, "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "dddddddddddddddd", "id": "mm:20", "n": 4, "rule_id": "", "type": "aloft", "value": True},
            {"after": True, "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "eeeeeeeeeeeeeeee", "id": "mm:30", "n": 5, "rule_id": "", "type": "chamber", "value": True},
        ]
        found_review.write_text(os.path.join(self.work, "found.diff.json"), found_review.diff_text(entries))
        self.decide("accept", [1, 2, 3])
        mid = found_review.read_found(self.found)
        self.assertEqual(mid["found"]["made"], "2026-12-12T10:30:06")
        self.assertEqual(mid["facts"]["masonry"]["mm:10"], next_doc["facts"]["masonry"]["mm:10"])
        self.assertEqual(mid["facts"]["maze"], ["mm:3"])
        self.decide("reject", [4, 5], why="keep aloft and chamber as stored")
        done = found_review.read_found(self.found)
        self.assertEqual(done["found"]["made"], "2026-12-13T09:00:00")
        self.assertEqual(done["facts"]["aloft"], [])
        self.assertEqual(done["facts"]["chamber"], ["mm:60"])
        self.assertEqual(done["held"]["mm:20"]["aloft"]["why"], "keep aloft and chamber as stored")
        self.assertEqual(done["held"]["mm:30"]["chamber"]["why"], "keep aloft and chamber as stored")
        bad = found_review.read_found(self.found)
        bad["facts"]["masonry"]["mm:10"] = "not-a-dict"
        self.assertTrue(found_review.validate(bad))

    def test_maze_only_accept_leaves_found_layer_sum_unchanged(self):
        stored = found_review.read_found(self.found)
        stored["facts"].pop("sky", None)
        found_review.write_text(self.found, found_review.layout_found.layout_text(stored))
        self.record()
        next_doc = found_review.read_found(os.path.join(self.work, "found.next.json"))
        next_doc["facts"]["sky"] = {}
        found_review.write_text(os.path.join(self.work, "found.next.json"), found_review.layout_found.layout_text(next_doc))
        entries = [
            {"after": True, "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "1717171717171717", "id": "mm:3", "n": 1, "rule_id": "", "type": "maze", "value": True},
        ]
        found_review.write_text(os.path.join(self.work, "found.diff.json"), found_review.diff_text(entries))
        before = found_layer.sum_of(self.found)
        self.decide("accept", [], all=True)
        after = found_layer.sum_of(self.found)
        self.assertEqual(after, before)
        done = found_review.read_found(self.found)
        self.assertEqual(done["facts"]["maze"], ["mm:3", "mm:5"])

    def test_python_fact_spec_matches_gd_found_layer_facts(self):
        gd_path = os.path.join(found_layer.PROJECT, "tools", "found_gd", "layout", "found_layer.gd")
        with open(gd_path, encoding="utf-8") as handle:
            match = re.search(r"const FACTS:\s*Dictionary\s*=\s*(\{[^\n]+\})", handle.read())
        self.assertIsNotNone(match, "FoundLayer.FACTS declaration missing in %s" % gd_path)
        gd_facts = json.loads(match.group(1))
        py_facts = {name: spec[0] for name, spec in found_layer.FACT_SPEC.items()}
        self.assertEqual(gd_facts, py_facts)
        self.assertEqual(list(gd_facts.keys()), list(py_facts.keys()))
        self.assertEqual(found_review.FACTS, py_facts)


if __name__ == "__main__":
    unittest.main()
