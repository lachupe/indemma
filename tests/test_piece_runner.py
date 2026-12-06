"""bake/piece_runner.py: the bake's one pool for the per-piece work inside a step. The values (and so the store and its change log, the
parent alone writing) are the same for one worker and for many; the workers read the parent's state by the fork, nothing pickled in.

    python3 -m unittest tests.test_piece_runner
"""
import hashlib
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import piece_runner, store as store_mod  # noqa: E402
from bake.dirty import Dirty  # noqa: E402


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
        d = Dirty("step", [], store=store, code="c")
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

    def test_workers_for_budget(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {piece_runner.ENV: ""}), \
                mock.patch.object(piece_runner, "jobs", return_value=12), \
                mock.patch.object(piece_runner, "record_path", return_value=os.path.join(folder, "peaks.json")), \
                mock.patch.object(piece_runner, "reserve_mb", return_value=3000), \
                mock.patch.object(piece_runner, "_mem_available_mb", return_value=3000 + 2400):
            self.assertEqual(piece_runner.workers_for("x"), 2)
            piece_runner.note_peak("people", 200)
            self.assertEqual(piece_runner.workers_for("people"), 10)
            self.assertEqual(piece_runner.workers_for("people", 3), 3)
            self.assertEqual(piece_runner.workers_for("people", want=4), 4)
            piece_runner.note_peak("people", 1200)
            self.assertEqual(piece_runner.workers_for("people"), 1)
            piece_runner.note_peak("people", 100)
            self.assertEqual(piece_runner.workers_for("people"), 1, "a smaller run never lowers the charge")
        with mock.patch.dict(os.environ, {piece_runner.ENV: "12"}):
            self.assertEqual(piece_runner.workers_for("x"), 12)

    def test_a_pool_is_held_to_the_memory_rule(self):
        with mock.patch.object(piece_runner, "workers_for", return_value=1) as rule:
            self.assertEqual(piece_runner.map_ordered(lambda k: k * 2, list(range(20)), 8, "memory_rule_case"), [k * 2 for k in range(20)])
        rule.assert_called()

    def test_parts_cover_the_calls(self):
        got = piece_runner.parts("people", set(range(50)), lambda part: {k: -k for k in part})
        self.assertEqual(sorted(k for part, _ in got for k in part), list(range(50)))
        merged = {}
        for _, made in got:
            merged.update(made)
        self.assertEqual(merged, {k: -k for k in range(50)})


class LaidAlone(unittest.TestCase):
    """side_keys.isolated(): a key's bytes do not depend on what the same process laid before it."""

    def test_props_and_models_by_what_was_written_and_read(self):
        from bake import side_keys, side_kits as sk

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
