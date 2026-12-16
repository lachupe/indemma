"""The found tool's review in Python (bake/layout_py/found_review.py): tests/data/found_review holds a made-up found.json, a run's next file
and diff and a hand's spaces layer. What a decision does is asserted on those inputs: `accept --all` brings every stored part to what the run
found and the header with it, `reject` holds what it turns down with the reason and leaves the stored layer as it is. And the rules of a
decision: a stale diff, a closed entry and a file that does not check are refused, and nothing is written then."""
import json
import os
import shutil
import tempfile
import unittest
from unittest import mock

from bake.layout_py import found_fresh, found_review
from bake.shared import found_layer

FIXTURE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data", "found_review")
ON = "2026-12-14"


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)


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
        write(os.path.join(self.work, "found.run.json"),
                                '{\n\t"found": "%s",\n\t"md5": "%s"\n}\n' % (self.found, found_fresh.file_md5(self.found)))

    def decide(self, verb, numbers, **options):
        return found_review.decide(verb, numbers, options, self.found, self.spaces, self.work, on=ON)

    def read(self, path):
        with open(path, encoding="utf-8") as handle:
            return handle.read()

    def load(self, path):
        return found_review.read_found(path)

    def test_accept_all_brings_the_stored_layer_to_what_the_run_found(self):
        stored = self.load(self.found)
        run = self.load(os.path.join(self.work, "found.next.json"))
        said = self.decide("accept", [], all=True)
        self.assertTrue(said.endswith("; 0 open entries left\n"), said)
        done = self.load(self.found)
        self.assertEqual(sorted(done["spaces"]), ["space:a-cave", "space:c-keep", "space:d-new", "space:e-new"], "added in, gone out")
        self.assertEqual(done["retired"], sorted(set(stored["retired"]) | {"space:b-gone"}))
        self.assertEqual(done["spaces"]["space:a-cave"]["name"], "A Cave Again")
        self.assertEqual((done["spaces"]["space:c-keep"]["kind"], done["spaces"]["space:c-keep"]["parent"]), ("house", "space:a-cave"))
        self.assertEqual(sorted(done["rooms"]), ["mm:200", "mm:300"], "a room moved or found in, a room unmoved out")
        for family in ("sky", "masonry", "maze", "aloft", "chamber"):
            expected = run["facts"][family]
            self.assertEqual(done["facts"][family] if family != "chamber" else sorted(done["facts"][family]), expected if family != "chamber" else sorted(expected), family)
        self.assertEqual(done["facts"]["sky"], {"mm:400": "open"}, "a sky taken away is gone, one added is in")
        self.assertEqual(done["found"]["made"], run["found"]["made"])
        self.assertEqual(done["found"]["layers"], run["found"]["layers"], "every entry decided: the header is the run's")
        self.assertEqual(done["held"], {})
        self.assertEqual({entry["done"] for entry in json.loads(self.read(os.path.join(self.work, "found.diff.json")))}, {"accepted"})
        self.assertEqual(found_review.validate(done), "")
        self.assertEqual(found_fresh.stale_reason(self.found, self.work), "", "the run's record names the file as written")

    def test_reject_holds_what_it_turns_down_and_leaves_the_stored_layer_as_it_is(self):
        stored = self.load(self.found)
        why = "the hand's name stays"
        numbers = [1, 2, 3, 5, 9, 13, 15, 17, 19, 20]
        self.decide("reject", numbers, why=why)
        done = self.load(self.found)
        for part in ("spaces", "facts", "rooms", "retired"):
            self.assertEqual(done[part], stored[part], part)
        for part in ("made", "layers", "rules", "steps"):
            self.assertEqual(done["found"][part], stored["found"][part], "entries are left open: the header's %s stays" % part)
        held = {(room, kind): record for room, kinds in done["held"].items() for kind, record in kinds.items()}
        for room, kind in (("mm:3", "maze"), ("mm:51", "masonry"), ("mm:61", "chamber"), ("mm:70", "aloft"), ("mm:400", "sky"), ("mm:107233", "unmoved")):
            self.assertEqual((held[(room, kind)]["why"], held[(room, kind)]["on"]), (why, ON), (room, kind))
        diff = {entry["n"]: entry for entry in json.loads(self.read(os.path.join(self.work, "found.diff.json")))}
        self.assertEqual(sorted(n for n, entry in diff.items() if entry.get("done") == "rejected"), numbers)
        layer = json.loads(self.read(self.spaces))["spaces"]
        for added in ("space:d-new", "space:e-new"):
            self.assertEqual((layer[added]["state"], layer[added]["origin"], layer[added]["evidence"]), ("rejected", "hand", why), added)
        self.assertEqual(layer["space:e-new"]["name"], "E Said", "what the hand said of it stays")
        self.assertEqual({id: layer[id] for id in ("space:a-hand", "space:z-last")}, {id: json.loads(self.read(os.path.join(FIXTURE, "spaces.json")))["spaces"][id]
                                                                                    for id in ("space:a-hand", "space:z-last")}, "the hand's own are untouched")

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
        write(diff, self.read(diff).replace('"value": "house"', '"value": 7'))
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
        write(os.path.join(self.work, "found.next.json"), found_review.layout_found.layout_text(next_doc))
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
        write(os.path.join(self.work, "found.diff.json"), found_review.diff_text(entries))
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
        write(self.found, found_review.layout_found.layout_text(stored))
        self.record()
        next_doc = found_review.read_found(os.path.join(self.work, "found.next.json"))
        next_doc["facts"]["sky"] = {}
        write(os.path.join(self.work, "found.next.json"), found_review.layout_found.layout_text(next_doc))
        entries = [
            {"after": True, "before": None, "evidence": "", "flags": [], "hand": [],
             "hash": "1717171717171717", "id": "mm:3", "n": 1, "rule_id": "", "type": "maze", "value": True},
        ]
        write(os.path.join(self.work, "found.diff.json"), found_review.diff_text(entries))
        before = found_layer.sum_of(self.found)
        self.decide("accept", [], all=True)
        after = found_layer.sum_of(self.found)
        self.assertEqual(after, before)
        done = found_review.read_found(self.found)
        self.assertEqual(done["facts"]["maze"], ["mm:3", "mm:5"])

    def scratch_left(self):
        beside = [name for name in os.listdir(self.dir) if name.endswith((".part", ".bak", ".kept"))]
        return beside + [name for name in os.listdir(self.work) if name.startswith("write.")]

    def test_a_failure_or_an_interrupt_mid_write_puts_every_file_back_and_leaves_no_scratch(self):
        diff_path = os.path.join(self.work, "found.diff.json")
        record_path = os.path.join(self.work, "found.run.json")
        watched = (self.spaces, self.found, diff_path, record_path)
        before = {path: self.read(path) for path in watched}
        real_replace = os.replace
        for failure in (OSError("a full disk"), KeyboardInterrupt()):
            with self.subTest(failure=type(failure).__name__):
                replaces = [0]

                def flaky_replace(src, dst):
                    if dst in watched:
                        replaces[0] += 1
                        if replaces[0] == 3:
                            raise failure
                    return real_replace(src, dst)

                with mock.patch.object(found_review.os, "replace", side_effect=flaky_replace):
                    with self.assertRaises(type(failure)):
                        self.decide("reject", [1, 2, 3], why="rollback test")
                for path in watched:
                    self.assertEqual(self.read(path), before[path], path)
                self.assertEqual(self.scratch_left(), [])

    def test_a_kill_at_any_replace_is_announced_or_changes_nothing(self):
        diff_path = os.path.join(self.work, "found.diff.json")
        record_path = os.path.join(self.work, "found.run.json")
        watched = (self.spaces, self.found, diff_path, record_path)
        real_replace = os.replace

        class Killed(BaseException):
            pass

        for verb, numbers, options, writes in (("accept", [], {"all": True}, 3), ("reject", [1, 2, 3], {"why": "kill test"}, 4)):
            for at in range(1, writes + 1):
                with self.subTest(verb=verb, at=at):
                    before = {path: self.read(path) for path in watched}
                    replaces = [0]

                    def killed(src, dst):
                        if dst in watched:
                            replaces[0] += 1
                            if replaces[0] == at:
                                raise Killed()
                        return real_replace(src, dst)

                    with mock.patch.object(found_review.os, "replace", side_effect=killed), \
                            mock.patch.object(found_review.shutil, "copyfile"), mock.patch.object(found_review, "_unlink_quiet"):
                        with self.assertRaises(Killed):
                            self.decide(verb, numbers, **options)
                    now = {path: self.read(path) for path in watched}
                    if now != before:
                        self.assertIn("run again", found_fresh.stale_reason(self.found, self.work))
                        with self.assertRaises(found_review.Refused):
                            self.decide(verb, numbers, **options)
                    for path, text in before.items():
                        write(path, text)

    def test_a_kill_mid_write_never_brings_older_files_back_over_a_newer_run(self):
        diff_path = os.path.join(self.work, "found.diff.json")
        record_path = os.path.join(self.work, "found.run.json")
        found_before = self.read(self.found)
        run_diff = self.read(diff_path)
        real_replace = os.replace

        class Killed(BaseException):
            pass

        def killed_before_found(src, dst):
            if dst == self.found:
                raise Killed()
            return real_replace(src, dst)

        with mock.patch.object(found_review.os, "replace", side_effect=killed_before_found), \
                mock.patch.object(found_review.shutil, "copyfile"), mock.patch.object(found_review, "_unlink_quiet"):
            with self.assertRaises(Killed):
                self.decide("accept", [], all=True)
        self.assertEqual(self.read(self.found), found_before)
        self.assertIn("run again", found_fresh.stale_reason(self.found, self.work))
        with self.assertRaises(found_review.Refused):
            self.decide("accept", [], all=True)
        self.assertNotEqual(self.read(diff_path), run_diff)
        write(diff_path, run_diff)
        self.record()
        new_record = self.read(record_path)
        found_review.review(self.found, self.work, {})
        self.assertEqual(self.read(self.found), found_before)
        self.assertEqual(self.read(diff_path), run_diff)
        self.assertEqual(self.read(record_path), new_record)
        self.assertEqual(found_fresh.stale_reason(self.found, self.work), "")

    def test_put_back_restores_what_keep_held_and_says_what_it_changed(self):
        diff_path = os.path.join(self.work, "found.diff.json")
        next_path = os.path.join(self.work, "found.next.json")
        record_path = os.path.join(self.work, "found.run.json")
        watched = (self.found, self.spaces, diff_path, record_path, next_path)
        before = {path: self.read(path) for path in watched}
        token = found_review.keep(self.found, self.spaces, self.work).strip()
        self.decide("accept", [], all=True)
        write(next_path, "{}\n")
        with self.assertRaises(found_review.Refused):
            found_review.put_back(self.found, self.spaces, self.work, "a stale token")
        self.assertNotEqual(self.read(self.found), before[self.found])
        said = found_review.put_back(self.found, self.spaces, self.work, token)
        for path in watched:
            self.assertEqual(self.read(path), before[path], path)
        self.assertIn(self.found, said)
        self.assertNotIn(self.spaces, said)
        self.assertFalse(os.path.exists(os.path.join(self.work, found_review.KEPT_DIR)))
        with self.assertRaises(found_review.Refused):
            found_review.put_back(self.found, self.spaces, self.work, token)

    def test_put_back_after_a_refused_refresh_keeps_the_run_for_review(self):
        diff_path = os.path.join(self.work, "found.diff.json")
        token = found_review.keep(self.found, self.spaces, self.work).strip()
        run_diff = self.read(diff_path).replace("\n]", ",\n\t{}\n]", 1)
        write(diff_path, run_diff)
        said = found_review.put_back(self.found, self.spaces, self.work, token)
        self.assertEqual(self.read(diff_path), run_diff)
        self.assertIn("stay for review", said)


if __name__ == "__main__":
    unittest.main()
