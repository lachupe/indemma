"""The game reads the cave mouth the bake decided (FEAT.224 step B): the edge's portal `mouth`. The game's own deciders of a mouth's look
from the land (CaveHole's funnel on flat ground, the `rises()` land test with RISE/LIP, the funnel's `hole_level` seat) are gone;
no src file may name them again.

    python3 -m unittest tests.test_no_game_mouth_land
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORBIDDEN = re.compile(r"(?<![A-Za-z0-9_])(CaveHole|rises\(|hole_level|HOLE_CENTRE|LIP_PAST|seek = maxf\(INSET_SEEK)")


class NoGameMouthLand(unittest.TestCase):
    def test_src_names_no_mouth_land_decider(self):
        found = []
        for path in glob.glob(os.path.join(ROOT, "src", "**", "*.gd"), recursive=True):
            with open(path, encoding="utf-8") as handle:
                for number, line in enumerate(handle, 1):
                    if FORBIDDEN.search(line):
                        found.append("%s:%d: %s" % (os.path.relpath(path, ROOT), number, line.strip()))
        self.assertEqual(found, [], "the bake decides what a cave mouth sits in; read the portal's mouth")


if __name__ == "__main__":
    unittest.main()
