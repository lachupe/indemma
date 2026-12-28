import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import ground_choice, ground_model, path_rules, rect_index, road_offsets, water_flow
from bake.layout_py.godot_values import GodotObject, Vector2i, Vector3i


def wrapped(value):
    value &= 0xFFFFFFFFFFFFFFFF
    return value - (1 << 64) if value >= 1 << 63 else value


def int64_line_hash(kind, column, row, storey):
    h = wrapped(wrapped(kind * 0x2545F491) ^ wrapped(column * 0x9E3779B1) ^ wrapped(row * 0x85EBCA77) ^ wrapped(storey * 0xC2B2AE3D))
    h &= 0xFFFFFFFF
    for _ in range(3):
        h ^= h >> 16
        h = wrapped(h * 0x045D9F3B) & 0xFFFFFFFF
    h ^= h >> 16
    return float(h & 0xFFFFFF) / float(0xFFFFFF)


class Known:
    def __init__(self, free):
        self.free = free

    def __contains__(self, cell):
        return True

    def __getitem__(self, cell):
        return (cell[0], cell[1]) in self.free


class Stub:
    def __init__(self, free):
        self.free = Known(set(free))


class LineHash(unittest.TestCase):
    def test_equals_the_64_bit_wrapping_arithmetic_of_the_engine(self):
        for kind in (0, 1):
            for column in (-300, -1, 0, 7, 411):
                for row in (-87, 0, 3, 90000):
                    for storey in (-2, 0, 3):
                        self.assertEqual(rect_index.line_hash(kind, column, row, storey), int64_line_hash(kind, column, row, storey))

    def test_a_crossing_offset_lies_within_half_a_side(self):
        for column in range(-5, 5):
            offset = path_rules.crossing_offset(Vector2i(column, 2), column % 4, 0)
            self.assertTrue(-0.5 <= offset <= 0.5)

    def test_two_cells_either_side_of_a_line_agree(self):
        east = path_rules.crossing_offset(Vector2i(4, 9), 2, 0)
        west = path_rules.crossing_offset(Vector2i(5, 9), 0, 0)
        self.assertEqual(east, west)


class Courses(unittest.TestCase):
    def test_a_course_runs_round_a_blocked_cell_in_at_most_three_free_cells(self):
        ctx = Stub([(1, 0), (1, 1), (2, 1)])
        course = path_rules.search(ctx, Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 1), 0)
        self.assertEqual([tuple(c) for c in course], [(1, 0), (1, 1), (2, 1)])

    def test_no_course_where_the_first_cell_is_not_free(self):
        self.assertEqual(path_rules.search(Stub([(2, 0)]), Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 0), 0), [])

    def test_a_straight_run_is_the_free_cells_between(self):
        course = path_rules.search(Stub([(1, 0), (2, 0)]), Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 0), 0)
        self.assertEqual([tuple(c) for c in course], [(1, 0), (2, 0)])

    def test_a_climb_is_steep_over_the_grade_per_free_cell(self):
        self.assertTrue(path_rules.climbable(9.0, 1))
        self.assertFalse(path_rules.climbable(10.0, 1))
        self.assertTrue(path_rules.climbable(10.0, 2))

    def test_the_step_names_its_side(self):
        self.assertEqual([path_rules.step_side(Vector2i(*s)) for s in ((-1, 0), (0, 1), (1, 0), (0, -1), (2, 0))], [0, 1, 2, 3, -1])


class Meeting(unittest.TestCase):
    def test_no_path_is_laid_between_rooms_that_meet_by_another_level_exit(self):
        def catalogue(flags):
            exits = {"north": {"flags": ["EXIT"], "outgoing": ["2"]}, "east": {"flags": flags, "outgoing": ["2"]}}
            return GodotObject("", {"rooms": {"1": {"exits": exits}, "2": {"exits": {}}}})

        for flags, met in ((["EXIT"], True), (["EXIT", "SPECIAL"], True), (["EXIT", "RANDOM"], False), (["EXIT", "FALL"], False)):
            known = catalogue(flags)
            ctx = GodotObject("", {"catalogue": known, "layout": known})
            with mock.patch.object(path_rules.rx, "adjacent", lambda layout, a, b, side: side == 2):
                self.assertEqual(path_rules.meet(ctx, "1", "2"), met, flags)


