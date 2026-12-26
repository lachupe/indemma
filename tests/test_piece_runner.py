"""bake/shared/piece_runner.py: the bake's one pool for the per-piece work inside a step. The values (and so the store and its change log, the
parent alone writing) are the same for one worker and for many; the workers read the parent's state by the fork, nothing pickled in.

    python3 -m unittest tests.test_piece_runner
"""
import hashlib
import io
import json
import multiprocessing
import os
import sys
import tempfile
import threading
import time
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import piece_runner, pool_size  # noqa: E402
from bake.shared import store as store_mod
from bake.shared.dirty import Dirty  # noqa: E402
from tests.step_codes import codes  # noqa: E402


def _touched(megabytes):
    block = bytearray(megabytes << 20)
    block[::4096] = b"x" * len(block[::4096])
    return block


class _Unpicklable:
    """State a worker may only have by the fork (a pickle of it fails)."""

    def __init__(self, n):
        self.rows = [hashlib.sha256(str(i).encode()).digest() for i in range(n)]

    def __reduce__(self):
        raise TypeError("inherited by the fork, never pickled")


def _journal(path, workers):
    """A step's run on a fresh store: its keys computed on `workers`, put by the parent; the journal (the change log) and the pieces."""
    state = _Unpicklable(64)
    store = store_mod.Store(path)
    try:
        with codes({"step": "c"}):
            d = Dirty("step", [], store=store)
        fresh = piece_runner.compute("step", ["%02d" % i for i in range(64)], lambda k: state.rows[int(k)] * 2, workers=workers)
        for k in sorted(fresh):
            d.put("step:out", k, fresh[k])
        d.done()
        return (list(store.db.execute("SELECT seq, kind, key, by, old_hash, new_hash FROM journal ORDER BY rowid")),
                list(store.db.execute("SELECT kind, key, hash, value, seq FROM piece ORDER BY kind, key")))
    finally:
        store.close()


