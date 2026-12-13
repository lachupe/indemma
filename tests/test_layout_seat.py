"""The vertical seat's reads (FEAT.599 layer 9): the layout state read live by LandLayout.of_state answers as its baked pieces read by
LandLayout.of_store; a room inside an instance keeps scale 1 as MapLayout.scale_of; the spaces seated and their ways' ends as
Storeys.vertical_seating and vertical_ways ask the way rules.

    python3 -m unittest tests.test_layout_seat
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import baked_layout, land_layout  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_rooms import seat_vertical  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways  # noqa: E402

SPACES = {
    "space:cellar": {"id": "space:cellar", "parent": "", "display": "miniature"},
    "space:hall": {"id": "space:hall", "parent": "", "display": "miniature"},
    "space:hut": {"id": "space:hut", "parent": "", "display": "portal"},
}
FRONTS = {
    "space:cellar": {"room": "1", "dir": "down", "to": "3"},
    "space:hall": {"room": "1", "dir": "east", "to": "2"},
    "space:hut": {"room": "9", "dir": "up", "to": "4"},
}
ORDER = ["space:hut", "space:hall", "space:cellar"]
POSITIONS = {"1": (0, 0, 0), "2": (1, 0, 0), "3": (0, 0, -1), "4": (5, 5, 0)}


def piece_state():
    obj = lambda cls, **fields: {"#": "o", "c": cls, "id": 0, "v": fields}
    v2 = lambda pair: {"#": "v2", "v": list(pair)}
    return {
        "room_ids": sorted(POSITIONS),
        "catalogue": {},
        "meta": {},
        "room_rows": {},
        "layout": {
            "grounds": {},
            "rects": obj("RoomRects", centres={"2": v2((1.25, 0.0))}, sizes={"2": v2((0.5, 0.5)), "3": v2((0.5, 0.5)), "4": v2((0.5, 0.5))},
                         realised={"2": ""}, scales={}, authored={}),
            "frames": obj("LayoutFrames", frame_of={"2": "space:hall", "3": "space:cellar", "4": "space:hut"}, spaces=SPACES, order=ORDER),
            "places": obj("RoomPlaces", local={"3": {"#": "v3i", "v": [0, 0, -1]}}),
            "land": obj("LandState", elevation={}, under={}),
            "doors": obj("SpaceDoors", front_ways=FRONTS, portals_from={}),
        },
    }


def live_state():
    return gv.GodotObject("MapLayout", {
        "rooms": {rid: {} for rid in POSITIONS},
        "grounds": {},
        "rects": gv.GodotObject("RoomRects", {"centres": {"2": gv.Vector2(1.25, 0.0)},
                                              "sizes": {"2": gv.Vector2(0.5, 0.5), "3": gv.Vector2(0.5, 0.5), "4": gv.Vector2(0.5, 0.5)},
                                              "realised": {"2": ""}, "scales": {}, "authored": {}}),
        "frames": gv.GodotObject("LayoutFrames", {"frame_of": {"2": "space:hall", "3": "space:cellar", "4": "space:hut"}, "spaces": SPACES,
                                                  "order": ORDER}),
        "places": gv.GodotObject("RoomPlaces", {"local": {"3": gv.Vector3i(0, 0, -1)}}),
        "land": gv.GodotObject("LandState", {"elevation": {}, "under": {}}),
        "doors": gv.GodotObject("SpaceDoors", {"front_ways": FRONTS, "portals_from": {}}),
    })


class LiveAndBaked(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.folder.name, "pieces.sqlite"))
        land_ways.put(self.store, piece_state())
        with self.store.tx() as tx:
            self.baked = land_layout.LandLayout.of_store(tx, baked_layout.LAND, land_layout.Land(self.folder.name), POSITIONS)
        self.live = land_layout.LandLayout.of_state(live_state(), land_layout.Land(self.folder.name), POSITIONS)

    def tearDown(self):
        self.store.close()
        self.folder.cleanup()

    def test_the_live_state_reads_as_its_pieces(self):
        for rid in POSITIONS:
            for ask in ("cell_of", "centre_of", "dims_of", "rect_of", "frame_of", "space_of", "realised", "scale_of", "inside_instance"):
                self.assertEqual(getattr(self.live, ask)(rid), getattr(self.baked, ask)(rid), "%s(%s)" % (ask, rid))
        for sid in SPACES:
            self.assertEqual(self.live.front_way(sid), self.baked.front_way(sid))
            self.assertEqual(self.live.miniature_space(sid), self.baked.miniature_space(sid))

    def test_a_room_inside_an_instance_keeps_its_scale(self):
        self.assertEqual(self.live.scale_of("4"), 1.0)
        self.assertEqual(self.live.scale_of("3"), 1.0)
        self.assertEqual(self.live.scale_of("2"), 0.5)
        self.assertTrue(self.live.inside_instance("4"))
        self.assertTrue(self.live.inside_instance("3"))
        self.assertFalse(self.live.inside_instance("2"))
        self.assertFalse(self.live.miniature_space("space:cellar"))
        self.assertTrue(self.live.miniature_space("space:hall"))

    def test_only_spaces_entered_up_or_down_from_a_laid_room_are_seated(self):
        self.assertEqual(seat_vertical.vertical_seating(self.live), ["space:cellar"])


class Ways:
    def __init__(self, laid, placed, back):
        self.laid, self.placed, self.back, self.asked = laid, placed, back, []

    def rooms(self):
        return POSITIONS

    def placed_ways(self, rid, asked=()):
        self.asked.append((rid, tuple(asked)))
        return self.placed.get(rid, {})

    def leads_back(self, far, direction, rid):
        return (far, direction, rid) in self.back


class SeatWays(unittest.TestCase):
    def setUp(self):
        self.laid = land_layout.LandLayout.of_state(live_state(), land_layout.SampledLand(""), POSITIONS)

    def test_the_front_rooms_way_and_the_entrances_way_back(self):
        ways = Ways(self.laid, {"1": {"down": {"at": [-6.1, 6.1]}}, "3": {"up": {"at": [6.1, 6.1]}}}, {("3", "up", "1")})
        self.assertEqual(seat_vertical.vertical_ways(ways, "space:cellar"), {"outside": {"at": [-6.1, 6.1]}, "inside": {"at": [6.1, 6.1]}})
        self.assertEqual(ways.asked, [("1", ("down",)), ("3", ("up",))])

    def test_no_way_back_asks_nothing_inside(self):
        ways = Ways(self.laid, {"1": {"down": {"at": [-6.1, 6.1]}}}, set())
        self.assertEqual(seat_vertical.vertical_ways(ways, "space:cellar"), {"outside": {"at": [-6.1, 6.1]}})

    def test_a_front_way_across_is_not_seated(self):
        self.assertEqual(seat_vertical.vertical_ways(Ways(self.laid, {}, set()), "space:hall"), {})

    def test_every_seated_space_is_resolved_once(self):
        ways = Ways(self.laid, {}, set())
        self.assertEqual(seat_vertical.resolve_vertical(ways, ["space:cellar"]), {"space:cellar": {"outside": {}}})


class Commit(unittest.TestCase):
    def test_the_commit_forgets_the_overlays_memo_and_seats_nothing_without_a_vertical_front(self):
        from bake.layout_py import overlay_load
        state = live_state()
        state.props["frames"].props["order"] = ["space:hut", "space:hall"]
        state.props["version"] = 3
        overlay = gv.GodotObject("MapOverlay", {"_resolved": {"1": []}, "_map_facts": {"1": []}, "forgotten": 1, "_memo_owner": 0})
        laid = land_layout.LandLayout.of_state(state, land_layout.SampledLand(""), POSITIONS)
        self.assertEqual(seat_vertical.commit_seat(state, overlay, Ways(laid, {}, set())), 0)
        self.assertEqual((overlay.props["_resolved"], overlay.props["_map_facts"], overlay.props["forgotten"]), ({}, {}, 2))
        self.assertEqual(overlay.props["_memo_owner"], overlay_load.MAIN_THREAD)
        self.assertEqual(state.props["version"], 3)


if __name__ == "__main__":
    unittest.main()
