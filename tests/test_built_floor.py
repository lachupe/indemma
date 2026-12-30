import itertools
import math
import os
import random
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import built_floor, elevation_read, map_elevation, terrain_facts
from bake.shared import relief_height as rh
from tests.test_layout_ground import made, room, view_of

WAYS = (("east", 1, 0), ("west", -1, 0), ("north", 0, 1), ("south", 0, -1))


def laid(rooms, elevation, looks=None):
    catalogue, overlay, layout = made(rooms, elevation=elevation)
    overlay.props["data"]["rooms"].update(looks or {})
    catalogue.meta["place_people"] = {"rooms": {}}
    catalogue.props.update({name: {} for name in ("rock_floors", "open_skies", "laid_floors", "dry_rooms")})
    return view_of(catalogue, overlay, layout), layout


def pair(first, second, gap, joined=True):
    ways = ({"east": "b"}, {"west": "a"}) if joined else ({}, {})
    return laid({"a": room("a", 0, 0, first, ways[0]), "b": room("b", 1, 0, second, ways[1])}, {"b": gap})


def relief(view, layout, rid):
    return terrain_facts.relief_of(view, layout, rid, False)


def height(view, layout, rid, x, z):
    return rh.drawn_height(relief(view, layout, rid), [], (x, z)) + map_elevation.room_floor(layout, rid)


class Rule(unittest.TestCase):
    def built(self, terrain, look=None):
        view, _ = laid({"a": room("a", 0, 0, terrain)}, {}, {"a": look} if look else None)
        return built_floor.built(view, "a")

    def test_a_room_indoors_with_worked_walls_is_built(self):
        self.assertTrue(self.built("INDOORS"))

    def test_land_and_water_are_not_built(self):
        for terrain in ("FIELD", "HILLS", "ROAD", "CITY", "WATER", "UNDERWATER"):
            self.assertFalse(self.built(terrain), terrain)

    def test_natural_masonry_is_built_only_with_a_stated_floor(self):
        self.assertFalse(self.built("CAVERN", {"masonry": "natural"}))
        self.assertTrue(self.built("CAVERN", {"masonry": "natural", "materials": {"floor": "flagstones"}}))


