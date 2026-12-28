"""ADR 0260 (FEAT.518): the heights' grid, the per-part stop and the tolerance compare (bake/shared/solver.py), on made-up
rooms: rules any correct solve keeps, never a bake's numbers."""
import itertools
import os
import random
import re
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)

from bake.shared import solver  # noqa: E402


def lattice(side=40, seed=3, prior_weight=0.12):
    """A side x side land of rooms, each joined to its four neighbours with a small rise, and a prior of its own."""
    rng = random.Random(seed)
    ids = ["%d" % (x * side + y) for x in range(side) for y in range(side)]
    around = {i: [] for i in ids}
    for x in range(side):
        for y in range(side):
            a = "%d" % (x * side + y)
            for bx, by in ((x + 1, y), (x, y + 1)):
                if bx < side and by < side:
                    b = "%d" % (bx * side + by)
                    rise = rng.uniform(-0.5, 0.5)
                    around[a].append((b, rise, 0.25))
                    around[b].append((a, -rise, 0.25))
    anchors = {i: (prior_weight, rng.uniform(0, 30)) for i in ids}
    return ids, around, anchors


class Grid(unittest.TestCase):
    def test_on_grid_is_idempotent_and_the_same_for_a_dict_and_an_array(self):
        rng = random.Random(1)
        values = [rng.uniform(-50, 200) for _ in range(2000)] + [0.5 / 1024, -0.5 / 1024, 1.5 / 1024]
        once = solver.on_grid({k: v for k, v in enumerate(values)})
        self.assertEqual(once, solver.on_grid(dict(once)))
        array = solver.on_grid(np.array(values, np.float64))
        self.assertEqual([once[k] for k in range(len(values))], array.tolist())
        self.assertTrue(all(abs(once[k] - v) <= solver.THRESHOLD / 2 for k, v in enumerate(values)))

    def test_a_float16_height_of_one_or_more_is_on_the_grid(self):
        """The game's floor (float16) of one unit or more is a fixed point of the grid: its step there is 1/1024 or coarser."""
        for value in np.linspace(1.0, 600.0, 20001).astype(np.float16).astype(np.float64).tolist():
            self.assertEqual(solver.grid_value(value), value)
            self.assertEqual(solver.grid_value(-value), -value)

    def test_the_grid_keeps_order_so_no_river_rises_by_it(self):
        """on_grid() never reverses two heights: a river room at or under the one upstream of it stays so (ADR 0260)."""
        rng = random.Random(2)
        for _ in range(5000):
            up = rng.uniform(-20, 200)
            down = up - rng.choice([0.0, rng.uniform(0, 1e-3), rng.uniform(0, 3)])
            self.assertLessEqual(solver.grid_value(down), solver.grid_value(up))

    def test_a_near_tie_is_inside_the_band(self):
        self.assertTrue(solver.near_tie(solver.STEP_BAND))
        self.assertTrue(solver.near_tie(-solver.STEP_BAND / 2))
        self.assertFalse(solver.near_tie(solver.STEP_BAND * 1.01))
        self.assertFalse(solver.stands(4.55 - solver.STEP_BAND, 4.55))     # a release (cold): no band, as before ADR 0260
        self.assertEqual((solver.step_band(), solver.story_wake()), (solver.STEP_TIE, solver.STORY_TOLERANCE_COLD))

    def test_same_heights_is_a_compare_under_the_threshold(self):
        old = {"1": 10.0, "2": (3.0, 0.1, 0.0)}
        self.assertTrue(solver.same_heights(old, {"1": 10.0 + 0.4 * solver.THRESHOLD, "2": (3.0, 0.1 + 1e-6, 0.0)}))
        self.assertFalse(solver.same_heights(old, {"1": 10.0 + solver.THRESHOLD, "2": (3.0, 0.1, 0.0)}))
        self.assertFalse(solver.same_heights(old, {"1": 10.0}))
        self.assertFalse(solver.same_heights(old, {"1": 10.0, "2": (3.0, 0.1 + 1.0 / solver.SLOPE_GRID, 0.0)}))