class Runner(unittest.TestCase):
    def test_values_in_order_any_workers(self):
        state = _Unpicklable(100)
        keys = list(range(100))[::-1]
        one = piece_runner.compute("t", keys, lambda k: state.rows[k], workers=1)
        for n in (2, 4, 12):
            many = piece_runner.compute("t", keys, lambda k: state.rows[k], workers=n)
            self.assertEqual(list(many.items()), list(one.items()))

    def test_store_and_change_log_equal(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(_journal(os.path.join(tmp, "a.sqlite"), 1), _journal(os.path.join(tmp, "b.sqlite"), 12))

    def test_worker_error_reaches_the_parent(self):
        def bad(k):
            if k == 7:
                raise ValueError("key 7")
            return k
        with self.assertRaises(ValueError):
            piece_runner.compute("t", range(20), bad, workers=4)

    def test_nested_runs_in_the_worker(self):
        inner = lambda k: sum(piece_runner.map_ordered(lambda j: j * k, range(10), 4))      # noqa: E731
        self.assertEqual(piece_runner.compute("t", range(16), inner, workers=4), {k: 45 * k for k in range(16)})

    def test_isolate_never_runs_in_the_parent(self):
        pid = os.getpid()
        got = list(piece_runner.imap(lambda k: os.getpid(), [1, 2], 1, isolate=True))
        self.assertTrue(all(p != pid for p in got))

    def test_start_sees_the_state_at_its_call(self):
        state = {"n": 1}
        for workers in (1, 4):
            state["n"] = 1
            pending = piece_runner.start("t", range(3), lambda k: k * state["n"], workers=workers, isolate=workers > 1)
            state["n"] = 100
            self.assertEqual(pending.take(), {0: 0, 1: 1, 2: 2})

    def test_isolated_compute_leaves_the_parent_untouched(self):
        pid, touched = os.getpid(), []

        def fn(k):
            touched.append(k)
            return os.getpid()
        got = piece_runner.compute("t", [1, 2, 3], fn, workers=2, isolate=True)
        self.assertEqual(touched, [])
        self.assertTrue(all(p != pid for p in got.values()))

    def test_a_killed_worker_fails_the_run(self):
        import signal
        from concurrent.futures.process import BrokenProcessPool

        def fn(k):
            if k == 3:
                os.kill(os.getpid(), signal.SIGKILL)
            return k
        with self.assertRaises(BrokenProcessPool):
            piece_runner.compute("t", range(16), fn, workers=4)
        with self.assertRaises(BrokenProcessPool):
            list(piece_runner.imap(fn, range(16), 4))

    def test_failed_sink_is_not_reused_and_worker_error_survives_salvage(self):
        from concurrent.futures import Future
        for worker_error in (False, True):
            first = RuntimeError("first")
            sink = mock.Mock(side_effect=ValueError("sink") if worker_error else first)
            pool = mock.Mock()
            futures = [Future(), Future()]
            if worker_error:
                futures[0].set_exception(first)
            else:
                futures[0].set_result(([0], 0))
            futures[1].set_result(([1], 0))
            pool.submit.side_effect = futures
            with (
                mock.patch.object(piece_runner, "_executor", return_value=pool),
                mock.patch.object(piece_runner, "as_completed", return_value=futures),
                self.assertRaises(RuntimeError) as caught,
            ):
                piece_runner.as_done(int, [0, 1], 2, sink, min_items=2)
            self.assertIs(caught.exception, first)
            self.assertEqual(sink.call_count, 1)

    def test_a_stop_takes_every_result_finished_in_a_worker_and_ends_the_rest(self):
        import time
        took, stopped = [], []

        def fn(k):
            time.sleep({0: 0, 1: 0.2, 2: 0.2, 3: 60}[k])
            return -k

        def take(k, value):
            if not stopped:
                stopped.append(k)
                time.sleep(1.5)
                raise KeyboardInterrupt
            took.append((k, value))
        threads = set(threading.enumerate())
        began = time.monotonic()
        with self.assertRaises(KeyboardInterrupt):
            piece_runner.as_done(fn, range(4), 4, take, min_items=2)
        self.assertLess(time.monotonic() - began, 20)
        self.assertEqual(sorted(took), [(0, 0), (1, -1), (2, -2)])
        self.assertEqual(set(threading.enumerate()) - threads, set())

    def test_a_worker_ends_on_a_stop_whatever_its_step_installed(self):
        import signal

        from bake.shared import dirty
        before = {s: signal.getsignal(s) for s in (signal.SIGINT, signal.SIGTERM)}
        self.addCleanup(lambda: [signal.signal(s, h) for s, h in before.items()])
        dirty.stop_on()
        got = list(piece_runner.imap(lambda k: (signal.getsignal(signal.SIGINT), signal.getsignal(signal.SIGTERM)), range(4), 2,
                                     isolate=True))
        self.assertEqual(set(got), {(signal.SIG_DFL, signal.SIG_DFL)})

    def test_a_steps_own_pool_runs_its_workers_as_workers(self):
        import signal

        from bake.shared import dirty
        before = {s: signal.getsignal(s) for s in (signal.SIGINT, signal.SIGTERM)}
        self.addCleanup(lambda: [signal.signal(s, h) for s, h in before.items()])
        dirty.stop_on()
        with piece_runner.pool(2) as pool:
            got = {pool.submit(signal.getsignal, s).result() for s in (signal.SIGINT, signal.SIGTERM)}
        self.assertEqual(got, {signal.SIG_DFL})

    def test_no_bake_module_makes_a_process_pool_of_its_own(self):
        import re
        bake = os.path.join(ROOT, "bake")
        found = []
        for folder, _dirs, files in os.walk(bake):
            for name in files:
                path = os.path.join(folder, name)
                if name.endswith(".py") and path != os.path.join(bake, "shared", "piece_runner.py"):
                    with open(path, encoding="utf-8") as handle:
                        if re.search(r"ProcessPoolExecutor\(|\.Pool\(", handle.read()):
                            found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [], "a pool outside piece_runner.pool() keeps the step's handlers and outlives it")

    def test_an_error_in_take_is_not_taken_again(self):
        took = []

        def take(k, value):
            if k == 0:
                raise ValueError("take of 0")
            took.append(k)
        with self.assertRaises(ValueError):
            piece_runner.as_done(lambda k: k, [0], 4, take, min_items=1, isolate=True)
        self.assertEqual(took, [])

    def test_workers_for_budget(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {pool_size.ENV: "", pool_size.RECORD_ENV: os.path.join(folder, "peaks.json"),
                                                                             "GODOT_SLOT_DIR": folder}), \
                mock.patch.object(pool_size, "jobs", return_value=12), \
                mock.patch.object(pool_size, "mem_available_mb", return_value=3000 + 2 * pool_size.DEFAULT_MB):
            self.assertEqual(pool_size.workers_for("x"), 2)
            pool_size.note_peak("people", 200)
            self.assertEqual(pool_size.workers_for("people"), 2 * pool_size.DEFAULT_MB // 230)
            self.assertEqual(pool_size.workers_for("people", 3), 3)
            self.assertEqual(pool_size.workers_for("people", want=4), 4)
            pool_size.note_peak("people", pool_size.DEFAULT_MB * 2)
            self.assertEqual(pool_size.workers_for("people"), 1)
            pool_size.note_peak("people", 100)
            self.assertEqual(pool_size.workers_for("people"), 1, "a smaller run never lowers the charge")
            pool_size.note_peak("pmap", 10)
            self.assertEqual(pool_size.worker_mb("pmap"), pool_size.FLOOR_MB["pmap"], "a measurement never charges less than the floor")
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {pool_size.RECORD_ENV: ""}):
            pool_size.note_peak("unnamed_record_case", 5000)
            self.assertEqual(pool_size.worker_mb("unnamed_record_case"), pool_size.DEFAULT_MB, "no record named: floors alone, nothing kept")
        with mock.patch.dict(os.environ, {pool_size.ENV: "12"}):
            self.assertEqual(pool_size.workers_for("x"), 12)

    def test_a_running_godot_s_promised_growth_is_left_free(self):
        sys.path.insert(0, ROOT)
        from bake.shared import slot_charge
        with tempfile.TemporaryDirectory() as folder, \
                mock.patch.dict(os.environ, {pool_size.ENV: "", pool_size.RECORD_ENV: os.path.join(folder, "peaks.json"),
                                             "GODOT_SLOT_DIR": os.path.join(folder, "slots")}), \
                mock.patch.object(pool_size, "jobs", return_value=12), \
                mock.patch.object(pool_size, "mem_available_mb", return_value=3000 + 8 * pool_size.DEFAULT_MB):
            os.makedirs(os.path.join(folder, "slots"))
            alone = pool_size.workers_for("x")
            pid = os.getpid()
            with open(os.path.join(folder, "slots", "charge.0"), "w", encoding="ascii") as handle:
                handle.write("%d %s %.3f" % (pid, slot_charge.start_time(pid), slot_charge.largest_rss_gb(pid) + 6))
            beside = pool_size.workers_for("x")
        self.assertEqual(alone, 8)
        self.assertLess(beside, alone)
        self.assertEqual(beside, 1)

    def test_a_live_pool_s_promise_keeps_a_godot_out(self):
        sys.path.insert(0, ROOT)
        from bake.shared import slot_charge
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"GODOT_SLOT_DIR": folder, pool_size.RECORD_ENV: ""}):
            meminfo = os.path.join(folder, "meminfo")
            with open(meminfo, "w", encoding="ascii") as handle:
                handle.write("MemTotal: 33554432 kB\nMemAvailable: %d kB\n" % (8 * 1024 * 1024))
            ask = ["slot_charge.py", "admit", folder, "4", "100", "0", "8", meminfo]
            self.assertEqual(slot_charge.main(ask), 0, "4 GB fit in 8 GB free with no promise")
            with pool_size.promised("pmap", 6):
                self.assertEqual(len(slot_charge.pools(folder)), 1)
                self.assertEqual(slot_charge.main(ask), 4, "the pool's 6 x 1000 MB promise leaves no room for 4 GB")
                with mock.patch.object(pool_size, "jobs", return_value=12), \
                        mock.patch.object(pool_size, "mem_available_mb", return_value=pool_size.RESERVE_MB + 12 * pool_size.DEFAULT_MB):
                    self.assertLess(pool_size.workers_for("pmap"), 12, "a pool sized beside another counts its promise")
            self.assertEqual(slot_charge.pools(folder), [])
            self.assertEqual(slot_charge.main(ask), 0)

    def test_two_pools_of_one_process_share_one_promise(self):
        from bake.shared import slot_charge
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"GODOT_SLOT_DIR": folder, pool_size.RECORD_ENV: ""}):
            with pool_size.promised("pmap", 6, beside={"people": 5}):
                rows = slot_charge.pools(folder)
                self.assertEqual(len(rows), 1)
                self.assertAlmostEqual(rows[0][0], (6 * pool_size.FLOOR_MB["pmap"] + 5 * pool_size.FLOOR_MB["people"]) / 1024, places=2)
            self.assertEqual(slot_charge.pools(folder), [])

    def test_a_pool_in_the_test_suite_leaves_the_real_ledger_untouched(self):
        import glob
        import subprocess
        env = {k: v for k, v in os.environ.items() if k != "GODOT_SLOT_DIR"}
        with mock.patch.dict(os.environ, env, clear=True):
            ledger = pool_size.slot_dir()
            self.assertTrue(pool_size.in_test_run())
            mine = lambda pid: glob.glob(os.path.join(ledger, "pool.%d.*" % pid))
            seen = piece_runner.map_ordered(lambda k: mine(os.getppid()), list(range(20)), 4, "ledger_case")
            self.assertEqual([found for found in seen if found], [])
            later = piece_runner.start("ledger_case", range(20), lambda k: mine(os.getppid()), workers=4)
            self.assertEqual(mine(os.getpid()), [])
            self.assertEqual([found for found in later.take().values() if found], [])
            child = subprocess.run([sys.executable, "-c", "import glob, os, sys\nsys.path.insert(0, %r)\n"
                                    "from bake.shared import pool_size\nwith pool_size.promised('ledger_case', 4):\n"
                                    "    print(len(glob.glob(os.path.join(pool_size.slot_dir(), 'pool.%%d.*' %% os.getpid()))))\n" % ROOT],
                                   capture_output=True, text=True, check=True, env=env)
            self.assertEqual(child.stdout.strip(), "0", "a process a test starts writes no promise either")

    def test_a_pool_under_python_test_timeout_leaves_the_real_ledger_untouched(self):
        import subprocess
        import time
        env = {k: v for k, v in os.environ.items() if k != "GODOT_SLOT_DIR"}
        env["PYTHONPATH"] = ROOT
        with tempfile.TemporaryDirectory() as folder:
            out = os.path.join(folder, "seen")
            os.makedirs(os.path.join(folder, "tests"))
            with open(os.path.join(folder, "tests", "test_ledger_probe.py"), "w", encoding="utf-8") as handle:
                handle.write("import glob, os, unittest\nfrom bake.shared import pool_size\n"
                             "class Probe(unittest.TestCase):\n    def test(self):\n"
                             "        with pool_size.promised('ledger_case', 4):\n"
                             "            seen = glob.glob(os.path.join(pool_size.slot_dir(), 'pool.%%d.*' %% os.getpid()))\n"
                             "        with open(%r, 'w') as f:\n            f.write('%%s %%d' %% (pool_size.in_test_run(), len(seen)))\n" % out)
            subprocess.run(["setsid", "-f", sys.executable, "-m", "tests.python_test_timeout", "test_ledger_probe.py", "60"],
                           cwd=folder, env=env, check=True)
            deadline = time.time() + 60
            while not os.path.exists(out) and time.time() < deadline:
                time.sleep(0.2)
            with open(out, encoding="utf-8") as handle:
                self.assertEqual(handle.read(), "True 0", "a module run by tests/python_test_timeout.py, detached from this run, promises nothing")

    def _record(self, start=None, free=9000):
        """The path of a record holding `start`, with `free` MB beyond the reserve, 12 jobs and an empty ledger."""
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        record = os.path.join(folder.name, "peaks.json")
        if start:
            with open(record, "w", encoding="utf-8") as handle:
                json.dump(start, handle)
        for patch in (mock.patch.dict(os.environ, {pool_size.ENV: "", pool_size.RECORD_ENV: record, "GODOT_SLOT_DIR": os.path.join(folder.name, "slots")}),
                      mock.patch.object(pool_size, "jobs", return_value=12), mock.patch.dict(pool_size._POOLS, clear=True),
                      mock.patch.object(pool_size, "mem_available_mb", return_value=pool_size.RESERVE_MB + free), mock.patch("builtins.print")):
            patch.start()
            self.addCleanup(patch.stop)
        return record

    def _ran(self, step, items, workers, peak):
        """A pool of `items` items that ran on `workers` workers, as piece_runner tells pool_size of it."""
        with mock.patch.dict(os.environ, {pool_size.ENV: str(workers)}):
            pool_size.workers_for(step, items)
            pool_size.promised(step, workers).end()
            pool_size.note_peak(step, peak)

    def test_a_step_without_a_run_starts_with_two_workers_where_two_fit_and_one_elsewhere(self):
        for start in (None, {"rooms": 9000}):
            for free, workers in ((9000, 2), (2 * pool_size.FLOOR_MB["rooms"], 2), (2 * pool_size.FLOOR_MB["rooms"] - 1, 1), (0, 1)):
                with self.subTest(start=start, free=free):
                    self._record(start, free)
                    self.assertEqual([pool_size.workers_for("rooms", 4000), pool_size.workers_for("rooms", 4000, want=2)], [workers, workers])

    def test_the_largest_of_the_last_three_full_runs_counts(self):
        self._record({"rooms": 5000})
        for peak, workers in ((3000, 2), (1500, 2), (1200, 2), (1100, 5), (1000, 6), (2000, 3)):
            self._ran("rooms", 4000, 4, peak)
            self.assertEqual(pool_size.workers_for("rooms", 4000), workers, "after a run that took %d MB" % peak)

    def test_a_small_run_neither_lowers_the_number_nor_pushes_a_full_run_out(self):
        self._record()
        self._ran("rooms", 4000, 4, 1500)
        for _run in range(5):
            self._ran("rooms", 1999, 12, 20)
        self.assertEqual(pool_size.worker_mb("rooms"), 1725)
        for _run in range(2):
            self._ran("rooms", 2000, 12, 1000)
        self.assertEqual(pool_size.worker_mb("rooms"), 1725)
        self._ran("rooms", 2000, 12, 1000)
        self.assertEqual(pool_size.worker_mb("rooms"), 1150)

    def test_a_small_run_that_took_more_counts(self):
        self._record()
        for _run in range(3):
            self._ran("rooms", 4000, 4, 1500)
        self._ran("rooms", 9, 3, 2500)
        self.assertEqual(pool_size.workers_for("rooms", 4000), 3)

    def test_a_pool_far_larger_than_any_known_run_gets_two_workers(self):
        self._record()
        for _run in range(3):
            self._ran("rooms", 100, 4, 20)
        self.assertEqual([pool_size.workers_for("rooms", count) for count in (200, 201, 4000)], [12, 2, 2])

    def test_a_step_that_counts_parts_or_shares_its_name_never_falls(self):
        for step in ("people", "pmap", "far_packed", "far_levels", "world_storeys", "sheet_beds", "way_ends", "surface_keep", "side_batches"):
            with self.subTest(step=step):
                self._record({step: 4000})
                self.assertEqual(pool_size.workers_for(step, 48), 1)
                for _run in range(4):
                    self._ran(step, 48, 4, 50)
                self.assertEqual(pool_size.workers_for(step, 48), 1)
                self._ran(step, 48, 4, 5000)
                self.assertEqual(pool_size.worker_mb(step), 5750)

    def test_storeys_and_surface_tiles_use_the_machine_again_after_one_old_large_run(self):
        self._record({"frame_storeys": 2745, "surface_tiles": 3173}, free=12000)
        for step, items, peak, workers in (("frame_storeys", 1780, 379, 12), ("surface_tiles", 878, 429, 8)):
            for _run in range(3):
                self._ran(step, items, 2, peak)
            self.assertEqual(pool_size.workers_for(step, items), workers)

    def test_edges_floor_is_what_a_worker_was_measured_to_take(self):
        self.assertGreaterEqual(pool_size.FLOOR_MB["edges"], 3048)

    def test_a_damaged_entry_counts_as_no_record_and_says_so_once(self):
        for start in ({"runs": {"rooms": [["4000", 50]]}}, {"runs": {"rooms": [[4000]]}}, {"runs": {"rooms": 7}}, {"runs": 7}, {"rooms": "5000"},
                      {"runs": {"rooms": [[4000, float("nan")]]}}, {"runs": {"rooms": [[4000, -5]]}}, [1]):
            with self.subTest(start=start), mock.patch.object(pool_size, "_TOLD", set()):
                self._record(start)
                with mock.patch("builtins.print") as printed:
                    self.assertEqual([pool_size.workers_for("rooms", 4000) for _ask in range(2)], [2, 2])
                    self._ran("rooms", 4000, 4, 1500)
                    self.assertEqual(pool_size.workers_for("rooms", 4000), 5)
                self.assertEqual(sum("damaged" in call[0][0] for call in printed.call_args_list), 1)
        with mock.patch.object(pool_size, "_TOLD", set()):
            self._record({"people": "5000"})
            self.assertEqual(pool_size.worker_mb("people"), pool_size.FLOOR_MB["people"])

    def test_a_pool_promises_its_workers_at_the_number_it_was_sized_by(self):
        from bake.shared import slot_charge
        self._record({"rooms": 9000})
        for _run in range(3):
            self._ran("rooms", 4000, 4, 2000)
        with mock.patch.object(slot_charge, "promise") as promise:
            pool_size.promised("rooms", 3)
        self.assertAlmostEqual(promise.call_args[0][3], 3 * 2300 / 1024.0)

    def test_pools_that_end_at_once_lose_no_number(self):
        record, load = self._record(), json.load

        def slow(handle):
            data = load(handle)
            time.sleep(0.05)
            return data
        with open(record, "w", encoding="utf-8") as handle:
            handle.write("{}")
        with mock.patch.object(pool_size.json, "load", slow):
            children = [multiprocessing.get_context("fork").Process(target=pool_size.note_peak, args=("pool_%d" % k, 100 + k)) for k in range(6)]
            for child in children:
                child.start()
            for child in children:
                child.join()
        self.assertEqual(pool_size._peaks(record), {"pool_%d" % k: 100 + k for k in range(6)})

    def test_a_one_worker_pool_notes_nothing(self):
        record = self._record()
        block = _touched(256)
        run = piece_runner.start("one_case", [0], lambda k: time.sleep(0.2), isolate=True)
        block[::4096] = b"y" * len(block[::4096])
        run.take()
        self.assertEqual(pool_size._peaks(record), {})

    def test_an_older_checkout_reads_the_record_and_keeps_its_numbers(self):
        record = self._record({"rooms": 4000, "z": 70})
        for _run in range(3):
            self._ran("rooms", 4000, 4, 1500)
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
        self.assertEqual({k: v for k, v in data.items() if isinstance(v, (int, float))}, {"rooms": 4000, "z": 70})

    def test_shared_pages_swapped_out_since_the_fork_are_no_worker_s_own(self):
        rows = {"/proc/self/smaps_rollup": "Shared_Clean: 0 kB\nShared_Dirty: 102400 kB\nSwap: 409600 kB\nSwapPss: 204800 kB\n",
                "/proc/self/status": "VmHWM: 512000 kB\nVmSwap: 0 kB\n"}
        opened = open

        def told(path, *args, **kwargs):
            return io.StringIO(rows[path]) if path in rows else opened(path, *args, **kwargs)
        for before, own in ((0, 400), (51200, 450), (409600, 600), (None, 600)):
            swapped = {} if before is None else {os.getppid(): before}
            with self.subTest(swapped_before_the_fork=before), mock.patch("builtins.open", told), \
                    mock.patch.dict(pool_size._SHARED, clear=True), mock.patch.dict(pool_size._SWAPPED, swapped, clear=True):
                self.assertEqual(pool_size.worker_peak_mb(), own)

    def test_a_worker_s_own_pages_that_were_swapped_out_count(self):
        rows = {"/proc/self/smaps_rollup": "Shared_Clean: 0 kB\nShared_Dirty: 10240 kB\nSwap: 256000 kB\nSwapPss: 256000 kB\n",
                "/proc/self/status": "VmHWM: 61440 kB\nVmSwap: 256000 kB\n"}
        opened = open
        with mock.patch("builtins.open", lambda path, *args, **kwargs: io.StringIO(rows[path]) if path in rows else opened(path, *args, **kwargs)), \
                mock.patch.dict(pool_size._SHARED, clear=True), mock.patch.dict(pool_size._SWAPPED, {os.getppid(): 0}, clear=True):
            self.assertEqual(pool_size.worker_peak_mb(), 300)

    def test_a_pool_that_ended_prints_its_items_workers_seconds_and_peak(self):
        self._record()
        with mock.patch("builtins.print") as printed:
            for peak in (1500, 0):
                self._ran("y", 4000, 4, peak)
                self.assertRegex(printed.call_args[0][0], r"^bake pool y: 4000 items on 4 workers in \d+\.\d s, a worker's peak %d MB$" % peak)

    def test_a_worker_s_peak_counts_what_it_freed(self):
        def freed(_k):
            before = pool_size.worker_peak_mb()
            _touched(256)
            return pool_size.worker_peak_mb() - before
        (more,) = piece_runner.imap(freed, [0], 1, "freed_case", isolate=True)
        self.assertGreaterEqual(more, 200)

    def test_counting_a_worker_s_pages_takes_its_share_of_the_time_and_no_more(self):
        clock, counts, opened = [1000.0], [], open

        def slow_open(path, *args, **kwargs):
            if path == "/proc/self/smaps_rollup":
                counts.append(clock[0])
                clock[0] += 0.008
            return opened(path, *args, **kwargs)

        def now():
            return clock[0]
        with mock.patch.dict(pool_size._SHARED, clear=True), mock.patch("builtins.open", slow_open), mock.patch.object(pool_size.time, "monotonic", now):
            for _task in range(10000):
                self.assertGreater(pool_size.worker_peak_mb(), 0)
                clock[0] += 0.001
        self.assertGreater(len(counts), 2, "a long run counts again")
        self.assertLessEqual(0.008 * (len(counts) - 1), pool_size.COUNT_SHARE * (clock[0] - 1000.0))

    def test_a_worker_counts_its_own_pages_not_its_parent_s(self):
        block = _touched(256)
        self.assertGreater(pool_size.worker_peak_mb(), 200)
        own = piece_runner.map_ordered(lambda k: pool_size.worker_peak_mb(), list(range(20)), 2, "own_pages_case")
        self.assertLess(max(own), 200)
        self.assertEqual(len(block), 256 << 20)

    def test_the_record_holds_the_pages_a_worker_copied(self):
        block, parts = _touched(256), 256

        def write_a_part(k):
            block[k << 20:(k + 1) << 20:4096] = b"y" * 256
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(pool_size, "COUNT_SHARE", 1000.0), mock.patch.dict(
                os.environ, {pool_size.RECORD_ENV: os.path.join(folder, "peaks.json"), pool_size.ENV: "2"}):
            for _ in piece_runner.imap(write_a_part, range(parts), 2, "copied_case", chunk=1):
                pass
            self.assertGreaterEqual(pool_size._peaks(pool_size.record_path())["copied_case"], 100, "the busier worker copied half of the block or more")

    def test_what_the_parent_wrote_since_the_fork_is_no_worker_s_also_as_the_workers_leave_one_by_one(self):
        from multiprocessing.util import Finalize
        block, parts, late = _touched(256), 64, []

        def leave_late(k):
            if k == 0:
                late.append(Finalize(None, time.sleep, (0.3,), exitpriority=1))
            time.sleep(0.002)
            return k
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(
                os.environ, {pool_size.RECORD_ENV: os.path.join(folder, "peaks.json"), pool_size.ENV: "2"}):
            for k in piece_runner.imap(leave_late, range(parts), 2, "parent_wrote_case", chunk=1):
                block[k << 22:(k + 1) << 22:4096] = b"y" * 1024
            self.assertLess(pool_size._peaks(pool_size.record_path())["parent_wrote_case"], 50)

    def test_a_worker_s_collections_leave_what_it_inherited_alone(self):
        import gc
        held = [[k, [k]] for k in range(800000)]

        def collect(_k):
            gc.collect()
            return pool_size.worker_peak_mb()
        self.assertLess(max(piece_runner.map_ordered(collect, list(range(20)), 2, "collected_case")), 40)
        self.assertEqual(len(held), 800000)

    def test_a_charge_being_written_is_not_swept(self):
        sys.path.insert(0, ROOT)
        from pathlib import Path

        from bake.shared import slot_charge
        with tempfile.TemporaryDirectory() as folder:
            half = Path(folder, "charge.0")
            half.write_text("123", encoding="ascii")
            self.assertEqual(slot_charge.live(folder), [(0.0, 0.0)])
            self.assertTrue(half.exists())
            os.utime(half, (0, 0))
            slot_charge.live(folder)
            self.assertFalse(half.exists())

    def test_every_pool_is_held_to_the_memory_rule(self):
        with mock.patch.object(piece_runner, "workers_for", return_value=1) as rule:
            self.assertEqual(piece_runner.map_ordered(lambda k: k * 2, list(range(20)), 8, "memory_rule_case"), [k * 2 for k in range(20)])
            self.assertEqual(piece_runner.compute("memory_rule_case", range(20), lambda k: -k, workers=8), {k: -k for k in range(20)})
        self.assertGreaterEqual(rule.call_count, 2)

    def test_a_pool_notes_its_workers_peak(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(
                os.environ, {pool_size.RECORD_ENV: os.path.join(folder, "peaks.json"), pool_size.ENV: "2"}):
            piece_runner.map_ordered(lambda k: k, list(range(20)), 2, "peak_case")
            self.assertGreater(pool_size.worker_mb("peak_case"), 0)
            self.assertIn("peak_case", pool_size._peaks(os.path.join(folder, "peaks.json")))

    def test_parts_cover_the_calls(self):
        got = piece_runner.parts("people", set(range(50)), lambda part: {k: -k for k in part})
        self.assertEqual(sorted(k for part, _ in got for k in part), list(range(50)))
        merged = {}
        for _, made in got:
            merged.update(made)
        self.assertEqual(merged, {k: -k for k in range(50)})


def _land(seed=5, rows=240, columns=200, objects=120, most=40):
    rng = np.random.default_rng(seed)
    land = rng.random((rows, columns)).astype(np.float32)
    held = np.zeros((rows, columns), bool)
    boxes = []
    for _ in range(objects):
        h, w = rng.integers(6, most, 2)
        j0, i0 = int(rng.integers(0, rows - h)), int(rng.integers(0, columns - w))
        boxes.append((j0, j0 + int(h), i0, i0 + int(w)))
    return land, held, boxes


def _pass(land, held, boxes, workers, read=lambda b: b, check=False):
    """A pass of windowed objects in order: each reads the land and the held mask in its box, raises the free land to the box's mean and
    holds what it raised; the next object over it sees that land."""
    def compute(k):
        j0, j1, i0, i1 = read(boxes[k])
        sub = land[j0:j1, i0:i1]
        free = ~held[j0:j1, i0:i1]
        level = float(sub[free].mean()) if free.any() else 0.0
        return level, np.where(free, np.maximum(sub, level), sub), int(free.sum())

    rows = []

    def commit(k, value):
        level, new, count = value
        j0, j1, i0, i1 = read(boxes[k])
        land[j0:j1, i0:i1] = new
        held[j0:j1, i0:i1] |= new > level + 0.25
        rows.append((k, round(level, 6), count))
    piece_runner.in_order("t", range(len(boxes)), lambda k: {"land": boxes[k], "held": boxes[k]}, compute, commit,
                          {"land": land, "held": held}, workers=workers, check=check)
    return rows


class InOrder(unittest.TestCase):
    """piece_runner.in_order(): objects that read and write the grids in their own boxes, in today's order, on the pool; an object starts
    once every earlier object whose box meets its own is committed, so each sees the land the serial pass would show it."""

    def run_pass(self, workers, **kw):
        land, held, boxes = _land()
        rows = _pass(land, held, boxes, workers, **kw)
        return land.tobytes(), held.tobytes(), rows

    def test_split_equals_whole(self):
        whole = self.run_pass(1)
        for n in (2, 4):
            self.assertEqual(self.run_pass(n), whole)

    def test_checked_run_equals_whole(self):
        self.assertEqual(self.run_pass(4, check=True), self.run_pass(1))

    def test_a_read_past_the_box_is_seen(self):
        def wider(b):
            return max(b[0] - 3, 0), b[1] + 3, max(b[2] - 3, 0), b[3] + 3
        land, held, boxes = _land()
        whole = _pass(land.copy(), held.copy(), boxes, 1, read=wider)
        checked = _pass(land.copy(), held.copy(), boxes, 4, read=wider, check=True)
        self.assertNotEqual(checked, whole)

    def test_order_waits_only_for_boxes_that_meet(self):
        boxes = [(0, 10, 0, 10), (0, 10, 20, 30), (5, 15, 5, 15), (40, 50, 40, 50), (8, 22, 25, 28)]
        self.assertEqual(piece_runner.waits_for([{"land": b} for b in boxes]), [-1, -1, 0, -1, 1])


class LaidAlone(unittest.TestCase):
    """side_keys.isolated(): a key's bytes do not depend on what the same process laid before it."""

    def test_props_and_models_by_what_was_written_and_read(self):
        from bake.side_pieces import side_keys
        from bake.side_pieces import side_kits as sk

        def lay(name):
            def fn():
                sk.PROPS["shared.glb"] = 0.5
                sk.PROPS[name] = 0.25
                sk.LOOKS.append([name])
                return name
            return fn
        before = dict(sk.PROPS)
        a1 = side_keys.isolated(lay("a"))
        b_after_a = side_keys.isolated(lay("b"))
        side_keys.register(a1[2], a1[3])
        b_after_register = side_keys.isolated(lay("b"))
        self.assertEqual(b_after_a, b_after_register)
        self.assertEqual(b_after_a[2], {"b": 0.25, "shared.glb": 0.5})
        self.assertEqual(b_after_a[1], [["b"]])
        for name in ("a", "shared.glb"):
            sk.PROPS.pop(name, None)
        sk.PROPS.update(before)


if __name__ == "__main__":
    unittest.main()
