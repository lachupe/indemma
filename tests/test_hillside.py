"""A town's ground sloped as one hillside, from the statement of its space (bake/inputs/hillside_spec.py): the floors of the rooms on it
(bake/layout_py/town_hill.py), its frame's land (bake/side_pieces/frame_hill.py), and what the shipped statements have to satisfy.

    python3 -m unittest tests.test_hillside
"""
from __future__ import annotations

import copy
import itertools
import json
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import hillside_spec  # noqa: E402
from bake.layout_py import ground_records, map_layout, rect_index, space_elevation, town_hill  # noqa: E402
from bake.shared import paths  # noqa: E402
from bake.shared import relief_height as rm  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.side_pieces import frame_land as fl  # noqa: E402
from bake.side_pieces import side_frames  # noqa: E402

LAYER = os.path.join(ROOT, "data", "overlays", "layout_hand.json")
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
TOWN = "space:t"
GRADE_MOST = 0.175
CLIMB_MOST = 0.5
CELL = 16.0
MEETS = 0.05
UNTOUCHED = ("space:bree", "space:moria")


SIDE_OUT = {"north": (1, 1.0), "south": (1, -1.0), "east": (0, 1.0), "west": (0, -1.0)}


def against_side(room_at, room_cells, side, at, cells):
    axis, out = SIDE_OUT[side]
    along = 1 - axis
    reach = [(room_cells[k] + cells[k]) / 2.0 for k in (0, 1)]
    return abs(out * (at[axis] - room_at[axis]) - reach[axis]) <= 0.01 and abs(at[along] - room_at[along]) < reach[along]


def statement(**more):
    return dict({"storey": 0, "area": [-0.5, -0.5, 3.5, 6.5], "lines": [{"x": 0.0, "points": [[0.5, 0.0], [5.5, 10.0]]}],
                 "rooms": ["lane", "top"], "ramps": {"arch": [[0.5, 4.6], [3.5, 9.2]]}, "over": ["loft"], "evidence": "a made-up slope"}, **more)


def row(x, y, wide=1.0, deep=1.0, storey=0, floor=0.0, sky="open"):
    return [x, y, wide, deep, storey, floor, 1.0, "----", sky, "FIELD", "", ""]


def rows():
    hill = hillside_spec.Hillside(statement())
    return {"square": row(-0.5, -0.5, 4.0), "lane": row(-0.5, 0.5, 1.0, 5.0, floor=float(hill.floor("lane", 0.0, 3.0))),
            "top": row(-0.5, 5.5, 4.0, floor=10.0), "arch": row(0.5, 0.5, 1.0, 3.0, storey=1, floor=2.3), "loft": row(1.5, 2.5, storey=1)}


def made(rooms, hill=None):
    return fl.make(rooms, hill=hillside_spec.Hillside(statement()) if hill is None else hill or None)


def points(land, room):
    px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
    x0, y0, x1, y1 = fl.lattice_rect(room)
    return np.ix_((py >= y0) & (py <= y1), (px >= x0) & (px <= x1)), px, py


