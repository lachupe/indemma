"""Every release step says how it is kept (PERF.91 B4, ADR 0314): a step whose Python entry records calls bake/shared/step_record.py begin(), a step
that always runs says why, and a step with neither is a pure Godot run kept by its static reach and the files it is handed."""
import ast
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe  # noqa: E402
from bake.shared import manifest  # noqa: E402

GODOT_ONLY = ("4", "6w", "8s")


def calls_begin(tree):
    for node in ast.walk(tree):
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "begin" \
                and isinstance(node.func.value, ast.Name) and node.func.value.id == "step_record":
            return True
    return False


class Contract(unittest.TestCase):
    def test_every_recording_entry_calls_begin(self):
        missing = []
        for tag, code in recipe.RELEASE_STEPS.items():
            if not code.entry:
                continue
            path = manifest.module_file(code.entry, manifest.ROOTS)
            self.assertIsNotNone(path, (tag, code.entry))
            with open(path, encoding="utf-8") as handle:
                tree = ast.parse(handle.read())
            if not calls_begin(tree):
                missing.append("%s: %s" % (tag, code.entry))
        self.assertEqual(missing, [], "a release step's Python entry that never begins its record: it could not be kept")

    def test_every_step_records_always_runs_with_a_reason_or_is_a_godot_run(self):
        for tag, code in recipe.RELEASE_STEPS.items():
            if code.entry:
                self.assertFalse(code.always, tag)
            elif code.always:
                self.assertTrue(code.always.strip(), tag)
            else:
                self.assertIn(tag, GODOT_ONLY, "%s has no entry that records and no reason to always run" % tag)
                self.assertTrue(code.godot, tag)

    def test_the_entry_is_among_the_steps_python(self):
        for tag, code in recipe.RELEASE_STEPS.items():
            if code.entry:
                rows = [manifest.step_row(name) for name in code.rows]
                names = set(code.python) | {entry for row in rows for entry in row.python}
                self.assertIn(code.entry, names, tag)


if __name__ == "__main__":
    unittest.main()
