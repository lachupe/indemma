"""A kept Godot step's static code (PERF.91 review S2): its reach, the engine that runs it and the native libraries its extensions load."""
import os
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.shared import manifest  # noqa: E402


class GodotStepSums(unittest.TestCase):
    def test_a_godot_step_keys_on_the_engine(self):
        tag = next(tag for tag, code in recipe.RELEASE_STEPS.items()
                   if (code.godot or any(manifest.step_row(r).godot for r in code.rows)) and not code.always)
        with unittest.mock.patch.object(manifest, "godot_engine", return_value="4.7.2.stable"):
            before = step_folders.step_sums(tag, python=False)
        with unittest.mock.patch.object(manifest, "godot_engine", return_value="4.7.3.stable"):
            after = step_folders.step_sums(tag, python=False)
        self.assertNotEqual(before, after)

    def test_a_built_native_library_is_no_bake_code(self):
        self.assertFalse(hasattr(manifest, "native_builds"))
        sums = manifest.godot_sums([])
        self.assertFalse([rel for rel in sums if rel.endswith((".so", ".dll", ".dylib"))])


if __name__ == "__main__":
    unittest.main()
