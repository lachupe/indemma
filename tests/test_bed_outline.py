"""A gem's optional `bed_cells` (bake/sockets/bed_outline.py): the bed's notch, its land, and rows without the list exactly as before. Made-up rooms, no map.

    python3 -m unittest tests.test_bed_outline
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import bed_cells_fault  # noqa: E402
from bake.sockets import bed_outline as outline  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402
from bake.sockets import socket_fit as fit  # noqa: E402
from tests.test_socket_fit import lay, room, socket  # noqa: E402

CELLS = [(0, 0), (1, 0), (0, 1), (1, 1)]
LISTED = CELLS + [(2, 0)]                       # the column past the anchor, but for its north cell (2, 1): the notch


def rooms(**more):
    out = {"1": room(0, -1, 10.0, (("north", "9"),), cls="field", terrain="FIELD"), "9": room(9, 9, 10.0, cls="field", terrain="FIELD")}
    out.update(more)
    return out


def castle(listed=LISTED, offset=(10.0, 0.0)):
    s = socket({"1": "away"}, size=(28.0, 28.0), cells=CELLS, span=(2, 2), replaces=("sides",))
    s["base"], s["sink"], s["offset"] = "pad", 0.0, offset
    if listed:
        s["bed_cells"] = list(listed)
    return s


class Outline(unittest.TestCase):
    def test_a_row_without_the_list_is_as_before(self):
        s = {"span": (2, 3), "offset": (1.5, -2.0)}
        self.assertEqual(outline.room_of(s, 0.8, 16.0, 0.5), (0.8 * 2 * 16.0 - 1.0 - 3.0, 0.8 * 3 * 16.0 - 1.0 - 4.0))
        self.assertEqual(outline.given({"cells": [[0, 0]]}), {})
        self.assertEqual(outline.row_fields({"cells": [(0, 0)]}, (0.0, 0.0), (8.0, 8.0), 16.0), {})
        self.assertEqual(outline.stray({}, {(0, 0), (1, 0)}, {(0, 0)}), [(1, 0)])
        inside = np.array([True, False])
        self.assertIs(outline.keep({}, inside, np.zeros(2), np.zeros(2), 16.0), inside)
        sd = np.array([-1.0, 2.0])
        self.assertIs(outline.carve({}, np.zeros(2), np.zeros(2), sd, 16.0), sd)
        self.assertEqual(bed_cells_fault.fault({"cells": [[0, 0]]}), "")

    def test_the_same_bed_past_its_cells_is_still_refused_without_the_list(self):
        row = lay(rooms(), castle(listed=None))
        self.assertFalse(row["laid"])

    def test_the_list_lays_the_bed_and_notches_the_cell_it_leaves_out(self):
        row = lay(rooms(), castle())
        self.assertTrue(row["laid"], row["fails"])
        self.assertEqual(row["notches"], [[1.5, 0.5, 2.5, 1.5]])

    def test_the_land_and_the_plate_stop_at_the_notch(self):
        row = {"centre": [1.0, 0.5], "turn": 90.0, "notches": [[1.5, 0.5, 2.5, 1.5]]}
        a = np.radians(90.0)
        for wx, wy, kept in ((1.8, 1.0, False), (1.8, 0.0, True), (0.5, 1.0, True)):
            dx, dy = (wx - 1.0) * 16.0, (wy - 0.5) * 16.0
            ex, ey = np.array([np.cos(a) * dx + np.sin(a) * dy]), np.array([-np.sin(a) * dx + np.cos(a) * dy])
            self.assertEqual(bool(fit.held_part(row, ex, ey, 40.0, 40.0)[0]), kept, (wx, wy))
        plate = {"cx": 1.0, "cy": 0.5, "notches": row["notches"]}
        sd = outline.carve(plate, np.array([0.8 * 16.0, 0.8 * 16.0]), np.array([0.5 * 16.0, -0.5 * 16.0]), np.array([-5.0, -5.0]), 16.0)
        self.assertGreater(sd[0], 0.0, "inside the notch is outside the plate")
        self.assertEqual(sd[1], -5.0)

    def test_a_room_may_stand_in_the_notch_but_not_in_a_listed_cell(self):
        self.assertTrue(lay(rooms(**{"6": room(2, 1, 10.0, cls="field", terrain="FIELD")}), castle())["laid"], "a room in the notch is no fault")
        row = lay(rooms(**{"7": room(2, 0, 10.0, cls="field", terrain="FIELD")}), castle())
        self.assertFalse(row["laid"])
        self.assertIn(("R4", "7"), [(x["rule"], x["room"]) for x in row["fails"]])

    def test_a_bed_past_the_lists_box_is_refused(self):
        row = lay(rooms(), castle(offset=(30.0, 0.0)))
        self.assertFalse(row["laid"])

    def test_the_row_is_checked(self):
        for bad in ([], [[0]], [[0, 0.5]], [[0, 0]]):
            self.assertTrue(bed_cells_fault.fault({"cells": [[0, 0], [1, 0]], "bed_cells": bad}), bad)
        self.assertTrue(bed_cells_fault.fault({"cells": [2, 2], "bed_cells": [[0, 0]]}))
        self.assertEqual(bed_cells_fault.fault({"cells": [[0, 0]], "bed_cells": [[0, 0], [1, 0]]}), "")
        self.assertEqual(hand_layers.hints_fault({"cells": [[0, 0]], "bed_cells": [[1, 1]]}), "bed_cells leaves out a cell of `cells`")


if __name__ == "__main__":
    unittest.main()
