"""bake/shared/call_cache.py: a kept call writes the same bytes and returns the same value; a changed input file, argument or a call that rewrites
what it reads makes it run again."""
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import call_cache, code_ran, reads  # noqa: E402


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
        self.run = code_ran.step("cache test")
        self.run.__enter__()
        self.addCleanup(self.run.__exit__, None, None, None)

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
        return call_cache.kept("test", list(args), [self.out], self.call)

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

    def test_another_file_at_the_same_root_misses(self):
        """The same code and arguments with a different file under the same root role must run again."""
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
        self.assertEqual(call_cache.kept("test", [1], [self.out], lambda: call(self.src), {"src": self.src}), {"n": 3})
        self.assertEqual(call_cache.kept("test", [1], [self.out], lambda: call(other), {"src": other}), {"n": 4})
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
            return call_cache.kept("test", [1], [os.path.join(out, "plan.txt")], lambda: plan(edges, out),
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

    def test_a_file_under_a_root_goes_by_its_role(self):
        out = os.path.join(self.dir, "world")
        name_of, path_of = call_cache._names(call_cache.roots(map_path="map", edges_path="edges", overlays_dir="overlays", out_dir=out))
        self.assertEqual(name_of(os.path.join(out, "cover.json")), "out/cover.json")
        self.assertEqual(path_of("out/cover.json"), os.path.join(out, "cover.json"))
        name_of, _ = call_cache._names({"out": out, "other": out})
        self.assertEqual(name_of(os.path.join(out, "x")), "out/x")

    def test_an_unopened_file_keeps_the_entry(self):
        overlays = os.path.join(self.dir, "overlays")
        os.makedirs(overlays)
        used = os.path.join(overlays, "used.json")
        unused = os.path.join(overlays, "unused.json")
        with open(used, "w") as handle:
            handle.write("used")
        with open(unused, "w") as handle:
            handle.write("v1")

        def call():
            self.calls += 1
            with open(used) as handle:
                return handle.read()

        roots = call_cache.roots(overlays_dir=overlays)
        self.assertEqual(call_cache.kept("unopened", [1], [], call, roots), "used")
        with open(unused, "w") as handle:
            handle.write("v2")
        with open(os.path.join(overlays, "draft.json"), "w") as handle:
            handle.write("draft")
        self.assertEqual(call_cache.kept("unopened", [1], [], call, roots), "used")
        self.assertEqual(self.calls, 1)
        with open(used, "w") as handle:
            handle.write("changed")
        self.assertEqual(call_cache.kept("unopened", [1], [], call, roots), "changed")
        self.assertEqual(self.calls, 2)

    def test_an_absent_file_looked_for_by_open_misses_when_added(self):
        absent = os.path.join(self.dir, "overlays", "massifs.json")
        os.makedirs(os.path.dirname(absent), exist_ok=True)

        def call():
            self.calls += 1
            try:
                with open(absent) as handle:
                    return handle.read()
            except FileNotFoundError:
                return "none"

        roots = call_cache.roots(overlays_dir=os.path.dirname(absent))
        self.assertEqual(call_cache.kept("absent", [1], [], call, roots), "none")
        self.assertEqual(call_cache.kept("absent", [1], [], call, roots), "none")
        self.assertEqual(self.calls, 1)
        with open(absent, "w") as handle:
            handle.write("added")
        self.assertEqual(call_cache.kept("absent", [1], [], call, roots), "added")
        self.assertEqual(self.calls, 2)

    def test_a_file_added_to_a_listed_folder_misses(self):
        rooms = os.path.join(self.dir, "map", "rooms")
        os.makedirs(rooms)
        with open(os.path.join(rooms, "000.txt"), "w") as handle:
            handle.write("a")

        def call():
            self.calls += 1
            return sorted(os.listdir(rooms))

        roots = call_cache.roots(map_path=os.path.dirname(rooms))
        self.assertEqual(call_cache.kept("listed", [1], [], call, roots), ["000.txt"])
        self.assertEqual(call_cache.kept("listed", [1], [], call, roots), ["000.txt"])
        self.assertEqual(self.calls, 1)
        with open(os.path.join(rooms, "001.txt"), "w") as handle:
            handle.write("b")
        self.assertEqual(call_cache.kept("listed", [1], [], call, roots), ["000.txt", "001.txt"])
        self.assertEqual(self.calls, 2)

    def test_a_file_added_to_a_scandir_folder_misses(self):
        import pathlib

        folder = os.path.join(self.dir, "scanned")
        os.makedirs(folder)
        with open(os.path.join(folder, "a.txt"), "w") as handle:
            handle.write("a")

        def call():
            self.calls += 1
            return sorted(p.name for p in pathlib.Path(folder).iterdir())

        self.assertEqual(call_cache.kept("scandir", [1], [], call), ["a.txt"])
        self.assertEqual(call_cache.kept("scandir", [1], [], call), ["a.txt"])
        self.assertEqual(self.calls, 1)
        with open(os.path.join(folder, "b.txt"), "w") as handle:
            handle.write("b")
        self.assertEqual(call_cache.kept("scandir", [1], [], call), ["a.txt", "b.txt"])
        self.assertEqual(self.calls, 2)

    def test_a_listed_folder_outside_the_map_keeps_a_step_fresh_until_a_file_is_added(self):
        folder = os.path.join(self.dir, "extra_dir")
        os.makedirs(folder)
        with open(os.path.join(folder, "a.txt"), "w") as handle:
            handle.write("a")

        def call():
            self.calls += 1
            return sorted(os.listdir(folder))

        roots = (code_ran.PROJECT, self.dir)
        with code_ran.step("listed-step", roots):
            self.assertEqual(call_cache.kept("step-list", [1], [], call), ["a.txt"])
        with code_ran.step("listed-hit", roots) as hit:
            self.assertEqual(call_cache.kept("step-list", [1], [], call), ["a.txt"])
        held = hit.tables()
        self.assertTrue(any(sha.startswith("list:") for sha in held.values()), held)
        with mock.patch.object(reads, "touch") as touched:
            self.assertEqual(code_ran.tables_now(held, roots), held)
        self.assertIn(mock.call(folder, "l"), touched.mock_calls)
        with open(os.path.join(folder, "b.txt"), "w") as handle:
            handle.write("b")
        self.assertNotEqual(code_ran.tables_now(held, roots), held)

    def test_a_worker_read_file_misses_when_changed(self):
        from bake.shared import piece_runner
        worker_file = os.path.join(self.dir, "worker.txt")
        with open(worker_file, "w") as handle:
            handle.write("alpha")

        def work(item):
            with open(worker_file) as handle:
                return "%s:%d" % (handle.read(), item)

        def compute():
            self.calls += 1
            return list(piece_runner.imap(work, [1, 2], workers=2, step="test", chunk=1, min_items=1))

        self.assertEqual(call_cache.kept("worker", [1], [], compute), ["alpha:1", "alpha:2"])
        self.assertEqual(call_cache.kept("worker", [1], [], compute), ["alpha:1", "alpha:2"])
        self.assertEqual(self.calls, 1)
        with open(worker_file, "w") as handle:
            handle.write("beta")
        self.assertEqual(call_cache.kept("worker", [1], [], compute), ["beta:1", "beta:2"])
        self.assertEqual(self.calls, 2)

    def test_an_import_read_file_misses_when_changed(self):
        import importlib
        import shutil

        from tests import scratch_tree
        folder = scratch_tree.folder("cache_import_hit_")
        self.addCleanup(shutil.rmtree, folder)
        name = os.path.basename(folder)
        with open(os.path.join(folder, "__init__.py"), "w") as handle:
            handle.write("with open(%r) as handle:\n    VALUE = handle.read()\ndef get():\n    return VALUE\n" % self.src)
        module = importlib.import_module(name)
        self.addCleanup(sys.modules.pop, name)

        def compute():
            self.calls += 1
            return module.get()

        with code_ran.step("import-hit", (code_ran.PROJECT, self.dir)):
            self.assertEqual(call_cache.kept("import-hit", [], [], compute), "one")
            self.assertEqual(call_cache.kept("import-hit", [], [], compute), "one")
            self.assertEqual(self.calls, 1)
            with open(self.src, "w") as handle:
                handle.write("two")
            self.assertEqual(call_cache.kept("import-hit", [], [], compute), "one")
            self.assertEqual(self.calls, 2)

    def test_a_task_store_reads_back_only_what_reads_the_same(self):
        """TaskStore: an entry is a task's name, its arguments and the store's named files; it hits only while the files the task read still read
        the same; prune() never removes what the run used."""
        folder = os.path.join(self.dir, "tasks")
        store = call_cache.TaskStore(folder, [self.src])
        key = store.key("task", [b"one", b"two"])
        self.assertNotEqual(key, store.key("task", [b"onet", b"wo"]))
        self.assertNotEqual(key, store.key("other", [b"one", b"two"]))
        self.assertIs(store.load(key), call_cache.MISS)
        with code_ran.step("tasks"):
            value, files, code = call_cache.recorded(self.call)
        self.assertEqual([p for p, _ in files], [os.path.abspath(self.src)])
        self.assertTrue(code)
        store.save(key, value, files, code)
        again = call_cache.TaskStore(folder, [self.src])
        self.assertEqual(again.key("task", [b"one", b"two"]), key)
        self.assertEqual(again.load(key), {"n": 3})
        self.assertEqual(again.prune(keep_bytes=0), 0)
        with open(self.src, "w") as handle:
            handle.write("changed")
        self.assertIs(again.load(key), call_cache.MISS)
        moved = call_cache.TaskStore(folder, [self.src])
        self.assertNotEqual(moved.key("task", [b"one", b"two"]), key)
        self.assertEqual(moved.prune(keep_bytes=0), 1)

    def test_prune_removes_what_a_killed_process_left_half_written_and_nothing_a_living_one_writes(self):
        folder = os.path.join(self.dir, "partials")
        store = call_cache.TaskStore(folder)
        gone = subprocess.Popen([sys.executable, "-c", ""])
        gone.wait()
        dead, living, unnamed = ("%s.%s.part" % (store.path(name), pid) for name, pid in (("a", gone.pid), ("b", os.getpid()), ("c", "x")))
        for path in (dead, living, unnamed):
            with open(path, "wb") as handle:
                handle.write(b"half")
        self.assertEqual(store.prune(), 1)
        self.assertEqual(sorted(os.listdir(folder)), sorted(map(os.path.basename, (living, unnamed))))

    def test_another_checkout_never_hits(self):
        self.kept()
        held = call_cache.CHECKOUT
        call_cache.CHECKOUT = os.path.join(self.dir, "other-worktree")
        try:
            self.kept()
        finally:
            call_cache.CHECKOUT = held
        self.assertEqual(self.calls, 2)

    def test_memo_data_is_checked_on_call_and_task_cache_hits(self):
        from unittest import mock
        with mock.patch.dict(os.environ, {"MUME_BAKE_CALL_CACHE": "on"}):
            @code_ran.memo()
            def loaded():
                with open(self.src) as handle:
                    return handle.read()

            loaded()
            calls = []
            def compute():
                calls.append(1)
                return loaded()

            def kept():
                return call_cache.kept("memo", [], [], compute)

            self.assertEqual(kept(), "one")
            with code_ran.step("call hit") as hit:
                self.assertEqual(kept(), "one")
            self.assertIn(self.src, hit.data_sums())
            self.assertEqual(calls, [1])
            tasks = call_cache.TaskStore(os.path.join(self.dir, "memo-tasks"))
            value, files, code = call_cache.recorded(compute)
            tasks.save("memo", value, files, code)
            with code_ran.step("task hit") as hit:
                self.assertEqual(tasks.load("memo"), "one")
            self.assertIn(self.src, hit.data_sums())
            with open(self.src, "w") as handle:
                handle.write("new input")
            loaded.cache_clear()
            self.assertEqual(kept(), "new input")
            self.assertEqual(calls, [1, 1, 1])
            self.assertIs(tasks.load("memo"), call_cache.MISS)

    def test_a_table_changed_after_memo_fill_is_never_written_to_call_or_task_cache(self):
        calls = []

        @code_ran.memo()
        def loaded():
            with open(self.src) as handle:
                return handle.read()

        def compute():
            calls.append(1)
            value = loaded()
            with open(self.src, "w") as handle:
                handle.write("changed")
            return value

        self.assertEqual(call_cache.kept("changed-memo", [], [], compute), "one")
        folder = call_cache.cache_dir("changed-memo")
        self.assertEqual(os.listdir(folder), [])
        self.assertEqual(call_cache.kept("changed-memo", [], [], compute), "one")
        self.assertEqual(calls, [1, 1])
        tasks = call_cache.TaskStore(os.path.join(self.dir, "changed-tasks"))
        value, files, code = call_cache.recorded(loaded)
        tasks.save("changed", value, files, code)
        self.assertFalse(os.path.exists(tasks.path("changed")))
        self.assertIs(tasks.load("changed"), call_cache.MISS)

    def test_a_new_read_cannot_relabel_an_old_memo_value(self):
        @code_ran.memo()
        def loaded():
            with open(self.src) as handle:
                return handle.read()

        self.assertEqual(loaded(), "one")
        with open(self.src, "w") as handle:
            handle.write("new")

        def compute():
            with open(self.src) as handle:
                handle.read()
            return loaded()

        self.assertEqual(call_cache.kept("mixed", [], [], compute), "one")
        self.assertEqual(os.listdir(call_cache.cache_dir("mixed")), [])
        tasks = call_cache.TaskStore(os.path.join(self.dir, "mixed-tasks"))
        value, files, code = call_cache.recorded(compute)
        tasks.save("mixed", value, files, code)
        self.assertFalse(os.path.exists(tasks.path("mixed")))

    def test_a_table_changed_during_a_memo_fill_is_not_memoized(self):
        @code_ran.memo()
        def loaded():
            with open(self.src) as handle:
                value = handle.read()
            with open(self.src, "w") as handle:
                handle.write(value + "!")
            return value

        self.assertEqual(loaded(), "one")
        self.assertEqual(loaded.cache_info().currsize, 0)
        self.assertEqual(loaded(), "one!")

    def test_imported_values_keep_the_read_time_version_for_both_persistent_caches(self):
        import importlib
        import shutil

        from tests import scratch_tree
        folder = scratch_tree.folder("cache_import_")
        self.addCleanup(shutil.rmtree, folder)
        name = os.path.basename(folder)
        path = os.path.join(folder, "__init__.py")
        with open(path, "w") as handle:
            handle.write("with open(%r) as handle:\n    VALUE = handle.read()\ndef get():\n    return VALUE\n" % self.src)
        module = importlib.import_module(name)
        self.addCleanup(sys.modules.pop, name)
        with open(self.src, "w") as handle:
            handle.write("changed")
        with code_ran.step("import", (code_ran.PROJECT, self.dir)):
            self.assertEqual(call_cache.kept("changed-import", [], [], module.get), "one")
            self.assertEqual(os.listdir(call_cache.cache_dir("changed-import")), [])
            tasks = call_cache.TaskStore(os.path.join(self.dir, "import-tasks"))
            value, files, code = call_cache.recorded(module.get)
            tasks.save("import", value, files, code)
            self.assertFalse(os.path.exists(tasks.path("import")))
            self.assertIs(tasks.load("import"), call_cache.MISS)

    def test_off_always_runs(self):
        os.environ["MUME_BAKE_CALL_CACHE"] = "off"
        try:
            self.kept()
            self.kept()
        finally:
            os.environ.pop("MUME_BAKE_CALL_CACHE")
        self.assertEqual(self.calls, 2)


class TaskStorePortableTest(unittest.TestCase):
    """A TaskStore entry is proven by content, never by the folder it was made in (FIX.1003): saved in one worktree it reads back in another
    whose files read the same, and misses there when a file the task read differs."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.held = call_cache.CHECKOUT
        self.addCleanup(setattr, call_cache, "CHECKOUT", self.held)
        self.addCleanup(self.tmp.cleanup)
        self.run = code_ran.step("task store test")
        self.run.__enter__()
        self.addCleanup(self.run.__exit__, None, None, None)
        self.store_dir = os.path.join(self.tmp.name, "store")
        self.outside = os.path.join(self.tmp.name, "outside.txt")
        self.write(self.outside, "far")
        for tree in ("a", "b"):
            self.write(os.path.join(self.tmp.name, tree, "data", "named.json"), "{}")
            self.write(os.path.join(self.tmp.name, tree, "data", "read.json"), "one")

    @staticmethod
    def write(path, text):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            handle.write(text)

    def tree(self, name):
        call_cache.CHECKOUT = os.path.join(self.tmp.name, name)
        return call_cache.CHECKOUT

    def store(self):
        return call_cache.TaskStore(self.store_dir, [os.path.join(call_cache.CHECKOUT, "data", "named.json")])

    def task(self):
        with open(os.path.join(call_cache.CHECKOUT, "data", "read.json")) as handle, open(self.outside) as far:
            return handle.read() + far.read()

    def save_in_a(self):
        self.tree("a")
        store = self.store()
        key = store.key("task", [b"args"])
        value, files, code = call_cache.recorded(self.task)
        store.save(key, value, files, code)
        return key

    def test_an_entry_from_another_worktree_hits_on_equal_bytes(self):
        key = self.save_in_a()
        self.tree("b")
        store = self.store()
        self.assertEqual(store.key("task", [b"args"]), key)
        self.assertEqual(store.load(key), "onefar")

    def test_a_read_file_that_differs_misses(self):
        key = self.save_in_a()
        self.write(os.path.join(self.tree("b"), "data", "read.json"), "two")
        self.assertIs(self.store().load(key), call_cache.MISS)

    def test_a_file_outside_the_checkout_is_proven_by_its_own_path(self):
        key = self.save_in_a()
        self.tree("b")
        self.write(self.outside, "near")
        self.assertIs(self.store().load(key), call_cache.MISS)

    def test_a_named_file_that_differs_misses(self):
        key = self.save_in_a()
        self.write(os.path.join(self.tree("b"), "data", "named.json"), "[]")
        self.assertNotEqual(self.store().key("task", [b"args"]), key)


class CacheEligibility(unittest.TestCase):
    def test_an_unrecorded_test_cannot_create_call_or_task_entries(self):
        from unittest import mock
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"MUME_CACHE": folder, "MUME_BAKE_CALL_CACHE": "on"}):
            calls = []
            for _ in range(2):
                self.assertEqual(call_cache.kept("unrecorded", [], [], lambda: calls.append(1) or 7), 7)
            self.assertEqual(calls, [1, 1])
            self.assertIsNone(call_cache.TaskStore.open("unrecorded"))
            store = call_cache.TaskStore(os.path.join(folder, "tasks"))
            store.save("key", 7, [], {"unit.py": "sum"})
            self.assertFalse(os.path.exists(store.path("key")))
            self.assertEqual(os.listdir(folder), ["tasks"])

    def test_a_tools_entry_with_unknown_import_data_cannot_use_the_cache(self):
        from unittest import mock
        main = os.path.join(code_ran.TOOLS, "unknown_entry.py")
        with mock.patch.object(sys.modules["__main__"], "__file__", main, create=True), \
                mock.patch.dict(code_ran.IMPORT_DATA, {main: {main + code_ran.UNKNOWN}}):
            with code_ran.step("entry"):
                self.assertFalse(call_cache.enabled())

    def test_an_arbitrary_span_does_not_authorize_cache_writes(self):
        with code_ran.span("untrusted caller"):
            self.assertFalse(call_cache.enabled())

    def test_step_and_tools_entries_authorize_caches(self):
        from unittest import mock
        with mock.patch.dict(os.environ, {"MUME_BAKE_CALL_CACHE": "on"}):
            with code_ran.step("release"):
                self.assertTrue(call_cache.enabled())
            with mock.patch.object(sys.modules["__main__"], "__file__", os.path.join(code_ran.TOOLS, "example.py"), create=True):
                self.assertTrue(call_cache.enabled())


def _fork_nested_worker(cache_root, inner_src, outer_src, queue):
    os.environ["MUME_CACHE"] = cache_root
    inside_making = []
    with code_ran.step("fork-nested"):
        def inner():
            inside_making.append(bool(code_ran._MAKING))
            with open(inner_src) as handle:
                return handle.read()

        def outer():
            inside_making.append(bool(code_ran._MAKING))
            with open(outer_src) as handle:
                return handle.read() + ":" + call_cache.kept("fork_inner", [], [], inner)

        v1 = call_cache.kept("fork_outer", [], [], outer)
        v2 = call_cache.kept("fork_outer", [], [], outer)
    queue.put((v1, v2, inside_making, bool(code_ran._MAKING)))


class NestedAndRefusalTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = self.tmp.name
        self.cache = os.path.join(self.dir, "cache")
        os.environ["MUME_CACHE"] = self.cache
        self.inner_src = os.path.join(self.dir, "inner.txt")
        self.outer_src = os.path.join(self.dir, "outer.txt")
        with open(self.inner_src, "w") as handle:
            handle.write("in1")
        with open(self.outer_src, "w") as handle:
            handle.write("out1")
        self.run = code_ran.step("nested-test")
        self.run.__enter__()
        self.addCleanup(self.run.__exit__, None, None, None)

    def tearDown(self):
        os.environ.pop("MUME_CACHE", None)
        self.tmp.cleanup()

    def _entry_files(self, label):
        import glob
        import pickle
        pkls = glob.glob(os.path.join(self.cache, "bake-calls", label, "*.pkl"))
        self.assertEqual(len(pkls), 1, pkls)
        with open(pkls[0], "rb") as handle:
            return pickle.load(handle)

    def test_nested_inner_miss_and_eviction_keeps_outer_without_cache_paths(self):
        inner_dir = os.path.join(self.cache, "bake-calls", "inner_evict")
        os.makedirs(inner_dir, exist_ok=True)
        for i in range(call_cache.KEEP + 1):
            p = os.path.join(inner_dir, "old-%d.pkl" % i)
            with open(p, "wb") as handle:
                handle.write(b"stale")
            os.utime(p, (1000 + i, 1000 + i))

        counts = {"outer": 0, "inner": 0}

        def inner():
            counts["inner"] += 1
            with open(self.inner_src) as handle:
                return handle.read()

        def outer():
            counts["outer"] += 1
            with open(self.outer_src) as handle:
                return handle.read() + ":" + call_cache.kept("inner_evict", [], [], inner)

        logs = []
        with mock.patch.object(call_cache, "log", side_effect=logs.append):
            self.assertEqual(call_cache.kept("outer_evict", [], [], outer), "out1:in1")
            self.assertEqual(call_cache.kept("outer_evict", [], [], outer), "out1:in1")
        self.assertEqual(counts, {"outer": 1, "inner": 1})
        self.assertFalse(any("not kept" in line for line in logs), logs)
        entry = self._entry_files("outer_evict")
        names = [n for n, _ in entry["files"]]
        self.assertFalse(any("bake-calls" in n for n in names), names)
        self.assertIn(os.path.abspath(self.inner_src), names)
        self.assertIn(os.path.abspath(self.outer_src), names)

    def test_nested_inner_hit_invalidates_outer_on_inner_data_change(self):
        counts = {"outer": 0, "inner": 0}

        def inner():
            counts["inner"] += 1
            with open(self.inner_src) as handle:
                return handle.read()

        def outer():
            counts["outer"] += 1
            with open(self.outer_src) as handle:
                return handle.read() + ":" + call_cache.kept("inner_data", [], [], inner)

        self.assertEqual(call_cache.kept("inner_data", [], [], inner), "in1")
        self.assertEqual(counts, {"outer": 0, "inner": 1})
        self.assertEqual(call_cache.kept("outer_data", [], [], outer), "out1:in1")
        self.assertEqual(counts, {"outer": 1, "inner": 1})
        self.assertEqual(call_cache.kept("outer_data", [], [], outer), "out1:in1")
        self.assertEqual(counts, {"outer": 1, "inner": 1})

        with open(self.inner_src, "w") as handle:
            handle.write("in2")
        self.assertEqual(call_cache.kept("outer_data", [], [], outer), "out1:in2")
        self.assertEqual(counts, {"outer": 2, "inner": 2})

    def test_nested_inner_hit_invalidates_outer_on_inner_source_change(self):
        import importlib
        import shutil

        from tests import scratch_tree

        folder = scratch_tree.folder("cache_nested_src_")
        self.addCleanup(shutil.rmtree, folder)
        name = os.path.basename(folder)
        mod_path = os.path.join(folder, "__init__.py")
        with open(mod_path, "w") as handle:
            handle.write("def value():\n    return 'v1'\n")
        module = importlib.import_module(name)
        self.addCleanup(sys.modules.pop, name)

        counts = {"outer": 0, "inner": 0}

        def inner():
            counts["inner"] += 1
            return module.value()

        def outer():
            counts["outer"] += 1
            return "outer:" + call_cache.kept("inner_src", [], [], inner)

        with code_ran.step("nested-src-1", (code_ran.PROJECT, self.dir)):
            self.assertEqual(call_cache.kept("inner_src", [], [], inner), "v1")
            self.assertEqual(call_cache.kept("outer_src", [], [], outer), "outer:v1")
            self.assertEqual(counts, {"outer": 1, "inner": 1})
            self.assertEqual(call_cache.kept("outer_src", [], [], outer), "outer:v1")
            self.assertEqual(counts, {"outer": 1, "inner": 1})

        outer_entry = self._entry_files("outer_src")
        self.assertIn(os.path.relpath(mod_path, code_ran.PROJECT), outer_entry["code"])

        with open(mod_path, "w") as handle:
            handle.write("def value():\n    return 'v2_changed'\n")
        importlib.reload(module)
        with code_ran.step("nested-src-2", (code_ran.PROJECT, self.dir)):
            self.assertEqual(call_cache.kept("outer_src", [], [], outer), "outer:v2_changed")
            self.assertEqual(counts, {"outer": 2, "inner": 2})

    def test_machinery_guard_off_in_call_after_exception_three_deep_and_in_fork(self):
        import multiprocessing

        seen_making = []

        def level3():
            seen_making.append(bool(code_ran._MAKING))
            with open(self.inner_src) as handle:
                return handle.read()

        def level2():
            seen_making.append(bool(code_ran._MAKING))
            return "l2:" + call_cache.kept("deep3", [], [], level3)

        def level1():
            seen_making.append(bool(code_ran._MAKING))
            with open(self.outer_src) as handle:
                return handle.read() + ":" + call_cache.kept("deep2", [], [], level2)

        self.assertEqual(call_cache.kept("deep1", [], [], level1), "out1:l2:in1")
        self.assertEqual(seen_making, [False, False, False])
        self.assertEqual(code_ran._MAKING, [])
        self.assertEqual(call_cache.kept("deep1", [], [], level1), "out1:l2:in1")
        with open(self.inner_src, "w") as handle:
            handle.write("in3")
        self.assertEqual(call_cache.kept("deep1", [], [], level1), "out1:l2:in3")
        self.assertEqual(code_ran._MAKING, [])

        with mock.patch.object(call_cache.pickle, "load", side_effect=RuntimeError("boom")), self.assertRaises(RuntimeError):
            call_cache.kept("deep1", [], [], level1)
        self.assertEqual(code_ran._MAKING, [])

        ctx = multiprocessing.get_context("fork")
        q = ctx.Queue()
        proc = ctx.Process(target=_fork_nested_worker, args=(self.cache, self.inner_src, self.outer_src, q))
        proc.start()
        proc.join(timeout=30)
        self.assertEqual(proc.exitcode, 0)
        v1, v2, child_making, child_after = q.get(timeout=5)
        self.assertEqual(v1, "out1:in3")
        self.assertEqual(v2, "out1:in3")
        self.assertEqual(child_making, [False, False])
        self.assertFalse(child_after)

    def test_inner_hit_output_file_read_by_outer_matches_miss(self):
        inner_out = os.path.join(self.dir, "inner_out.txt")
        outer_out = os.path.join(self.dir, "outer_out.txt")
        counts = {"outer": 0, "inner": 0}

        def inner():
            counts["inner"] += 1
            with open(self.inner_src) as handle:
                text = handle.read().upper()
            with open(inner_out, "w") as handle:
                handle.write(text)
            return len(text)

        def outer(label):
            def run():
                counts["outer"] += 1
                call_cache.kept("inner_writes", [], [inner_out], inner)
                with open(inner_out) as handle:
                    body = handle.read()
                with open(outer_out, "w") as handle:
                    handle.write("got:" + body)
                return body
            return call_cache.kept(label, [], [outer_out], run)

        self.assertEqual(outer("outer_from_miss"), "IN1")
        self.assertEqual(counts, {"outer": 1, "inner": 1})
        self.assertEqual(outer("outer_from_miss"), "IN1")
        self.assertEqual(counts, {"outer": 1, "inner": 1})

        os.remove(inner_out)
        self.assertEqual(outer("outer_from_hit"), "IN1")
        self.assertEqual(counts, {"outer": 2, "inner": 1})
        self.assertEqual(outer("outer_from_hit"), "IN1")
        self.assertEqual(counts, {"outer": 2, "inner": 1})
        entry_miss = self._entry_files("outer_from_miss")
        entry_hit = self._entry_files("outer_from_hit")
        self.assertEqual(entry_miss["files"], entry_hit["files"])

    def test_mid_call_data_change_still_refused_and_names_file(self):
        def mutate_file():
            with open(self.inner_src) as handle:
                text = handle.read()
            with open(self.inner_src, "w") as handle:
                handle.write(text + "!")
            return text

        logs = []
        with mock.patch.object(call_cache, "log", side_effect=logs.append):
            self.assertEqual(call_cache.kept("refuse_mod", [], [], mutate_file), "in1")
        self.assertTrue(any("not kept (data changed while it ran:" in line and self.inner_src in line and "(changed" in line for line in logs), logs)

        vanish = os.path.join(self.dir, "vanish.txt")
        with open(vanish, "w") as handle:
            handle.write("bye")

        def delete_file():
            with open(vanish) as handle:
                text = handle.read()
            os.remove(vanish)
            return text

        logs = []
        with mock.patch.object(call_cache, "log", side_effect=logs.append):
            self.assertEqual(call_cache.kept("refuse_del", [], [], delete_file), "bye")
        self.assertTrue(any("not kept (data changed while it ran:" in line and vanish in line and "(missing)" in line for line in logs), logs)

        watched = os.path.join(self.dir, "watched")
        os.makedirs(watched)

        def add_entry():
            names = os.listdir(watched)
            with open(os.path.join(watched, "new.txt"), "w") as handle:
                handle.write("x")
            return names

        logs = []
        with mock.patch.object(call_cache, "log", side_effect=logs.append):
            self.assertEqual(call_cache.kept("refuse_dir", [], [], add_entry), [])
        self.assertTrue(any("not kept (data changed while it ran:" in line and watched in line and "(listing changed)" in line for line in logs), logs)


if __name__ == "__main__":
    unittest.main()
