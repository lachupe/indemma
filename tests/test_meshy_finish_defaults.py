"""tools/blender/meshy_finish.py (FIX.745): with no flags a model is finished the house way, smooth at 1024 px (the
user, 2026-10-22); flat faces or a smaller texture come only from an explicit flag."""
# guards: tools/blender/meshy_finish.py
import importlib.util
import sys
import types
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]


def finish_module():
    spec = importlib.util.spec_from_file_location("meshy_finish_under_test", ROOT / "tools/blender/meshy_finish.py")
    module = importlib.util.module_from_spec(spec)
    with mock.patch.dict(sys.modules, {"bpy": types.ModuleType("bpy")}):
        spec.loader.exec_module(module)
    return module


class Defaults(unittest.TestCase):
    def parse(self, *flags):
        argv = ["blender", "--", "--input", "in.glb", "--output", "out.glb", *flags]
        with mock.patch.object(sys, "argv", argv):
            return finish_module().arguments()

    def test_bare_run_is_smooth_at_1024(self):
        args = self.parse()
        self.assertTrue(args.smooth)
        self.assertEqual(args.texture, 1024)

    def test_flat_and_smaller_only_by_flag(self):
        args = self.parse("--no-smooth", "--texture", "256")
        self.assertFalse(args.smooth)
        self.assertEqual(args.texture, 256)

    def test_the_callers_explicit_smooth_still_parses(self):
        self.assertTrue(self.parse("--smooth", "--texture", "1024").smooth)


if __name__ == "__main__":
    unittest.main()
