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

    def test_a_plan_kept_in_one_releases_scratch_reads_back_in_the_next(self):
        scratch = os.path.join(self.dir, "scratch")
        os.environ["SCRATCH"] = scratch
        self.addCleanup(os.environ.pop, "SCRATCH", None)

        def release(name):
            work = os.path.join(scratch, name)
            edges, out = os.path.join(work, "inputs", "edges.txt"), os.path.join(work, "land")
            os.makedirs(os.path.dirname(edges))
            os.makedirs(out)
            for path, text in ((edges, "edges"), (os.path.join(work, "inputs", "edges.var"), "twin")):
                with open(path, "w") as handle:
                    handle.write(text)
            return edges, out

        def plan(edges, out):
            self.calls += 1
            with open(edges) as handle, open(os.path.join(os.path.dirname(edges), "edges.var")) as twin:
                text = handle.read() + twin.read()
            with open(os.path.join(out, "plan.txt"), "w") as handle:
                handle.write(text.upper())
            return {"n": len(text)}

        def kept(edges, out):
            return call_cache.kept("test", ("bake.call_cache",), [1], [edges], [os.path.join(out, "plan.txt")], lambda: plan(edges, out),
                                   {"edges": edges, "out": out})

        first = release("release-bake.A")
        self.assertEqual(kept(*first), {"n": 9})
        second = release("release-bake.B")
        self.assertEqual(kept(*second), {"n": 9})
        self.assertEqual(self.calls, 1)
        with open(os.path.join(second[1], "plan.txt")) as handle:
            self.assertEqual(handle.read(), "EDGESTWIN")
        with open(second[0], "w") as handle:
            handle.write("edges moved")
        kept(*second)
        self.assertEqual(self.calls, 2)

    def test_a_record_in_the_output_folder_goes_by_the_output_role(self):
        out, elsewhere = os.path.join(self.dir, "world"), os.path.join(self.dir, "data_world")
        same = call_cache.roots("map", "edges", "overlays", out, out)
        self.assertNotIn("record", same)
        self.assertEqual(call_cache.roots("map", "edges", "overlays", out), same)
        name_of, path_of = call_cache._names(same)
        self.assertEqual(name_of(call_cache.record_file(out)), "out/cover.json")
        apart = call_cache.roots("map", "edges", "overlays", out, elsewhere)
        name_of, path_of = call_cache._names(apart)
        self.assertEqual(name_of(call_cache.record_file(out, elsewhere)), "record/cover.json")
        self.assertEqual(path_of("record/cover.json"), os.path.join(elsewhere, "cover.json"))
        name_of, _ = call_cache._names({"out": out, "record": out})
        self.assertEqual(name_of(os.path.join(out, "x")), "out/x")

    def test_a_named_file_that_appears_runs_again(self):
        """An entry made while a named file was missing (the desolation record of a folder no bake has written yet: call_cache.record_file())
        must not hit once the file is there, nor one made on another folder's record."""
        first, second = os.path.join(self.dir, "a"), os.path.join(self.dir, "b")
        record = call_cache.record_file(first)
        self.assertEqual(record, call_cache.record_file(second, first))
        self.assertNotEqual(record, call_cache.record_file(second))
        kept = lambda named: call_cache.kept("test", ("bake.call_cache",), [1], [named], [self.out], self.call)  # noqa: E731
        kept(record)
        kept(record)
        self.assertEqual(self.calls, 1)
        os.makedirs(first)
        with open(record, "w") as handle:
            handle.write("{}")
        kept(record)
        self.assertEqual(self.calls, 2)
        kept(call_cache.record_file(second))
        self.assertEqual(self.calls, 3)

    def test_a_task_store_reads_back_only_what_reads_the_same(self):
        """TaskStore: an entry is a task's name, its arguments and the store's named files; it hits only while the files the task read still read
        the same; prune() never removes what the run used."""
        folder = os.path.join(self.dir, "tasks")
        store = call_cache.TaskStore(folder, ("bake.call_cache",), [self.src])
        key = store.key("task", [b"one", b"two"])
        self.assertNotEqual(key, store.key("task", [b"onet", b"wo"]))
        self.assertNotEqual(key, store.key("other", [b"one", b"two"]))
        self.assertIs(store.load(key), call_cache.MISS)
        value, files = call_cache.recorded(self.call)
        self.assertEqual([p for p, _ in files], [os.path.abspath(self.src)])
        store.save(key, value, files)
        again = call_cache.TaskStore(folder, ("bake.call_cache",), [self.src])
        self.assertEqual(again.key("task", [b"one", b"two"]), key)
        self.assertEqual(again.load(key), {"n": 3})
        self.assertEqual(again.prune(keep_bytes=0), 0)
        with open(self.src, "w") as handle:
            handle.write("changed")
        self.assertIs(again.load(key), call_cache.MISS)          # the file the task read
        moved = call_cache.TaskStore(folder, ("bake.call_cache",), [self.src])
        self.assertNotEqual(moved.key("task", [b"one", b"two"]), key)      # ... which is a named file of the store too
        self.assertEqual(moved.prune(keep_bytes=0), 1)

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