class Statement(unittest.TestCase):
    def test_groves_are_spaced_on_open_dry_slopes(self):
        for bad in (None, [[]], [[0, 0, 1, 0, "pine"]], [[0, 0, 1, 1, "unknown"]]):
            self.assertTrue(hillside_spec.fault(statement(groves=bad)))
        self.assertFalse(hillside_spec.fault(statement(groves=[[2, 3, 3, 3, "beech"]])))
        grove = [[2, 3, 3, 3, "pine"]]
        hill = hillside_spec.Hillside(statement(groves=grove))
        self.assertEqual(hill.stated()["groves"], grove)
        land = made(rows(), hill)
        self.assertTrue(land.trees)
        self.assertEqual(land.trees, made(rows(), hill).trees)
        _, restored = fl.decode(fl.encode({TOWN: land}))
        self.assertEqual(restored[TOWN].trees, land.trees)
        occupied = []
        for index, species, height, yaw in land.trees:
            j, i = divmod(index, land.height.shape[1])
            patch = np.s_[j - 2:j + 3, i - 2:i + 3]
            self.assertTrue((land.kind[patch] == fl.OPEN).all() and not land.water[patch].any())
            self.assertTrue(all(max(abs(j - y), abs(i - x)) >= 3 for y, x in occupied))
            occupied.append((j, i))
            self.assertTrue(species == "pine" and height > 0 and 0 <= yaw <= 6.284)
        self.assertFalse(made(rows()).trees)

    def test_pines_can_root_on_inclined_ground_but_not_sheer_faces(self):
        from bake.side_pieces import frame_hill
        px, py = fl.point_axes(0, 5, 3, 5)
        ground = SimpleNamespace(slope=np.ones((len(py), len(px)), dtype=bool))
        ground.kind = np.full(ground.slope.shape, fl.OPEN)
        ground.water = np.zeros_like(ground.kind)
        pines = hillside_spec.Hillside(statement(groves=[[1, 3, 2, 3, "pine"]]))
        oaks = hillside_spec.Hillside(statement(groves=[[1, 3, 2, 3, "oak"]]))
        ground.height = np.add.outer(py, px) * CELL
        self.assertTrue(frame_hill.woodland(pines, ground, px, py, fl.OPEN))
        self.assertFalse(frame_hill.woodland(oaks, ground, px, py, fl.OPEN))
        ground.height *= 2
        self.assertFalse(frame_hill.woodland(pines, ground, px, py, fl.OPEN))
        ground.height[:] = 0.0
        ground.height[:, ::2] = 4.0
        self.assertFalse(frame_hill.woodland(pines, ground, px, py, fl.OPEN))

    def test_high_ridges_do_not_raise_the_limit_for_room_ramps(self):
        points = [[0.0, 0.0], [1.0, 170.0]]
        self.assertEqual(hillside_spec.fault(statement(lines=[{"x": 0.0, "points": points}])), "")
        self.assertTrue(hillside_spec.fault(statement(ramps={"path": points})))
        points[1][1] = hillside_spec.RIDGE_HIGHEST + 0.1
        self.assertTrue(hillside_spec.fault(statement(lines=[{"x": 0.0, "points": points}])))

    def test_the_first_fault_is_named(self):
        self.assertEqual(hillside_spec.fault(statement()), "")
        for wrong in ({"storey": 0.5}, {"evidence": " "}, {"area": [0, 0, 0, 1]}, {"lines": []}, {"rooms": []}, {"over": ["lane"]}, {"slope": 1},
                      {"lines": [{"x": 0.0, "points": [[1.0, 0.0], [0.0, 1.0]]}]}, {"ramps": {"arch": [[0.0, 1.0]]}},
                      {"lines": [{"x": 1.0, "points": [[0, 0], [1, 1]]}, {"x": 0.0, "points": [[0, 0], [1, 1]]}]}):
            self.assertNotEqual(hillside_spec.fault(statement(**wrong)), "", wrong)

    def test_the_height_runs_straight_between_points_and_lines_and_holds_past_them(self):
        hill = hillside_spec.Hillside(statement(lines=[{"x": 0.0, "points": [[0.0, 0.0], [4.0, 8.0]]}, {"x": 2.0, "points": [[0.0, 2.0], [4.0, 2.0]]}]))
        self.assertAlmostEqual(float(hill.height(0.0, 2.0)), 4.0)
        self.assertAlmostEqual(float(hill.height(1.0, 2.0)), 3.0)
        self.assertAlmostEqual(float(hill.height(-9.0, 9.0)), 8.0)
        self.assertAlmostEqual(float(hill.height(9.0, -9.0)), 2.0)

    def test_a_floor_that_turns_is_stated_as_lines(self):
        lines = [{"x": 0.0, "points": [[0.0, 0.0], [2.0, 4.0]]}, {"x": 2.0, "points": [[0.0, 2.0], [1.0, 8.0], [2.0, 6.0]]}]
        self.assertEqual(hillside_spec.fault(statement(ramps={"arch": lines})), "")
        high = [lines[0], {"x": 2.0, "points": [[0.0, 0.0], [1.0, hillside_spec.HIGHEST + 0.1]]}]
        for wrong in (lines[:1], lines[::-1], high):
            self.assertIn("the ramp of arch", hillside_spec.fault(statement(ramps={"arch": wrong})), wrong)
        hill = hillside_spec.Hillside(statement(ramps={"arch": lines}))
        self.assertAlmostEqual(float(hill.floor("arch", 1.0, 1.0)), 5.0)
        self.assertAlmostEqual(float(hill.floor("arch", -9.0, 2.0)), 4.0)
        self.assertAlmostEqual(float(hill.floor("arch", 9.0, 1.0)), 8.0)
        heights = hill.floor("arch", *hill.turns("arch", 0.0, 0.0, 2.0, 2.0))
        self.assertEqual((float(heights.min()), float(heights.max())), (0.0, 8.0))

    def test_a_room_the_map_has_not_is_refused(self):
        with mock.patch.object(hillside_spec, "read", return_value={TOWN: statement()}), \
                mock.patch.object(hillside_spec.mapxml, "rooms_of", return_value=[]), self.assertRaisesRegex(ValueError, "lane"):
            hillside_spec.on_map("")


