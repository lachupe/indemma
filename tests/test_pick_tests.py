# preflight: change-only
"""tools/pick_tests.py --python-modules (TEST.1 draft, FEAT.134): the Python test modules a change needs are reached
through what they import, run and name as a path, never through a word.

    python3 -m unittest tests.test_pick_tests
"""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import pick_tests  # noqa: E402

FILES = {
    "tests/test_top.py": "import sys\nsys.path.insert(0, 'tools')\nfrom bake.selfcheck import run\n",
    "bake/__init__.py": "",
    "bake/selfcheck.py": "from . import area_solve\n\ndef run():\n    return area_solve.solve()\n",
    "bake/area_solve.py": "import noise\n\ndef solve():\n    return noise.n()\n",
    "bake/shared/noise.py": "def n():\n    return 1\n",
    "tests/test_words.py": '"""area_solve and noise, in words; bake/shared/noise.py in a docstring."""\n'
                           "# selfcheck area_solve noise\nx = 'area_solve'\n",
    "tools/table.py": "BAKE_FILES = ('bake/shared/noise.py', 'tools/runner.sh')\n",
    "tests/test_table.py": "import table\n",
    "tools/mob_sides.py": 'import os\nHERE = os.path.dirname(__file__)\n'
                          'HAND = os.path.join(HERE, "..", "data", "mobs", "sides_hand.json")\n',
    "tests/test_mob_sides.py": "import mob_sides\n",
    "tests/test_runs.py": "import subprocess\nsubprocess.run(['bash', 'tools/runner.sh'])\n",
    "tools/runner.sh": "#!/bin/sh\n# bake/shared/noise.py is only mentioned here\npython3 tools/helper.py \"$@\"\n",
    "tools/helper.py": "",
    "tests/test_guarded.py": "# guards: data/props/*.json docs/current/*.md\n",
}


class PythonPicks(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="pick-tests-"))
        for path, text in FILES.items():
            (self.root / path).parent.mkdir(parents=True, exist_ok=True)
            (self.root / path).write_text(text)

    def tearDown(self):
        shutil.rmtree(self.root, ignore_errors=True)

    def pick(self, *changed):
        return [m.removeprefix("tests.") for m in pick_tests.python_modules(list(changed), self.root)]

    def test_reuse_tracks_edits_new_imports_deletions_and_a_damaged_cache(self):
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        test = self.root / "tests/test_dynamic.py"
        test.write_text("import future_tool\n")
        first = pick_tests.PythonGraph(self.root)
        self.assertEqual(pick_tests.PythonGraph(self.root).edges, first.edges)
        target = self.root / "tools/future_tool.py"
        target.write_text("")
        self.assertIn("test_dynamic", self.pick("tools/future_tool.py"))
        test.write_text("import another_tool\n")
        self.assertNotIn("test_dynamic", self.pick("tools/future_tool.py"))
        target.unlink()
        (self.root / ".git/python-test-graph.json").write_bytes(b"partial")
        self.assertEqual(pick_tests.PythonGraph(self.root).edges, first.edges)

    def test_an_import_chain_a_word_match_would_miss(self):
        for changed in ("bake/shared/noise.py", "bake/area_solve.py", "bake/selfcheck.py"):
            with self.subTest(changed=changed):
                self.assertEqual(self.pick(changed), ["test_top"])

    def test_a_word_a_docstring_or_a_table_of_paths_picks_nothing(self):
        self.assertNotIn("test_words", self.pick("bake/area_solve.py"))
        self.assertNotIn("test_table", self.pick("bake/shared/noise.py"), "a tool's tuple of paths runs none of them")
        self.assertEqual(self.pick("tools/table.py"), ["test_table"])

    def test_a_data_file_by_the_path_its_code_writes(self):
        self.assertEqual(self.pick("data/mobs/sides_hand.json"), ["test_mob_sides"])
        self.assertEqual(self.pick("data/mobs/other.json"), [])

    def test_a_script_a_test_runs_and_what_that_script_runs(self):
        self.assertEqual(self.pick("tools/runner.sh"), ["test_runs"])
        self.assertEqual(self.pick("tools/helper.py"), ["test_runs"])
        self.assertNotIn("test_runs", self.pick("bake/shared/noise.py"), "a shell comment runs nothing")

    def test_guards_take_several_globs_and_a_bad_line_fails(self):
        self.assertEqual(self.pick("data/props/kits/new.json"), ["test_guarded"])
        self.assertEqual(self.pick("docs/current/architecture.md"), ["test_guarded"])
        (self.root / "tests/test_guarded.py").write_text("# guards:data/*.json\n")
        with self.assertRaises(pick_tests.PickError):
            self.pick("data/x.json")

    def test_a_tool_no_test_reaches_is_said(self):
        (self.root / "tools/lonely.py").write_text("")
        picked, unreached = pick_tests.python_reach(["tools/lonely.py", "tools/helper.py"], self.root)
        self.assertEqual(unreached, ["tools/lonely.py"])