class RoadInLine(unittest.TestCase):
    def test_two_road_rooms_in_line_with_a_free_cell_between_have_a_straight_road_of_road_width(self):
        room = {"fields": {"terrain": ["ROAD"]}, "exits": {}}
        known = GodotObject("", {"rooms": {"1": room, "2": room}})
        overlay = mock.Mock(**{"resolve.return_value": {}})
        over = mock.Mock(**{"path_course.return_value": {}})
        ctx = GodotObject("", {"catalogue": known, "layout": known, "overlay": overlay, "over": over})
        through = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
        with mock.patch.object(path_rules.ml, "storey_of", return_value=0):
            made = path_rules.record(ctx, path_rules.W, "1", "east", "2", through[1:2], path_rules.NO_PIVOT, through, 0.0, False)
        layout = GodotObject("", {"rooms": known.rooms, "paths": {"1 east": made}})
        facts = GodotObject("", {"catalogue": known, "layout": layout, "w": None})
        with mock.patch.object(ground_model, "listed_storey", return_value=0), \
                mock.patch.object(ground_model.presentation, "road", return_value={"width": 3.0}):
            row = ground_model.path_rows(facts)[0]
        self.assertEqual([row["roads"][0][side] for side in (0, 2)], [3.0, 3.0])
        self.assertEqual(row["offsets"], [bytes(road_offsets.zero())])


class Rects(unittest.TestCase):
    def test_a_room_stands_across_a_side_from_its_neighbour(self):
        a, b = (0.0, 0.0, 1.0, 1.0), (1.0, 0.0, 1.0, 1.0)
        self.assertTrue(rect_index.stands_across(a, b, 2))
        self.assertFalse(rect_index.stands_across(a, b, 0))

    def test_rects_that_only_touch_do_not_overlap(self):
        self.assertFalse(rect_index.rects_overlap((0.0, 0.0, 1.0, 1.0), (1.0, 0.0, 1.0, 1.0)))
        self.assertTrue(rect_index.rects_overlap((0.0, 0.0, 1.0, 1.0), (0.5, 0.0, 1.0, 1.0)))

    def test_a_cell_rect_holds_one_cell(self):
        self.assertEqual(rect_index.rect_cells(rect_index.cell_rect(Vector3i(3, -2, 1)), 1), [Vector3i(3, -2, 1)])


class Water(unittest.TestCase):
    def test_a_pace_is_clamped_and_only_for_rooms_of_the_map(self):
        catalogue = GodotObject("", {"rooms": {"1": {}, "2": {}}})
        overlay = GodotObject("", {"data": {"rooms": {"1": {"water_pace": 9.0}, "2": {"water_pace": {"pace": -1}}, "3": {"water_pace": 1.0},
                                              "x": {"water_pace": True}}}})
        self.assertEqual(water_flow.paces(catalogue, overlay), {"1": 4.0, "2": 0.0})

    def test_new_paces_drop_the_solved_field(self):
        layout = GodotObject("", {}, {"water_flow": {"key": [], "flows": {}}})
        water_flow.give_paces(layout, {"1": 1.0})
        self.assertEqual(layout.meta, {"water_pace": {"1": 1.0}})
        water_flow.give_paces(layout, {"1": 1.0})
        self.assertEqual(layout.meta, {"water_pace": {"1": 1.0}})

    def test_no_paces_leave_the_layout_alone(self):
        layout = GodotObject("", {})
        water_flow.give_paces(layout, {})
        self.assertEqual(layout.meta, {})

    def test_flow_passes_along_a_river_and_weakens(self):
        east = (1.0, 0.0)
        direction, weight = {"a": east}, {"a": 1.0}
        x, y, strength = water_flow.passed_to({"a": (1.0, 0.0)}, direction, weight)
        self.assertEqual((x, y, strength), (1.0, 0.0, 1.0))
        x, y, strength = water_flow.passed_to({"b": (1.0, 0.0)}, direction, weight)
        self.assertEqual(strength, 0.0)


