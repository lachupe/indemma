"""bake/call_cache.py: a kept call writes the same bytes and returns the same value; a changed input file, argument or a call that rewrites
what it reads makes it run again."""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import call_cache  # noqa: E402


class CallCacheTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = self.tmp.name
        os.environ["MUME_CACHE"] = os.path.join(self.dir, "cache")
        self.src = os.path.join(self.dir, "in.txt")
        self.out = os.path.join(self.dir, "out", "out.txt")
        with open(self.src, "w") as handle:
            handle.write("one")
        self.calls = 0

    def tearDown(self):
        os.environ.pop("MUME_CACHE", None)
        self.tmp.cleanup()

    def call(self):
        self.calls += 1
        with open(self.src) as handle:
            text = handle.read()
        os.makedirs(os.path.dirname(self.out), exist_ok=True)
        with open(self.out, "w") as handle:
            handle.write(text.upper())
        return {"n": len(text)}

    def kept(self, args=(1,)):
        return call_cache.kept("test", ("bake.call_cache",), list(args), [], [self.out], self.call)

    def test_hit_writes_the_same_bytes(self):
        self.assertEqual(self.kept(), {"n": 3})
        os.remove(self.out)
        self.assertEqual(self.kept(), {"n": 3})
        self.assertEqual(self.calls, 1)
        with open(self.out) as handle:
            self.assertEqual(handle.read(), "ONE")

    def test_a_recorded_input_changed_runs_again(self):
        self.kept()
        with open(self.src, "w") as handle:
            handle.write("three")
        self.assertEqual(self.kept(), {"n": 5})
        self.assertEqual(self.calls, 2)

    def test_other_arguments_run_again(self):
        self.kept((1,))
        self.kept((2,))
        self.assertEqual(self.calls, 2)

    def test_another_named_file_misses(self):
        """The same code and arguments with a different named input (another edges file, at another path) must run again."""
        other = os.path.join(self.dir, "other.txt")
        with open(other, "w") as handle:
            handle.write("four")

        def call(src):
            self.calls += 1
            with open(src) as handle:
                text = handle.read()
            os.makedirs(os.path.dirname(self.out), exist_ok=True)
            with open(self.out, "w") as handle:
                handle.write(text.upper())
            return {"n": len(text)}
        self.assertEqual(call_cache.kept("test", ("bake.call_cache",), [1], [self.src], [self.out], lambda: call(self.src)), {"n": 3})
        self.assertEqual(call_cache.kept("test", ("bake.call_cache",), [1], [other], [self.out], lambda: call(other)), {"n": 4})
        self.assertEqual(self.calls, 2)
        with open(self.out) as handle:
            self.assertEqual(handle.read(), "FOUR")

    def test_another_checkout_never_hits(self):
        self.kept()
        held = call_cache.CHECKOUT
        call_cache.CHECKOUT = os.path.join(self.dir, "other-worktree")
        try:
            self.kept()
        finally:
            call_cache.CHECKOUT = held
        self.assertEqual(self.calls, 2)

    def test_off_always_runs(self):
        os.environ["MUME_BAKE_CALL_CACHE"] = "off"
        try:
            self.kept()
            self.kept()
        finally:
            os.environ.pop("MUME_BAKE_CALL_CACHE")
        self.assertEqual(self.calls, 2)


if __name__ == "__main__":
    unittest.main()