class Shape(unittest.TestCase):
    def test_the_higher_built_room_is_level_to_the_line(self):
        for gap in (0.5, 2.3, 4.6):
            view, layout = pair("INDOORS", "INDOORS", gap)
            for at in ((-8.0, 0.0), (-7.0, 3.0), (-8.0, -8.0), (-3.5, 7.9), (0.0, 0.0)):
                self.assertAlmostEqual(height(view, layout, "b", *at), gap, places=5)

    def test_the_lower_room_carries_the_whole_gap_in_a_straight_ramp(self):
        view, layout = pair("INDOORS", "INDOORS", 2.0)
        heights = [height(view, layout, "a", x, 0.0) for x in (0.0, 4.0, 5.0, 6.0, 7.0, 8.0)]
        for found, wanted in zip(heights, (0.0, 0.0, 0.5, 1.0, 1.5, 2.0), strict=True):
            self.assertAlmostEqual(found, wanted, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 6.0, 3.0), 1.0, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 6.0, 4.0), 0.0, places=5)

    def test_a_ramp_leaves_the_middle_level(self):
        view, layout = pair("INDOORS", "INDOORS", 9.0)
        for at in ((3.0, 0.0), (0.0, 3.0), (-3.0, -3.0)):
            self.assertAlmostEqual(height(view, layout, "a", *at), 0.0, places=5)

    def test_no_ramp_where_no_way_leads(self):
        view, layout = pair("INDOORS", "INDOORS", 2.0, joined=False)
        for x in (4.0, 6.0, 7.0):
            self.assertAlmostEqual(height(view, layout, "a", x, 0.0), 0.0, places=5)

    def test_both_rooms_give_one_height_at_the_line(self):
        for first in ("INDOORS", "FIELD"):
            for second in ("INDOORS", "FIELD"):
                for gap in (-3.0, 1.2, 4.6):
                    view, layout = pair(first, second, gap)
                    for k in range(33):
                        z = -8.0 + k * 0.5
                        self.assertAlmostEqual(height(view, layout, "a", 8.0, z), height(view, layout, "b", -8.0, z), places=4,
                                               msg="%s %s %s at %s" % (first, second, gap, z))

    def test_joined_rooms_of_all_kinds_and_heights_meet(self):
        self.all_meet()

    def test_rooms_of_odd_sizes_meet_by_the_same_rule(self):
        with mock.patch.object(elevation_read, "by_cell", return_value=False):
            self.all_meet()

    def all_meet(self):
        dice = random.Random(3)
        for _ in range(25):
            rooms, steps = {}, {}
            for x, y in itertools.product(range(3), range(3)):
                ways = {way: "%d%d" % (x + dx, y + dy) for way, dx, dy in WAYS if 0 <= x + dx < 3 and 0 <= y + dy < 3}
                rid = "%d%d" % (x, y)
                rooms[rid] = room(rid, x, y, dice.choice(("INDOORS", "INDOORS", "FIELD")), ways)
                steps[rid] = dice.choice((0.4, 0.4, 1.2, 2.3, 4.6))
            view, layout = laid(rooms, steps)
            for x, y in itertools.product(range(2), range(3)):
                for k in range(17):
                    self.assertAlmostEqual(height(view, layout, "%d%d" % (x, y), 8.0, k - 8.0),
                                           height(view, layout, "%d%d" % (x + 1, y), -8.0, k - 8.0), places=4)
                    self.assertAlmostEqual(height(view, layout, "%d%d" % (y, x), k - 8.0, -8.0),
                                           height(view, layout, "%d%d" % (y, x + 1), k - 8.0, 8.0), places=4)

    def test_a_built_floor_is_level_inside_its_walls_over_lower_neighbours(self):
        rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b", "south": "c"}), "b": room("b", 1, 0, "INDOORS", {"west": "a"}),
                 "c": room("c", 0, -1, "FIELD", {"north": "a"})}
        view, layout = laid(rooms, {"b": -2.3, "c": -4.6})
        for x, z in itertools.product(range(-8, 9), range(-8, 9)):
            self.assertAlmostEqual(height(view, layout, "a", x, z), 0.0, places=5)

    def test_natural_ground_keeps_its_curve(self):
        view, layout = pair("FIELD", "FIELD", 2.0)
        row = relief(view, layout, "a")
        self.assertFalse(rh.built_floor(row))
        self.assertEqual(len(row), rh.LIFT_AT + 10)
        self.assertAlmostEqual(height(view, layout, "a", 8.0, 0.0), 1.0, places=5)
        self.assertGreater(height(view, layout, "a", 5.0, 0.0), 0.1)

    def test_a_lower_corner_alone_bends_no_built_floor(self):
        rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b"}), "b": room("b", 1, 0, "INDOORS", {"west": "a", "south": "d"}),
                 "d": room("d", 1, -1, "INDOORS", {"north": "b"})}
        view, layout = laid(rooms, {"d": -3.0})
        for rid in ("a", "b"):
            for x in range(-8, 9):
                for z in range(-8, 9):
                    self.assertAlmostEqual(height(view, layout, rid, x, z), 0.0, places=5)

    def test_a_neighbour_that_holds_its_level_takes_only_the_last_unit(self):
        view, layout = pair("INDOORS", "INDOORS", -4.6)
        view.state.meta["cave_shells"] = {"b": True}
        self.assertAlmostEqual(height(view, layout, "a", 7.0, 0.0), 0.0, places=5)
        self.assertAlmostEqual(height(view, layout, "a", 8.0, 0.0), -4.6, places=5)
        self.assertTrue(all(math.isfinite(value) for value in relief(view, layout, "a")))