def ground_of(heights):
    return mock.patch.object(ground_choice, "ground_under", lambda layout, rid: heights[rid])


def a_river(rooms):
    near = {}
    for index, rid in enumerate(rooms):
        near[rid] = {}
        if index > 0:
            near[rid][rooms[index - 1]] = (-1.0, 0.0)
        if index + 1 < len(rooms):
            near[rid][rooms[index + 1]] = (1.0, 0.0)
    return near


class WaterOnLand(unittest.TestCase):
    def test_the_reach_heights_are_the_mean_ground_of_each_ring_away_from_the_bridge(self):
        near = a_river(["w2", "w1", "r", "e1", "e2"])
        with ground_of({"w2": 4.0, "w1": 2.0, "r": 0.0, "e1": -1.0, "e2": -3.0}):
            self.assertEqual(water_flow.reach_heights(None, near, "w1", "r"), [2.0, 4.0])
            self.assertEqual(water_flow.reach_heights(None, near, "e1", "r"), [-1.0, -3.0])

    def test_water_under_a_bridge_runs_down_its_course(self):
        near = a_river(["w2", "w1", "r", "e1", "e2"])
        with ground_of({"w2": 4.0, "w1": 2.0, "r": 0.0, "e1": -1.0, "e2": -3.0}), \
                mock.patch.object(water_flow, "course_of", lambda layout, near, rid: ["w1", "e1"]):
            self.assertEqual(water_flow.under_bridge_way(None, near, {}, "r"), (1.0, 0.0))
        with ground_of({"w2": -3.0, "w1": -1.0, "r": 0.0, "e1": 2.0, "e2": 4.0}), \
                mock.patch.object(water_flow, "course_of", lambda layout, near, rid: ["w1", "e1"]):
            self.assertEqual(water_flow.under_bridge_way(None, near, {}, "r"), (-1.0, 0.0))

    def test_flat_water_under_a_bridge_follows_the_flow_that_passes_it(self):
        near = a_river(["w1", "r", "e1"])
        with ground_of({"w1": 0.0, "r": 0.0, "e1": 0.0}), mock.patch.object(water_flow, "course_of", lambda layout, near, rid: ["w1", "e1"]):
            self.assertEqual(water_flow.under_bridge_way(None, near, {"w1": (-1.0, 0.0)}, "r"), (-1.0, 0.0))
            self.assertEqual(water_flow.under_bridge_way(None, near, {}, "r"), water_flow.ZERO)

    def test_unseeded_water_falls_toward_lower_water(self):
        near = a_river(["a", "b", "c"])
        levels = {"a": 3.0, "b": 2.0, "c": 1.0}
        direction, weight, agreed = {}, {}, {}
        with mock.patch.object(water_flow, "water_surface", lambda layout, rid: levels[rid]), \
                mock.patch.object(water_flow.land_read, "under_bridge", lambda layout, rid: ""):
            water_flow.flow_over_land(None, dict.fromkeys(near, True), near, direction, weight, agreed)
        self.assertEqual(direction, {"a": (1.0, 0.0), "b": (1.0, 0.0), "c": (1.0, 0.0)})
        self.assertEqual(set(weight.values()), {0.6})

    def test_level_water_stays_still(self):
        near = a_river(["a", "b"])
        direction = {}
        with mock.patch.object(water_flow, "water_surface", lambda layout, rid: 1.0), \
                mock.patch.object(water_flow.land_read, "under_bridge", lambda layout, rid: ""):
            water_flow.flow_over_land(None, dict.fromkeys(near, True), near, direction, {}, {})
        self.assertEqual(direction, {})


class LandHeight(unittest.TestCase):
    def test_without_land_on_the_layout_a_path_reads_the_surface_it_was_given(self):
        class Surface:
            def height_at(self, x, y):
                return float(x * 10 + y)
        with mock.patch.object(ground_choice, "has_land", lambda layout: False):
            self.assertEqual(ground_choice.cell_middle(None, Vector2i(3, 4), Surface()), 34.0)


if __name__ == "__main__":
    unittest.main()
