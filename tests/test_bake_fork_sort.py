"""Checks that the bake's forked processes can sort (MAPEDIT.108's planes hang, 2026-10-26): with numpy built with OpenMP (Arch's),
a process that sorted a large array and then forked left its children an OpenMP team whose threads were gone, and a child's own large
sort waited for them for ever (the planes stage stuck at "10 of 61 tiles"). tools/world_bake.py sets OMP_NUM_THREADS=1 before numpy
loads; here a fresh interpreter imports it, sorts, forks and sorts in the child, which must end. On a numpy without OpenMP it passes
either way.

    python3 -m unittest tests.test_bake_fork_sort
"""
import os
import subprocess
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")

SCRIPT = """
import os, sys
sys.path.insert(0, %r)
from bake import world_bake
import numpy as np
a = np.random.default_rng(1).integers(0, 1 << 30, 5_000_000)
np.sort(a)
pid = os.fork()
if pid == 0:
    import signal
    signal.alarm(45)
    np.sort(a.copy())
    os._exit(0)
_, status = os.waitpid(pid, 0)
print(os.environ.get("OMP_NUM_THREADS"), status)
""" % os.path.join(ROOT, "tools")


@unittest.skipUnless(hasattr(os, "fork"), "no fork here")
class ForkSort(unittest.TestCase):
    def test_child_sorts_after_parent(self):
        env = {k: v for k, v in os.environ.items() if k != "OMP_NUM_THREADS"}
        try:
            out = subprocess.run([sys.executable, "-W", "ignore", "-c", SCRIPT], capture_output=True, text=True, timeout=60, env=env)
        except subprocess.TimeoutExpired:
            self.fail("a forked child's sort after the parent's waited for ever (OMP_NUM_THREADS not set before numpy?)")
        self.assertEqual(out.returncode, 0, out.stderr[-2000:])
        self.assertEqual(out.stdout.split(), ["1", "0"])


if __name__ == "__main__":
    unittest.main()
