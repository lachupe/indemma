"""The vertical seat's reads (FEAT.599 layer 9): the layout state read live by LandLayout.of_state answers as its baked pieces read by
LandLayout.of_store; a room inside an instance keeps scale 1 as MapLayout.scale_of; the spaces seated and their ways' ends as
Storeys.vertical_seating and vertical_ways ask them of RoomLayout.placed_ways (Ways.room_ways: the way rules with the step's front
stairs over them, or the way records alone where they are the map's); a shaft under or over its front room meets the entrance room's own middle, and the
entrance's way only where that way is seated.

    python3 -m unittest tests.test_layout_seat
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import baked_layout, land_layout  # noqa: E402
from bake.layout_py import godot_math as gm  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_py import map_layout, storeys  # noqa: E402
from bake.layout_rooms import seat_vertical  # noqa: E402
from bake.shared import grid  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways, placed_ways, way_encode  # noqa: E402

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
    def __init__(self, laid, placed, back, exits=None):
        self.laid, self.placed, self.back, self.asked = laid, placed, back, []
        self.exits = {"1": {"down": {}}} if exits is None else exits

    def exits_of(self, rid):
        return self.exits.get(rid, {})

    def rooms(self):
        return POSITIONS

    def room_ways(self, rid, asked=()):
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

    def test_a_front_room_without_that_exit_has_no_way_there_whatever_the_rules_would_place(self):
        placed = {"1": {"down": {"at": [-6.1, 6.1]}}, "3": {"up": {"at": [6.1, 6.1]}}}
        ways = Ways(self.laid, placed, {("3", "up", "1")}, exits={"1": {"east": {}}})
        self.assertEqual(seat_vertical.vertical_ways(ways, "space:cellar"), {"inside": {"at": [6.1, 6.1]}})
        self.assertEqual(ways.asked, [("3", ("up",))])

    def test_a_front_way_across_is_not_seated(self):
        self.assertEqual(seat_vertical.vertical_ways(Ways(self.laid, {}, set()), "space:hall"), {})

    def test_every_seated_space_is_resolved_once(self):
        ways = Ways(self.laid, {}, set())
        self.assertEqual(seat_vertical.resolve_vertical(ways, ["space:cellar"]), {"space:cellar": {"outside": {}}})


class Catalogue:
    def __init__(self, names, exits):
        self.rooms = {rid: {"name": name} for rid, name in names.items()}
        self.exits = exits

    def name(self, rid):
        return self.rooms[rid]["name"] if rid in self.rooms else ""

    def exits_of(self, rid):
        return self.exits.get(rid, {})


class World:
    def __init__(self, catalogue):
        self.catalogue = catalogue


EXIT = {"flags": ["EXIT"]}
RULES = {"1": {"down": {"at": [-6.7, 6.7], "placed_by": "default"}, "up": {"at": [0.0, 5.0], "placed_by": "ground"}}}


class RuleWays(placed_ways.Ways):
    def placed_ways(self, rid, asked=()):
        return dict(RULES.get(rid, {}))


def record(name, at):
    return {"room_name": name, "at": at, "facing": 270.0, "size": [2.0, 2.0], "way": "hole", "placed_by": "default"}


class RoomWays(unittest.TestCase):
    def setUp(self):
        self.w = World(Catalogue({"1": "Hall", "2": "Den"}, {"1": {"down": EXIT, "up": EXIT}}))

    def test_the_steps_front_stair_lies_over_the_rules_end_of_its_way(self):
        ways = RuleWays(self.w, None, None, [], None, {"1": {"down": record("Hall", [-6.5, 6.5])}})
        got = ways.room_ways("1", ("down",))
        self.assertEqual(got["down"]["at"], [-6.5, 6.5])
        self.assertEqual(got["up"], RULES["1"]["up"])

    def test_a_front_stair_of_another_rooms_name_is_refused(self):
        with self.assertRaises(placed_ways.WrongRecords):
            RuleWays(self.w, None, None, [], None, {"1": {"down": record("Cellar", [-6.5, 6.5])}})
        with self.assertRaises(placed_ways.WrongRecords):
            RuleWays(self.w, None, None, [], None, {"1": {"down": record("Hall", [-6.5, 6.5]), "up": record("Cellar", [0.0, 0.0])}})

    def test_the_way_records_alone_place_the_ways_where_they_are_this_maps(self):
        ends = {"1": {"down": record("Hall", [1.0, 2.0])}, "2": {"up": record("Den", [3.0, 4.0])}}
        ways = RuleWays(self.w, None, None, [], None, {"1": {"down": record("Hall", [-6.5, 6.5])}}, ends)
        self.assertEqual(ways.room_ways("1", ("down",)), {"down": way_encode.decode(ends["1"]["down"], "down")})
        self.assertEqual(ways.room_ways("2", ("down",)), {})
        self.assertEqual(ways.room_ways("2", ("up",))["up"]["at"], [3.0, 4.0])

    def test_way_records_of_another_map_are_refused(self):
        ends = {"1": {"down": record("Cellar", [1.0, 2.0])}, "2": {"up": record("Attic", [3.0, 4.0])}}
        with self.assertRaises(placed_ways.WrongRecords):
            RuleWays(self.w, None, None, [], None, {}, ends)
        partial_room = {"1": {"down": record("Hall", [1.0, 2.0])}, "2": {"up": record("Attic", [3.0, 4.0])}}
        with self.assertRaises(placed_ways.WrongRecords):
            RuleWays(self.w, None, None, [], None, {}, partial_room)
        partial_dir = {"1": {"down": record("Hall", [1.0, 2.0]), "up": record("Cellar", [3.0, 4.0])}}
        with self.assertRaises(placed_ways.WrongRecords):
            RuleWays(self.w, None, None, [], None, {}, partial_dir)


def shaft_state():
    front = {"room": "1", "dir": "down", "to": "3"}
    settings = gv.GodotObject("RuleSettings", {"stairwell_spot": 5.0, "vertical_scales": [1.0, 0.5, 0.25], "miniature_floor": 0.25,
                                               "tower_cells": 2, "stacked_storeys": 3})
    return gv.GodotObject("MapLayout", {
        "rooms": {"1": {"map_position_enu": [0, 0, 0]}, "3": {"map_position_enu": [0, 0, -1]}},
        "rects": gv.GodotObject("RoomRects", {"centres": {"3": gv.Vector2(0.125, 0.0)}, "sizes": {}, "realised": {}, "scales": {},
                                              "authored": {}}),
        "frames": gv.GodotObject("LayoutFrames", {"spaces": {"space:cellar": {"members": ["3"]}}, "groups": {}, "cells": {},
                                                  "frame_of": {}}),
        "places": gv.GodotObject("RoomPlaces", {"local": {"3": gv.Vector3i(0, 0, -1)}}),
        "doors": gv.GodotObject("SpaceDoors", {"front_ways": {"space:cellar": front}, "side_cells": {}}),
        "claimed": gv.GodotObject("LayoutClaims", {"cells": {}, "vertical": {}, "touching": {}}),
        "settings": settings,
        "_world_cells": {},
    })


class ShaftAtItsStair(unittest.TestCase):
    def place(self, ways, taken=()):
        layout = shaft_state()
        if taken:
            layout.claimed.vertical[map_layout.WORLD] = {gv.Vector3i(x, 0, -1): "space:other" for x in taken}
        record = {"id": "space:cellar", "entry": {"display": "miniature"}, "parent": map_layout.WORLD, "front_level": -1,
                  "box": {"low": gv.Vector3i(0, 0, -1), "high": gv.Vector3i(0, 0, -1)}}
        storeys.place_vertical(layout, record, ways)
        return record

    def stands(self, record, east_of_middle=0.0):
        own = gm.v3(0.125 * grid.CELL_UNITS + east_of_middle, -grid.LEVEL_HEIGHT, 0.0)
        got = gm.transform_xform(record["level"]["transform"], own)
        want = record["level"]["centre"]
        self.assertAlmostEqual(got[0], want[0], places=4)
        self.assertAlmostEqual(got[2], want[2], places=4)

    def test_an_unseated_entrance_stands_by_its_own_middle(self):
        self.stands(self.place({}))

    def test_a_seated_entrance_brings_its_way_to_the_stair(self):
        record = self.place({"outside": {"at": [0.0, 0.0]}, "inside": {"at": [6.0, 0.0]}})
        self.assertTrue(record["ways_meet"])
        self.stands(record, 6.0)

    def test_an_entrance_whose_way_does_not_fit_stands_by_its_own_middle(self):
        record = self.place({"outside": {"at": [0.0, 0.0]}, "inside": {"at": [-100.0, 0.0]}}, range(1, 9))
        self.assertFalse(record["ways_meet"])
        self.stands(record)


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
