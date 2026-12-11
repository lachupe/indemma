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
        extra = {"fixture.piece": "fixture", "fixture.code": "fixture"}
        owners = unittest.mock.patch.dict(store_mod.manifest._PIECE_OWNERS, extra)
        owners.start()
        self.addCleanup(owners.stop)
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


class CaveShellStaysOut(Fixture):
    def test_a_set_of_heights_water_planes_or_paint_holding_a_cave_shell_file_fails(self):
        for step in ("solve_regions.land.real", "surface", "planes.land.join.banks", "paint"):
            self.keep(step, ["bake/cave_shell/field.py", "bake/shared/dirty.py"])
        sets = code_sets.kept_sets(self.store.db)
        with unittest.mock.patch.object(code_sets, "declared", side_effect=lambda step: {"bake/cave_shell/field.py", "bake/shared/dirty.py"}):
            found = [item for item in code_sets.problems(sets) if "never hold" in item[2]]
        self.assertEqual(sorted(item[0] for item in found), ["paint", "planes.land.join.banks", "solve_regions.land.real", "surface"])
        self.assertTrue(all(item[3] == ["bake/cave_shell/field.py"] for item in found))

    def test_the_same_sets_without_a_cave_shell_file_pass(self):
        for step in ("solve_regions.land.real", "surface", "planes.land.join.banks", "paint"):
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
        self.assertEqual(code_sets.foreign("cave_shell", ["bake/cave_shell/field.py"]), [])


if __name__ == "__main__":
    unittest.main()
