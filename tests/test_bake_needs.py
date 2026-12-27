"""NEEDS BAKE has one answer (bake/needs.py): a bake folder's manifest.json against the tree, as [(step, why)]."""
import glob
import json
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

    def keep(self, out, **steps):
        path = os.path.join(out, "manifest.json")
        with open(path) as handle:
            held = json.load(handle)
        held["code"] = steps
        write(path, json.dumps(held))

    def holding(self, tag, **moved):
        from bake import step_folders
        held = {"code": {}, "static": step_folders.static_sums(tag), "data": step_folders.static_data(tag), "reads": []}
        held["code"].update(moved.get("code", {}))
        held["data"].update(moved.get("data", {}))
        return held

    def test_a_step_is_woken_by_every_part_that_moved_and_not_by_the_first_alone(self):
        with tempfile.TemporaryDirectory() as tmp:
            seed, out = self.project(tmp)
            self.keep(out, **{"8f": self.holding("8f", code={"bake/far/far_levels.py": "stale"}, data={"data/world_table.json": "stale"}),
                              "8o": self.holding("8o", data={"data/other_table.json": "stale"})})
            woke = needs.waking_files("8f", tmp, out, seed)
            self.assertEqual(woke, ["bake/far/far_levels.py", "data/world_table.json"])
            self.assertEqual(needs.waking_files("8o", tmp, out, seed), ["data/other_table.json"])

    def test_a_step_that_holds_wakes_no_file_and_a_step_without_a_record_is_not_an_empty_answer(self):
        with tempfile.TemporaryDirectory() as tmp:
            seed, out = self.project(tmp)
            self.keep(out, **{"8f": self.holding("8f")})
            self.assertEqual(needs.waking_files("8f", tmp, out, seed), [])
            for tag in ("3y", "9", "7sy"):
                self.assertIsNone(needs.waking_files(tag, tmp, out, seed), tag)
            self.assertIsNone(needs.waking_files("8f", tmp, os.path.join(tmp, "none"), seed))
            layer = sorted(r for r in bake_inputs.INPUTS if r in folk.INPUTS)[0]
            write(os.path.join(tmp, layer), '{"rooms": {}}\n')
            write(os.path.join(seed, "rooms", "1.txt"), "room 1 moved\n")
            self.assertEqual(needs.waking_files("8f", tmp, out, seed), [])
            self.assertIsNone(needs.waking_files("world", tmp, out, seed))
            self.assertIsNone(needs.waking_files("people", tmp, out, seed))
            self.assertEqual(needs.main(["--wakes=3y", out]), 3)
            self.assertEqual(needs.main(["--wakes=8f", os.path.join(tmp, "none")]), 2)

    def test_a_step_without_a_record_is_new_and_another_interpreter_alone_is_no_need(self):
        steps = {"a": recipe.Code(entry="x"), "m": recipe.Code(reads=(("done", "*"),))}
        with mock.patch.object(recipe, "RELEASE_STEPS", steps):
            self.assertEqual(needs.code_differences({"code": {}}), [("a", "new")])
            self.assertEqual(needs.code_differences({}), [("a", "new")])
            held = {"code": {code_ran.INTERPRETER: "another python"}, "static": {}, "reads": []}
            self.assertEqual(needs.code_differences({"code": {"a": held}}), [])

    def test_launch_files_and_an_asset_edited_in_place_ask_for_no_bake(self):
        outside = {name: "stale" for name in ("project.godot", "run.sh", "native/band_body.gdextension")}
        with mock.patch.object(recipe, "RELEASE_STEPS", {"a": recipe.Code(entry="x")}):
            held = {"code": dict(outside), "static": {}, "data": {}, "reads": []}
            self.assertEqual(needs.why_asked("a", held), "")
            held["code"]["bake/far/far_levels.py"] = "stale"
            self.assertEqual(needs.why_asked("a", held), "its code changed: bake/far/far_levels.py")
            held = {"code": dict(outside), "static": {}, "data": {"data/world_table.json": "stale"}, "reads": []}
            self.assertEqual(needs.why_asked("a", held), "its data changed: data/world_table.json")
            held = {"code": {"src/shared/core/fan_out.gd": "stale"}, "static": {}, "data": {}, "reads": []}
            self.assertEqual(needs.why_asked("a", held), "its code changed: src/shared/core/fan_out.gd")
            for there, seen, asked in (("run.sh", "another sum", False), ("run.sh", "none", True), ("assets/gone.glb", "a sum", True)):
                name = there if there.startswith("assets/") else "assets/x.glb"
                held = {"reads": [["f", name, seen]]}
                with mock.patch.object(needs.os.path, "exists", return_value=name != "assets/gone.glb"):
                    self.assertEqual(needs.asset_came_or_went(name, held), asked, (name, seen))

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
