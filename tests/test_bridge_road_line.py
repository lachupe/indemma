"""MAPEDIT.1532: the road, the bridge and the approach in Bree meet on one line. Each way's crossing of a side is the middle of the stretch the two rooms
share (bake/room_rules/side_records/geometry.py); the room's road leaves that side that far from its middle (RoomSpots.toward_at). With the hand rows'
own rectangles every crossing of the three rooms lies on the deck's axis, so the wheel track meets the bridge in its middle.

    python3 -m unittest tests.test_bridge_road_line
"""
import json
import unittest

import numpy as np

from bake.room_rules.side_records import geometry

F = np.float32
LAYOUT = "data/overlays/layout_hand.json"
ROOMS = {"117067": "mume:15795121", "117068": "mume:442926", "120214": "mume:3473277"}
AXIS = 248.75


def hand_rect(rooms, key):
    held = rooms[key]
    at, cells = held["local"]["at"], held["size"]["cells"]
    return (F(at[0] - cells[0] / 2), F(at[1] - cells[1] / 2), F(cells[0]), F(cells[1]))


def metres_from_middle(rect, side, crossing):
    span = geometry.side_span(rect, side)
    return (float(crossing) - float(span[0])) / (float(span[1]) - float(span[0])) * 16.0 - 8.0


class BridgeRoadLine(unittest.TestCase):
    def setUp(self):
        with open(LAYOUT) as fh:
            rooms = json.load(fh)["rooms"]
        self.rects = {name: hand_rect(rooms, key) for name, key in ROOMS.items()}

    def test_the_deck_stands_on_the_roads_edges(self):
        road, deck = self.rects["117067"], self.rects["117068"]
        self.assertEqual((float(road[0]), float(road[2])), (float(deck[0]), float(deck[2])))

    def test_every_crossing_is_on_the_decks_axis(self):
        pairs = (("117067", "117068", 1), ("117068", "117067", 3), ("117068", "120214", 1), ("120214", "117068", 3))
        for a, b, side in pairs:
            shared = geometry.overlap_along(self.rects[a], self.rects[b], side)
            self.assertAlmostEqual((float(shared[0]) + float(shared[1])) * 0.5, AXIS, places=4, msg=f"{a} to {b}")

    def test_the_road_leaves_the_bridge_and_its_neighbour_on_the_axis(self):
        for a, b, side in (("117067", "117068", 1), ("117068", "117067", 3), ("117068", "120214", 1)):
            shared = geometry.overlap_along(self.rects[a], self.rects[b], side)
            at = (float(shared[0]) + float(shared[1])) * 0.5
            self.assertAlmostEqual(metres_from_middle(self.rects[a], side, at), 0.0, places=3, msg=a)

    def test_the_approach_holds_the_axis_east_of_its_middle(self):
        rect = self.rects["120214"]
        shared = geometry.overlap_along(rect, self.rects["117068"], 3)
        metres = metres_from_middle(rect, 3, (float(shared[0]) + float(shared[1])) * 0.5)
        self.assertAlmostEqual(metres, (AXIS - (float(rect[0]) + float(rect[2]) / 2)) / float(rect[2]) * 16.0, places=3)

    def test_the_crossing_shift_is_off_for_these_rooms(self):
        for name in ROOMS:
            self.assertNotEqual((float(self.rects[name][2]), float(self.rects[name][3])), (1.0, 1.0), name)


if __name__ == "__main__":
    unittest.main()
