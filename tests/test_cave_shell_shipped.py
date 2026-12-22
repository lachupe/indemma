"""FIX.657: the shipped cave shell file reads whole as the game reads it.

    python3 -m unittest tests.test_cave_shell_shipped
"""
# reads: world
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import checks  # noqa: E402

SHIPPED = os.path.join(ROOT, "data", "world", "cave_shell.bin")


class Shipped(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(SHIPPED), "no shipped cave shell")
    def test_the_shipped_shell_file_reads_whole(self):
        self.assertEqual(checks.file_faults(SHIPPED)[:10], [])


if __name__ == "__main__":
    unittest.main()
