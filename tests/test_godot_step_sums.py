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

    def test_a_rebuilt_native_library_changes_the_sums(self):
        with tempfile.TemporaryDirectory() as project:
            os.makedirs(os.path.join(project, "native", "bin"))
            platform = manifest.NATIVE_PLATFORM.get(sys.platform, sys.platform)
            with open(os.path.join(project, "native", "x.gdextension"), "w") as handle:
                handle.write('[libraries]\n\n%s = "res://native/bin/libx.so"\n' % platform)
            library = os.path.join(project, "native", "bin", "libx.so")
            with open(library, "wb") as handle:
                handle.write(b"one")
            first = manifest.native_builds(["native/x.gdextension"], project)
            with open(library, "wb") as handle:
                handle.write(b"two")
            self.assertEqual(list(first), ["native/bin/libx.so"])
            self.assertNotEqual(first, manifest.native_builds(["native/x.gdextension"], project))
            os.remove(library)
            self.assertEqual(manifest.native_builds(["native/x.gdextension"], project), {"native/bin/libx.so": "missing"})


if __name__ == "__main__":
    unittest.main()
