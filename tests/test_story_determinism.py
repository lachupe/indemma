"""FIX.661: the story's solve gives the same heights, bit for bit, on every run of one input. Its rooms come from a set of str ids
(story_enforce()'s base), whose order moves with PYTHONHASHSEED; the solve must not follow that order (its sweeps are Gauss-Seidel)."""
import hashlib
import os
import pickle
import random
import subprocess
import sys
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.land import story  # noqa: E402


def problem(seed=661):
    """A made-up map's solve: rooms with heights, exits' springs, ups and downs, step limits, unions, held, shifted and free rooms."""
    rng = random.Random(seed)
    rooms = [str(k) for k in rng.sample(range(1, 5000), 400)]
    base = {r: rng.uniform(-20.0, 60.0) for r in rooms}
    springs = [(a, b, rng.choice((0.5, 1.0, 2.0))) for a, b in (rng.sample(rooms, 2) for _ in range(900))]
    inequalities = [(u, l, rng.uniform(-3.0, 9.0)) for u, l in (rng.sample(rooms, 2) for _ in range(220))]
    inequalities += [(u, l, -rng.uniform(1.0, 4.0), 0.3) for u, l in (rng.sample(rooms, 2) for _ in range(60))]
    unions = [rng.sample(rooms, rng.randint(2, 5)) for _ in range(30)]
    held = set(rng.sample(rooms, 40))
    shifts = {r: rng.uniform(-1.0, 1.0) for r in rng.sample(rooms, 40)}
    free = set(rng.sample(rooms, 10))
    return base, springs, held, inequalities, unions, shifts, free


def solved_digest(order):
    """The solve's heights and report (a digest) with `base` built in `order` ("set": as story_enforce() builds it, from a set)."""
    base, springs, held, inequalities, unions, shifts, free = problem()
    if order == "set":
        keys = list(set(base))
    else:
        keys = sorted(base, key=str)
        random.Random(order).shuffle(keys)
    heights, report = story.story_solve({k: base[k] for k in keys}, springs, 0.22, held, inequalities, unions, shifts, passes=40, free=free)
    report.pop("kernel_why", None)
    return hashlib.sha256(pickle.dumps((sorted(heights.items()), sorted(report.items(), key=str)))).hexdigest()


class StorySolveDeterministic(unittest.TestCase):

    def test_order_of_the_rooms_does_not_move_the_heights(self):
        for mode in ("off", "on"):                  # the Python sweeps and the C kernel (bake/story_sweeps.c) where it builds
            with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": mode}):
                digests = {solved_digest(order) for order in (1, 2, 3)}
            self.assertEqual(len(digests), 1, mode)

    def test_runs_with_other_hash_seeds_agree(self):
        code = "import sys; sys.path.insert(0, %r); sys.path.insert(0, %r); import test_story_determinism as t; print(t.solved_digest('set'))" % (ROOT, TESTS)
        out = []
        for seed in ("1", "2", "3", "4"):
            env = dict(os.environ, PYTHONHASHSEED=seed)
            out.append(subprocess.run([sys.executable, "-c", code], env=env, cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip())
        self.assertTrue(out[0])
        self.assertEqual(len(set(out)), 1, out)


if __name__ == "__main__":
    unittest.main()
