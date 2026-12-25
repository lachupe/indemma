import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout_py import found_fresh, layout_found


NOW = {"rules": "r1", "rule_inputs": "a", "layout_inputs": "L1"}


def valid_found(**overrides):
    doc = {
        "found": {"rules": "r1", "layers": {"rule_inputs": "a", "layout_inputs": "L1"}},
        "spaces": {"s1": {"rooms": ["mume:1"]}},
        "bake": {"layers": "L1", "spaces": {"s1": {}}, "positions": {}},
    }
    doc.update(overrides)
    return doc


class FoundFreshTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.found = os.path.join(self.tmp.name, "found.json")
        self.sides = os.path.join(self.tmp.name, "readings_sides.json")

    def write(self, path, data):
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle)

    def test_fresh_found_and_readings_sides_pass(self):
        self.write(self.found, valid_found())
        self.write(self.sides, {"rooms": {"mume:1": {"boundaries": {"north": "wall"}}}})
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:1": {"boundaries": {"north": "wall"}}}, {})), \
                mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=NOW):
            self.assertEqual(found_fresh.main(["--map=m", "--found=" + self.found, "--sides=" + self.sides]), 0)

    def test_missing_or_stale_found_is_refused(self):
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        self.write(self.found, valid_found(bake={"layers": "OLD", "spaces": {"s1": {}}}))
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        self.write(self.found, valid_found(bake={}))
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        doc = valid_found()
        doc["found"]["layers"]["land"] = "L0"
        self.write(self.found, doc)
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)
        doc = valid_found()
        doc["spaces"]["s1"]["placed"] = {"at": [0, 0]}
        self.write(self.found, doc)
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_found(self.found, NOW)

    def test_found_of_a_newer_format_is_refused(self):
        doc = valid_found()
        doc["found"]["format"] = layout_found.FORMAT
        self.write(self.found, doc)
        self.assertEqual(found_fresh.check_found(self.found, NOW)["layers"], "L1")
        for form in (layout_found.FORMAT + 1, "new", None):
            doc["found"]["format"] = form
            self.write(self.found, doc)
            with self.assertRaisesRegex(found_fresh.StaleAuthoring, "format"):
                found_fresh.check_found(self.found, NOW)

    def test_found_made_from_other_inputs_than_now_is_refused(self):
        self.write(self.found, valid_found())
        self.assertEqual(found_fresh.check_found(self.found, NOW)["layers"], "L1")
        for name in NOW:
            with self.assertRaises(found_fresh.StaleAuthoring):
                found_fresh.check_found(self.found, dict(NOW, **{name: "moved"}))

    def test_missing_or_stale_readings_sides_is_refused(self):
        with self.assertRaises(found_fresh.StaleAuthoring):
            found_fresh.check_readings_sides("m", self.sides)
        self.write(self.sides, {"rooms": {"mume:1": {"boundaries": {"north": "wall"}}}})
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:1": {"boundaries": {"north": "cliff"}}}, {})):
            with self.assertRaises(found_fresh.StaleAuthoring):
                found_fresh.check_readings_sides("m", self.sides)
        self.write(self.found, valid_found())
        with mock.patch("bake.inputs.readings_sides.build", return_value=({"mume:2": {}}, {})), \
                mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=NOW):
            self.assertEqual(found_fresh.main(["--map=m", "--found=" + self.found, "--sides=" + self.sides]), 1)