class Parts(unittest.TestCase):
    def test_a_parts_sweeps_do_not_depend_on_another_part(self):
        ids, around, anchors = lattice(side=12)
        other = {("b" + i): [("b" + j, t, w) for j, t, w in around[i]] for i in ids}
        both = dict(around, **other)
        anchors_b = dict(anchors, **{("b" + i): a for i, a in anchors.items()})
        order = ids + sorted(other)
        first = {i: 0.0 for i in order}
        solver.gauss_seidel_parts(order, first, both, anchors_b, sweeps=500, tolerance=1e-6)
        moved = dict(anchors_b, b0=(0.12, 1000.0))        # the second part's prior far off: it needs more sweeps
        second = {i: 0.0 for i in order}
        solver.gauss_seidel_parts(order, second, both, moved, sweeps=500, tolerance=1e-6)
        self.assertEqual([first[i] for i in ids], [second[i] for i in ids])
        self.assertEqual(len(solver.parts(order, both)), 2)


class PlanesSolve(unittest.TestCase):
    """tools/room_planes.py pcg(): a part's own stop, on made-up planes (h, gx, gy) of a strip of rooms."""

    def system(self, side=30, lift=0.0, room=None, parts=1):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from bake.planes import room_planes
        rng = random.Random(4)
        rows = room_planes.Rows()
        count = side * side * parts
        for k in range(count):
            f = rng.uniform(0, 20) + (lift if k == room else 0.0)
            rows.add({3 * k: 1.0}, f, 1.0)                                 # the prior: the room's floor
            rows.add({3 * k + 1: 1.0}, 0.0, 0.5)                           # the slopes pulled flat
            rows.add({3 * k + 2: 1.0}, 0.0, 0.5)
            x, y, p = (k % (side * side)) // side, k % side, k // (side * side)
            for other, dx, dy in ((k + side, 1, 0), (k + 1, 0, 1)):
                if (dx and x + 1 < side) or (dy and y + 1 < side):
                    # the two planes meet at the shared side's middle
                    rows.add({3 * k: 1.0, 3 * k + 1: 0.5 * dx, 3 * k + 2: 0.5 * dy, 3 * other: -1.0, 3 * other + 1: 0.5 * dx,
                              3 * other + 2: 0.5 * dy}, 0.0, 4.0)
        return room_planes, [rows.arrays()], 3 * count

    def test_a_part_is_solved_by_itself(self):
        rp, parts, n = self.system(side=8, parts=2)
        x1, _, _ = rp.pcg(parts, n, np.zeros(n))
        rp, parts, n = self.system(side=8, parts=2, lift=5.0, room=8 * 8 + 3)
        x2, _, _ = rp.pcg(parts, n, np.zeros(n))
        self.assertEqual(x1[:3 * 64].tolist(), x2[:3 * 64].tolist())


def on_whole_arrays(rp, parts, n, x0, tol=1e-10, most=20000):
    """What pcg() stands for, the plain way: one part after another on arrays as long as the whole map's solution, the other parts masked out. Only the
    sums of products run over the part's own values, so they are the same bits however a BLAS adds."""
    R, C, V, b, w = rp._entries(parts)
    x, most_it, worst = x0.copy(), 0, 0.0
    label = rp.room_parts(*rp._room_edges(R, C, n))
    for part in np.unique(label):
        own = np.repeat(label == part, 3)
        rows = np.zeros(len(b), bool)
        rows[R[own[C]]] = True
        if not rows.any():
            continue
        e = rows[R]
        r_, c_, v_, b_, w_ = (np.cumsum(rows) - 1)[R[e]], C[e], V[e], b[rows], w[rows]

        def normal(v, r_=r_, c_=c_, v_=v_, w_=w_):
            return np.bincount(c_, v_ * (w_ * np.bincount(r_, v_ * v[c_], minlength=len(w_)))[r_], minlength=n) + 1e-9 * v
        rhs = np.bincount(c_, v_ * (w_ * b_)[r_], minlength=n) * own
        diag = np.bincount(c_, w_[r_] * v_ * v_, minlength=n) + 1e-9
        r, norm, it = (rhs - normal(x)) * own, max(np.linalg.norm(rhs[own]), 1e-30), 0
        z = r / diag
        p, rz = z.copy(), r[own] @ z[own]
        while np.linalg.norm(r[own]) > tol * norm and it < most:
            q, it = normal(p) * own, it + 1
            a = rz / (p[own] @ q[own])
            x += a * p
            r -= a * q
            z = r / diag
            rz, before = r[own] @ z[own], rz
            p = z + (rz / before) * p
        most_it, worst = max(most_it, it), max(worst, float(np.linalg.norm(r[own]) / norm))
    return x, most_it, worst


