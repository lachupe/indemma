"""FEAT.418: tools/release/packs.py, which release pack each shipped file is in. The tree keeps the rules (every store
pack in one pack, no script outside code, no preload of another pack's file), and made-up definitions show each rule
catches what it names.

    python3 -m unittest tests.test_release_packs        (or tests/run_all.sh python_unittests)
"""
# reads: world
# guards: tools/release/packs.json
import os
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import packs  # noqa: E402

STORE = {"props": {"folder": "assets/props"}, "world": {"folder": "data/world"}}


def made_up(**changes):
    definitions = {
        "never": ["tools/**", "**/*.md"],
        "code_keeps": [],
        "packs": [
            {"name": "code", "format": 1, "accepts": {"world": [1], "playdata": [1]}},
            {"name": "playdata", "format": 1, "owns": ["data/world/exits.json"]},
            {"name": "world", "format": 1, "store": ["world"], "owns": ["data/world/**"],
             "except": ["data/world/exits.json"]},
            {"name": "props", "format": 1, "store": ["props"]},
        ],
    }
    definitions.update(changes)
    return packs.Packs(definitions, STORE)


FILES = ["src/a.gd", "data/world/exits.json", "data/world/hand.json", "assets/props/README.md", "tools/x.py",
         "assets/props/chair.glb"]


class TreeKeepsTheRules(unittest.TestCase):
    def test_no_problem(self):
        found = packs.problems(packs.load(), packs.tracked(), packs.read_file)
        self.assertEqual(found, [], "\n".join(found))


class Assignment(unittest.TestCase):
    def test_order(self):
        p = made_up()
        self.assertEqual(p.which("tools/x.py"), packs.NEVER)
        self.assertEqual(p.which("assets/props/README.md"), packs.NEVER)
        self.assertEqual(p.which("data/world/exits.json"), "playdata")
        self.assertEqual(p.which("data/world/hand.json"), "world")
        self.assertEqual(p.which("data/world/height.bin"), "world")
        self.assertEqual(p.which("assets/props/chair.glb"), "props")
        self.assertEqual(p.which("src/a.gd"), packs.CODE)

    def test_globs(self):
        self.assertTrue(packs.glob_regex("**/*.md").match("README.md"))
        self.assertTrue(packs.glob_regex("**/*.md").match("a/b/README.md"))
        self.assertFalse(packs.glob_regex("native/*.gdextension").match("native/x/y.gdextension"))
        self.assertTrue(packs.glob_regex("data/world/**").match("data/world/a/b.json"))

    def test_made_up_tree_is_clean(self):
        self.assertEqual(packs.problems(made_up(), FILES, lambda path: ""), [])


class RulesCatch(unittest.TestCase):
    def found(self, p, files=FILES, text=""):
        return "\n".join(packs.problems(p, files, lambda path: text))

    def test_store_pack_named_nowhere(self):
        p = made_up()
        p.store_packs = dict(STORE, murals={"folder": "assets/murals"})
        self.assertIn("store pack murals: named by 0 packs", self.found(p))

    def test_two_owners(self):
        p = made_up(packs=[{"name": "code", "format": 1, "accepts": {"world": [1], "playdata": [1]}},
                           {"name": "playdata", "format": 1, "owns": ["data/world/exits.json"]},
                           {"name": "world", "format": 1, "store": ["world"], "owns": ["data/world/**"]},
                           {"name": "props", "format": 1, "store": ["props"]}])
        self.assertIn("data/world/exits.json: owned by playdata, world", self.found(p))

    def test_script_outside_code(self):
        self.assertIn("a script in pack world", self.found(made_up(), FILES + ["data/world/tool.gd"]))

    def test_preload_of_another_pack(self):
        text = 'const T: Texture2D = preload("res://assets/props/chair.glb")'
        self.assertIn("preloads res://assets/props/chair.glb of pack props", self.found(made_up(), text=text))

    def test_preload_of_code_is_fine(self):
        self.assertEqual(self.found(made_up(), text='const S = preload("res://src/a.gd")'), "")

    def test_stale_glob(self):
        p = made_up(packs=[{"name": "code", "format": 1, "accepts": {"world": [1], "playdata": [1]}},
                           {"name": "playdata", "format": 1, "owns": ["data/items/items.json", "data/world/exits.json"]},
                           {"name": "world", "format": 1, "store": ["world"], "owns": ["data/world/**"],
                            "except": ["data/world/exits.json"]},
                           {"name": "props", "format": 1, "store": ["props"]}])
        self.assertIn("owns data/items/items.json matches no tracked file", self.found(p))

    def test_code_must_accept_world(self):
        p = made_up()
        p.packs["code"] = {"name": "code", "format": 1, "accepts": {"playdata": [1]}}
        self.assertIn("code.accepts does not name world", self.found(p))

    def test_accepted_format_mismatch(self):
        p = made_up()
        p.packs["world"] = dict(p.packs["world"], format=2)
        self.assertIn("does not hold its format 2", self.found(p))


if __name__ == "__main__":
    unittest.main()
