"""NEEDS BAKE has one answer (bake/needs.py): a bake folder's manifest.json against the tree, as [(step, why)]."""
import glob
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import needs, recipe
from bake.inputs import folk
from bake.shared import code_ran
from bake.shared import manifest  # noqa: E402
from bake import bake_inputs  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(text)


class NeedsBake(unittest.TestCase):
    def project(self, tmp):
        for rel in bake_inputs.INPUTS:
            path = os.path.join(tmp, rel)
            write(os.path.join(path, "a.jsonl") if rel.endswith("/") else path, "{}\n")
        seed = os.path.join(tmp, "map")
        write(os.path.join(seed, "map.txt"), "type seed\n")
        write(os.path.join(seed, "rooms", "1.txt"), "room 1\n")
        out = os.path.join(tmp, "world")
        write(os.path.join(out, "height.bin"), "x")
        bake_inputs.write(out, {"map": seed}, project=tmp)
        return seed, out

    def inputs(self, tmp, out, seed):
        return needs.differences(needs.record(out), needs.now(seed, tmp))

    def test_needs_bake_one_answer(self):
        with tempfile.TemporaryDirectory() as tmp:
            seed, out = self.project(tmp)
            self.assertEqual(self.inputs(tmp, out, seed), [])
            write(os.path.join(seed, "rooms", "1.txt"), "room 1 moved\n")
            self.assertEqual(self.inputs(tmp, out, seed), [("every step", "input arg:map")])
            write(os.path.join(seed, "rooms", "1.txt"), "room 1\n")
            layer = sorted(r for r in bake_inputs.INPUTS if r in folk.INPUTS)[0]
            write(os.path.join(tmp, layer), '{"rooms": {}}\n')
            self.assertEqual({step for step, _why in self.inputs(tmp, out, seed)}, {"people", "world"})
        self.assertIsNone(needs.needs_bake(ROOT, os.path.join(ROOT, "no-such-folder")))

    def test_a_props_rule_change_is_a_need(self):
        from bake.shared import manifest as held
        with tempfile.TemporaryDirectory() as tmp:
            seed, out = self.project(tmp)
            self.assertEqual(self.inputs(tmp, out, seed), [])
            for rel in held.step_row("props").data:
                self.assertTrue(bake_inputs.is_bake(rel), rel)
                path = os.path.join(tmp, rel)
                was = open(path).read()
                write(path, '{"moved": 1}\n')
                self.assertTrue(self.inputs(tmp, out, seed), rel)
                write(path, was)

    def test_the_files_that_wake_a_step_are_the_moved_inputs_it_reads_and_no_others(self):
        with tempfile.TemporaryDirectory() as tmp:
            seed, out = self.project(tmp)
            self.assertEqual(needs.waking_files("people", tmp, out, seed), [])
            layer = sorted(r for r in bake_inputs.INPUTS if r in folk.INPUTS)[0]
            write(os.path.join(tmp, layer), '{"rooms": {}}\n')
            self.assertIn(layer, needs.waking_files("people", tmp, out, seed))
            self.assertNotIn(layer, needs.waking_files("props", tmp, out, seed))
            self.assertIsNone(needs.waking_files("people", tmp, os.path.join(tmp, "none"), seed))

    def test_a_step_without_a_record_is_new_and_another_interpreter_alone_is_no_need(self):
        steps = {"a": recipe.Code(entry="x"), "m": recipe.Code(reads=(("done", "*"),))}
        with mock.patch.object(recipe, "RELEASE_STEPS", steps):
            self.assertEqual(needs.code_differences({"code": {}}), [("a", "new")])
            self.assertEqual(needs.code_differences({}), [("a", "new")])
            held = {"code": {code_ran.INTERPRETER: "another python"}, "static": {}, "reads": []}
            self.assertEqual(needs.code_differences({"code": {"a": held}}), [])

    def test_a_deferred_bake_holds_its_differences_and_no_others(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "bake_pending.json")
            self.assertEqual(needs.beyond_pending([("census", "code: a.gd")], path), [("census", "code: a.gd")])
            needs.defer([("census", "code: a.gd")], path)
            self.assertEqual(needs.beyond_pending([("census", "code: a.gd")], path), [])
            self.assertEqual(needs.beyond_pending([("census", "code: a.gd"), ("world", "code: b.py")], path), [("world", "code: b.py")])
            needs.defer([("world", "code: b.py")], path)
            self.assertEqual(needs.pending(path), [("census", "code: a.gd"), ("world", "code: b.py")])

    def test_a_scratch_argument_is_not_held(self):
        old = {"code": {}, "inputs": {"arg:settle": "a", "arg:map": "m"}, "knobs": {"PYTHONHASHSEED": "0"}}
        new = {"code": {}, "inputs": {"arg:settle": "b", "arg:map": "m"}, "knobs": {}}
        self.assertEqual(needs.differences(old, new), [])

    def test_nothing_reads_the_old_detectors(self):
        gone = re.compile(r"\b(bake[./]stale|bake[./]stage_bisect|bake[./]snapshot_retention|tools[./]bake_from)\b|release\.sh --probe")
        found = []
        for pattern in ("bake/**/*.py", "tools/**/*.py", "tools/**/*.sh", "bake/**/*.sh", "tests/**/*.py", "src/**/*.gd", "bake/**/*.gd"):
            for path in glob.glob(os.path.join(ROOT, pattern), recursive=True):
                if os.path.abspath(path) == os.path.abspath(__file__):
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    if gone.search(handle.read()):
                        found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