class Floors(unittest.TestCase):
    def setUp(self):
        self.rows = {key: value for key, value in rows().items()}
        spaces = {TOWN: {"entry": {"hillside": statement()}}, "space:flat": {"entry": {}}}
        self.layout = SimpleNamespace(rooms={rid: {} for rid in [*self.rows, "elsewhere"]},
                                      frames=SimpleNamespace(frame_of=dict.fromkeys(self.rows, TOWN), spaces=spaces))
        rect = lambda _layout, rid: tuple(self.rows[rid][:4])  # noqa: E731
        for name, stub in (("frame_of", lambda layout, rid: layout.frames.frame_of.get(rid, "")), ("rect_of", rect),
                           ("storey_of", lambda _layout, rid: self.rows[rid][4]), ("cell_of", lambda _layout, rid: (0, 0, self.rows[rid][4]))):
            patch = mock.patch.object(map_layout, name, stub)
            patch.start()
            self.addCleanup(patch.stop)
        patch = mock.patch.object(town_hill, "key_in", lambda _layout, rid, named: rid if rid in named else "")
        patch.start()
        self.addCleanup(patch.stop)

    def test_an_indoor_lane_keeps_the_stated_slope_and_meets_both_landings(self):
        reads = SimpleNamespace(sky=SimpleNamespace(indoor=lambda _rid: True), catalogue=SimpleNamespace(rooms={}, reads=SimpleNamespace(overlay=None)))
        with mock.patch.object(map_layout, "has_land", return_value=False), \
                mock.patch.object(town_hill.ground_choice, "room_floor", lambda _layout, rid: self.rows[rid][5]):
            relief, edge = ground_records.ground_shape(reads, self.layout, "lane")
            self.assertTrue(len(relief))
            self.assertEqual(len(edge), rm.GRID_SIZE)
            for z, landing in ((8.0, "square"), (-8.0, "top")):
                height = self.rows["lane"][5] + rm.grid_height(edge, (0.0, z))
                self.assertAlmostEqual(height, self.rows[landing][5], places=4)
            self.assertEqual(ground_records.ground_shape(reads, self.layout, "square", lift=[]), ([], []))

    def test_a_floor_is_measured_from_the_rooms_own_storey(self):
        self.assertAlmostEqual(town_hill.middle_height(self.layout, "lane"), 5.0)
        self.assertAlmostEqual(town_hill.middle_height(self.layout, "arch"), 6.9 - LEVEL_HEIGHT)

    def test_the_way_to_a_home_leaves_the_floor_at_its_own_edge(self):
        self.assertAlmostEqual(town_hill.height_toward(self.layout, "lane", (3.0, 2.0)), 3.0)
        self.assertAlmostEqual(town_hill.height_toward(self.layout, "lane", (0.0, 9.0)), 10.0)
        self.assertIsNone(town_hill.height_toward(self.layout, "square", (0.0, 0.0)))

    def test_only_a_named_room_of_the_space_stands_on_it(self):
        self.assertEqual([rid for rid in self.layout.rooms if town_hill.stands(self.layout, rid)], ["lane", "top", "arch"])
        self.layout.frames.frame_of["lane"] = "space:flat"
        self.assertFalse(town_hill.stands(self.layout, "lane"))

    def test_the_grid_of_a_floor_rises_as_the_slope_does(self):
        edge = town_hill.floor_grid(self.layout, "lane", 5.0)
        self.assertEqual(len(edge), rm.GRID_SIZE)
        self.assertAlmostEqual(rm.grid_height(edge, (0.0, 0.0)), 0.0, places=4)
        self.assertAlmostEqual(rm.grid_height(edge, (0.0, -8.0)), 5.0, places=4)
        self.assertAlmostEqual(rm.grid_height(edge, (0.0, 8.0)), -5.0, places=4)

    def met(self, rid, side):
        index = {}
        for other, room in self.rows.items():
            for cell in rect_index.rect_cells(tuple(room[:4]), room[4]):
                index.setdefault(tuple(cell), []).append(other)
        level = [other for other in self.rows if other != rid and self.rows[other][4] == self.rows[rid][4]
                 and rect_index.stands_across(tuple(self.rows[rid][:4]), tuple(self.rows[other][:4]), side)]
        with mock.patch.object(map_layout, "index_of", return_value=index), \
                mock.patch.object(town_hill.ground_choice, "room_floor", lambda _layout, other: self.rows[other][5]):
            return level, town_hill.beside(self.layout, rid, side, level)

    def test_rooms_meet_on_the_slope_where_their_floors_do(self):
        self.assertEqual(self.met("lane", 3), (["square"], ["square"]))
        self.assertEqual(self.met("lane", 1), (["top"], ["top"]))
        self.rows["low"] = row(-1.5, 3.5, deep=2.0)
        self.rows["high"] = row(-1.5, 3.5, deep=2.0, storey=1, floor=3.4)
        for rid in ("low", "high"):
            self.layout.rooms[rid] = {}
            self.layout.frames.frame_of[rid] = TOWN
        self.assertEqual(self.met("lane", 0), (["low"], ["high"]))
        self.assertEqual(self.met("high", 2), ([], ["lane"]))
        self.assertEqual(self.met("low", 2), (["lane"], []))

    def test_a_town_without_a_hillside_keeps_the_rooms_of_its_storey(self):
        for rid in self.rows:
            self.layout.frames.frame_of[rid] = "space:flat"
        for side in range(4):
            level, met = self.met("lane", side)
            self.assertIs(met, level)

    def test_a_room_that_states_a_height_of_its_own_too_is_refused(self):
        catalogue = SimpleNamespace(rooms=dict.fromkeys(self.rows))
        said = SimpleNamespace(overlay=SimpleNamespace(data={"rooms": {"lane": {"elevation": 1.0}}}), catalogue=catalogue, layout=self.layout, counts={})
        with self.assertRaisesRegex(ValueError, "lane"):
            space_elevation.Solver.apply_hillsides(said, {}, {})
        said.overlay.data["rooms"].clear()
        heights = {}
        space_elevation.Solver.apply_hillsides(said, heights, {})
        self.assertAlmostEqual(heights["lane"], 5.0)
        self.assertNotIn("square", heights)