class PlanesRounds(unittest.TestCase):
    """room_planes.pcg() from round to round, on made-up chains of rooms, each chain a part of its own, their numbers mixed over the whole map."""

    def setUp(self):
        from bake.planes import room_planes
        self.rp, self.rng = room_planes, random.Random(7)
        self.base, self.extra, self.settled, self.chains = room_planes.Rows(), {}, {}, []
        sizes = (1, 2, 23, 9, 14, 1, 6)
        numbers = self.rng.sample(range(sum(sizes) + 1), sum(sizes) + 1)
        for size in sizes:
            self.chains.append([numbers.pop() for _ in range(size)])
        self.n = 3 * (sum(sizes) + 1)
        for chain in self.chains:
            for k in chain:
                self.base.add({3 * k: 1.0}, self.rng.uniform(0, 20), 0.12)
                self.base.add({3 * k + 1: 8.0}, self.rng.uniform(-2, 2), 0.3)
                self.base.add({3 * k + 2: 8.0}, self.rng.uniform(-2, 2), 0.3)
            for a, b in itertools.pairwise(chain):
                self.base.add(self.meet(a, b), 0.0, self.rng.choice((1.0, 4.0)))
        self.x = np.array([self.rng.uniform(0, 20) for _ in range(self.n)])

    def meet(self, a, b):
        return {3 * a: 1.0, 3 * a + 1: 8.0, 3 * a + 2: 0.0, 3 * b: -1.0, 3 * b + 1: 8.0, 3 * b + 2: -0.0}

    def round(self, **changed):
        """One round with the rows `changed`: the planes, iterations and residual are the plain way's to the last bit. Returns how many parts were
        solved and the most iterations of one."""
        self.extra.update(changed)
        parts = [self.base.arrays()]
        if self.extra:
            rows = self.rp.Rows()
            for row in self.extra.values():
                rows.add(*row)
            parts.append(rows.arrays())
        want = on_whole_arrays(self.rp, parts, self.n, self.x)
        with mock.patch.object(self.rp, "_cg", wraps=self.rp._cg) as solves:
            x, most, worst = self.rp.pcg(parts, self.n, self.x, settled=self.settled, changed={c // 3 for row in changed.values() for c in row[0]})
        self.assertEqual((x.tobytes(), most, worst), (want[0].tobytes(), *want[1:]))
        self.x = x
        return solves.call_count, most

    def settle(self):
        """Rounds without a change until every part stands still: the parts solved and the most iterations in each."""
        rounds = [self.round()]
        while rounds[-1][0]:
            self.assertLess(len(rounds), 20, rounds)
            rounds.append(self.round())
        return rounds

    def test_every_round_has_the_bits_of_whole_arrays_and_solves_only_what_moves(self):
        first = self.settle()
        self.assertGreaterEqual(first[0][0], len(self.chains))
        self.assertGreater(first[0][1], 0)
        a, b = self.chains[2][3], self.chains[2][4]
        for weight in (40.0, 1e3, 1e6):
            solved, most = self.round(step=(self.meet(a, b), 7.0, weight))
            self.assertEqual(solved, 1, "a changed row moves its own part alone")
            self.assertGreater(most, 0)
            self.assertLessEqual(max(count for count, _most in self.settle()), 1)
        solved, most = self.round(link=(self.meet(self.chains[3][0], self.chains[4][0]), 3.0, 40.0))
        self.assertEqual(solved, 1, "two parts joined by a row are one")
        self.settle()
        self.assertEqual(self.round(step=self.extra["step"], link=self.extra["link"])[0], 2, "both parts named as changed")

    def test_a_part_that_still_steps_from_its_own_answer_is_solved_again(self):
        self.settle()
        a, b = self.chains[2][3], self.chains[2][4]
        self.round(level=(self.meet(a, b), 0.0, 1e6))
        steps = [self.round()[1] for _ in range(6)]
        self.assertGreater(max(steps), 0, "these rows are too tame: no part took a step from its own answer")

    def test_a_room_without_a_row_keeps_its_plane(self):
        alone = (set(range(self.n // 3)) - {k for chain in self.chains for k in chain}).pop()
        before = self.x[3 * alone:3 * alone + 3].tolist()
        self.settle()
        self.assertEqual(self.x[3 * alone:3 * alone + 3].tolist(), before)


class PlanesOrders(unittest.TestCase):
    """room_planes.solve() on a made-up square of hills with walks, ways up, ways up against each other and closed faces between neighbours. Most
    faces stand in the floors already: their rooms' parts come to rest early, and some are joined later by an order a moving part breaks."""

    @classmethod
    def setUpClass(cls):
        from bake.land import landform_field
        from bake.planes import room_planes
        cls.rp, cls.least, rng, side = room_planes, landform_field.FACE_LEAST, random.Random(14), 11
        cls.cells = {str(1 + y * side + x): (x + 1, y + 1) for x in range(side) for y in range(side)}
        cls.floors = {i: 10.0 + rng.uniform(-4, 4) for i in cls.cells}
        cls.exits, cls.ups, cls.faces = {i: [] for i in cls.cells}, set(), []
        for i, (x, _y) in cls.cells.items():
            for other, there, back in ((str(int(i) + 1), "east", "west"), (str(int(i) + side), "north", "south")):
                if other not in cls.cells or (there == "east" and x == side):
                    continue
                low, high = sorted((i, other), key=cls.floors.get)
                kind = rng.random()
                if kind < 0.2:
                    cls.exits[i].append((there, [other], []))
                    cls.exits[other].append((back, [i], []))
                elif kind < 0.28:
                    for below, above in ((low, high), (high, low))[:1 if kind < 0.23 else 2]:
                        cls.exits[below].append(("up", [above], []))
                        cls.ups.add((above, below))
                elif kind < 0.88:
                    if rng.random() < 0.03:
                        cls.faces.append((low, high))
                    elif cls.floors[high] - cls.floors[low] > cls.least:
                        cls.faces.append((high, low))
        cls.planes, cls.told = cls.solve()

    @classmethod
    def solve(cls, **hand):
        from bake.surface import surface_bake
        rooms = [{"id": i, "x": x, "y": y, "terrain": "HILLS", "f": cls.floors[i], "name": "Hills", "exits": cls.exits[i]} for i, (x, y) in cls.cells.items()]
        told = {}
        inputs = surface_bake.synthetic({"west": 0, "east": 12, "south": 0, "north": 12}, rooms, land=10.0)
        return cls.rp.solve(inputs, {}, set(), {}, say=lambda m: None, hill_faces=cls.faces, result=told, **hand), told

    def height(self, i, x, y):
        (h, gx, gy), (cx, cy) = self.planes[i], self.cells[i]
        return h + gx * (x - cx) * 16.0 + gy * (y - cy) * 16.0

    def test_an_order_is_met_or_named_with_its_rooms(self):
        report = self.told["report"]
        steps = {pair: record["step"] for (hi, lo), record in self.told["steps"].items() for pair in ((hi, lo), (lo, hi))}
        short = {(hi, lo, "updown"): steps[(hi, lo)] - (self.planes[hi][0] - self.planes[lo][0]) for hi, lo in self.ups}
        for hi, lo in self.faces:
            x, y = np.mean((self.cells[hi], self.cells[lo]), axis=0).tolist()
            short[(hi, lo, "hill face")] = self.least - (self.height(hi, x, y) - self.height(lo, x, y))
        named = {(hi, lo, why): by for by, hi, lo, why in report["worst_unmet"]}
        self.assertEqual(len(named), len(report["worst_unmet"]))
        self.assertEqual(len(named), sum(report["unmet"].values()))
        self.assertGreater(len(named), 20)
        self.assertLess(len(set(short) & set(named)), len(short))
        for order, by in short.items():
            if abs(by - 0.06) > 0.02:
                self.assertEqual(order in named, by > 0.06, "%s is short by %.2f" % (order, by))
                self.assertAlmostEqual(named.get(order, by), by, delta=0.02)
        worst = [row[0] for row in report["worst_unmet"]]
        self.assertEqual(worst, sorted(worst, reverse=True))

    def test_no_plane_tilts_more_than_its_ground_may(self):
        from bake.planes import planes_faces
        most, cap = max(float(np.hypot(gx, gy)) for _h, gx, gy in self.planes.values()), planes_faces.TILT_BOUND["hills"]
        self.assertGreater(most, cap - 0.01, "these orders are too tame: nothing presses a plane to its cap")
        self.assertLess(most, cap + 0.003)

    def test_a_floor_the_hand_holds_level_does_not_tilt(self):
        tilt = {i: float(np.hypot(gx, gy)) for i, (_h, gx, gy) in self.planes.items()}
        steepest = max(tilt, key=tilt.get)
        planes, _told = self.solve(level_floor=[steepest])
        self.assertGreater(tilt[steepest], 0.3)
        self.assertLess(float(np.hypot(*planes[steepest][1:])), 0.004)
        self.assertGreater(max(float(np.hypot(gx, gy)) for _h, gx, gy in planes.values()), 0.3)

    def test_leaving_out_the_parts_that_stand_still_changes_nothing(self):
        plain, answers, solves = self.rp.pcg, [], []
        for way in (plain, lambda parts, n, x0, **_kept: plain(parts, n, x0)):
            with mock.patch.object(self.rp, "pcg", way), mock.patch.object(self.rp, "_cg", wraps=self.rp._cg) as solve:
                planes, told = self.solve()
            answers.append((planes, told["report"], told["steps"]))
            solves.append(solve.call_count)
        self.assertEqual(answers[0], answers[1])
        self.assertLess(solves[0], solves[1] / 5)


class OneOwner(unittest.TestCase):
    def test_no_other_file_rounds_a_height_to_the_grid(self):
        """on_grid() / grid_value() are the one owner: no other bake or tool file rounds to 1024ths of its own."""
        pattern = re.compile(r"(round|floor|rint)\([^)\n]*\*\s*(1024|GRID)\b")
        found = []
        for folder in ("bake", "tools", os.path.join("src", "shared")):
            for base, _, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    path = os.path.join(base, name)
                    if name.endswith(".py") and os.path.relpath(path, ROOT) != os.path.join("bake", "shared", "solver.py"):
                        with open(path, encoding="utf-8") as handle:
                            if pattern.search(handle.read()):
                                found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])


class StoreCompare(unittest.TestCase):
    """bake_store_driver compare's heights rule: heights.json holds when only the rooms' heights differ, each within the margin."""

    def doc(self, floors, extra=None):
        import json
        return json.dumps({"schema": 1, "rooms": {k: dict({"floor": v, "core": [1, 2, 3, 4]}, **(extra or {})) for k, v in floors.items()}}).encode()

    def test_heights_within_the_margin_hold_and_other_fields_do_not(self):
        from bake import bake_store_driver as d
        a = self.doc({"1": 10.0, "2": 5.0})
        self.assertTrue(d.heights_hold("out/heights.json", a, self.doc({"1": 10.0 + 2 * solver.THRESHOLD, "2": 5.0}))[0])
        self.assertFalse(d.heights_hold("out/heights.json", a, self.doc({"1": 10.0 + 4 * solver.THRESHOLD, "2": 5.0}))[0])
        self.assertFalse(d.heights_hold("out/heights.json", a, self.doc({"1": 10.0, "2": 5.0}, {"faces": "x"}))[0])
        self.assertFalse(d.heights_hold("out/heights.json", a, self.doc({"1": 10.0}))[0])
        self.assertIsNone(d.heights_hold("out/world.json", a, a))


if __name__ == "__main__":
    unittest.main()
