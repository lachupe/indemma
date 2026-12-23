"""bake/tools/code_sets.py (PERF.91 B3, ADR 0314): a store's `<step>.code` sets by folder, the recorded-within-declared rule and the
proof of the decision: no heights, water, planes or paint set holds a file of bake/cave_shell."""
import importlib
import os
import shutil
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import code_ran, store as store_mod  # noqa: E402
from tests import scratch_tree  # noqa: E402
from bake.shared.dirty import Dirty  # noqa: E402
from bake.tools import code_sets  # noqa: E402
from tests.step_codes import codes  # noqa: E402


class Fixture(unittest.TestCase):
    def setUp(self):
        self.folder = scratch_tree.folder("fixture_sets_")
        self.name = os.path.basename(self.folder)
        self.write("__init__.py", "")
        self.write("b.py", "def other():\n    return 1\n")
        self.write("a.py", "from %s import b\n\n\ndef make(key):\n    return key * 2\n" % self.name)
        self.store = store_mod.Store(os.path.join(self.folder, "pieces.sqlite"))
        self.patch = codes({"fixture": ""})
        self.patch.start()
        importlib.invalidate_caches()
        self.a = importlib.import_module(self.name + ".a")

    def tearDown(self):
        self.patch.stop()
        self.store.close()
        for name in [n for n in sys.modules if n.startswith(self.name)]:
            del sys.modules[name]
        shutil.rmtree(self.folder)

    def write(self, name, text):
        with open(os.path.join(self.folder, name), "w") as handle:
            handle.write(text)

    def run_step(self):
        d = Dirty("fixture", [], store=self.store)
        d.put("fixture.piece", "a", self.a.make("a").encode())
        d.done()
        d.close()

    def keep(self, step, files):
        with self.store.tx() as tx:
            return code_ran.keep(tx, step, {name: "x" for name in files})


class Report(Fixture):
    def test_a_step_run_shows_its_files_by_folder(self):
        self.run_step()
        sets = code_sets.kept_sets(self.store.db)
        self.assertEqual(list(sets), ["fixture"])
        (recorded,) = sets["fixture"].values()
        grouped = code_sets.by_folder(recorded)
        self.assertEqual(grouped[os.path.relpath(self.folder, ROOT)], ["a.py"])
        lines = []
        code_sets.report(sets, lines.append)
        self.assertTrue(any(line.strip().startswith(os.path.relpath(self.folder, ROOT) + "/") and "a.py" in line for line in lines))

    def test_recorded_within_declared_holds_and_a_file_outside_fails(self):
        self.run_step()
        sets = code_sets.kept_sets(self.store.db)
        (recorded,) = sets["fixture"].values()
        with unittest.mock.patch.object(code_sets, "row_name", return_value="fixture"):
            with unittest.mock.patch.object(code_sets, "declared", return_value=set(recorded)):
                self.assertEqual(code_sets.problems(sets), [])
            held = set(recorded) - {os.path.relpath(self.folder, ROOT) + "/a.py"}
            with unittest.mock.patch.object(code_sets, "declared", return_value=held):
                (found,) = code_sets.problems(sets)
        self.assertEqual(found[3], [os.path.relpath(self.folder, ROOT) + "/a.py"])

    def test_a_step_without_a_row_is_a_problem(self):
        self.run_step()
        (found,) = code_sets.problems(code_sets.kept_sets(self.store.db))
        self.assertIn("no row", found[2])


class Declared(unittest.TestCase):
    def test_a_check_s_set_is_declared_by_its_tool_row(self):
        self.assertEqual(code_sets.row_name("verify.sheet"), "verify")
        self.assertIn("bake/tools/verify.py", code_sets.declared("verify.sheet"))

    def test_every_dotted_name_of_a_step_finds_its_row(self):
        self.assertEqual(code_sets.row_name("solve_regions.heights.real"), "solve_regions")
        self.assertEqual(code_sets.row_name("planes.land.join.banks"), "planes")

    def test_the_kernels_native_py_compiles_are_declared_with_it(self):
        solved = {"bake/shared/story_sweeps.c", "bake/shared/mountain_kernels.cpp"}
        for step, kernels in (("solve_regions.heights.real", solved), ("surface", solved | {"bake/shared/plate_fit.c", "bake/shared/surface_kernels.cpp"})):
            held = code_sets.declared(step)
            self.assertIn("bake/shared/native.py", held, step)
            self.assertEqual({name for name in held if name.endswith((".c", ".cpp"))}, kernels, step)

    def test_the_callers_and_the_entry_of_a_step_handed_on_are_declared(self):
        self.assertIn("bake/world_bake.py", code_sets.declared("frame_land"))
        self.assertIn("bake/far/far_packed.py", code_sets.declared("far_levels"))

    def test_the_runner_is_declared_by_no_step(self):
        runner = {code_ran.name_of(path) for path in code_ran.runner_files()}
        for step in ("frame_land", "solve_regions", "facts", "far_levels", "verify"):
            self.assertFalse(runner & code_sets.declared(step), step)


class CaveShellStaysOut(Fixture):
    def test_a_set_of_heights_water_planes_or_paint_holding_a_cave_shell_file_fails(self):
        for step in ("solve_regions.heights.1", "water", "planes.land.join", "paint"):
            self.keep(step, ["bake/cave_shell/field.py", "bake/shared/dirty.py"])
        sets = code_sets.kept_sets(self.store.db)
        with unittest.mock.patch.object(code_sets, "declared", side_effect=lambda step: {"bake/cave_shell/field.py", "bake/shared/dirty.py"}):
            found = [item for item in code_sets.problems(sets) if "never hold" in item[2]]
        self.assertEqual(sorted(item[0] for item in found), ["paint", "planes.land.join", "solve_regions.heights.1", "water"])
        self.assertTrue(all(item[3] == ["bake/cave_shell/field.py"] for item in found))

    def test_the_same_sets_without_a_cave_shell_file_pass(self):
        for step in ("solve_regions.heights.1", "water", "planes.land.join", "paint"):
            self.keep(step, ["bake/land/story.py", "bake/shared/dirty.py"])
        sets = code_sets.kept_sets(self.store.db)
        with unittest.mock.patch.object(code_sets, "declared", side_effect=lambda step: {"bake/land/story.py", "bake/shared/dirty.py"}):
            self.assertEqual(code_sets.problems(sets), [])

    def test_the_command_line_checks_a_store_file(self):
        self.keep("paint", ["bake/cave_shell/field.py"])
        lines = []
        with unittest.mock.patch("builtins.print", side_effect=lambda *a: lines.append(" ".join(map(str, a)))):
            self.assertEqual(code_sets.main(["--store", self.store.path, "--check"]), 1)
        self.assertTrue(any(line.startswith("PROBLEM paint") for line in lines))

    def test_the_cave_shell_may_hold_its_own_files(self):
        self.keep("cave_shell", ["bake/cave_shell/field.py"])
        self.assertEqual(code_sets.foreign("cave_shell", ["bake/cave_shell/field.py"]), [])


if __name__ == "__main__":
    unittest.main()
