"""BAKE.21 step 4: the numpy ThinPlate, WarpGrid and solve_dense against the pure-Python loops they replaced (copied below).
They differ at float level only; the tolerances are stated where they are asserted."""
import math
import os
import random
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.land.warp import KERNEL_SCALE, CoastWarp, ThinPlate, WarpGrid, kernel, solve_dense  # noqa: E402

# Largest difference allowed, in kilometres of Arda (the warp's unit; a room's floor moves by less than a millimetre of it).
WARP_TOLERANCE_KM = 1e-8
SOLVE_TOLERANCE = 1e-8


def old_solve_dense(matrix, columns):
    n, k = len(matrix), len(columns[0])
    rows = [matrix[i][:] + columns[i][:] for i in range(n)]
    for i in range(n):
        pivot = max(range(i, n), key=lambda r: abs(rows[r][i]))
        rows[i], rows[pivot] = rows[pivot], rows[i]
        lead = rows[i]
        for r in range(i + 1, n):
            factor = rows[r][i] / lead[i]
            if factor:
                row = rows[r]
                for c in range(i, n + k):
                    row[c] -= factor * lead[c]
    result = [[0.0] * k for _ in range(n)]
    for i in range(n - 1, -1, -1):
        for j in range(k):
            total = rows[i][n + j] - sum(rows[i][c] * result[c][j] for c in range(i + 1, n))
            result[i][j] = total / rows[i][i]
    return result


class OldThinPlate:
    def __init__(self, sources, targets, smoothing):
        self.centres = [(x / KERNEL_SCALE, y / KERNEL_SCALE) for x, y in sources]
        n = len(sources)
        matrix = [[kernel((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) for b in self.centres] for a in self.centres]
        for i in range(n):
            matrix[i][i] += smoothing[i]
            matrix[i] += [1.0, self.centres[i][0], self.centres[i][1]]
        matrix.append([1.0] * n + [0.0, 0.0, 0.0])
        matrix.append([c[0] for c in self.centres] + [0.0, 0.0, 0.0])
        matrix.append([c[1] for c in self.centres] + [0.0, 0.0, 0.0])
        solved = old_solve_dense(matrix, [[u, v] for u, v in targets] + [[0.0, 0.0]] * 3)
        self.weights, self.affine = solved[:n], solved[n:]

    def __call__(self, x, y):
        x, y = x / KERNEL_SCALE, y / KERNEL_SCALE
        u = self.affine[0][0] + self.affine[1][0] * x + self.affine[2][0] * y
        v = self.affine[0][1] + self.affine[1][1] * x + self.affine[2][1] * y
        for (cx, cy), (wu, wv) in zip(self.centres, self.weights):
            k = kernel((x - cx) ** 2 + (y - cy) ** 2)
            u += wu * k
            v += wv * k
        return u, v


class OldWarpGrid:
    STEP = 4

    def __init__(self, warp, west, east, south, north):
        self.x0, self.y0 = west, south
        self.nx = (east - west) // self.STEP + 2
        self.ny = (north - south) // self.STEP + 2
        self.grid = [[warp(west + i * self.STEP, south + j * self.STEP) for i in range(self.nx)] for j in range(self.ny)]

    def folds(self):
        count = 0
        for j in range(self.ny - 1):
            for i in range(self.nx - 1):
                a, b, c = self.grid[j][i], self.grid[j][i + 1], self.grid[j + 1][i]
                if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) <= 0:
                    count += 1
        return count


def fixture(seed, n, extent=400):
    """n MMapper cells and where they are fitted to in Arda km: a gentle bend of the cells' own place, plus noise."""
    rng = random.Random(seed)
    sources = [(rng.uniform(0, extent), rng.uniform(0, extent)) for _ in range(n)]
    targets = [(300 + 1.9 * x - 0.2 * y + rng.uniform(-6, 6), 800 + 0.15 * x + 1.7 * y + rng.uniform(-6, 6)) for x, y in sources]
    smoothing = [rng.choice([0.0, 0.01, 0.2, 1.0]) for _ in range(n)]
    return sources, targets, smoothing


class VectorWarp(unittest.TestCase):
    def test_solve_dense_matches_the_loop(self):
        rng = random.Random(1)
        n = 40
        matrix = [[rng.uniform(-1, 1) for _ in range(n)] for _ in range(n)]
        for i in range(n):
            matrix[i][i] += 3.0
        columns = [[rng.uniform(-5, 5), rng.uniform(-5, 5)] for _ in range(n)]
        new, old = solve_dense(matrix, columns), old_solve_dense(matrix, columns)
        self.assertLess(max(abs(a - b) for rn, ro in zip(new, old) for a, b in zip(rn, ro)), SOLVE_TOLERANCE)

    def test_thin_plate_matches_the_loop(self):
        for seed, n in ((2, 12), (3, 60), (4, 150)):
            sources, targets, smoothing = fixture(seed, n)
            new, old = ThinPlate(sources, targets, smoothing), OldThinPlate(sources, targets, smoothing)
            rng = random.Random(seed + 100)
            cells = [(rng.uniform(-100, 500), rng.uniform(-100, 500)) for _ in range(300)] + sources
            worst = 0.0
            for x, y in cells:
                (nu, nv), (ou, ov) = new(x, y), old(x, y)
                worst = max(worst, abs(nu - ou), abs(nv - ov))
            self.assertLess(worst, WARP_TOLERANCE_KM, "n=%d" % n)
            many_u, many_v = new.many([c[0] for c in cells], [c[1] for c in cells])
            single = [new(x, y) for x, y in cells]
            self.assertLess(max(max(abs(a - s[0]), abs(b - s[1])) for a, b, s in zip(many_u, many_v, single)), 1e-9)

    def test_warp_grid_and_folds_match(self):
        sources, targets, smoothing = fixture(5, 50)
        new_warp, old_warp = ThinPlate(sources, targets, smoothing), OldThinPlate(sources, targets, smoothing)
        new, old = WarpGrid(new_warp, -20, 430, -20, 420), OldWarpGrid(old_warp, -20, 430, -20, 420)
        self.assertEqual((new.nx, new.ny), (old.nx, old.ny))
        worst = max(max(abs(a[0] - b[0]), abs(a[1] - b[1])) for rn, ro in zip(new.grid, old.grid) for a, b in zip(rn, ro))
        self.assertLess(worst, WARP_TOLERANCE_KM)
        self.assertEqual(new.folds(), old.folds())

    def test_coast_warp_grid_matches_the_loop(self):
        sources, targets, smoothing = fixture(6, 40)
        cells = [(100.0, 120.0), (130.0, 150.0), (160.0, 110.0)]
        held = sources[:10] + cells
        fix = [(0.0, 0.0)] * 10 + [(0.5, -0.4), (-0.6, 0.3), (0.2, 0.7)]
        built = []
        for cls in (ThinPlate, OldThinPlate):
            base = cls(sources, targets, smoothing)
            correction = cls(held, fix, [0.05] * len(held))
            built.append(CoastWarp(base, correction, cells, 15, 45))
        new, old = (WarpGrid(built[0], 0, 300, 0, 300), OldWarpGrid(built[1], 0, 300, 0, 300))
        worst = max(max(abs(a[0] - b[0]), abs(a[1] - b[1])) for rn, ro in zip(new.grid, old.grid) for a, b in zip(rn, ro))
        self.assertLess(worst, WARP_TOLERANCE_KM)
        self.assertEqual(new.folds(), old.folds())


if __name__ == "__main__":
    unittest.main()