class Land(unittest.TestCase):
    def setUp(self):
        self.rows = rows()
        self.land = made(self.rows)

    def test_the_lane_lies_on_its_own_floor(self):
        here, px, py = points(self.land, self.rows["lane"])
        floor = np.interp(py[here[0].ravel()] - 0.5, [0.5, 5.5], [0.0, 10.0])
        self.assertTrue(np.allclose(self.land.height[here], floor[:, None], atol=1e-3))

    def test_the_ground_covers_no_floor(self):
        for rid, room in self.rows.items():
            here, _px, _py = points(self.land, room)
            floors = np.interp(_py[here[0].ravel()] - 0.5, [0.5, 3.5], [4.6, 9.2])[:, None] if rid == "arch" \
                else np.interp(_py[here[0].ravel()] - 0.5, [0.5, 5.5], [0.0, 10.0])[:, None] if rid == "lane" else room[4] * LEVEL_HEIGHT + room[5]
            self.assertTrue((self.land.height[here] <= floors + 1e-3).all(), rid)

    def test_the_slope_has_no_sheer_step_between_open_points(self):
        slope = self.land.slope & (self.land.kind == fl.OPEN)
        for axis in (0, 1):
            step = np.abs(np.diff(self.land.height, axis=axis))
            both = slope[1:] & slope[:-1] if axis == 0 else slope[:, 1:] & slope[:, :-1]
            self.assertLessEqual(float(step[both].max()), fl.FACE_DROP)

    def test_the_slope_is_land_of_its_own_storey_however_high(self):
        self.assertEqual({int(storey) for storey in np.unique(self.land.storey[self.land.slope])}, {0})

    def test_the_drawn_land_knows_exactly_which_samples_belong_to_a_hillside(self):
        bare = made(self.rows, hill=False)
        head, lands = fl.decode(fl.encode({"hill": self.land, "plain": bare}))
        np.testing.assert_array_equal(lands["hill"].slope, self.land.slope)
        self.assertIsNone(lands["plain"].slope)
        self.assertNotIn("slope_offset", head["frames"]["plain"])
        self.assertEqual(fl.encode({"plain": bare}), fl.encode({"plain": lands["plain"]}))

    def test_a_room_of_no_slope_keeps_its_land(self):
        plain = made(self.rows, hill=False)
        here, _px, _py = points(self.land, self.rows["square"])
        there, _px, _py = points(plain, self.rows["square"])
        self.assertTrue(np.array_equal(self.land.height[here], plain.height[there]))

    def test_a_ledge_below_the_storey_has_its_ground_at_its_own_height(self):
        falls = [[-3.5, -6.0], [-0.5, 0.0], [0.5, 0.0], [5.5, 10.0]]
        below = hillside_spec.Hillside(statement(area=[-0.5, -3.5, 3.5, 6.5], lines=[{"x": 0.0, "points": falls}], rooms=["lane", "top", "ledge"]))
        rooms = dict(self.rows, ledge=row(0.5, -2.5, 1.0, 1.0, storey=-1, floor=0.6))
        land = made(rooms, below)
        here, _px, _py = points(land, row(-0.5, -3.0, 4.0, 2.0))
        _x, y = np.meshgrid(_px[here[1].ravel()] - 0.5, _py[here[0].ravel()] - 0.5)
        ground = np.interp(y, [-3.5, -0.5], [-6.0, 0.0])
        self.assertTrue(np.allclose(land.height[here], ground, atol=0.2))

    def test_the_walls_ground_of_the_lane_slopes_with_it(self):
        rooms = {rid: {"rect": fl.lattice_rect(self.rows[rid]), "floor": self.rows[rid][5]} for rid in ("square", "lane", "top")}
        ground = side_frames.flat_ground(rooms, 0, self.land, 0)
        px = (ground.west - 0.5) + (np.arange(ground.wide * fl.PER) + 0.5) / fl.PER
        py = (ground.north + 0.5) - (np.arange(ground.deep * fl.PER) + 0.5) / fl.PER
        column = ground.fine[:, int(np.abs(px).argmin())]
        climb = (py > 0.6) & (py < 5.4)
        self.assertTrue(np.allclose(column[climb], (py[climb] - 0.5) * 2.0, atol=0.01))

    def beside_the_tower(self, storey, under, south, north, lane=False):
        """The ground 3 units west of a room of `storey` on the slope, off its floor, from `south` to `north`; with `lane` a second room of the
        storey, on no lower room, runs on from its north end."""
        rects = {"tower": fl.lattice_rect(row(1.5, 2.5, storey=storey))}
        if lane:
            rects["lane"] = fl.lattice_rect(row(1.5, 3.5, storey=storey))
        ground = side_frames.flat_ground({rid: {"rect": rect, "floor": 0.0} for rid, rect in rects.items()}, 0, self.land, storey, under=under)
        px = (ground.west - 0.5) + (np.arange(ground.wide * fl.PER) + 0.5) / fl.PER
        py = (ground.north + 0.5) - (np.arange(ground.deep * fl.PER) + 0.5) / fl.PER
        read = ground.fine[(py > south) & (py < north), int(np.abs(px - (1.5 - 3.0 / CELL)).argmin())]
        self.assertGreater(len(read), 0)
        return read

    def lower_room(self):
        x0, y0, x1, y1 = fl.lattice_rect(row(1.5, 2.5))
        return [(x0, y0, x1, y1, -LEVEL_HEIGHT, -0.45)]

    def test_a_wall_over_a_lower_room_stands_level_to_its_corners_on_a_slope_a_storey_down(self):
        lower, corner = self.lower_room(), 1.5 / CELL
        self.assertTrue(np.allclose(self.beside_the_tower(3, lower, 2.5 - corner, 3.5 + corner), 0.0))
        self.assertTrue((self.beside_the_tower(3, [], 2.5 - corner, 3.5 + corner) < -LEVEL_HEIGHT).all())
        np.testing.assert_array_equal(self.beside_the_tower(1, lower, 2.5, 3.5), self.beside_the_tower(1, [], 2.5, 3.5))

    def test_a_lane_on_no_lower_room_keeps_the_slope_beside_a_wall_that_stands_level(self):
        lower = self.lower_room()
        np.testing.assert_array_equal(self.beside_the_tower(3, lower, 3.5, 4.5, lane=True), self.beside_the_tower(3, [], 3.5, 4.5, lane=True))
        self.assertTrue(np.allclose(self.beside_the_tower(3, lower, 2.5, 3.5, lane=True), 0.0))

    def test_a_stream_across_the_slope_leaves_a_walls_level_ground_and_lies_on_the_rest(self):
        lower, corner = self.lower_room(), 1.5 / CELL
        bank = mock.patch.object(self.land, "course_points", lambda west, north, shape: np.ones(shape, bool))
        with bank:
            self.assertTrue(np.allclose(self.beside_the_tower(3, lower, 2.5 - corner, 3.5 + corner), 0.0))
            self.assertTrue((self.beside_the_tower(3, [], 2.5, 3.5) < -LEVEL_HEIGHT).all())


