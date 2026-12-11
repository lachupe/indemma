"""BAKE.11: the one solver primitive (bake/shared/solver.py) gives, bit for bit, the heights of the loops it replaced, on made-up rooms.
The old loops are written out here as the reference."""
import os
import random
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.shared import solver  # noqa: E402


def made_up(count=30, seed=7):
    rng = random.Random(seed)
    ids = [str(i) for i in range(count)]
    around = {i: [] for i in ids}
    for k in range(count * 2):
        a, b = rng.sample(ids, 2)
        target, weight = rng.uniform(-3, 3), rng.choice([0.25, 0.5, 1.0])
        around[a].append((b, target, weight))
        around[b].append((a, -target, weight))
    prior = {i: rng.uniform(0, 20) for i in ids}
    return ids, around, prior


class GaussSeidel(unittest.TestCase):
    def test_the_first_solve_loop(self):
        ids, around, prior = made_up()
        old = dict(prior)
        for _ in range(120):
            for i in ids:
                total, weight_sum = 0.07 * prior[i], 0.07
                for j, target, weight in around[i]:
                    total += weight * (old[j] - target)
                    weight_sum += weight
                old[i] = total / weight_sum
        new = dict(prior)
        solver.gauss_seidel(ids, new, around, {i: (0.07, prior[i]) for i in ids}, sweeps=120)
        self.assertEqual(old, new)

    def test_a_tied_unit_moves_as_one_and_the_sweeps_stop_at_the_tolerance(self):
        ids, around, prior = made_up()
        unit = [(ids[0], 0.0), (ids[1], 1.5)]
        ties = {ids[0]: unit, ids[1]: unit}
        level = dict(prior)
        made, most = solver.gauss_seidel(ids, level, around, {i: (0.2, prior[i]) for i in ids}, ties=ties, sweeps=500, tolerance=1e-9)
        self.assertLess(made, 500)
        self.assertLess(most, 1e-9)
        self.assertAlmostEqual(level[ids[1]] - level[ids[0]], 1.5, places=9)

    def test_clamp_steps_hold_a_held_end(self):
        height = {"a": 0.0, "b": 10.0, "c": 20.0}
        solver.clamp_steps(height, [("a", "b", 2.0, True, False), ("b", "c", 2.0, False, False)])
        self.assertEqual(height["a"], 0.0)
        self.assertLessEqual(abs(height["b"] - height["a"]), 2.0 + 1e-9)
        self.assertLessEqual(abs(height["c"] - height["b"]), 2.0 + 1e-9)


    def test_a_leaky_mean_divides_by_its_own_number(self):
        """river_spread()'s loop: each free room the sum of the rooms round it over (their count * (1 + leak))."""
        ids, around, prior = made_up(seed=11)
        near = {i: sorted({j for j, _, _ in around[i]}, key=int) for i in ids}
        moved = {i: prior[i] for i in ids[:6]}
        free = [i for i in ids if i not in moved]
        old = {i: moved.get(i, 0.0) for i in ids}
        for _ in range(200):
            most = 0.0
            for i in free:
                value = sum(old[j] for j in near[i]) / (len(near[i]) * (1.0 + 0.03)) if near[i] else 0.0
                most = max(most, abs(value - old[i]))
                old[i] = value
            if most < 1e-4:
                break
        new = {i: moved.get(i, 0.0) for i in ids}
        heard = [i for i in free if near[i]]
        solver.gauss_seidel(heard, new, {i: [(j, 0.0, 1.0) for j in near[i]] for i in heard}, None, sweeps=200, tolerance=1e-4,
                            mean=True, divide_by={i: len(near[i]) * (1.0 + 0.03) for i in heard})
        self.assertEqual(old, new)

    def test_rising_clamps_are_the_rivers_falls(self):
        """river_fall()'s inner loop: a fall over its limit shared out, the room above let down, the room below raised."""
        rng = random.Random(3)
        ids = [str(i) for i in range(40)]
        flows = [(ids[k], ids[k + 1]) for k in range(39)] + [(ids[5], ids[20])]
        limits = [rng.uniform(0.5, 2.0) for _ in flows]
        start = {i: 100.0 - 3.0 * k + rng.uniform(-4, 4) for k, i in enumerate(ids)}
        old = dict(start)
        worst = 0.0
        for _ in range(400):
            worst = 0.0
            for (up, down), limit in zip(flows, limits):
                excess = old[up] - old[down] - limit
                if excess > 1e-6:
                    old[up] -= excess / 2
                    old[down] += excess / 2
                    worst = max(worst, excess)
            if worst <= 1e-6:
                break
        new = dict(start)
        made, left = solver.clamp_steps(new, [(down, up, limit, False, False) for (up, down), limit in zip(flows, limits)], slack=1e-6,
                                        passes=400, rising=True)
        self.assertEqual(old, new)
        self.assertEqual(worst, left)
        self.assertGreater(made, 1)
        calm = {"a": 0.0, "b": 1.0}
        self.assertEqual(solver.clamp_steps(calm, [("a", "b", 2.0, False, False)], slack=1e-6, rising=True), (1, 0.0))


