"""FIX.416: the picker reads the globs and walks a test's own code makes (tools/pick_walks.py), so a changed file a test
lists by pattern picks it without a guard line.

    python3 -m unittest tests.test_pick_walks
"""
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import pick_tests  # noqa: E402

ROOT_LINE = "from pathlib import Path\nROOT = Path(__file__).resolve().parent.parent\n"
FILES = {
    "tests/test_rglob.py": ROOT_LINE + "def scan():\n    return sorted((ROOT / 'src').rglob('*.gd'))\n",
    "tests/test_glob_join.py": "import glob, os\nTOOLS = os.path.join(os.path.dirname(os.path.dirname(__file__)), 'tools')\n"
                               "def scan():\n    return glob.glob(os.path.join(TOOLS, '*.py'))\n",
    # A tool the test imports does the walking, with its root a parameter whose default is the repository.
    "tools/lister.py": "import os\nROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))\n\n"
                       "def files(root=ROOT):\n    return [n for b, d, n in os.walk(os.path.join(root, 'bake'))]\n",
    "tests/test_lister.py": "import lister\nlister.files()\n",
    "tests/test_loop.py": "import os\nROOT = os.path.dirname(os.path.dirname(__file__))\n"
                          "for top in ('data/props', 'docs'):\n    list(os.walk(os.path.join(ROOT, top)))\n",
    "tests/test_ls_files.py": "import subprocess\nROOT = '.'\n"
                              "subprocess.check_output(['git', 'ls-files', 'data/vocab'], cwd=ROOT)\n",
    "tests/test_computed.py": "import os, sys\nfor b, d, n in os.walk(sys.argv[1]):\n    pass\n",
    "tests/test_temp.py": "import os, tempfile\nroot = tempfile.mkdtemp()\nlist(os.walk(root))\n",
    "tests/test_far.py": "import middle\n",
    "tools/middle.py": "import lister\n",
    "src/x/y.gd": "", "bake/z.py": "", "tools/t.py": "", "data/props/a.json": "", "data/vocab/room_words.json": "",
}


class WalkPicks(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="pick-walks-"))
        for path, text in FILES.items():
            (self.root / path).parent.mkdir(parents=True, exist_ok=True)
            (self.root / path).write_text(text)
        self.graph = pick_tests.PythonGraph(self.root)

    def tearDown(self):
        shutil.rmtree(self.root, ignore_errors=True)

    def pick(self, *changed):
        return [m.removeprefix("tests.") for m in pick_tests.python_modules(list(changed), self.root, self.graph)]

    def why(self, changed):
        picked, _ = pick_tests.python_reach([changed], self.root, self.graph)
        return picked

    def test_rglob_picks_a_changed_file_under_it(self):
        self.assertIn("test_rglob", self.pick("src/x/y.gd"))
        self.assertIn("test_rglob", self.pick("src/new/deep/brand_new.gd"))
        self.assertNotIn("test_rglob", self.pick("bake/z.py"))
        self.assertNotIn("test_rglob", self.pick("src/x/y.json"))

    def test_glob_over_a_joined_root(self):
        self.assertIn("test_glob_join", self.pick("tools/t.py"))
        self.assertNotIn("test_glob_join", self.pick("src/x/y.gd"))

    def test_a_tool_the_test_imports_walks_for_it(self):
        self.assertIn("test_lister", self.pick("bake/z.py"))
        self.assertIn("walks: bake/*", self.why("bake/z.py")["test_lister"][0])
        self.assertIn("via tools/lister.py", self.why("bake/z.py")["test_lister"][0])

    def test_a_tool_two_imports_away_is_not_read(self):
        self.assertNotIn("test_far", self.pick("bake/z.py"))

    def test_a_loop_over_constant_roots(self):
        self.assertIn("test_loop", self.pick("data/props/a.json"))
        self.assertIn("test_loop", self.pick("docs/index.txt"))
        self.assertNotIn("test_loop", self.pick("src/x/y.gd"))

    def test_git_ls_files_pathspecs(self):
        self.assertIn("test_ls_files", self.pick("data/vocab/room_words.json"))
        self.assertNotIn("test_ls_files", self.pick("data/props/a.json"))

    def test_a_computed_root_is_unresolved_and_a_temporary_tree_is_not_walked(self):
        self.assertIn("tests/test_computed.py", self.graph.unresolved)
        self.assertNotIn("tests/test_temp.py", self.graph.unresolved)
        self.assertNotIn("tests/test_temp.py", self.graph.walks)
        self.assertEqual(self.pick("bake/z.py").count("test_computed"), 0, "an unresolved walk adds no pick")


class RealTree(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.graph = pick_tests.PythonGraph(REAL)

    def test_the_walkers_of_FIX_416_are_picked_for_what_they_walk(self):
        cases = {
            "test_bake_knobs": "bake/brand_new.py", "test_bake_layering": "bake/brand_new.py",
            "test_bake_script_paths": "tools/brand_new.py", "test_bake_scripts": "bake/brand_new.py",
            "test_bake_spaces": "bake/brand_new.py", "test_export_filters": "src/shared/map/brand_new.gd",
            "test_face_kinds": "bake/brand_new.py", "test_hand_layers": "tools/brand_new.py",
            "test_kit_trees": "src/shared/map/brand_new.gd", "test_land_codecs": "src/shared/map/brand_new.gd",
            "test_ledge_rule_owner": "bake/brand_new.py", "test_mapxml": "bake/brand_new.py",
            "test_marsh": "src/shared/map/brand_new.gd", "test_no_client_closing": "src/shared/map/brand_new.gd",
            "test_one_canopy_rule": "bake/brand_new.py", "test_rim_easing_owner": "src/shared/map/brand_new.gd",
            "test_shared_helpers": "tests/brand_new_smoke.gd", "test_side_kinds": "bake/brand_new.py",
            "test_side_record": "src/shared/map/brand_new.gd", "test_smokes_end_test": "tests/brand_new_smoke.gd",
            "test_tools_conventions": "bake/brand_new.py", "test_user_paths": "tests/brand_new_smoke.gd",
            "test_vocab_parity": "src/shared/map/brand_new.gd", "test_water_verdict_ratchet": "src/shared/map/brand_new.gd",
        }
        for module, changed in cases.items():
            with self.subTest(module=module):
                self.assertIn(module, [m.removeprefix("tests.") for m in pick_tests.python_modules([changed], REAL, self.graph)])


if __name__ == "__main__":
    unittest.main()
