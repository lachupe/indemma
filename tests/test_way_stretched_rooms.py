"""FIX.906: a way in a room of more than one cell stands against its wall as the game draws it.

The game stretches a room, and the walls with it, over its width and depth in cells (RoomFrame.dims), and turns a way's shape back to its
own scale about its spot (RoomFrame.scale): a spot `at` is `dims * at` in plan, the shape's units `scale * offset`. The rules measure the
way's back against the wall in the shape's units; a way up or down placed in a room of 2x1 or 1x2 cells must have its back on the wall's
inner face in plan, and the support it names must stand on that face.

    python3 -m unittest tests.test_way_stretched_rooms
"""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import plate_rim  # noqa: E402
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import plate_fit, way_columns, way_lean  # noqa: E402
from bake.ways import room_slots as rs  # noqa: E402
from bake.ways.way_records import RoomFrame  # noqa: E402

DEPTHS = [0.3, 0.45, 0.6, 0.2]
SHUT = [False, False, False, False]
FRAMES = (RoomFrame((0.0, 0.0), (2.0, 1.0), 1.0), RoomFrame((0.0, 0.0), (1.0, 2.0), 1.0), RoomFrame((0.0, 0.0), (2.0, 1.0), 0.7),
          RoomFrame((0.0, 0.0), (3.0, 2.0), 1.0))
KINDS = ("ladder", "stairs", "winding")
TOLERANCE = 0.03


def back_in_plan(direction, spot, frame):
    offset = ws.in_room(direction, dict(spot, at=[0.0, 0.0]), (0.0, 0.0, float(ws.size_of(spot)[1]) / 2.0))
    centre = frame.in_plan(spot["at"])
    return centre[0] + frame.shape(offset[0]), centre[1] - frame.shape(offset[2])


def landing(kind, frame):
    return frame.shape(rs.LANDING) if kind in rs.RUNS else 0.0


def wall_gap(point, side, depth, frame):
    normal = rs.NORMALS[side]
    wall = frame.dims[side % 2] * (ws.GRID_SIZE / 2.0 - depth)
    return wall - float(point[0] * normal[0] + point[1] * normal[1])


class BackOnTheWall(unittest.TestCase):
    def test_a_way_against_a_side_has_its_back_on_the_drawn_wall(self):
        for frame in FRAMES:
            for kind in KINDS:
                for direction in ("up", "down"):
                    for side in range(4):
                        spot = rs.place_against(kind, direction, side, rs.corner_of(direction, side), False, DEPTHS, frame)
                        if not spot:
                            continue
                        gap = wall_gap(back_in_plan(direction, spot, frame), side, DEPTHS[side], frame)
                        self.assertAlmostEqual(gap, landing(kind, frame), delta=TOLERANCE, msg=(frame.dims, frame.scale, kind, direction, side))

    def test_a_way_in_a_corner_has_its_back_on_the_drawn_wall(self):
        for frame in FRAMES:
            for direction in ("up", "down"):
                for back, beside in ((0, 1), (2, 1), (1, 0), (3, 2)):
                    spot = rs.place_in_corner("stairs", direction, back, beside, DEPTHS, frame)
                    gap = wall_gap(back_in_plan(direction, spot, frame), back, DEPTHS[back], frame)
                    self.assertAlmostEqual(gap, landing("stairs", frame), delta=TOLERANCE, msg=(frame.dims, frame.scale, direction, back, beside))

    def test_the_support_a_way_names_stands_on_the_drawn_wall(self):
        for frame in FRAMES:
            for direction in ("up", "down"):
                for side in range(4):
                    spot = dict(rs.place_against("ladder", direction, side, rs.corner_of(direction, side), False, DEPTHS, frame), way="ladder")
                    support = way_lean.side_support(spot, direction, side, "face", DEPTHS[side], frame)
                    plan = frame.in_plan(support["at"])
                    self.assertAlmostEqual(wall_gap(plan, side, DEPTHS[side], frame), 0.0, delta=TOLERANCE, msg=(frame.dims, direction, side))
                    self.assertTrue(way_lean.against(spot, direction, side, DEPTHS[side], frame), (frame.dims, direction, side))

    def test_a_placed_way_fits_inside_the_drawn_room(self):
        for frame in FRAMES:
            for kind in KINDS:
                for slot in rs.STEPS:
                    spot = dict(rs.place_in_slot(kind, "up", slot, DEPTHS, SHUT, frame), way=kind)
                    rect = ws.stairwell_rect("up", spot, frame=frame)
                    self.assertTrue(rs.fits(rect, DEPTHS, frame), (frame.dims, kind, slot))

    def test_a_one_cell_room_is_placed_as_before(self):
        for side in range(4):
            spot = rs.place_against("ladder", "up", side, rs.corner_of("up", side), False, DEPTHS)
            same = rs.place_against("ladder", "up", side, rs.corner_of("up", side), False, DEPTHS, RoomFrame((0.0, 0.0)))
            self.assertEqual(spot, same, side)


