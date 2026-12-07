"""BAKE.10 C3 P1: bake/code_stages.py, the first bake stage that runs each Python module.
Made-up module graphs for the rules, the real graph for the guards (a dynamic import, a module no stage reaches).

    python3 -m unittest tests.test_code_stages        (or tests/run_all.sh python_unittests)
"""
import ast
import glob
import os
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake import code_stages, manifest  # noqa: E402

ENTRY = '''from __future__ import annotations
import os
from bake import early, middle, never_named
from bake.tail import helper_late


def shared():
    return early.value()


def only_write():
    return shared() + helper_late()


def read_stage(ctx):
    return shared()


def fit_stage(ctx):
    return middle.run(ctx)


def write_stage(ctx):
    from bake import lazy
    return only_write() + lazy.go()


def planes_stage(ctx):
    import planes_entry
    return planes_entry.run()


def main():
    return read_stage(None)


STAGES = (read_stage, fit_stage, write_stage, planes_stage)
'''
FILES = {
    "world_bake.py": ENTRY,
    "bake/__init__.py": "",
    "bake/early.py": "def value():\n    return 1\n",
    "bake/middle.py": "from bake import deep\n\n\ndef run(c):\n    return deep.f()\n\n\ndef unused():\n    from bake import ghost\n    return ghost\n",
    "bake/deep.py": "def f():\n    return 2\n\n\ndef g():\n    return 3\n",
    "bake/ghost.py": "X = 1\n",
    "bake/never_named.py": "X = 1\n",
    "bake/tail.py": "from bake import late_only\n\n\ndef helper_late():\n    return late_only.k()\n",
    "bake/late_only.py": "def k():\n    return 4\n",
    "bake/lazy.py": "def go():\n    return 5\n",
    "planes_entry.py": "from bake import early, shape\n\n\ndef run():\n    return early.value() + shape.s()\n",
    "bake/shape.py": "def s():\n    return 6\n",
}


