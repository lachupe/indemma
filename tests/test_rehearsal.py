"""The rehearsal bake (FEAT.708, tools/rehearsal.py): no step of the recipe is forgotten, a planted fault stops its step and is named, a difference
that no table names fails."""
import contextlib
import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.shared import paths  # noqa: E402
from tools import rehearsal, rehearsal_world  # noqa: E402

PLANTED = {
    "a missing field": ("1m", "bake/inputs/area_masks.py", 'out["border"] =', 'out["borders"] =', "KeyError: 'border'"),
    "a NameError": ("1r", "bake/land/relief.py", 'area = data.get("area")', 'area = dat.get("area")', "NameError"),
    "a changed call": ("2", "bake/facts/transform_facts.py", "T.reading_facts(*inputs, T.EVERYWHERE)", "T.reading_facts(*inputs)", "TypeError"),
}


class Tables(unittest.TestCase):
    def test_what_is_left_out_is_a_step_and_has_a_reason(self):
        self.assertEqual(set(rehearsal.LEFT_OUT) - set(recipe.RELEASE_STEPS), set(), "LEFT_OUT names a step the recipe has not")
        self.assertEqual([tag for tag, why in rehearsal.LEFT_OUT.items() if not why.strip()], [])

    def test_a_step_that_runs_godot_is_left_out(self):
        commands = step_folders.release_commands("/nowhere/work", "/nowhere/map")
        godot = [tag for tag in recipe.RELEASE_STEPS if tag not in step_folders.OUTSIDE and step_folders.uses_godot(step_folders._code(tag), commands[tag])]
        self.assertIn("8f", godot)
        self.assertEqual([tag for tag in godot if tag not in rehearsal.LEFT_OUT], [])

    def test_a_known_difference_names_a_rehearsed_step_and_a_compared_run(self):
        for row in rehearsal.KNOWN:
            self.assertIn(row.tag, rehearsal.steps())
            self.assertLessEqual(set(row.runs), {"again", "edited"})
            self.assertTrue(row.names and row.why.strip())


class Verdict(unittest.TestCase):
    def folder(self, **more):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        for name in rehearsal.RUNS:
            rehearsal.note(folder, name, {"tag": "2", "files": {"a": "1"}, "pieces": {"kind k": "1"}, "moved": [], **more.get(name, {})})
        return folder

    def said(self, folder, rows=()):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            holds = rehearsal.verdict(folder, rows)
        return holds, out.getvalue()

    def test_equal_runs_hold(self):
        self.assertEqual(self.said(self.folder()), (True, ""))

    def test_a_piece_moved_with_nothing_changed_fails(self):
        holds, said = self.said(self.folder(again={"moved": ["kind k"]}))
        self.assertFalse(holds)
        self.assertIn("run `again`, step 2", said)

    def test_an_edited_run_unlike_the_cold_one_fails(self):
        for part in ({"files": {"a": "2"}}, {"pieces": {"kind k": "1", "kind stale": "1"}}):
            holds, said = self.said(self.folder(edited=part))
            self.assertFalse(holds)
            self.assertIn("run `edited`, step 2", said)

    def test_a_step_the_runner_would_run_again_fails(self):
        folder = self.folder()
        rehearsal.note(folder, "woken", {"tag": "2", "why": "its code moved"})
        self.assertFalse(self.said(folder)[0])

    def test_a_known_row_holds_its_own_names_only_and_is_reported_when_it_is_gone(self):
        row = rehearsal.Known(("edited",), "2", ("kind",), "why")
        self.assertTrue(self.said(self.folder(edited={"pieces": {}}), (row,))[0])
        self.assertFalse(self.said(self.folder(edited={"pieces": {"kind k": "1", "kinds k": "1"}}), (row,))[0])
        self.assertIn("take it out of KNOWN", self.said(self.folder(), (row,))[1])


@unittest.skipUnless(shutil.which("bwrap"), "no bwrap: the rehearsal does not run here")
class Planted(unittest.TestCase):
    def test_a_planted_fault_stops_its_step_and_names_it(self):
        folder = tempfile.mkdtemp(prefix="rehearsal-", dir=paths.scratch())
        self.addCleanup(rehearsal_world.remove, folder)
        rehearsal.make(folder, "first")
        for fault, (tag, rel, held, planted, error) in PLANTED.items():
            with self.subTest(fault):
                path = os.path.join(folder, "first", "checkout", rel)
                with open(path, encoding="utf-8") as handle:
                    source = handle.read()
                self.assertIn(held, source, "%s: the line this test plants its fault in is gone" % rel)
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(source.replace(held, planted))
                child = rehearsal.driver(folder, "first", "1m", "2p", 1, stdout=subprocess.PIPE)
                said = child.communicate()[0]
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(source)
                self.assertEqual(child.returncode, 1, said)
                self.assertIn("run `first`, step %s stopped" % tag, said)
                self.assertIn(error, said)
                self.assertNotIn("step 2p: exit", said)


if __name__ == "__main__":
    unittest.main()