class Streams(unittest.TestCase):
    FALL = 3.2

    def rooms(self):
        hill = self.hill()
        at = {"spring": (0, 4), "upper": (0, 3), "lower": (0, 2), "foot": (0, 1), "end": (0, 0)}
        rooms = {rid: [x - 0.5, y - 0.5, 1.0, 1.0, 0, float(hill.height(x, y)), 1.0, "----", "open", "WATER", "river", ""] for rid, (x, y) in at.items()}
        rooms.update({"%s%d" % (side, y): [x - 0.5, y - 0.5, 1.0, 1.0, 0, float(hill.height(x, y)), 1.0, "----", "open", "FIELD", "", ""]
                      for side, x in (("west", -1), ("east", 1)) for y in range(5)})
        return rooms

    def hill(self, tilt=0.0):
        high = lambda x: [[0.5, 0.0], [4.0, self.FALL + tilt * x]]  # noqa: E731
        named = ["spring", "upper", "lower", "foot", *("%s%d" % (side, y) for side in ("west", "east") for y in range(1, 5))]
        return hillside_spec.Hillside(statement(area=[-1.5, 0.5, 1.5, 4.5], lines=[{"x": x, "points": high(x)} for x in (-1.5, 1.5)], rooms=named, ramps={}, over=[]))

    def land(self, hill=None, toward="south", **names):
        facts = {rid: {"name": names.get(rid, "A Small Stream"), "text": "The stream flows %s." % toward} for rid in ("spring", "upper", "lower", "foot", "end")}
        return fl.make(self.rooms(), facts, hill=hill or self.hill())

    def surface(self, land):
        levels = np.full(256, np.nan)
        for body in land.bodies:
            levels[body["id"]] = body["level"]
        return levels[land.water]

    def level(self, land, rid):
        return next(body["level"] for body in land.bodies if rid in body["rooms"])

    def test_the_surface_and_the_bed_fall_with_the_slope(self):
        hill, land = self.hill(), self.land()
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        x, y = np.meshgrid(px - 0.5, py - 0.5)
        wet = (land.water > 0) & (y > 0.5) & (y < 4.5)
        under = (hill.height(x, y) - self.surface(land))[wet]
        self.assertGreater(float(under.min()), 0.0)
        self.assertLess(float(under.max()), 1.5)
        self.assertTrue((land.height[wet] < self.surface(land)[wet]).all())
        self.assertGreater(self.level(land, "spring") - self.level(land, "end"), self.FALL - 0.2)

    def test_the_water_is_never_higher_than_its_banks(self):
        for tilt in (0.0, 0.5, -0.5):
            self.assertLessEqual(self.over_its_banks(self.land(self.hill(tilt))), 1e-3, tilt)

    def over_its_banks(self, land):
        surface, dry, most = self.surface(land), land.water == 0, 0.0
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            beside = np.roll(surface, step, axis)
            shore = dry & np.isfinite(beside) & (land.kind != fl.ROCK)
            most = max(most, float((beside - land.height)[shore].max()))
        return most

    def course(self, high, wet, more=(), decks=(), box=(-2, 0, 4, 5)):
        west, south, east, north = box
        cells = {"field %d %d" % (x, y): (x, y) for x in range(west, east + 1) for y in range(south, north + 1)
                 if (x, y) not in wet and (x, y) not in [deck[:2] for deck in dict(decks).values()]}
        cells.update({"stream %d" % n: cell for n, cell in enumerate(wet)})
        xs, ys = np.arange(west - 0.5, east + 0.6, 0.5), np.arange(south - 0.5, north + 0.6, 0.5)
        hill = hillside_spec.Hillside(statement(area=[float(xs[0]), float(ys[0]), float(xs[-1]), float(ys[-1])], rooms=[*cells, *dict(decks)], ramps={}, over=[],
                                                lines=[{"x": float(x), "points": [[float(y), float(high(x, y))] for y in ys]} for x in xs]))
        rooms = {rid: [x - 0.5, y - 0.5, 1.0, 1.0, 0, float(hill.height(x, y)), 1.0, "----", "open", *(("WATER", "river") if rid.startswith("stream") else ("FIELD", "")), ""]
                 for rid, (x, y) in cells.items()}
        rooms.update({rid: [x - 0.5, y - 0.5, 1.0, 1.0, 0, floor, 1.0, "----", "open", "CITY", "", ""] for rid, (x, y, floor) in dict(decks).items()})
        rooms.update(more)
        facts = {rid: {"name": "A White Bridge" if rid in dict(decks) else "A Small Stream", "text": "" if rid in dict(decks) else "The stream flows south."} for rid in rooms if "field" not in rid}
        return fl.make(rooms, facts, hill=hill), rooms

    def test_water_stays_in_its_banks_round_a_bend_and_on_a_steep_slope(self):
        bend = [(0, 5), (0, 4), (0, 3), (1, 3), (2, 3), (2, 2), (2, 1), (2, 0)]
        for name, high, wet in (("bend", lambda x, y: 0.9 * y - 0.4 * x, bend), ("steep", lambda x, y: 2.8 * y, [(0, y) for y in range(5, -1, -1)])):
            self.assertLessEqual(self.over_its_banks(self.course(high, wet)[0]), 1e-3, name)

    def test_it_never_rises_under_a_bridge_however_high_its_deck(self):
        for floor in (0.0, 1.0, 3.0):
            land, _ = self.course(lambda x, y: max(0.0, y - 1.5), [(0, y) for y in (5, 4, 3, 2, 0)], decks={"bridge": (0, 1, floor)})
            surface = self.surface(land)
            px, _ = fl.point_axes(land.west, land.north, land.wide, land.deep)
            rows = [row[np.isfinite(row)] for row in surface[:, np.abs(px - 0.5) < 0.5]]
            highest = [float(row.max()) for row in rows if len(row)]
            self.assertEqual(highest, sorted(highest, reverse=True), floor)

    def test_it_runs_on_under_a_bridge_on_the_slope(self):
        for above in (0.0, 1.5):
            land, _ = self.course(lambda x, y: 0.9 * y, [(0, y) for y in (5, 4, 2, 1, 0)], decks={"bridge": (0, 3, 2.7 + above)})
            self.assertEqual(len({body["course"] for body in land.bodies}), 1)
            px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
            self.assertTrue((land.water[np.ix_(np.abs(py - 3.5) < 0.6, np.abs(px - 0.5) < 0.5)] > 0).any(axis=1).all(), above)

    def test_it_falls_over_the_edge_of_its_hill_into_a_river_below(self):
        below = {"river": [-4.5, -0.5, 1.0, 1.0, -1, 0.0, 1.0, "----", "open", "WATER", "river", "east"]}
        land, rooms = self.course(lambda x, y: 0.9 * (y - 2), [(0, y) for y in (5, 4, 3, 2)], more=below, box=(-2, 2, 2, 5))
        self.assertFalse({key: found for key, found in fl.water_faults(land, rooms).items() if found})

    def test_it_falls_in_small_steps_and_never_rises_downstream(self):
        land = self.land()
        surface = self.surface(land)
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        rows = [surface[j][np.isfinite(surface[j])] for j in np.nonzero((py > 0.0) & (py < 5.0))[0]]
        highest = [float(row.max()) for row in rows if len(row)]
        self.assertTrue(all(a >= b - 1e-6 for a, b in itertools.pairwise(highest)))
        for axis in (0, 1):
            steps = np.abs(np.diff(surface, axis=axis))
            self.assertLess(float(np.nanmax(steps)), 0.5)
        self.assertEqual(len({body["course"] for body in land.bodies}), 1)

    def test_every_room_of_the_stream_stands_in_its_own_water(self):
        for tilt in (0.0, 0.5, -0.5):
            for name in ("A Small Stream", "A Still Pool"):
                land = self.land(self.hill(tilt), lower=name)
                self.assertFalse({key: found for key, found in fl.water_faults(land, self.rooms()).items() if found}, (tilt, name))

    def test_it_runs_downhill_whatever_way_its_words_are_read(self):
        land = self.land(toward="north")
        levels = [self.level(land, rid) for rid in ("spring", "upper", "lower", "foot")]
        self.assertEqual(levels, sorted(levels, reverse=True))
        self.assertGreater(levels[0] - levels[-1], self.FALL / 2)

    def test_it_runs_on_under_a_bridge_at_the_foot(self):
        rooms = self.rooms()
        rooms["bridge"] = [*rooms.pop("end")[:9], "CITY", "", ""]
        rooms["end"] = [-0.5, -1.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "WATER", "river", ""]
        facts = {rid: {"name": "A Small Stream", "text": "The stream flows south."} for rid in ("spring", "upper", "lower", "foot", "end")}
        land = fl.make(rooms, {**facts, "bridge": {"name": "A White Bridge", "text": ""}}, hill=self.hill())
        self.assertEqual(len({body["course"] for body in land.bodies}), 1)
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        under = np.ix_(np.abs(py - 0.5) < 0.5, np.abs(px - 0.5) < 0.5)
        self.assertTrue((land.water[under] > 0).any(axis=1).all())

    def test_a_pool_on_the_slope_is_level(self):
        land = self.land(upper="A Still Pool")
        here, _px, _py = points(land, self.rooms()["upper"])
        levels = self.surface(land)[here]
        self.assertEqual(len(set(levels[np.isfinite(levels)].tolist())), 1)

    def test_a_stream_the_hillside_does_not_name_keeps_its_land(self):
        table = {"edges": [], "frames": {TOWN: {"rooms": {rid: [*room[:5], 0.0, *room[6:]] for rid, room in self.rooms().items()}}}}
        before = fl.make_all(copy.deepcopy(table))
        away = hillside_spec.Hillside(statement(area=[8.0, 0.5, 9.0, 4.5], rooms=["elsewhere"], ramps={}, over=[]))
        after = fl.make_all(table, hills={TOWN: away})
        self.assertEqual([body["level"] for body in before[TOWN].bodies], [body["level"] for body in after[TOWN].bodies])


