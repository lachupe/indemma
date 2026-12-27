"""The columns a shaft leaves open: the bake's rule gives the answers of tests/fixtures/parity/shaft_cells.json; tests/storeys_below_smoke.gd
holds the game's to the same rows."""
import json
import os
import unittest

from bake.cave_shell import rooms as R
from bake.shared.grid import CELL_UNITS

ROWS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures", "parity", "shaft_cells.json")


def room(name, cells):
    xs, ys = [c[0] for c in cells], [c[1] for c in cells]
    return R.Room(name, name, "CAVERN", min(xs) - 0.5, min(ys) - 0.5, max(xs) - min(xs) + 1.0, max(ys) - min(ys) + 1.0, cells[0][2], 0.0,
                  "", "built", False)


def cells_of(rect):
    x0, y0, x1, y1 = (c / CELL_UNITS for c in rect)
    return {(x, y) for x in range(round(x0 + 0.5), round(x1 + 0.5)) for y in range(round(y0 + 0.5), round(y1 + 0.5))}


class ShaftCells(unittest.TestCase):
    def test_the_bake_opens_the_columns_the_rows_say(self):
        with open(ROWS, encoding="utf-8") as handle:
            cases = json.load(handle)["cases"]
        self.assertTrue(cases)
        for case in cases:
            falls = [room("fall%d" % i, cells) for i, cells in enumerate(case["falls"])]
            floors = [room("floor%d" % i, [cell]) for i, cell in enumerate(case["floors"])]
            place = R.Place("test", {r.id: r for r in falls + floors})
            place.voids = falls
            for storey, wanted in case["open"].items():
                got = set().union(*(cells_of(rect) for rect in place.open_over(int(storey))))
                self.assertEqual(got, {tuple(c) for c in wanted}, "%s, storey %s" % (case["name"], storey))


if __name__ == "__main__":
    unittest.main()
