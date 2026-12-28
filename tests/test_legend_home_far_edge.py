# tier: fast
import os
import sys
import unittest
from types import SimpleNamespace

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import layout_placement, map_layout  # noqa: E402
from bake.layout_py.godot_values import Vector2, Vector3i  # noqa: E402
from tests.test_layout_spaces import joined, layout_of  # noqa: E402

NORTH = Vector3i(0, 1, 0)
SOUTH = Vector3i(0, -1, 0)
EAST = Vector3i(1, 0, 0)
WEST = Vector3i(-1, 0, 0)


def long_room(size, centre, cell=(0, 0, 0)):
    layout = layout_of(joined({"1": cell}, []))
    layout.rects.sizes["1"] = Vector2(*size)
    layout.rects.centres["1"] = Vector2(*centre)
    return layout


class FarEdge(unittest.TestCase):
    def test_a_one_cell_room_has_nothing_beyond_its_front_cell(self):
        layout = long_room((1.0, 1.0), (0.0, 0.0))
        for normal in (NORTH, SOUTH, EAST, WEST):
            self.assertEqual(layout_placement.far_cells(layout, "1", normal), 0)

    def test_a_two_cell_room_reaches_one_cell_further_on_its_long_side(self):
        layout = long_room((1.0, 2.0), (0.0, 0.5))
        self.assertEqual(layout_placement.far_cells(layout, "1", NORTH), 1)
        self.assertEqual(layout_placement.far_cells(layout, "1", SOUTH), 0)
        self.assertEqual(layout_placement.far_cells(layout, "1", EAST), 0)
        self.assertEqual(layout_placement.far_cells(layout, "1", WEST), 0)

    def test_the_far_edge_counts_from_the_front_cell_in_every_direction(self):
        layout = long_room((3.0, 1.0), (0.0, 0.0), (-1, 0, 0))
        self.assertEqual(layout_placement.far_cells(layout, "1", EAST), 2)
        self.assertEqual(layout_placement.far_cells(layout, "1", WEST), 0)

    def test_a_half_cell_room_stays_inside_its_front_cell(self):
        layout = long_room((0.5, 0.5), (0.0, 0.0))
        self.assertEqual(layout_placement.far_cells(layout, "1", NORTH), 0)


def home_layout(size, centre, climb=None):
    cells = {"1": (0, 0, 0), "2": (0, 5, 0)}
    ways = []
    if climb:
        cells["3"] = climb
        ways = [("1", "up", "3")]
    layout = layout_of(joined(cells, ways))
    layout._catalogue_ref.rule_settings.props.update({"fit_reach": 12, "miniature_floor": 0.25, "inside_spot": 7.0})
    layout.rects.sizes["1"] = Vector2(*size)
    layout.rects.centres["1"] = Vector2(*centre)
    layout.places.local["2"] = Vector3i(0, 5, 0)
    return layout


def home_beside(size, centre, front_dir="north"):
    layout = home_layout(size, centre)
    front = {"room": "1", "dir": front_dir, "to": "2"}
    layout.doors.front_ways["space:home"] = front
    layout.frames.spaces["space:home"] = {}
    box = {"low": Vector3i(0, 0, 0), "high": Vector3i(0, 0, 0)}
    record = {"id": "space:home", "entry": {"display": "legendhome"}, "display": "legendhome", "parent": "", "box": box,
              "members": ["2"], "front_level": 0, "front": front, "icon": "house"}
    layout_placement.place(layout, record, SimpleNamespace(look_sky=lambda room: ""))
    return record


class LegendHomeBeyondTheRoom(unittest.TestCase):
    def test_a_home_beside_a_one_cell_room_stands_on_the_next_cell(self):
        record = home_beside((1.0, 1.0), (0.0, 0.0))
        self.assertTrue(record["legend_house"])
        self.assertEqual(record["front_fit"]["at"], Vector2(0.0, 1.0))

    def test_a_home_beside_a_two_cell_room_stands_on_the_first_cell_beyond_it(self):
        record = home_beside((1.0, 2.0), (0.0, 0.5))
        self.assertTrue(record["legend_house"])
        self.assertEqual(record["front_fit"]["at"], Vector2(0.0, 2.0))

    def test_an_off_centre_half_cell_room_over_its_cell_line_sends_the_house_a_cell_further(self):
        layout = long_room((0.5, 0.5), (0.5, 0.0))
        self.assertEqual(layout_placement.far_cells(layout, "1", EAST), 1)
        record = home_beside((0.5, 0.5), (0.5, 0.0), "east")
        self.assertTrue(record["legend_house"])
        self.assertEqual(record["front_fit"]["at"], Vector2(2.0, 0.0))

    def test_the_climb_is_looked_for_on_the_cell_the_house_takes(self):
        layout = home_layout((1.0, 2.0), (0.0, 0.5), climb=(0, 2, 0))
        side = map_layout.HORIZONTAL.index("north")
        at, size = Vector2(0.0, 32.0), Vector2(16.0, 16.0)
        self.assertTrue(layout_placement.face_taken(layout, "1", side, at, size, False, 1))
        self.assertFalse(layout_placement.face_taken(layout, "1", side, at, size, False))


if __name__ == "__main__":
    unittest.main()