class Settle(unittest.TestCase):
    def test_the_silent_rooms_step_windows(self):
        """listen()'s loop: each room clamped into the window its neighbours' limits leave, half way where the window is empty."""
        ids, around, prior = made_up(seed=5)
        order = ids[:8]
        limit_of = {}
        for i in ids:
            for j, _, _ in around[i]:
                limit_of[(i, j) if i < j else (j, i)] = 1.0 + (int(i) + int(j)) % 3
        old = dict(prior)
        for _ in range(200):
            moved = False
            for i in order:
                low, high = -float("inf"), float("inf")
                for j, _, _ in around[i]:
                    limit = limit_of.get((i, j) if i < j else (j, i))
                    low, high = max(low, old[j] - limit), min(high, old[j] + limit)
                value = (low + high) / 2 if low > high else min(max(old[i], low), high)
                if abs(value - old[i]) > 1e-6:
                    old[i] = value
                    moved = True
            if not moved:
                break
        new = dict(prior)

        def window(i):
            low, high = -float("inf"), float("inf")
            for j, _, _ in around[i]:
                limit = limit_of.get((i, j) if i < j else (j, i))
                low, high = max(low, new[j] - limit), min(high, new[j] + limit)
            return low, high
        solver.settle(order, new, window, passes=200, tolerance=1e-6)
        self.assertEqual(old, new)

    def test_the_storys_dips(self):
        """story_dips() through settle() raises the rooms the old rounds raised, to the same floors."""
        import collections
        from bake.land import story
        from bake.shared.common import WATERY
        rng = random.Random(9)
        ids = [str(i) for i in range(60)]
        rooms = {i: {"terrain": rng.choice(["field", "forest", "hills", "field", "road"]), "name": rng.choice(["A Path", "A Hollow"]),
                     "desc": ""} for i in ids}
        limits = [(ids[k], ids[k + 1], 2.0) for k in range(59)] + [(ids[k], ids[k + 7], 2.0) for k in range(0, 50, 5)]
        moved = {i: rng.uniform(0, 30) for i in ids}
        inequalities = [(ids[k + 2], ids[k], 1.5) for k in range(0, 50, 9)]
        held = {ids[3]}
        old = dict(moved)
        adjacent = collections.defaultdict(set)
        for a, b, _ in limits:
            adjacent[a].add(b)
            adjacent[b].add(a)
        cap = collections.defaultdict(list)
        for upper, lower, need in inequalities:
            cap[lower].append((upper, need))
        raised = set()
        for _ in range(4):
            changed = False
            for i, near in adjacent.items():
                if len(near) < 2 or i in held:
                    continue
                room = rooms[i]
                if room["terrain"] in WATERY or room["terrain"] in story.DIP_TERRAIN or story.DIP_WORDS.search((room["name"] + " " + room["desc"]).lower()):
                    continue
                low = min(old[n] for n in near)
                if old[i] < low - story.DIP_LIMIT - 0.01:
                    value = low - story.DIP_TARGET
                    for upper, need in cap[i]:
                        value = min(value, old[upper] - need)
                    if value > old[i] + 0.01:
                        old[i] = value
                        raised.add(i)
                        changed = True
            if not changed:
                break
        new = dict(moved)
        self.assertEqual(story.story_dips(rooms, new, limits, held, inequalities), len(raised))
        self.assertEqual(old, new)
        self.assertGreater(len(raised), 0)


class ActiveSet(unittest.TestCase):
    def test_a_spring_pulls_the_change_and_the_cap_stops_it(self):
        value = {"a": 0.0}
        around = {"a": [("b", 1.0, 0.0)], "b": [("a", 1.0, 0.0)]}
        weight = {"a": 0.5, "b": 0.5}
        pull = {"a": 10.0}
        sweeps, dirty = solver.active_set(["a", "b"], value, around, pull, weight, -3.0, 3.0, passes=50, tolerance=1e-9, key=str)
        self.assertEqual(value["a"], 3.0)
        self.assertEqual(dirty, [])
        self.assertLess(sweeps, 50)


if __name__ == "__main__":
    unittest.main()
