import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import path_rules, rect_index, water_flow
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
        ctx = Stub([(1, 0), (1, 1), (2, 1), (3, 1)])
        course = path_rules.search(ctx, Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 0), 0)
        self.assertTrue(course)
        self.assertLessEqual(len(course), path_rules.MOST_FREE)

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


if __name__ == "__main__":
    unittest.main()
