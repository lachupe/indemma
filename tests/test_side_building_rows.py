"""bake/side_pieces/side_small.py off_rows() (FIX.539): nothing a side lays -- a forest's tree beyond the line, an entrance's thicket -- stands on the footprint
of a building the bake stood at a way (mouth_seats.json `buildings` with its `laid` points); a piece off it, or lifted off the land, stays."""
import types
import unittest

from bake.side_pieces import side_small as sm
from bake.shared.grid import CELL_UNITS, FINE


def piece(x, y, mesh="thicket", wr=0.5, h=1.0, lift=0.0):
    return types.SimpleNamespace(x=x, y=y, mesh=mesh, wr=wr, h=h, lift=lift)


GROUND = types.SimpleNamespace(west=0, north=0)


def point_of(x, y):
    """The fine point (j, i) whose square holds world point (x, y) on GROUND's box."""
    return int((GROUND.north + 0.5 - y / CELL_UNITS) * FINE // 1), int((x / CELL_UNITS - GROUND.west + 0.5) * FINE // 1)


# A house's footprint: the fine points round world (0, 0), three by three (6 x 6 units).
ROWS = {("101718", "s"): {(j, i) for j in range(point_of(0, 2)[0], point_of(0, -2)[0] + 1) for i in range(point_of(-2, 0)[1], point_of(2, 0)[1] + 1)}}


class OffRows(unittest.TestCase):
    def test_a_thicket_on_the_footprint_goes(self):
        self.assertEqual(sm.off_rows([piece(0.5, 0.5)], ROWS, GROUND), [])

    def test_a_tree_beside_it_goes_by_its_crown(self):
        near = piece(6.0, 0.0, mesh="tree", wr=0.4, h=7.0)      # trunk 2 units off the footprint's edge, crown 2.8 round it
        self.assertEqual(sm.off_rows([near], ROWS, GROUND), [])

    def test_pieces_off_it_or_lifted_stay(self):
        far, rock, crown = piece(12.0, 0.0, mesh="tree", wr=0.4, h=7.0), piece(0.0, 7.0, mesh="rock", wr=1.0), piece(0.0, 0.0, lift=3.0)
        counts = {"off_building_rows": 0}
        self.assertEqual(sm.off_rows([far, rock, crown], ROWS, GROUND, counts), [far, rock, crown])
        self.assertEqual(counts["off_building_rows"], 0)

    def test_without_rows_nothing_changes(self):
        ps = [piece(0.0, 0.0)]
        self.assertIs(sm.off_rows(ps, {}, GROUND), ps)


if __name__ == "__main__":
    unittest.main()
