"""tools/native_cache.py (BAKE.22): one cache keyed with the compiler's version, a build that fails says why, the bake's kernel says what ran."""
import io
import os
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.shared import native_cache  # noqa: E402

HAS_CC = native_cache.compiler_for("c") is not None


class Key(unittest.TestCase):
    def test_the_compiler_version_is_in_the_key(self):
        files, flags = [("a.c", b"int x;")], native_cache.PARITY_FLAGS
        one = native_cache.key(files, flags, "gcc 14.1")
        self.assertEqual(one, native_cache.key(files, flags, "gcc 14.1"))
        self.assertNotEqual(one, native_cache.key(files, flags, "gcc 14.2"))
        self.assertNotEqual(one, native_cache.key([("a.c", b"int y;")], flags, "gcc 14.1"))
        self.assertNotEqual(one, native_cache.key(files, flags + ["-g"], "gcc 14.1"))
        self.assertNotEqual(one, native_cache.key(files, flags, "gcc 14.1", "10.0.0-stable"))

    @unittest.skipUnless(HAS_CC, "no C compiler")
    def test_a_new_compiler_version_misses_the_cache(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"MUME_CACHE": folder}):
            source = os.path.join(folder, "one.c")
            with open(source, "w") as handle:
                handle.write("int one(void) { return 1; }\n")
            with mock.patch.dict(native_cache._VERSIONS, {native_cache.compiler_for("c"): "gcc 1.0"}):
                first = native_cache.library("one", [source])
                self.assertEqual(first, native_cache.library("one", [source]))
            with mock.patch.dict(native_cache._VERSIONS, {native_cache.compiler_for("c"): "gcc 2.0"}):
                second = native_cache.library("one", [source])
            self.assertTrue(first and second and first != second)
            self.assertTrue(os.path.exists(first) and os.path.exists(second))


@unittest.skipUnless(HAS_CC, "no C compiler")
class Fallback(unittest.TestCase):
    def test_a_syntax_error_is_said_with_the_compilers_message(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"MUME_CACHE": folder}):
            source = os.path.join(folder, "broken.c")
            with open(source, "w") as handle:
                handle.write("int broken(void) { return ; ;; }}} nonsense\n")
            err = io.StringIO()
            with mock.patch("sys.stderr", err):
                self.assertIsNone(native_cache.library("broken", [source]))
            said = err.getvalue()
            self.assertIn("the build failed", native_cache.status("broken")["why"])
            self.assertIn("broken.c", said)
            self.assertIn("error", said)


class Kernel(unittest.TestCase):
    def test_the_bake_kernel_says_what_ran(self):
        from bake.shared import native
        if not HAS_CC:
            self.skipTest("no C compiler")
        self.assertIsNotNone(native.story_sweeps(), native_cache.status("story_sweeps"))   # a compiler exists: the build must work
        self.assertEqual(native.kernel_status("story_sweeps"), {"kernel": "c", "why": None})
        with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
            self.assertIsNone(native.story_sweeps())
            self.assertEqual(native.kernel_status("story_sweeps"), {"kernel": "python", "why": "MUME_BAKE_NATIVE=off"})

    def test_a_broken_kernel_runs_python_and_the_report_says_why(self):
        from bake.land import story
        from bake.shared import native
        real = native.library
        with mock.patch.object(native, "library", lambda name: None), mock.patch.dict(native._WHY, {"story_sweeps": "the build failed (cc, exit 1)"}), \
                mock.patch.dict(native._LOADED, {"story_sweeps": None}):  # kernel_status reads _LOADED; an earlier test may have loaded the real library
            _heights, report = story.story_solve({"1": 0.0, "2": 0.0}, [("1", "2", 1.0)], 0.22, set(), [("1", "2", 2.0)], [])
        self.assertEqual(report["kernel"], "python")
        self.assertIn("the build failed", report["kernel_why"])
        self.assertIs(native.library, real)


if __name__ == "__main__":
    unittest.main()
