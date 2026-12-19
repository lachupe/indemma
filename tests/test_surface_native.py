"""The surface's band-pass C++ kernels (bake/surface_kernels.cpp, FEAT.133 step E) give the numpy loops' bytes, at any thread count:
unblade() (rows, columns and diagonals, a scalar and an array drop, a floor, held points) and crag_all()'s distance to the blocked points,
each run with MUME_BAKE_NATIVE=off (the reference) and on with 1, 2, 3 and 7 threads, on made-up land.

    python3 -m unittest tests.test_surface_native
"""
import os
import shutil
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.surface import surface_blades
from bake.shared import native  # noqa: E402
from bake.shared.native_cache import status  # noqa: E402

THREADS = (1, 2, 3, 7)
HAS_CXX = bool(os.environ.get("CXX") or shutil.which("g++") or shutil.which("c++"))


def land(seed, rows=90, cols=101):
    """Rough land with thin ridges (blades) and walls."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:rows, 0:cols].astype(np.float64)
    h = 12.0 * np.sin(x / 7.0) * np.cos(y / 5.0) + 4.0 * rng.random((rows, cols))
    h[rng.random((rows, cols)) < 0.04] += 14.0
    h[20:70, 40] += 11.0
    h[30, 10:80] += 9.0
    for k in range(10, 60):
        h[k, k + 5] += 10.0
    return h


def both(test, call):
    """call(threads) under native off (threads None), then on at each thread count; the bytes equal."""
    with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
        reference = call(None)
    for threads in THREADS:
        with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "on"}):
            test.assertBytes(reference, call(threads))


class Native(unittest.TestCase):
    def setUp(self):
        if not HAS_CXX:
            self.skipTest("no C++ compiler: the bake runs the numpy loops")
        self.assertIsNotNone(native.surface(), status("surface_kernels"))

    def assertBytes(self, a, b):
        self.assertEqual((a.dtype, a.shape, a.tobytes()), (b.dtype, b.shape, b.tobytes()))

    def test_unblade_scalar_drop(self):
        for seed in (1, 2):
            h = land(seed)
            keep = np.random.default_rng(seed).random(h.shape) < 0.05
            both(self, lambda t: surface_blades.unblade(h, keep, drop=3.0, width=2, rounds=4, threads=t or 1))
            with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": "off"}):
                self.assertGreater(int((surface_blades.unblade(h, keep, drop=3.0) < h - 1e-6).sum()), 0, "the fixture has blades")

    def test_unblade_ways_array_drop_and_floor(self):
        h = land(3).astype(np.float32).astype(np.float64)
        rng = np.random.default_rng(3)
        keep = rng.random(h.shape) < 0.03
        wet = rng.random(h.shape) < 0.1
        m = 2
        drop = (4.0 + 2.0 * rng.random(h.shape)).astype(np.float32)
        least = np.where(wet, h + 1.0, -np.inf).astype(np.float32)
        both(self, lambda t: surface_blades.unblade(h.astype(np.float32), keep | wet, drop, m, rounds=2, ways=surface_blades.BLADE_WAYS,
                                                    least=least, threads=t or 1))

    def test_unblade_default_ways(self):
        h = land(4)
        keep = np.zeros(h.shape, bool)
        both(self, lambda t: surface_blades.unblade(h, keep, threads=t or 1))

    def test_clear_distance(self):
        rng = np.random.default_rng(5)
        for density in (0.0, 0.001, 0.02):
            block = rng.random((60, 83)) < density
            for margin in (3, 10):
                both(self, lambda t: surface_blades._clear_distance(block, margin))


if __name__ == "__main__":
    unittest.main()
