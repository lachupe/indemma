"""The bake's input guards as one list the preflight runs (bake/input_guards.py, Fable's exits3 review R4 (a)): every module under bake/
that raises a refusal class (a SystemExit subclass defined there) has a guard in GUARDS, so a stage guard can never again fire only inside
the bake (exits3 attempt 2: found.json without facts.masonry, 13 minutes into the bake); a guard refuses here what it refuses there; and no
stage imports the list (a guard added there must stale no bake).

    python3 -m unittest tests.test_input_guards
"""
import ast
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import input_guards  # noqa: E402

BAKE = os.path.join(ROOT, "bake")


def bake_modules():
    """{module name: parsed tree} of every Python file under bake/."""
    out = {}
    for folder, _dirs, files in os.walk(BAKE):
        for name in files:
            if name.endswith(".py"):
                path = os.path.join(folder, name)
                module = os.path.relpath(path, ROOT)[:-3].replace(os.sep, ".")
                with open(path, encoding="utf-8") as handle:
                    out[module] = ast.parse(handle.read(), path)
    return out


def base_names(node):
    return {b.id if isinstance(b, ast.Name) else b.attr for b in node.bases if isinstance(b, (ast.Name, ast.Attribute))}


def called_name(node):
    target = node.func if isinstance(node, ast.Call) else node
    return target.id if isinstance(target, ast.Name) else target.attr if isinstance(target, ast.Attribute) else ""


class TheClass(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.modules = bake_modules()
        classes = [(m, node) for m, tree in cls.modules.items() for node in ast.walk(tree) if isinstance(node, ast.ClassDef)]
        cls.refusals = {node.name for _m, node in classes if "SystemExit" in base_names(node)}
        grew = True
        while grew:
            more = {node.name for _m, node in classes if base_names(node) & cls.refusals}
            grew = not more <= cls.refusals
            cls.refusals |= more
        cls.classes = classes

    def test_the_refusal_classes_are_found(self):
        self.assertTrue({"NoRecord", "HandLayerError"} <= self.refusals, sorted(self.refusals))

    def test_no_stage_imports_the_guards(self):
        # the list is the preflight's, not code of a stage: importing it would put it in a stage's code key, and every guard added would
        # ask for a bake
        importing = sorted(m for m, tree in self.modules.items() if m != "bake.input_guards" and any(
            (isinstance(n, ast.ImportFrom) and (n.module or "").endswith("input_guards"))
            or (isinstance(n, ast.ImportFrom) and any(a.name == "input_guards" for a in n.names))
            or (isinstance(n, ast.Import) and any(a.name.endswith("input_guards") for a in n.names)) for n in ast.walk(tree)))
        self.assertEqual(importing, [])

    def test_every_module_that_refuses_an_input_has_a_guard(self):
        raising = set()
        for module, tree in self.modules.items():
            for node in ast.walk(tree):
                if isinstance(node, ast.Raise) and node.exc is not None and called_name(node.exc) in self.refusals:
                    raising.add(module)
        guarded = {module for _name, _stage, module, _check in input_guards.GUARDS}
        self.assertEqual(sorted(raising - guarded), [], "a module raises a refusal of an input but GUARDS calls none of its guards")
        self.assertEqual(sorted(guarded - set(self.modules)), [], "GUARDS names a module that is not under bake/")


class Refuses(unittest.TestCase):
    """A guard run on a tree refuses what the bake would: the probe in a temporary tree with one input broken."""

    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="input-guards-")
        os.makedirs(os.path.join(self.root, "data", "overlays"))
        os.makedirs(os.path.join(self.root, "data", "world"))
        self.map = os.path.join(self.root, "map.xml")
        with open(self.map, "w") as handle:
            handle.write("<map/>")

    def tearDown(self):
        import shutil
        shutil.rmtree(self.root, ignore_errors=True)

    def write(self, rel, text):
        with open(os.path.join(self.root, rel), "w", encoding="utf-8") as handle:
            handle.write(text)

    def verdicts(self):
        return {name: why for name, _stage, why in input_guards.run(self.map, self.root)}

    def test_found_without_masonry_facts_is_refused_as_the_bake_would(self):
        self.write("data/overlays/found.json", json.dumps({"facts": {"sky": {}}, "bake": {}}))
        said = self.verdicts()
        self.assertIn("facts.masonry", said["found facts.masonry"])
        self.assertIn("facts.chamber", said["found facts.chamber"])
        self.assertIn("no `bake` section", said["found bake section"])

    def test_found_with_the_facts_passes_those_guards(self):
        self.write("data/overlays/found.json", json.dumps({"facts": {"masonry": {}, "chamber": []}}))
        said = self.verdicts()
        self.assertEqual(said["found facts.masonry"], "")
        self.assertEqual(said["found facts.chamber"], "")

    def test_a_broken_hand_layer_is_refused(self):
        self.write("data/overlays/heights_hand.json", '{"statements": [{"id": "a"}, {"id": "a"}]}')
        self.assertIn("heights_hand.json", self.verdicts()["hand layers"])

    def test_no_hand_layer_at_all_passes(self):
        self.assertEqual(self.verdicts()["hand layers"], "")


if __name__ == "__main__":
    unittest.main()
