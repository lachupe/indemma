import os
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import manifest  # noqa: E402
from bake import bake_inputs, step_folders  # noqa: E402

FOUND_GD = "tools/found_gd/"
BAKE_GD = {
    "bake/room_tiles/flipped_knowledge.gd",
    "bake/room_tiles/produce.gd",
    "bake/room_tiles/room_emit.gd",
    "bake/steps/bake_step.gd",
    "bake/steps/far_rasters.gd",
    "bake/steps/far_tiles.gd",
    "bake/steps/land_painter_bind.gd",
    "bake/wall_facts/produce.gd",
    "bake/wall_facts/solid_arrivals.gd",
}


def tracked(*patterns):
    out = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", *patterns], check=True, capture_output=True).stdout
    return [p for p in out.decode("utf-8").split("\0") if p]


def relative(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/") if os.path.isabs(path) else path.replace(os.sep, "/")


class FoundGdOutsideBake(unittest.TestCase):
    def test_bake_holds_only_the_release_steps_scripts(self):
        self.assertEqual(set(tracked("bake/*.gd")), BAKE_GD,
                         "bake/ holds the GDScript of the far, room tile and wall facts steps only; the found tool's scripts live in tools/found_gd/")

    def test_no_release_step_reaches_the_found_tool(self):
        reached = {}
        for step, row in manifest.STEP_CODE.items():
            files = set()
            if row.python:
                files.update(relative(f) for f in manifest.code_files(*row.python, stop=row.stop))
            if row.godot:
                files.update(relative(f) for f in manifest.gd_files(*row.godot))
            files.update(relative(f) for f in row.data)
            inside = sorted(f for f in files if f.startswith(FOUND_GD))
            if inside:
                reached[step] = inside
        self.assertEqual(reached, {}, "a release step's code key names the found tool's scripts")

    def test_no_release_step_folder_sums_the_found_tool(self):
        reached = {}
        for tag in step_folders.order():
            inside = sorted(name for name in step_folders.static_sums(tag) if name.startswith(FOUND_GD))
            if inside:
                reached[tag] = inside
        self.assertEqual(reached, {}, "a release step's done.json sums the found tool's scripts")

    def test_no_step_code_key_holds_the_found_tool(self):
        held = {step: sorted(rel for rel in map(relative, manifest.code_files(*entries, stop=manifest.CODE_STOP[step])) if rel.startswith(FOUND_GD))
                for step, entries in manifest.CODE.items()}
        self.assertEqual({step: files for step, files in held.items() if files}, {}, "a step's code key holds the found tool's scripts")
        for step in manifest.STEP_CODE:
            row = manifest.step_row(step)
            if row.godot:
                self.assertEqual([rel for rel in manifest.godot_sums(row.godot) if rel.startswith(FOUND_GD)], [], step)

    def test_a_found_tool_change_needs_no_bake(self):
        triggers = bake_inputs.trigger_paths()
        reach = manifest.godot_reach()
        kinds = {path: bake_inputs.kind_of_path(path, triggers, reach) for path in tracked(FOUND_GD)}
        self.assertTrue(kinds, "the found tool's scripts are in tools/found_gd/")
        self.assertEqual({path: kind for path, kind in kinds.items() if kind != "not"}, {},
                         "a change of the found tool wakes a bake step")


if __name__ == "__main__":
    unittest.main()