class OtherTowns(unittest.TestCase):
    def test_a_town_without_a_hillside_keeps_every_byte(self):
        table = {"edges": [], "frames": {TOWN: {"rooms": rows()}, "space:other": {"rooms": rows()}}}
        before = fl.make_all(copy.deepcopy(table))
        after = fl.make_all(table, hills={TOWN: hillside_spec.Hillside(statement())})
        self.assertEqual(fl.encode({"space:other": before["space:other"]}), fl.encode({"space:other": after["space:other"]}))
        self.assertNotEqual(fl.encode({TOWN: before[TOWN]}), fl.encode({TOWN: after[TOWN]}))
        self.assertIsNone(after["space:other"].slope)

    @unittest.skipUnless(os.path.exists(EDGES), "no baked edges here")
    def test_bree_moria_and_every_other_frame_keep_every_byte(self):
        from bake.coarse_plan import plan_world
        table = plan_world.read_edges(EDGES)
        hills = hillside_spec.on_map(paths.map_path())
        before, after = fl.make_all(table), fl.make_all(table, hills=hills)
        changed = {fid for fid in before if fl.encode({fid: before[fid]}) != fl.encode({fid: after[fid]})}
        self.assertLessEqual(changed, set(hills))
        for named in UNTOUCHED:
            self.assertIn(named, table["frames"])
            self.assertNotIn(named, changed)


