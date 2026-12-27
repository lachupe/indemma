"""The foot of a post over a room of a lower storey (bake/side_pieces/piece_footing.py over_lower_room(), FIX.1986).

    python3 -m unittest tests.test_post_foot
"""
import unittest
import unittest.mock
from types import SimpleNamespace

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import grid
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import piece_footing
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests import test_side_frames as tf

OWN = 0.0
UNDER_FLOOR = OWN - grid.LEVEL_HEIGHT
WALL_TOP = UNDER_FLOOR + grid.WALL_HEIGHT


def ground(low):
    """Ground at `low` everywhere over the lattice cells 0 to 2; the room of the storey below lies in the cell east of the post's."""
    g = sp.Ground(np.full((8, 16), low, np.float32), 0, 0, 2, 1, 8)
    g.under = piece_footing.rooms_under({"under": [0.5, -0.5, 1.0, 1.0, -1, 0.0, 1.0]}, 0)
    return g


def post(x=1.0):
    return SimpleNamespace(role="kit_post", u=0.0, x=(x - 0.5) * CELL, y=0.0, yaw=0.0, wr=0.6, r=0.01, z=OWN, h=5.0, lift=0.01, held_up=False)


class PostOverLowerRoom(unittest.TestCase):
    def seated(self, g, p=None):
        p = p or post()
        sk.seat({"k": [p]}, g)
        self.assertAlmostEqual(p.z + p.h, OWN + 5.0, 3, "its top stays")
        return p.z

    def test_a_post_drawn_into_the_room_below_stops_on_its_wall(self):
        self.assertAlmostEqual(self.seated(ground(UNDER_FLOOR + 1.0)), WALL_TOP, 3)

    def test_ground_over_the_wall_holds_the_post(self):
        self.assertAlmostEqual(self.seated(ground(-0.2)), -0.2, 3)

    def test_a_post_standing_on_its_floor_is_not_drawn_to_a_room_below(self):
        self.assertAlmostEqual(self.seated(ground(OWN - 1e-6)), OWN, 3)

    def test_a_post_over_no_room_goes_down_to_the_ground(self):
        self.assertAlmostEqual(self.seated(ground(-3.0), post(0.25)), -3.0, 3)

    def test_the_foot_is_never_over_the_posts_own_floor(self):
        g = ground(-2.0)
        g.under = [(x0, y0, x1, y1, OWN + 1.0) for x0, y0, x1, y1, _ in g.under]
        self.assertAlmostEqual(self.seated(g), OWN, 3)

    def test_a_storey_is_laid_with_the_rooms_below_it(self):
        table, facts = tf.frame_table(2, (0, 1))
        rows = table["frames"][tf.FRAME]["rooms"]
        seen = []
        real = sk.seat
        with unittest.mock.patch.object(sk, "seat", lambda pieces, g: seen.append(getattr(g, "under", None)) or real(pieces, g)):
            edges_of = {}
            for e in table["edges"]:
                edges_of.setdefault(e["a"], []).append(e)
            base = pw.make_world(facts)
            sf.lay_storey(base, rows, ["s1r0", "s1r1"], edges_of)
        self.assertEqual(len(seen), 1)
        self.assertEqual(sorted(t[4] for t in seen[0] or ()), [WALL_TOP, WALL_TOP])


if __name__ == "__main__":
    unittest.main()
