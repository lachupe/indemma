"""The room steps' layout against the game's (bake/tools/layout_pieces.py): a room of the world's frame whose `world` row and layout.json
differ in storey or rectangle is a difference, one with no row stands on its MMapper cell in both, a frame's or a realised room has no row.

    python3 -m unittest tests.test_layout_as_drawn
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.tools import layout_pieces  # noqa: E402


def document(local=None, centres=None, sizes=None, frames=None, realised=None):
    cells = local or {}
    return {"layout": {
        "frames": {"#": "o", "c": "LayoutFrames", "v": {"frame_of": frames or {}}},
        "places": {"#": "o", "c": "RoomPlaces", "v": {"local": {room: {"#": "v3i", "v": cell} for room, cell in cells.items()}}},
        "rects": {"#": "o", "c": "RoomRects", "v": {
            "centres": {room: {"#": "v2", "v": at} for room, at in (centres or {}).items()},
            "sizes": {room: {"#": "v2", "v": size} for room, size in (sizes or {}).items()}, "realised": realised or {}}}}}


COORDS = {"1": [4, 2, 0], "2": [5, 2, 1], "3": [6, 2, 0], "4": [7, 2, 0], "5": [8, 2, 0]}


class LayoutPieces(unittest.TestCase):
    def found(self, rows, **laid):
        return layout_pieces.differences(rows, layout_pieces.Laid(document(**laid)), COORDS)

    def test_one_layout_has_no_difference(self):
        rows = {"2": [4.5, 1.5, 1.0, 1.0, 0, 1.0], "3": [5.5, 1.5, 0.5, 1.0, 0, 0.7]}
        self.assertEqual(self.found(rows, local={"2": [5, 2, 0]}, centres={"3": [5.75, 2.0]}, sizes={"3": [0.5, 1.0]},
                                    frames={"4": "space:a-hut"}, realised={"5": "space:a-mill"}), [])

    def test_a_room_the_game_stands_on_another_storey_differs(self):
        self.assertEqual(self.found({}, local={"2": [5, 2, 0]}), [("2", "storey", 1, 0)])
        self.assertEqual(self.found({"2": [4.5, 1.5, 1.0, 1.0, 0, 1.0]}), [("2", "storey", 0, 1)])

    def test_a_room_the_game_draws_on_another_rectangle_differs(self):
        found = self.found({}, centres={"3": [5.75, 2.0]}, sizes={"3": [0.5, 1.0]})
        self.assertEqual([(room, what) for room, what, _piece, _game in found], [("3", "rect")])

    def test_a_row_for_a_room_the_game_holds_in_a_frame_differs(self):
        self.assertEqual(self.found({"4": [6.5, 1.5, 1.0, 1.0, 1, 1.0]}, frames={"4": "space:a-hut"}), [("4", "frame", "", "space:a-hut")])


if __name__ == "__main__":
    unittest.main()
