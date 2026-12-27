"""A cave door of the room under a bridge, on the side where the deck ends, leaves the deck's abutment: the land comes to the deck's end
(Stone Bridge 115363's west end over 115326's door, 7176 south over 7349's, 257 north over 1384's). Rules over a made-up deck and door."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.edges import door_sites as D  # noqa: E402
from bake.planes import deck_ends as WV  # noqa: E402
from bake.shared.grid import FINE, east_cells  # noqa: E402

BOX = {"west": 510, "north": -146}
SHAPE = (14 * FINE, 14 * FINE)
PLATES = {"1": {"kind": "bridge", "f": 10.0, "c": [516.0, -152.0], "along": "x"}}   # the deck: x 515.5..516.5, along x
ROOMS = {"7": {"floor": 0.0}}                                                         # the room under the deck, a canyon's floor
DOOR = {"space": "", "room": "7", "side": "west", "icon": "cave", "x": 515.5, "y": -152.0, "cx": 516.0, "cy": -152.0, "cells": []}


def west_bank():
    """Mask over the grid: the bank strip west of the deck's end (past the side line)."""
    xs = east_cells(BOX, np.arange(SHAPE[1]))
    return np.broadcast_to((xs < 515.5 - 0.02) & (xs > 515.5 - 6.0 / 16.0), SHAPE)


class BridgeEndDoor(unittest.TestCase):
    def test_the_touched_points_are_those_of_every_door_at_any_distance(self):
        for side in ("north", "east", "south", "west"):
            for cells in ([], [(516.0, -152.0)]):
                door = dict(DOOR, side=side, cells=cells)
                for west in np.arange(-2.0, 2.0, 0.21):
                    xs, ys = door["x"] + west + np.arange(3) / FINE, door["y"] + west / 3.0 - np.arange(3) / FINE
                    expected = D.threshold(door, xs, ys)[0] > 0.0
                    np.testing.assert_array_equal(D.touched([door, dict(door, x=900.0)], xs, ys), expected)

    def test_the_farthest_points_of_a_wandering_threshold_are_touched_alone(self):
        rng = np.random.default_rng(3)
        for _ in range(600):
            side = ("north", "east", "south", "west")[rng.integers(4)]
            door = dict(DOOR, side=side, cells=[], x=float(rng.uniform(0, 500)), y=float(rng.uniform(-500, 0)))
            xs, ys = door["x"] + np.arange(-10, 11) / FINE, door["y"] - np.arange(-10, 11) / FINE
            rows, columns = np.nonzero(D.threshold(door, xs, ys)[0] > 0.0)
            for at in (columns.argmin(), columns.argmax(), rows.argmin(), rows.argmax()):
                j, i = rows[at], columns[at]
                self.assertTrue(D.touched([door], xs[i:i + 1], ys[j:j + 1]).all(), (door, xs[i], ys[j]))

    def test_a_door_on_a_deck_end_is_marked_and_a_side_door_is_not(self):
        side = dict(DOOR, side="north", y=-151.5, x=516.0)
        self.assertEqual(D.mark_deck_ends([DOOR, side], PLATES), 1)
        self.assertTrue(DOOR.get("deck_end"))
        self.assertFalse(side.get("deck_end"))
        DOOR.pop("deck_end")

    def test_the_threshold_reaches_no_further_out_than_the_deck_end(self):
        door = dict(DOOR, deck_end=True)
        xs = east_cells(BOX, np.arange(SHAPE[1]))
        ys = np.array([-152.0])
        w, out = D.threshold(door, xs, ys)
        self.assertEqual(float(w[0][out[0] > 1.5 * D.DOOR_WANDER].max()), 0.0, "nothing held past the side line")
        self.assertGreater(float(w[0][out[0] < -D.DOOR_FADE - 1.5].max()), 0.99, "still held under the deck")

    def test_the_bank_at_the_deck_end_keeps_the_deck_height(self):
        for marked in (False, True):
            door = dict(DOOR)
            if marked:
                D.mark_deck_ends([door], PLATES)
            fine = np.full(SHAPE, 10.0, np.float32)
            D.hold(fine, BOX, [door], ROOMS, wet=None, deck_end_keep=WV.deck_end_mask(PLATES, BOX, SHAPE))
            bank = west_bank()
            if marked:
                self.assertAlmostEqual(float(fine[bank].min()), 10.0, 3, "the abutment stays at the deck's height")
            else:
                self.assertLess(float(fine[bank].min()), 9.0, "(without the rule the door pulls the bank down: what the rule is for)")


    def test_a_door_beside_a_deck_end_holds_its_whole_threshold(self):
        """A door of another room near a deck's end (the room east of the deck, its south side: the abutment's strip reaches into its
        threshold) is not on the deck's line: its threshold stands at its floor, the abutment spares only the deck-end door."""
        rooms = {"7": {"floor": 0.0}, "8": {"floor": 4.0}}
        beside = {"space": "", "room": "8", "side": "south", "icon": "house", "x": 517.0, "y": -152.5, "cx": 517.0, "cy": -152.0, "cells": []}
        doors = [dict(DOOR), beside]
        self.assertEqual(D.mark_deck_ends(doors, PLATES), 1)
        fine = np.full(SHAPE, 10.0, np.float32)
        kept = WV.deck_end_mask(PLATES, BOX, SHAPE)
        D.hold(fine, BOX, doors, rooms, wet=np.zeros(SHAPE, bool), deck_end_keep=kept)
        self.assertEqual(D.faults(fine, BOX, [beside], rooms, np.zeros(SHAPE, bool)), [])
        self.assertAlmostEqual(float(fine[west_bank()].min()), 10.0, 3, "the deck-end door still spares the abutment")


if __name__ == "__main__":
    unittest.main()