def made_up(root):
    for name, text in FILES.items():
        path = os.path.join(root, name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            handle.write(text)


class MadeUpGraph(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        made_up(self.tmp.name)
        found = code_stages.module_stages("world_bake", self.tmp.name, stop=(), run_by_path={})
        self.stage = {os.path.relpath(f, self.tmp.name).replace(os.sep, "/"): s for f, s in found.items()}

    def test_a_module_is_the_first_stage_that_runs_it(self):
        self.assertEqual(self.stage["bake/early.py"], "read")            # read_stage names it (and planes does too: the first stage wins)
        self.assertEqual(self.stage["bake/middle.py"], "fit")
        self.assertEqual(self.stage["bake/deep.py"], "fit")              # what a reached function names follows
        self.assertEqual(self.stage["bake/lazy.py"], "write")            # a body's own import
        self.assertEqual(self.stage["planes_entry.py"], "planes")
        self.assertEqual(self.stage["bake/shape.py"], "planes")

    def test_a_helper_of_the_entry_belongs_to_the_first_stage_that_calls_it(self):
        self.assertEqual(self.stage["bake/tail.py"], "write")
        self.assertEqual(self.stage["bake/late_only.py"], "write")

    def test_a_module_imported_and_never_named_is_the_start(self):
        self.assertEqual(self.stage["bake/never_named.py"], "read")

    def test_what_no_reached_function_names_is_in_no_stage(self):
        self.assertNotIn("bake/ghost.py", self.stage)                  # middle.unused() is never called
        self.assertEqual(self.stage["world_bake.py"], "read")

    def test_a_stop_module_is_not_entered(self):
        found = code_stages.module_stages("world_bake", self.tmp.name, stop=("bake.tail",), run_by_path={})
        names = {os.path.relpath(f, self.tmp.name) for f in found}
        self.assertNotIn("bake/tail.py", names)
        self.assertNotIn("bake/late_only.py", names)

    def test_run_by_path_seeds_a_module_at_its_stage(self):
        found = code_stages.module_stages("world_bake", self.tmp.name, stop=(), run_by_path={"bake.ghost": ("write", "test")})
        self.assertEqual(found[os.path.join(self.tmp.name, "bake", "ghost.py")], "write")


class RealGraph(unittest.TestCase):
    # dynamic imports in the bake's graphs, each with what it loads
    DYNAMIC = {
        "tools/terrain_facts.py": "importlib.import_module('world_bake'): the facts step loads the world bake's module for its helpers; world_bake is the world step's entry, its own graph",
        "bake/surface_recipe.py": "__import__('re'): the standard library, spelled that way for a one-line pattern table",
        "bake/story_cache.py": "importlib.util.resolve_name: name arithmetic for relative imports in the key's own graph walk; it imports nothing",
    }
    # files of the keys' graphs that the name walk does not reach: they count from their step (read for the world step, planes for the planes step)
    UNREACHED = {
        "bake/held_over_drops.py": "imported in a function of straight_faces.py that no reached name calls; the step's stage",
        "bake/water_spikes.py": "imported by held_over_drops.py only",
        "tools/terrain_facts.py": "the facts step's rules; the planes step imports it in a function of feature_catalogue.py no reached name calls",
        # the piece store (ADR 0256, FEAT.514): the facts and people steps run before world_bake.py, which reaches none of these
        "tools/transform_facts.py": "the facts step's entry (the piece store), run before the bake", "bake/transform_people.py": "the people step's entry",
        "bake/transform.py": "the two steps' driver", "bake/ingest.py": "the two steps' ingest",
        "bake/transform_rooms.py": "the rooms step's entry (the piece store), run before the bake",
        "bake/room_facts/__init__.py": "the rooms step's package (the piece store), run before the bake",
        "bake/room_facts/catalogue.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/facts.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/floor.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/layout.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/look.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/maze.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/overlay.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/people.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/presentation.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/reads.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/sky.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/water.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/ways.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/words.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/room_facts/world.py": "the rooms step's rules (the piece store), run before the bake",
        "bake/sides/__init__.py": "the rooms step's package (the piece store), run before the bake",
        "bake/sides/boundary.py": "the rooms step's side rules (the piece store), run before the bake",
        "bake/sides/door_models.py": "the rooms step's side rules (the piece store), run before the bake",
        "bake/sides/geometry.py": "the rooms step's side rules (the piece store), run before the bake",
        "bake/sides/side_records.py": "the rooms step's side rules (the piece store), run before the bake",
    }
    # bake modules in no step's graph: tools, not bake code
    NOT_BAKE = {
        "code_stages.py": "describes the bake (manifest.write()), shapes no byte", "manifest.py": "NO_BYTES", "needs.py": "reads manifests, shapes no byte",
        "place.py": "places a finished release folder, shapes no byte",
        "recipe.py": "a command-line tool",
        "count_bands.py": "the counting checks' bands (data/count_bands.json), read by bake/tools/verify.py and tools/side_closers_census.py: shapes no byte",
        "needles.py": "the word needle's one owner (FEAT.517 tiles): read by bake/tools/ground_census.py and the rule tests, shapes no byte",
        "transform_layout_rooms.py": "the layout_rooms step's Python half: a Godot step, keyed by file in manifest.GODOT_CODE['layout_rooms']",
        "transform_edges.py": "the edge step's Python half (FEAT.516): a Godot step, keyed by file in manifest.GODOT_CODE['edges']",
        "edge_pieces.py": "the edge table's layout in the store (FEAT.516): keyed by file in manifest.GODOT_CODE['edges']",
        "transform_edge_land.py": "the edges on the land (FEAT.517), between the land stages: keyed by file in manifest.GODOT_CODE['edge_land']",
        "bake_store_driver.py": "the bake's ingest and change log in the store, and the two-bake compare: shapes no byte",
    }

    @classmethod
    def setUpClass(cls):
        cls.stages = code_stages.stages()
        cls.keyed = set()
        for step, entries in manifest.CODE.items():
            cls.keyed.update(os.path.relpath(f, ROOT).replace(os.sep, "/") for f in manifest.code_files(*entries, stop=manifest.CODE_STOP[step]))

    def test_every_stage_has_a_count_and_the_late_ones_are_not_empty(self):
        counts = code_stages.counts(self.stages)
        print("modules per stage: " + ", ".join("%s %d" % kv for kv in counts.items()))
        self.assertEqual(list(counts), ["read", "fit", "solve", "land", "fine_field", "write", "planes"])
        self.assertGreater(counts["planes"], 0)
        self.assertGreater(counts["fine_field"], 0)
        self.assertEqual(sum(counts.values()), len(self.stages))

    def test_the_only_late_modules_are_not_run_earlier(self):
        self.assertEqual(self.stages["bake/shape_checks.py"], "planes")
        self.assertEqual(self.stages["tools/world_bake.py"], "read")
        self.assertEqual(self.stages["tools/planes_faces_stage.py"], "planes")

    def test_every_module_of_the_keys_has_a_stage_or_a_reason(self):
        loose = {f for f in self.keyed if f.endswith(".py") and f not in self.stages}
        self.assertEqual(sorted(loose - set(self.UNREACHED)), [], "a module of the keys' graphs no stage reaches: add it to UNREACHED with its reason")
        for name in self.UNREACHED:
            self.assertIn(name, loose, "%s is reached now: drop it from UNREACHED" % name)

    def test_no_bake_module_is_in_no_graph(self):
        facts = {os.path.relpath(f, ROOT).replace(os.sep, "/") for f in manifest.code_files(*manifest.CODE["facts"], stop=manifest.CODE_STOP["facts"])}
        known = self.keyed | facts | set(self.stages)
        orphans = sorted(os.path.basename(f) for f in glob.glob(os.path.join(ROOT, "bake", "*.py"))
                         if os.path.relpath(f, ROOT).replace(os.sep, "/") not in known)
        self.assertEqual([o for o in orphans if o not in self.NOT_BAKE], [], "a bake module no step runs: allowlist it in NOT_BAKE with a reason")
        self.assertEqual([n for n in self.NOT_BAKE if n not in orphans], [], "NOT_BAKE names a module that a step runs now: drop it")

    def test_a_dynamic_import_is_allowlisted_with_its_reason(self):
        found = {}
        for rel in sorted(self.keyed | set(self.stages)):
            if not rel.endswith(".py"):
                continue
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                tree = ast.parse(handle.read())
            for node in ast.walk(tree):
                dynamic = (isinstance(node, ast.Name) and node.id == "__import__") or \
                          (isinstance(node, ast.Import) and any(a.name.split(".")[0] == "importlib" for a in node.names)) or \
                          (isinstance(node, ast.ImportFrom) and (node.module or "").split(".")[0] == "importlib")
                if dynamic:
                    found[rel] = True
        self.assertEqual(sorted(set(found) - set(self.DYNAMIC)), [], "a dynamic import the stage record cannot see: allowlist it in DYNAMIC with its reason")
        self.assertEqual(sorted(set(self.DYNAMIC) - set(found)), [], "DYNAMIC lists a file with no dynamic import: drop it")
        for rel, why in self.DYNAMIC.items():
            self.assertTrue(why.strip(), rel)

    def test_the_manifest_records_the_stages(self):
        with tempfile.TemporaryDirectory() as out:
            record = manifest.write(out, {})
        self.assertEqual(record["code_stages"], self.stages)


if __name__ == "__main__":
    unittest.main()
