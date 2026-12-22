import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.tools import layout_pieces  # noqa: E402


def document(local=None, centres=None, sizes=None, frames=None, realised=None, chain=None):
    cells = local or {}
    return {"layout": {
        "frames": {"#": "o", "c": "LayoutFrames", "v": {"frame_of": frames or {}, "chain": {
            space: {"#": "t3", "v": at} for space, at in (chain or {}).items()}}},
        "places": {"#": "o", "c": "RoomPlaces", "v": {"local": {room: {"#": "v3i", "v": cell} for room, cell in cells.items()}}},
        "rects": {"#": "o", "c": "RoomRects", "v": {
            "centres": {room: {"#": "v2", "v": at} for room, at in (centres or {}).items()},
            "sizes": {room: {"#": "v2", "v": size} for room, size in (sizes or {}).items()}, "realised": realised or {}}}}}


COORDS = {"1": [4, 2, 0], "2": [5, 2, 1], "3": [6, 2, 0], "4": [7, 2, 0], "5": [8, 2, 0]}


class LayoutPieces(unittest.TestCase):
    def found(self, rows, seated=None, **laid):
        ours = layout_pieces.Laid(document(**dict(laid, **(seated or {}))))
        return layout_pieces.differences(rows, ours, layout_pieces.Laid(document(**laid)), COORDS)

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

    def test_a_room_in_a_nested_space_differs_by_its_place_there_and_by_where_the_space_stands(self):
        stands = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 10.0, 0.0, -20.0]
        moved = stands[:9] + [12.0, 0.0, -20.0]
        smaller = [0.5] + stands[1:4] + [0.5] + stands[5:8] + [0.5] + stands[9:]
        laid = {"frames": {"3": "space:a-hut", "4": "space:a-hut"}, "local": {"4": [7, 2, 0]}, "chain": {"space:a-hut": stands}}
        told = lambda seated: [(room, what) for room, what, _ours, _game in self.found({}, seated, **laid)]
        self.assertEqual(told({}), [])
        self.assertEqual(told({"local": {"4": [8, 2, 0]}}), [("4", "rect")])
        self.assertEqual(told({"local": {"4": [7, 2, -1]}}), [("4", "storey")])
        self.assertEqual(told({"frames": {"3": "space:a-hut"}}), [("4", "frame")])
        self.assertEqual(told({"chain": {"space:a-hut": moved}}), [("3", "space"), ("4", "space")])
        self.assertEqual(told({"chain": {"space:a-hut": smaller}}), [("3", "space"), ("4", "space")])

    def test_a_room_8s_held_in_a_space_the_game_does_not_draw_differs(self):
        found = self.found({}, {"frames": {"3": "space:a-hut"}, "chain": {"space:a-hut": []}})
        self.assertEqual(found, [("3", "frame", "space:a-hut", "")])


if __name__ == "__main__":
    unittest.main()