class Stack:
    rooms: ClassVar = {"low": 1, "high": 1}
    CELLS: ClassVar = {"low": (0, 0, 0), "high": (0, 0, 1)}
    DIMS: ClassVar = {"low": (1.0, 1.0), "high": (2.0, 2.0)}
    CENTRES: ClassVar = {"low": (0.0, 0.0), "high": (0.5, 0.5)}

    def frame_of(self, rid):
        return "w"

    def cell_of(self, rid):
        return self.CELLS[rid]

    def dims_of(self, rid):
        return self.DIMS[rid]

    def centre_of(self, rid):
        return self.CENTRES[rid]

    def relief_scale(self, rid):
        return 1.0

    def room_floor(self, rid):
        return 0.0


class ColumnUnder(unittest.TestCase):
    def test_a_support_carried_to_a_room_of_another_size_stays_the_same_plan_distance_behind_its_way(self):
        laid = Stack()
        theirs, mine = {"at": [2.0, 1.0]}, {"at": [1.0, 0.5]}
        carried = way_columns.support_under(laid, "high", "low", {"kind": "face", "at": [2.0, 1.65]}, theirs, mine)
        low, high = RoomFrame((0.0, 0.0), (1.0, 1.0)), RoomFrame((0.0, 0.0), (2.0, 2.0))
        behind = low.in_plan((2.0, 1.65))[1] - low.in_plan((2.0, 1.0))[1]
        self.assertAlmostEqual(high.in_plan(carried["at"])[1] - high.in_plan(mine["at"])[1], behind, delta=0.02)


class Floor:
    """A room of a layout with a round plate of `radius` about its centre and the frame `dims`, `scale`."""

    def __init__(self, dims, scale, radius=6.0):
        self.dims, self.scale = dims, scale
        self.entry = {"rim": [radius] * plate_rim.BEARINGS, "c": [0.0, 0.0], "middle": [0.0, 0.0]}

    def plate(self, rid):
        return self.entry

    def centre_of(self, rid):
        return (0.0, 0.0)

    def dims_of(self, rid):
        return self.dims

    def scale_of(self, rid):
        return self.scale


def opening_in_plan(placed, frame):
    cut = ws.rect_grow(ws.hole_rect(dict(placed, at=list(frame.to_shape(placed["at"])))), ws.opening_margin())
    return tuple(frame.shape(v) for v in (cut[0], -(cut[1] + cut[3]), cut[2], cut[3]))


def way(kind, at, facing=180.0):
    return {"at": list(at), "facing": facing, "way": kind, "size": list(ws.size(kind)), "placed_by": "default"}