class FoundStatusTests(unittest.TestCase):
    """The found tool's status in Python (`--status`): header counts, fresh or why not, and the last run's diff."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.found = os.path.join(self.tmp.name, "found.json")
        self.work = os.path.join(self.tmp.name, "work")
        os.makedirs(self.work)

    def write(self, path, data):
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle)

    def status(self, now=NOW):
        with mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=now):
            return found_fresh.status("m", self.found, self.work)

    def test_a_fresh_file_says_its_counts_and_fresh(self):
        self.write(self.found, valid_found(facts={"sky": {"mume:1": "open"}}, retired=["x"], held={}))
        code, lines = self.status()
        self.assertEqual(code, 0)
        self.assertIn("1 spaces, 1 skies, 1 retired, 0 held", lines[0])
        self.assertEqual(lines[1], "against m: fresh")
        self.assertTrue(lines[2].startswith("no run's diff at "))

    def test_a_stale_or_missing_file_is_refused_with_why(self):
        self.write(self.found, valid_found())
        code, lines = self.status(dict(NOW, rule_inputs="b"))
        self.assertEqual(code, 1)
        self.assertTrue(lines[1].startswith("against m: stale: ") and "rule_inputs" in lines[1], lines)
        os.remove(self.found)
        code, lines = self.status()
        self.assertEqual(code, 1)
        self.assertIn("none", lines[0])

    def test_the_last_run_s_diff_counts_open_entries_and_says_when_it_is_stale(self):
        self.write(self.found, valid_found())
        self.write(os.path.join(self.work, "found.diff.json"), [{"n": 1, "type": "added"}, {"n": 2, "type": "sky"},
                                                                {"n": 3, "type": "added", "done": "accepted"}])
        self.write(os.path.join(self.work, "found.run.json"), {"found": self.found, "md5": found_fresh.file_md5(self.found)})
        self.assertEqual(self.status()[1][2], "the last run's diff: 3 entries, 2 open (added 1, sky 1)")
        self.write(self.found, valid_found(held={"a": 1}))
        self.assertTrue(self.status()[1][2].endswith("changed since the last run: run again"), self.status()[1][2])

    def test_no_open_status_fails_on_open_or_corrupt_diff_and_passes_when_clear(self):
        self.write(self.found, valid_found())
        self.write(os.path.join(self.work, "found.run.json"), {"found": self.found, "md5": found_fresh.file_md5(self.found)})
        self.write(os.path.join(self.work, "found.diff.json"), [{"n": 1, "type": "added"}])
        with mock.patch("bake.layout_py.found_fresh.current_stamps", return_value=NOW):
            code, _ = found_fresh.status("m", self.found, self.work, allow_open=False)
            self.assertEqual(code, 1)
            self.write(os.path.join(self.work, "found.diff.json"), [{"n": 1, "type": "added", "done": "accepted"}])
            code, _ = found_fresh.status("m", self.found, self.work, allow_open=False)
            self.assertEqual(code, 0)
            with open(os.path.join(self.work, "found.diff.json"), "w", encoding="utf-8") as handle:
                handle.write("{broken")
            code, _ = found_fresh.status("m", self.found, self.work, allow_open=False)
            self.assertEqual(code, 1)

    def test_authoring_paths_covers_every_bake_module_the_decision_writer_and_freshness_load(self):
        import subprocess
        probe = ("import sys, os; import bake.layout_py.found_review, bake.layout_py.found_fresh; "
                 "print('\\n'.join(os.path.relpath(m.__file__, sys.argv[1]).replace(os.sep, '/') for m in list(sys.modules.values()) "
                 "if getattr(m, '__file__', None) and os.path.abspath(m.__file__).startswith(os.path.join(sys.argv[1], 'bake') + os.sep)))")
        loaded = subprocess.run([sys.executable, "-c", probe, ROOT], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
        triggers = set(found_fresh.authoring_paths())
        self.assertTrue(loaded)
        self.assertEqual(sorted(set(loaded) - triggers), [])

    def test_authoring_paths_covers_every_repo_file_current_stamps_opens(self):
        import builtins
        from bake.shared import map_seed
        seed = os.path.join(self.tmp.name, "seed")
        map_seed.write(seed, map_seed.Seed([("version", "1")], [map_seed.Room("mm:1", [("id", "1"), ("name", "A room"), ("coord", "0 0 0"), ("terrain", "INDOORS")])], []))
        opened = set()
        real_open = builtins.open
        def spy_open(file, *args, **kwargs):
            if isinstance(file, (str, os.PathLike)):
                full = os.path.abspath(os.fspath(file))
                if full.startswith(ROOT + os.sep):
                    opened.add(os.path.relpath(full, ROOT).replace(os.sep, "/"))
            return real_open(file, *args, **kwargs)
        with mock.patch.object(builtins, "open", spy_open):
            found_fresh.current_stamps(seed)
        triggers = found_fresh.authoring_paths()
        def covered(rel):
            return any(rel == t or rel.startswith(t.rstrip("/") + "/") for t in triggers)
        uncovered = sorted(rel for rel in opened if not rel.endswith(".py") and not covered(rel))
        self.assertEqual(uncovered, [], "current_stamps() opened files not under authoring_paths(): %s" % uncovered)
        self.assertTrue(opened)

    def test_accept_allow_empty_succeeds_only_on_valid_empty_diff(self):
        from bake.layout_py import found_review
        self.write(self.found, valid_found())
        self.write(os.path.join(self.work, "found.run.json"), {"found": self.found, "md5": found_fresh.file_md5(self.found)})
        self.write(os.path.join(self.work, "found.diff.json"), [])
        self.assertEqual(found_review.main(["accept", "--all", "--allow-empty", "--found=" + self.found, "--dir=" + self.work]), 0)
        self.assertEqual(found_review.main(["accept", "--all", "--found=" + self.found, "--dir=" + self.work]), 1)
        os.remove(os.path.join(self.work, "found.diff.json"))
        self.assertEqual(found_review.main(["accept", "--all", "--allow-empty", "--found=" + self.found, "--dir=" + self.work]), 1)

    def test_shipped_layer_list_matches_default_current_stamps(self):
        from bake.layout_py import overlay_load
        from bake.shared import map_seed
        seed = os.path.join(self.tmp.name, "seed")
        map_seed.write(seed, map_seed.Seed([("version", "1")], [map_seed.Room("mm:1", [("id", "1"), ("name", "A room"), ("coord", "0 0 0"), ("terrain", "INDOORS")])], []))
        default_stamps = found_fresh.current_stamps(seed)
        explicit_stamps = found_fresh.current_stamps(seed, layer_paths=list(overlay_load.shipped()))
        self.assertEqual(default_stamps, explicit_stamps)


if __name__ == "__main__":
    unittest.main()


class RulesLedgerIsTheGodotOne(unittest.TestCase):
    def test_the_python_stamp_reads_the_version_and_code_rules_hash_gd_holds(self):
        from bake.layout_py import rule_settings
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "rules_hash.gd")
            with open(path, "w") as handle:
                handle.write('const RULES_VERSION: int = 99\n\nconst RULES_CODE: String = "%s"\n' % ("ab" * 16))
            self.assertEqual(rule_settings.ledger(path), (99, "ab" * 16))
        self.assertEqual((rule_settings.RULES_VERSION, rule_settings.RULES_CODE), rule_settings.ledger(rule_settings.RULES_HASH_GD))

    def test_a_ledger_without_the_lines_is_refused(self):
        from bake.layout_py import rule_settings
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "rules_hash.gd")
            with open(path, "w") as handle:
                handle.write("const RULES_VERSION: int = 1\n")
            with self.assertRaises(ValueError):
                rule_settings.ledger(path)
