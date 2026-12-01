"""ARCH.22b: the folder split's checks (tools/folder_split_census.py reads the graph the way manifest.godot_reach() does).

  top_edge  per file, the named files in a forbidden top (bake: bake + src/shared; src/runtime: src/; src/shared: src/shared;
            nothing under src/ names bake/ or tools/), held against tests/folder_split_allowlist.json {file: {count, reason}}
  guard     godot_reach() holds no file under src/runtime/

Above a number fails; below it fails "lower it": `tools/folder_split_census.py --lower`.

    python3 -m unittest tests.test_folder_split
"""
# Godot entry points are read as text by the reach census, not walked.
# guards: tools/*.gd project.godot
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import folder_split_census as census  # noqa: E402


class Repository(unittest.TestCase):
    def test_top_edges_match_the_allowlist(self):
        allowed = census.load_allowlist()
        for path, entry in allowed.items():
            self.assertTrue(entry.get("reason"), f"{path}: an allowlist entry needs a reason")
        self.assertEqual(census.edge_problems(allowed, census.top_edges()), [])

    def test_the_bake_reaches_nothing_under_src_runtime(self):
        self.assertEqual(census.runtime_in_reach(), [])


class Rules(unittest.TestCase):
    def test_tops(self):
        top = census.top_of
        self.assertEqual([top("bake/x.gd"), top("bake/steps/bake_facts.gd"), top("src/shared/map/a.gd"), top("src/runtime/hud/a.gd"),
                          top("src/map/a.gd"), top("tools/x.gd"), top("tests/x.gd")],
                         ["bake", "bake", "shared", "runtime", "old", "tools", None])

    def test_forbidden(self):
        f = census.forbidden
        self.assertTrue(f("shared", "runtime"))
        self.assertTrue(f("shared", "bake"))
        self.assertTrue(f("runtime", "bake"))
        self.assertTrue(f("runtime", "tools"))
        self.assertTrue(f("old", "tools"))
        self.assertTrue(f("bake", "runtime"))
        self.assertTrue(f("bake", "tools"))
        self.assertFalse(f("bake", "shared"))
        self.assertFalse(f("runtime", "shared"))
        self.assertFalse(f("runtime", "old"))
        self.assertFalse(f("shared", "shared"))
        self.assertFalse(f("tools", "bake"))

    def test_edges_above_and_below(self):
        self.assertIn("allowed 0", census.edge_problems({}, {"src/a.gd": 1})[0])
        self.assertIn("lower it", census.edge_problems({"src/a.gd": {"count": 2, "reason": "r"}}, {"src/a.gd": 1})[0])
        self.assertEqual(census.edge_problems({"src/a.gd": {"count": 1, "reason": "r"}}, {"src/a.gd": 1}), [])

    def test_a_fixture_tree_is_checked(self):
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for rel, text in {"src/shared/core/a.gd": 'class_name A\nvar x = preload("res://src/runtime/core/b.gd")\n',
                              "src/runtime/core/b.gd": "class_name B\n", "src/map/c.gd": 'var t = load("res://tools/z.gd")\n',
                              "tools/z.gd": "class_name Z\n"}.items():
                (root / rel).parent.mkdir(parents=True, exist_ok=True)
                (root / rel).write_text(text)
            self.assertEqual(census.top_edges(str(root)), {"src/shared/core/a.gd": 1, "src/map/c.gd": 1})


if __name__ == "__main__":
    unittest.main()
