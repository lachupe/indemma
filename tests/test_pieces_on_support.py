# guards: bake/side_pieces/support.py, bake/side_pieces/side_pieces.py, tools/pieces_hang.py
"""Nothing hangs (FIX.792): every side piece of a bake folder stands on the support surface (bake/side_pieces/support.py: the drawn land) or on a piece of its
side that does (tools/pieces_hang.py). Read from the files alone, so it holds any bake, the user's install included: a rule, not map
state. On 2026-12-02 (main 272b8c6a9) 57,760 pieces hung on 3,284 sides, 36,184 of them more than 1.5 over their ground."""
# reads: world
import os
import unittest

import numpy as np

from bake.side_pieces import support
from tools import pieces_hang

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")


class SupportSurface(unittest.TestCase):
    def test_no_floor_is_a_ground_of_its_own(self):
        # a built floor the land holds over its outline, a deck drawn as a strip its way keeps clear: reading either's level as ground stood
        # pieces under the land or over the river's banks (FIX.792); the support is the drawn land, one reading
        for name in ("Support", "drawn_plates", "plate_at", "DRAWN_KINDS"):
            self.assertFalse(hasattr(support, name), name)


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "side_pieces.bin")) and os.path.exists(os.path.join(WORLD, "surface.json")),
                     "no bake folder with side_pieces.bin and surface.json")
class NothingHangs(unittest.TestCase):
    def test_every_piece_stands_on_its_support_or_on_a_piece_that_does(self):
        counted, left, c, air = pieces_hang.hanging(WORLD)
        self.assertGreater(counted, 0)
        worst = left[np.argsort(-air[left])][:12] if len(left) else []
        self.assertEqual(len(left), 0, "%d pieces hang on %d sides, e.g. %s" % (
            len(left), len(set(c["edge"][left].tolist())),
            ", ".join("edge %d at (%.0f, %.0f) %.2f over" % (c["edge"][i], c["x"][i], c["y"][i], air[i]) for i in worst)))


if __name__ == "__main__":
    unittest.main()