class StreetStair(unittest.TestCase):
    def test_only_the_shared_half_of_the_lower_floor_rises(self):
        from bake.layout_py.godot_values import Vector2
        from bake.shared import way_shape
        from bake.ways import way_receipts
        for direction, dx, dy in WAYS:
            with self.subTest(direction=direction):
                back = next(d for d, x, y in WAYS if (x, y) == (-dx, -dy))
                ways = {direction: "stairs"}
                self.assertTrue(way_shape.valid_ways(ways))
                self.assertFalse(way_shape.valid_ways({direction: "ladder"}))
                rooms = {"a": room("a", 0, 0, "CITY", {direction: "b"}), "b": room("b", dx, dy, "CITY", {back: "a"}, 1)}
                view, layout = laid(rooms, {}, {"a": {"ways": ways}})
                layout.rects.sizes["b"] = Vector2(1 if dx else 0.5, 1 if dy else 0.5)
                layout.rects.centres["b"] = Vector2(dx or 0.25, dy or 0.25)
                for run, rise in ((3, 0), (5.5, 2.3), (8, 4.6)):
                    self.assertAlmostEqual(height(view, layout, "a", dx * run or 4, -dy * run or -4), rise, places=5)
                self.assertAlmostEqual(height(view, layout, "a", dx * 8 or -4, -dy * 8 or 4), 0)
                self.assertFalse(relief(view, layout, "b"))
                ground = relief(view, layout, "a")
                self.assertEqual(way_receipts.way("stairs", direction, {"stair_relief": ground}, {}, {})[0], "taken")
                self.assertEqual(way_receipts.way("stairs", back, {"stair_relief": ground}, {}, {})[0], "moved")

    def test_a_shallow_room_gives_its_stair_the_depth_it_has(self):
        from bake.layout_py.godot_values import Vector2
        from bake.ways import way_receipts
        for direction, dx, dy in WAYS:
            for depth, run in ((0.5, 14.0), (1.0, 5.0), (2.0, 5.0)):
                with self.subTest(direction=direction, depth=depth):
                    back = next(d for d, x, y in WAYS if (x, y) == (-dx, -dy))
                    rooms = {"a": room("a", 0, 0, "CITY", {direction: "b"}), "b": room("b", dx, dy, "CITY", {back: "a"}, 1)}
                    view, layout = laid(rooms, {}, {"a": {"ways": {direction: "stairs"}}})
                    layout.rects.sizes["a"] = Vector2(depth if dx else 1, depth if dy else 1)
                    layout.rects.centres["a"] = Vector2(dx * (1 - depth) / 2, dy * (1 - depth) / 2)
                    for along, rise in ((8.0, 4.6), (8.0 - run / 2, 2.3), (8.0 - run, 0.0)):
                        self.assertAlmostEqual(height(view, layout, "a", dx * along, -dy * along), rise, places=5)
                    record = {"stair_relief": relief(view, layout, "a")}
                    self.assertEqual(way_receipts.way("stairs", direction, record, {}, {})[0], "taken")

    def test_a_street_stair_does_not_harden_natural_ground(self):
        for terrain in ("FIELD", "WATER"):
            rooms = {"a": room("a", 0, 0, terrain, {"north": "b"}), "b": room("b", 0, 1, "CITY", {"south": "a"}, 1)}
            view, layout = laid(rooms, {}, {"a": {"ways": {"north": "stairs"}}})
            self.assertFalse(relief(view, layout, "a"))

    def test_a_shallow_indoor_ramp_cannot_satisfy_a_stair_request(self):
        from bake.ways import way_receipts
        view, layout = pair("INDOORS", "INDOORS", 2.0)
        record = {"stair_relief": relief(view, layout, "a")}
        self.assertEqual(way_receipts.way("stairs", "east", record, {}, {})[0], "moved")

    def test_no_invented_crossing(self):
        for x, level, asked in ((1, 0, True), (2, 1, True), (1, -1, True), (1, 1, False)):
            rooms = {"a": room("a", 0, 0, "CITY", {"east": "b"}), "b": room("b", x, 0, "CITY", {"west": "a"}, level)}
            view, layout = laid(rooms, {}, {"a": {"ways": {"east": "stairs"}}} if asked else {})
            self.assertFalse(relief(view, layout, "a"))