class RealTree(unittest.TestCase):
    """The repository's own graph: the cases the word match got wrong (the 2026-10-28 review, TEST.1)."""

    @classmethod
    def setUpClass(cls):
        cls.graph = pick_tests.PythonGraph(REAL)

    def pick(self, *changed):
        return [m.removeprefix("tests.") for m in pick_tests.python_modules(list(changed), REAL, self.graph)]

    def test_the_bake_files_pick_the_test_that_runs_them(self):
        for changed in ("bake/edges/door_sites.py", "bake/land/area_solve.py"):
            with self.subTest(changed=changed):
                self.assertIn("test_world_bake", self.pick(changed))

    def test_the_mob_sides_hand_picks_its_test(self):
        self.assertIn("test_mob_sides", self.pick("data/mobs/sides_hand.json"))

    def test_a_word_in_a_test_picks_nothing(self):
        self.assertNotIn("test_agent_cost", self.pick("bake/pits.py"), "picked for the word `pits` before")

    def test_a_new_script_picks_the_whole_tree_ratchets(self):
        """A ratchet that reads every script by path (the folder split, file sizes) imports none of
        them, so only its guard line picks it: fa88a14b1 landed two reached scripts and the gate never ran the reach."""
        for changed in ("src/shared/map/brand_new.gd", "bake/brand_new.py"):
            with self.subTest(changed=changed):
                picked = self.pick(changed)
                for ratchet in ("test_folder_split", "test_file_sizes"):
                    self.assertIn(ratchet, picked)

    def test_a_new_smoke_picks_the_tier_check(self):
        """A smoke must be in tests/tiers.txt; test_tiers_declared reads smokes by path, so only its guard line picks it
        (wall_fade_same_smoke landed undeclared in dfdbf23f9)."""
        for changed in ("tests/brand_new_smoke.gd", "tests/tiers.txt"):
            with self.subTest(changed=changed):
                self.assertIn("test_tiers_declared", self.pick(changed))

    def test_every_guard_line_parses(self):
        self.assertTrue(any(self.graph.guards.values()))

    def test_the_cli_answers_on_the_real_tree(self):
        done = subprocess.run([sys.executable, str(REAL / "tools/pick_tests.py"), "--python-modules",
                               "--files=bake/shared/noise.py"], capture_output=True, text=True, cwd=REAL)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_rule_code_requires_the_found_smokes(self):
        """ARCH.16 S2: a change to a RulesHash source names the map-tier found smokes as picked, not as suggested."""
        sources = pick_tests.rule_code_files(REAL)
        self.assertIn("tools/found_gd/layout/space_rules_finds.gd", sources)
        for changed in sorted(sources):
            with self.subTest(changed=changed):
                done = subprocess.run([sys.executable, str(REAL / "tools/pick_tests.py"), f"--files={changed}", "--explain",
                                       "--format=land"], capture_output=True, text=True, cwd=REAL)
                self.assertEqual(done.returncode, 0, done.stderr)
                lines = done.stdout.splitlines()
                for test in pick_tests.RULE_TESTS:
                    self.assertIn(test, lines[0].split(","))
                    self.assertNotIn(test, "".join(l for l in lines[1:] if l.startswith("# suggested")))

    def test_merge_code_requires_the_compiled_overlay_smoke(self):
        """PERF.51: a change to a script the overlay's merge runs names overlay_compiled_smoke as picked, not as suggested."""
        sources = pick_tests.merge_code_files(REAL)
        for needed in ("src/shared/map/map_catalogue.gd", "src/shared/map/overlay_schema.gd", "src/shared/map/overlay_io.gd"):
            self.assertIn(needed, sources)
        for changed in ("src/shared/map/map_catalogue.gd", "src/shared/map/overlay_schema.gd"):
            with self.subTest(changed=changed):
                done = subprocess.run([sys.executable, str(REAL / "tools/pick_tests.py"), f"--files={changed}", "--format=land"],
                                      capture_output=True, text=True, cwd=REAL)
                self.assertEqual(done.returncode, 0, done.stderr)
                lines = done.stdout.splitlines()
                for test in pick_tests.MERGE_TESTS:
                    self.assertIn(test, lines[0].split(","))

    def test_other_code_leaves_the_found_smokes_suggested(self):
        done = subprocess.run([sys.executable, str(REAL / "tools/pick_tests.py"), "--files=docs/current/architecture.md",
                               "--format=land"], capture_output=True, text=True, cwd=REAL)
        for test in pick_tests.RULE_TESTS:
            self.assertNotIn(test, done.stdout.splitlines()[0].split(","))


if __name__ == "__main__":
    unittest.main()