class Shipped(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(LAYER, encoding="utf-8") as handle:
            cls.layer = json.load(handle)
        cls.hills = hillside_spec.read()
        from tools.hand_exits_meet import map_rooms, space_members, spot
        rooms = map_rooms()
        members = space_members()
        standing = {key for hill in cls.hills.values() for key in [*hill["rooms"], *hill.get("ramps", {})]}
        cls.on_map = {room.key: spot(room, None, members) for room in rooms.values() if room.key in standing and "local" not in cls.layer["rooms"].get(room.key, {})}
        cls.climbs = set()
        for hill in cls.hills.values():
            ramps = hill.get("ramps", {})
            for room in rooms.values():
                if room.key not in ramps:
                    continue
                for target in dict(room.exits).get("down", ()):
                    other = rooms.get(target)
                    if other is None or other.key not in ramps or room.id not in dict(other.exits).get("up", ()):
                        continue
                    upper, lower = (cls.layer["rooms"][key]["local"] for key in (room.key, other.key))
                    x, y, z = upper["at"]
                    if upper["space"] != lower["space"] or lower["at"] != [x, y + 1, z - 1]:
                        continue
                    a, b = (cls.layer["rooms"][key].get("size", {}).get("cells", [1.0, 1.0]) for key in (room.key, other.key))
                    if against_side(upper["at"], a, "north", lower["at"], b):
                        cls.climbs.update((room.key, other.key))

    def limit(self, hill, key):
        return CLIMB_MOST if key in hill.ramps and key in self.climbs else GRADE_MOST

    def rects(self, hill, frame):
        found = {}
        for key in hill.rooms | set(hill.ramps):
            unmoved = self.on_map.get(key)
            if unmoved is not None and frame in unmoved.frames:
                cell = unmoved.moved
                found[key] = (cell.x - cell.w / 2.0, cell.y - cell.h / 2.0, cell.x + cell.w / 2.0, cell.y + cell.h / 2.0)
                continue
            line = self.layer["rooms"].get(key, {})
            at, size = line.get("local", {}), line.get("size", {}).get("cells", [1.0, 1.0])
            if at.get("space") != frame:
                self.assertIn(key, hill.ramps, "%s stands on the hillside of %s but not in that town" % (key, frame))
                continue
            found[key] = (at["at"][0] - size[0] / 2.0, at["at"][1] - size[1] / 2.0, at["at"][0] + size[0] / 2.0, at["at"][1] + size[1] / 2.0)
        return found

    def test_every_statement_is_whole(self):
        for space, stated in self.hills.items():
            self.assertEqual(hillside_spec.fault(stated), "", space)

    def test_floor_grades_respect_walk_and_climb_limits(self):
        for space, stated in self.hills.items():
            hill = hillside_spec.Hillside(stated)
            for key, (x0, y0, x1, y1) in self.rects(hill, space).items():
                middle = (x0 + x1) / 2.0, (y0 + y1) / 2.0
                along_y = np.linspace(y0, y1, 200)
                along_x = np.linspace(x0, x1, 200)
                for name, heights, length in (("north", hill.floor(key, middle[0], along_y), y1 - y0), ("east", hill.floor(key, along_x, middle[1]), x1 - x0)):
                    grade = float(np.abs(np.diff(np.broadcast_to(heights, 200))).max()) / (length * CELL / 199.0)
                    self.assertLessEqual(grade, self.limit(hill, key) + 1e-10, "%s %s rises %.3f to the %s" % (space, key, grade, name))

    def test_ramp_segments_respect_walk_and_climb_limits(self):
        for space, stated in self.hills.items():
            hill = hillside_spec.Hillside(stated)
            for key, ramp in stated.get("ramps", {}).items():
                profiles = [line["points"] for line in ramp] if hillside_spec.sheet(ramp) else [ramp]
                for low, high in itertools.chain.from_iterable(itertools.pairwise(points) for points in profiles):
                    grade = abs(high[1] - low[1]) / ((high[0] - low[0]) * CELL)
                    self.assertLessEqual(grade, self.limit(hill, key) + 1e-10, "%s %s rises %.3f" % (space, key, grade))

    def test_a_road_climbing_from_the_hillside_shares_an_edge_instead_of_stacking(self):
        from bake.shared import map_seed
        roads = {str(room.id): room for room in map_seed.read_cached(paths.map_path()).rooms if room.first("terrain") == "ROAD"}
        for space, stated in self.hills.items():
            hill = hillside_spec.Hillside(stated)
            for road in roads.values():
                if road.key not in hill.rooms:
                    continue
                here = self.layer["rooms"][road.key]
                for way in road.exits:
                    if way.dir not in ("up", "down"):
                        continue
                    for target in way.to:
                        if target not in roads:
                            continue
                        there = self.layer["rooms"].get(roads[target].key, {})
                        if there.get("local", {}).get("space") != space:
                            continue
                        a, b = (entry.get("size", {}).get("cells", [1.0, 1.0]) for entry in (here, there))
                        self.assertTrue(any(against_side(here["local"]["at"], a, side, there["local"]["at"], b)
                                            for side in SIDE_OUT), f"{road.id} {way.dir} {target} lacks a shared hillside edge")

    def test_rooms_of_the_slope_that_touch_meet_in_height(self):
        for space, stated in self.hills.items():
            hill = hillside_spec.Hillside(stated)
            rects = {key: rect for key, rect in self.rects(hill, space).items() if key in hill.rooms}
            for a, one in rects.items():
                for b, two in rects.items():
                    shared = max(one[0], two[0]), max(one[1], two[1]), min(one[2], two[2]), min(one[3], two[3])
                    if a >= b or shared[2] < shared[0] or shared[3] < shared[1] or shared[2] - shared[0] + shared[3] - shared[1] <= 0.01:
                        continue
                    at = (shared[0] + shared[2]) / 2.0, (shared[1] + shared[3]) / 2.0
                    self.assertLessEqual(abs(float(hill.floor(a, *at)) - float(hill.floor(b, *at))), MEETS, "%s %s %s" % (space, a, b))

    def test_level_ways_between_floors_of_the_slope_have_no_step(self):
        from tools.hand_exits_meet import map_rooms
        rooms = map_rooms()
        for space, stated in self.hills.items():
            hill = hillside_spec.Hillside(stated)
            rects = self.rects(hill, space)
            for room in rooms.values():
                for way, targets in dict(room.exits).items():
                    for target in targets if way in SIDE_OUT else ():
                        a, b = room.key, rooms[target].key if target in rooms else None
                        if a not in hill.ramps or b not in rects or a not in rects:
                            continue
                        one, two = rects[a], rects[b]
                        shared = max(one[0], two[0]), max(one[1], two[1]), min(one[2], two[2]), min(one[3], two[3])
                        if shared[2] < shared[0] or shared[3] < shared[1] or shared[2] - shared[0] + shared[3] - shared[1] <= 0.01:
                            continue
                        at = (shared[0] + shared[2]) / 2.0, (shared[1] + shared[3]) / 2.0
                        self.assertLessEqual(abs(float(hill.floor(a, *at)) - float(hill.floor(b, *at))), hillside_spec.FLOORS_MEET,
                                             "%s %s %s %s" % (space, room.id, way, target))

    def test_a_home_off_a_ledge_under_the_town_is_a_door_and_no_house(self):
        for key, space in self.layer["spaces"].items():
            for way, said in (space.get("portals") or {}).items():
                front = self.layer["rooms"].get(way.rsplit(" ", 1)[0], {}).get("local", {})
                if said.get("look") == "door" and front.get("space") == "space:rivendell-2" and front["at"][2] <= -3.0 and way.rsplit(" ", 1)[1] not in ("up", "down"):
                    self.assertIn("facing", said, "%s is entered from a room below the town's ground and states no door-only spot" % key)

    def test_a_legend_home_in_a_hillside_town_keeps_its_door_look(self):
        hillside_spaces = {sid for sid, sp in self.layer["spaces"].items() if sp.get("hillside")}
        for key, space in self.layer["spaces"].items():
            if space.get("family") != "legend":
                continue
            for way, said in (space.get("portals") or {}).items():
                front = self.layer["rooms"].get(way.rsplit(" ", 1)[0], {}).get("local", {})
                if front.get("space") in hillside_spaces:
                    self.assertIn(said.get("look"), ("door", "unseen"), "%s in %s dropped look=door" % (key, front.get("space")))
                    side = way.rsplit(" ", 1)[1]
                    if "at" in said and side in SIDE_OUT:
                        cells = self.layer["rooms"][way.rsplit(" ", 1)[0]].get("size", {}).get("cells", [1.0, 1.0])
                        self.assertTrue(against_side(front["at"], cells, side, said["at"], said.get("size", [1.0, 1.0])),
                                        "%s in %s states a portal spot off the %s side of its front room" % (key, front.get("space"), side))

    def test_a_stated_spot_off_its_rooms_side_is_told_from_one_against_it(self):
        room, cells = [0.0, 0.0, 0.0], [2.0, 1.0]
        for side, at in (("south", [0.5, -1.0]), ("north", [0.0, 1.0]), ("east", [1.5, 0.0]), ("west", [-1.5, 0.0])):
            self.assertTrue(against_side(room, cells, side, at, [1.0, 1.0]), side)
        for side, at in (("north", [0.0, 0.0]), ("north", [1.0, -1.0]), ("south", [3.0, -1.0]), ("east", [2.5, 0.0])):
            self.assertFalse(against_side(room, cells, side, at, [1.0, 1.0]), (side, at))


if __name__ == "__main__":
    unittest.main()
