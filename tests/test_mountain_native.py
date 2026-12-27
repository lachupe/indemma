"""The mountain field's C++ kernels (bake/mountain_kernels.cpp, FEAT.133 step D) give the Python loops' bytes, at any thread count:
erode()'s flow and thermal passes, unpit(), lake_reach(), bank_floor() and the noise, each run with MUME_BAKE_NATIVE=off (the reference)
and on with 1, 2, 3 and 7 threads on made-up land.

    python3 -m unittest tests.test_mountain_native
"""
import os
import shutil
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.mountain import field as mountain
from bake.shared import native  # noqa: E402
from bake.shared.native_cache import status  # noqa: E402

THREADS = (1, 2, 3, 7)
HAS_CXX = bool(os.environ.get("CXX") or shutil.which("g++") or shutil.which("c++"))
BOX = {"west": 0, "east": 19, "south": 0, "north": 19}


def land(seed, rows=70, cols=83):
    """Rough float32 land: sums of noise, a ridge, a pit or two."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:rows, 0:cols].astype(np.float32)
    h = 40.0 * np.sin(x / 9.0) * np.cos(y / 7.0) + 25.0 * rng.random((rows, cols)) + 1.7 * x
    h[20:25, 30:36] -= 60.0
    return h.astype(np.float32)


def both(test, call, same):
    """call(threads) under native off, then on at each thread count; `same(a, b)` asserts two results equal."""
    with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
        reference = call(None)
    for threads in THREADS:
        with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "on"}):
            same(reference, call(threads))


class Native(unittest.TestCase):
    def setUp(self):
        if not HAS_CXX:
            self.skipTest("no C++ compiler: the bake runs the Python loops")
        # a compiler exists: a kernel that does not build is a failure (BAKE.22), with the compiler's own words
        self.assertIsNotNone(native.mountain(), status("mountain_kernels"))

    def assertBytes(self, a, b):
        if isinstance(a, tuple):
            for x, y in zip(a, b):
                self.assertBytes(x, y)
            return
        if isinstance(a, dict):
            self.assertEqual(a, b)
            return
        if isinstance(a, np.ndarray):
            self.assertEqual((a.dtype, a.shape, a.tobytes()), (b.dtype, b.shape, b.tobytes()))
        else:
            self.assertEqual(a, b)

    def test_erode(self):
        for seed in (1, 2):
            h = land(seed)
            share = np.clip(np.random.default_rng(seed + 9).random(h.shape) * 1.4 - 0.2, 0, 1).astype(np.float32)

            def call(threads):
                report = {}
                out = mountain.erode(h.copy(), share, 4.0, report, threads=threads)
                return out, dict(report)
            both(self, call, self.assertBytes)
            with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
                self.assertGreater(call(None)[1]["talus_moves"], 0, "the fixture moves some scree")

    def test_unpit(self):
        for seed in (3, 4):
            cap = land(seed, 60, 77)
            low = cap - np.random.default_rng(seed).random(cap.shape).astype(np.float32) * 9.0
            low[10:30, 20:40] -= 25.0
            outlet = np.zeros(cap.shape, bool)
            outlet[0:6, 0:6] = True
            both(self, lambda threads: mountain.unpit(cap, low, outlet, threads=threads), self.assertBytes)
            with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
                self.assertGreater(mountain.unpit(cap, low, outlet)[1], 0)

    def test_lake_and_banks(self):
        rows = cols = 20 * mountain.MID
        low = land(5, rows, cols)
        waters = [((4, 4, 2, 2), 60.0), ((9, 11, 3, 1), 30.0), ((3, 15, 1, 3), 80.0)]
        both(self, lambda threads: mountain.lake_reach(BOX, 0, 0, low, waters, threads=threads), self.assertBytes)
        rivers = [((10, 10, 1, 3), 100.0, "a"), ((12, 9, 4, 1), 120.0, "b"), ((2, 2, 1, 1), 50.0, "c")]
        both(self, lambda threads: mountain.bank_floor(BOX, 0, 0, rows, cols, rivers, 4.0, threads=threads), self.assertBytes)
        # a window that cuts the rivers' rects
        both(self, lambda threads: mountain.bank_floor(BOX, 17, 9, 50, 40, rivers, 4.0, threads=threads), self.assertBytes)
        rooms = [((12, 10, 1, 1), 40.0), ((11, 9, 1, 1), 70.0), ((3, 2, 1, 1), 10.0), ((9, 12, 2, 2), 140.0)] + [(r, f) for r, f, _ in rivers]
        both(self, lambda threads: mountain.bank_floor(BOX, 0, 0, rows, cols, rivers, 4.0, threads=threads, rooms=rooms), self.assertBytes)
        both(self, lambda threads: mountain.bank_floor(BOX, 17, 9, 50, 40, rivers, 4.0, threads=threads, rooms=rooms), self.assertBytes)
        self.assertFalse(np.array_equal(mountain.bank_floor(BOX, 0, 0, rows, cols, rivers, 4.0, rooms=rooms)[0],
                                        mountain.bank_floor(BOX, 0, 0, rows, cols, rivers, 4.0)[0]), "the rooms cap something")

    def test_noise(self):
        rng = np.random.default_rng(6)
        x = rng.random((90, 97)) * 900.0 - 300.0
        z = rng.random((90, 97)) * 900.0 - 300.0
        both(self, lambda threads: mountain.value_noise(x / 21.0 + 3.3, z / 21.0 + 1.1, threads=threads), self.assertBytes)
        row, col = x[:1, :] / 7.0, z[:, :1] / 7.0
        both(self, lambda threads: mountain.value_noise(row, col, threads=threads), self.assertBytes)


if __name__ == "__main__":
    unittest.main()
