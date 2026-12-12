"""A bake leaves nothing in scratch (PLAN.md B7b, 2026-10-21): the planes stage's `planes_faces_*`, the story passes'
`bake-shifts-*` and the surface inputs' `planes-faces-*` (133 MB) lived in /tmp and were never removed. They are made
in store_paths.scratch() (machine.conf SCRATCH) and removed in a finally, whether the bake ends or fails."""
# guards: tools/store_paths.py
import json
import os
import re
import sys
import tempfile
import time
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402


class Scratch(unittest.TestCase):
    def setUp(self):
        self.home = tempfile.TemporaryDirectory()
        self.addCleanup(self.home.cleanup)
        patch = mock.patch.dict(os.environ, {"SCRATCH": self.home.name})
        patch.start()
        self.addCleanup(patch.stop)

    def test_a_scratch_folder_is_made_in_the_machines_scratch(self):
        folder = store_paths.scratch_dir("bake-shifts-")
        self.assertEqual(os.path.dirname(folder), self.home.name)
        self.assertTrue(os.path.basename(folder).startswith("bake-shifts-"))

    def test_the_stage_removes_its_folder_when_it_fails(self):
        import planes_faces_stage as stage
        seen = []

        def failing(world, inputs, map_path, block, size, say, readings, scratch, statements=None, keep=None, footprints=None, people=None, front_stairs=None):
            seen.append(scratch)
            os.environ["PF_OUT"] = scratch
            with open(os.path.join(scratch, "descs.pkl"), "w") as out:
                out.write("x")
            raise RuntimeError("a tile failed")

        before = os.environ.get("PF_OUT")
        with mock.patch.object(stage, "run_in", failing):
            with self.assertRaises(RuntimeError):
                stage.run("w", "i", "m")
        self.assertEqual(len(seen), 1)
        self.assertEqual(os.path.dirname(seen[0]), self.home.name)
        self.assertFalse(os.path.exists(seen[0]), "removed after a failure")
        self.assertEqual(os.environ.get("PF_OUT"), before, "PF_OUT is not left pointing at a removed folder")
        self.assertEqual(os.listdir(self.home.name), [])

    def _folder(self, name, owner=None, age=0):
        folder = os.path.join(self.home.name, name)
        os.mkdir(folder)
        if owner is not None:
            with open(os.path.join(folder, store_paths.OWNER_FILE), "w") as out:
                json.dump(owner, out)
        if age:
            old = time.time() - age
            os.utime(folder, (old, old))
        return folder

    def test_the_sweep_removes_only_dead_owners_folders(self):
        pid = os.getpid()
        live = store_paths.scratch_dir("planes_faces_", owned=True)
        dead_pid = self._folder("planes_faces_dead", {"pid": 2 ** 22 + 12345, "start": "1"})
        reused = self._folder("planes_faces_reused", {"pid": pid, "start": "0"})       # the pid is alive, the start is not the owner's
        unrelated = self._folder("bake-shifts-dead", {"pid": 2 ** 22 + 12345, "start": "1"})
        fresh = self._folder("planes_faces_fresh")
        stale = self._folder("planes_faces_stale", age=2 * 86400)
        removed = store_paths.sweep_dead_scratch("planes_faces_")
        self.assertEqual(sorted(removed), sorted([dead_pid, reused, stale]))
        for kept in (live, unrelated, fresh):
            self.assertTrue(os.path.isdir(kept), kept)
        for gone in (dead_pid, reused, stale):
            self.assertFalse(os.path.exists(gone), gone)

    def test_the_stage_sweeps_dead_folders_and_marks_its_own(self):
        import planes_faces_stage as stage
        dead = self._folder("planes_faces_dead", {"pid": 2 ** 22 + 12345, "start": "1"})
        seen = []

        def looking(world, inputs, map_path, block, size, say, readings, scratch, statements=None, keep=None, footprints=None, people=None, front_stairs=None):
            seen.append(os.path.exists(os.path.join(scratch, store_paths.OWNER_FILE)))

        with mock.patch.object(stage, "run_in", looking):
            stage.run("w", "i", "m")
        self.assertEqual(seen, [True])
        self.assertFalse(os.path.exists(dead))

    def test_the_bake_removes_what_its_passes_made(self):
        import world_bake
        made_in = []

        def bake(argv, made):
            made.append(store_paths.scratch_dir("planes-faces-"))
            made.append(store_paths.scratch_dir("bake-shifts-"))
            made_in.extend(made)
            return 0

        with mock.patch.object(world_bake, "bake", bake):
            self.assertEqual(world_bake.main([]), 0)
        self.assertEqual(len(made_in), 2)
        self.assertEqual(os.listdir(self.home.name), [])

    def test_no_bake_stage_uses_the_system_temp(self):
        for name in ("tools/world_bake.py", "tools/planes_faces_stage.py"):
            with open(os.path.join(ROOT, name), encoding="utf-8") as source:
                text = source.read()
            self.assertIsNone(re.search(r"tempfile\.(mkdtemp|gettempdir|mkstemp)", text), name)


if __name__ == "__main__":
    unittest.main()
