"""A room's transform is one rule (fact `room.transform`): the game's RectIndex.room_transform and its Python mirror,
bake/layout_py/rect_index.py placed, which step 3l asks of the layout state and the ways ask through LandLayout, place the made-up
rooms of tests/fixtures/parity/room_transform.json alike, bit for bit (tests/room_transform_parity_smoke.gd holds the game's side).

    python3 -m unittest tests.test_room_transform_parity
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_py import map_layout, rect_index  # noqa: E402
from bake.shared import vec32  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "room_transform.json")


def rows():
    with open(FIXTURE, encoding="utf-8") as handle:
        return json.load(handle)


def transform(numbers):
    return gv.Transform3D(*(vec32.r(float(n)) for n in numbers))


def state(fixture):
    rooms = fixture["rooms"]
    spaces = {sid: {"id": sid, "parent": space["parent"], "open": space["open"], "display": "portal", "transform": transform(space["transform"])}
              for sid, space in fixture["spaces"].items()}
    pairs = lambda name: {rid: gv.Vector2(*(vec32.r(n) for n in room[name])) for rid, room in rooms.items() if name in room}
    return gv.GodotObject("MapLayout", {
        "rooms": {rid: {} for rid in rooms},
        "grounds": {},
        "ground": map_layout.ground_choice(map_layout.ground_land()),
        "rects": gv.GodotObject("RoomRects", {"centres": pairs("centre"), "sizes": pairs("size"), "realised": {}, "scales": {}, "authored": {}}),
        "frames": gv.GodotObject("LayoutFrames", {"frame_of": {rid: room["frame"] for rid, room in rooms.items()}, "spaces": spaces,
                                                  "chain": {sid: transform(chain) for sid, chain in fixture["chain"].items()},
                                                  "order": list(spaces)}),
        "places": gv.GodotObject("RoomPlaces", {"local": {rid: gv.Vector3i(*room["cell"]) for rid, room in rooms.items()}, "hand": {}}),
        "lifted": gv.GodotObject("RoomLifts", {"lifts": {rid: float(room["lift"]) for rid, room in rooms.items() if "lift" in room}}),
        "land": gv.GodotObject("LandState", {"elevation": {}, "under": {}}),
        "doors": gv.GodotObject("SpaceDoors", {"front_ways": {}, "portals_from": {}}),
    })


class OneTransform(unittest.TestCase):
    def setUp(self):
        self.fixture = rows()
        self.state = state(self.fixture)

    def test_the_layout_state_places_each_room_as_the_game_does(self):
        self.assertTrue(self.fixture["asks"])
        for ask in self.fixture["asks"]:
            placed = rect_index.room_transform(self.state, ask["room"], ask["active"], gv.Vector3i(*ask["origin"]))
            self.assertEqual(tuple(placed), transform(ask["transform"]), ask)

    def test_the_ways_layout_places_each_room_by_the_same_rule(self):
        laid = land_layout.LandLayout.of_state(self.state, land_layout.SampledLand(""), {})
        asked = [ask for ask in self.fixture["asks"] if ask["origin"] == [0, 0, 0]]
        self.assertTrue(asked)
        for ask in asked:
            self.assertEqual(tuple(laid.room_transform(ask["room"], ask["active"])), transform(ask["transform"]), ask)

    def test_an_open_space_lifts_its_room_and_a_shut_one_does_not(self):
        laid = land_layout.LandLayout.of_state(self.state, land_layout.SampledLand(""), {})
        self.assertEqual(laid.open_lift("3"), 0.75)
        self.assertEqual(laid.open_lift("1"), 0.0)


if __name__ == "__main__":
    unittest.main()