class PlateInTheRoomsFrame(unittest.TestCase):
    ROOMS = ((2.0, 1.0, 1.0), (1.0, 2.0, 1.0), (2.0, 1.0, 0.7), (1.0, 1.0, 0.7), (0.5, 0.5, 0.7))
    SPOTS = ((0.0, 0.0), (3.0, 0.0), (0.0, 3.0), (-4.0, 2.0), (2.0, -5.0), (5.0, 5.0), (-6.0, -1.0))

    def test_a_hole_in_a_room_of_a_stretched_or_scaled_frame_has_its_opening_on_the_plate(self):
        checked = 0
        for dx, dy, scale in self.ROOMS:
            frame = RoomFrame((0.0, 0.0), (dx, dy), scale)
            layout = Floor((dx, dy), scale)
            plate = plate_rim.plate_from(layout.plate("1"), layout.centre_of("1"))
            for kind in ("trapdoor", "ladder", "stairs"):
                for at in self.SPOTS:
                    fitted = plate_fit.fit_on_plate(layout, "1", way(kind, at), ws.FINISHED)
                    if fitted["plate_fit"] == plate_fit.NOWHERE:
                        continue
                    checked += 1
                    self.assertTrue(plate_rim.opening_on(plate, opening_in_plan(fitted, frame)), (dx, dy, scale, kind, at, fitted["at"]))
        self.assertGreater(checked, 60)

    def test_a_hole_far_along_the_long_side_of_a_room_is_brought_in_and_one_near_the_middle_stays(self):
        for dims in ((2.0, 1.0), (1.0, 2.0)):
            layout = Floor(dims, 1.0)
            far = (4.0, 0.0) if dims[0] > 1.0 else (0.0, 4.0)
            self.assertEqual(plate_fit.fit_on_plate(layout, "1", way("trapdoor", far), ws.FINISHED)["plate_fit"], "moved", dims)
            self.assertEqual(plate_fit.fit_on_plate(layout, "1", way("trapdoor", (0.5, 0.5)), ws.FINISHED)["plate_fit"], "kept", dims)

    def test_the_floor_inside_the_walls_of_a_stretched_room_ends_at_their_inner_faces_in_plan(self):
        walls = [0.3, 0.45, 0.6, 0.2]
        for frame in FRAMES:
            floor = plate_fit.walled_floor(walls, plate_fit.about_centre(frame))
            for side, bearing in ((2, 0), (1, 8), (0, 16), (3, 24)):
                self.assertAlmostEqual(floor["r"][bearing], frame.dims[side % 2] * (ws.GRID_SIZE / 2.0 - walls[side]), delta=0.01, msg=(frame.dims, side))

    def test_a_hole_on_the_walled_floor_of_a_stretched_room_stands_inside_the_walls(self):
        walls = [0.3, 0.45, 0.6, 0.2]
        for dx, dy, scale in self.ROOMS:
            frame = RoomFrame((0.0, 0.0), (dx, dy), scale)
            layout = Floor((dx, dy), scale)
            floor = plate_fit.walled_floor(walls, plate_fit.about_centre(frame))
            for at in self.SPOTS:
                fitted = plate_fit.fit_on_plate(layout, "1", way("trapdoor", at), ws.FINISHED, walls)
                if fitted["plate_fit"] != plate_fit.NOWHERE:
                    self.assertTrue(plate_rim.opening_on(floor, opening_in_plan(fitted, frame)), (dx, dy, scale, at, fitted["at"]))

    def test_the_outline_in_a_room_of_one_cell_is_the_shapes_own_rectangle(self):
        for at in self.SPOTS:
            placed = way("trapdoor", at)
            cut = ws.rect_grow(ws.hole_rect(dict(placed, at=[float(at[0]), float(at[1])])), ws.opening_margin())
            want = (cut[0], -(cut[1] + cut[3]), cut[2], cut[3])
            self.assertEqual(plate_fit.opening_outline(placed, tuple(ws.F(v) for v in at), RoomFrame((0.0, 0.0))), want)


if __name__ == "__main__":
    unittest.main()
