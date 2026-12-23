"""FIX.1206: a row of houses and a town's ring stand round a stretch another side owns as a kit wall does: laid up to it from both sides, never a piece
taken away by its middle and a hole left beside the owner's course (bake/side_pieces/side_houses.py lay(), bake/side_pieces/city_ring.py lay_side()).

    python3 -m unittest tests.test_wall_yields_to_ceded_span
"""
import unittest

import numpy as np

from bake.side_pieces import city_ring as cr
from bake.side_pieces import gap_rule
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_houses as sh
from bake.side_pieces import side_pieces as sp
from tests.test_side_kits import ground_of

LENGTH = 32.0
KEY = "t:north|"


def side():
    return sp.Geo(KEY, (0.0, 0.0), (LENGTH, 0.0), (0.0, 1.0), -2.0, 2.0, sc.run_course(KEY, 1, 4.0))


def flat():
    return ground_of(lambda X, Y: np.full(X.shape, 10.0))


def row(ceded=(), index=None, busy=()):
    face = {"face": "a", "room": "t", "people": "hobbit", "files": list(sh.PICKS["hobbit"]), "busy": list(busy)}
    return sh.lay(sp, side(), {"row": {"kind": sh.HOUSES, "faces": [face]}}, flat(), index, ceded)


def ring(ceded=()):
    outline = {"kind": cr.STONE, "ruined": False, "gate": False, "out": 1, "room": "t"}
    return cr.lay_side(sp, {}, {"key": KEY, "a": "t"}, outline, side(), (0.0, 0.0), flat(), [], ceded=ceded)


def spans(ps):
    return [(p.u - p.ar, p.u + p.ar) for p in ps]


class YieldsToACededSpan(unittest.TestCase):
    CEDED = ([(0.0, 5.0)], [(9.0, 13.0)], [(27.5, 32.0)], [(3.0, 6.0), (20.0, 23.5)], [(0.0, LENGTH)])

    def whole(self, ps, ceded, why):
        self.assertLess(gap_rule.widest(gap_rule.gaps(spans(ps), 0.0, LENGTH, ceded)), gap_rule.GAP_MOST, why)
        for a, b in ceded:
            self.assertFalse([p for p in ps if p.kind == "kit_wall" and p.u + p.ar > a + 0.2 and p.u - p.ar < b - 0.2], (why, a, b))

    def test_a_row_of_houses_and_a_ring_close_all_the_owner_leaves(self):
        for name, lay in (("row", row), ("ring", ring)):
            self.whole(lay(), [], name)
            for ceded in self.CEDED:
                self.whole(lay(ceded), ceded, (name, ceded))

    def test_nothing_ceded_is_laid_as_before(self):
        self.assertEqual([(p.mesh, p.u) for p in ring()], [(p.mesh, p.u) for p in ring([])])
        self.assertEqual(len([p for p in row() if sh.is_row_piece(p)]), 4)

    def test_where_a_way_takes_a_house_the_yards_fence_closes_the_line(self):
        way = {"key": "u:east|t:west", "cx": 4.0, "cy": -7.0, "ax": 1.0, "ay": 0.0, "hw": 1.3, "hl": 4.0, "h": 2.1, "w": 2.4, "to": "t"}
        ps = row(index={(0, -1): [way]})
        self.assertLess(len([p for p in ps if sh.is_row_piece(p)]), 4)
        self.assertTrue([p for p in ps if p.kind == sh.FENCE])
        self.whole(ps, [], "a way beside the line")

    def test_a_corner_left_to_another_row_is_fenced_up_to_the_first_house(self):
        for busy in (["lo"], ["hi"], ["lo", "hi"]):
            self.whole(row(busy=busy), [], busy)


if __name__ == "__main__":
    unittest.main()