class SecretSide(unittest.TestCase):
    """A secret side stands as a closed one until its way is found; the found relief carries the whole gap in its ramp."""

    GAPS = (0.5, 2.3, 4.6)

    def secret(self, first, second, gap, marked="a"):
        view, layout = pair(first, second, gap)
        for entry in view.rooms[marked]["exits"].values():
            entry.update(flags=["EXIT", "DOOR"], door_flags=["HIDDEN"])
        return view, layout

    def found_height(self, view, layout, x, z):
        return rh.drawn_height(terrain_facts.found_relief(view, layout, "a"), [], (x, z)) + map_elevation.room_floor(layout, "a")

    def by_both_ways(self, asked):
        for by_cell in (True, False):
            with self.subTest(by_cell=by_cell), mock.patch.object(elevation_read, "by_cell", return_value=by_cell):
                asked()

    def test_an_unfound_side_is_baked_as_a_closed_one_whichever_room_knows_the_secret(self):
        def asked():
            for second, gap, marked in itertools.product(("INDOORS", "FIELD"), self.GAPS, ("a", "b")):
                view, layout = self.secret("INDOORS", second, gap, marked)
                closed, shut = pair("INDOORS", second, gap, joined=False)
                for rid in ("a", "b"):
                    self.assertEqual(relief(view, layout, rid), relief(closed, shut, rid), (second, gap, marked, rid))
        self.by_both_ways(asked)

    def test_a_found_side_joins_both_floors_in_its_opening(self):
        def asked():
            for second, gap in itertools.product(("INDOORS", "FIELD"), self.GAPS):
                view, layout = self.secret("INDOORS", second, gap)
                for z in (-3.0, -1.5, 0.0, 1.5, 3.0):
                    self.assertAlmostEqual(self.found_height(view, layout, 8.0, z), height(view, layout, "b", -8.0, z), places=4)
                self.assertAlmostEqual(self.found_height(view, layout, 0.0, 0.0), 0.0, places=5)
        self.by_both_ways(asked)

    def test_the_found_ramp_is_the_ramp_of_an_open_way(self):
        for gap in self.GAPS:
            view, layout = self.secret("INDOORS", "INDOORS", gap)
            plain, open_layout = pair("INDOORS", "INDOORS", gap)
            for x, z in itertools.product((3.0, 5.0, 6.5, 7.0), (-4.0, -3.0, 0.0, 2.0)):
                self.assertAlmostEqual(self.found_height(view, layout, x, z), height(plain, open_layout, "a", x, z), places=5)

    def test_the_found_relief_is_the_unfound_one_with_its_ramps_behind(self):
        def asked():
            rooms = {"a": room("a", 0, 0, "INDOORS", {"east": "b", "north": "c"}), "b": room("b", 1, 0, "INDOORS", {"west": "a"}),
                     "c": room("c", 0, 1, "INDOORS", {"south": "a"})}
            rooms["a"]["exits"]["east"].update(flags=["EXIT", "DOOR"], door_flags=["HIDDEN"])
            view, layout = laid(rooms, {"b": 2.3, "c": 4.6})
            bare, found = relief(view, layout, "a"), terrain_facts.found_relief(view, layout, "a")
            self.assertEqual(found[:len(bare)], bare)
            self.assertEqual([int(found[k]) for k in range(len(bare), len(found), 6)], [2 + rh.STRAIGHT_CODE + rh.RAMP_CODE])
        self.by_both_ways(asked)

    def test_only_the_lower_room_of_a_secret_step_keeps_a_found_relief(self):
        view, layout = self.secret("INDOORS", "INDOORS", 2.3)
        self.assertEqual(terrain_facts.found_relief(view, layout, "b"), [])
        view, layout = pair("INDOORS", "INDOORS", 2.3)
        self.assertEqual(terrain_facts.found_relief(view, layout, "a"), [])



if __name__ == "__main__":
    unittest.main()
