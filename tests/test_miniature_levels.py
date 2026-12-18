"""FIX.366: the bake owns the floor of a miniature (bake/inputs/miniature_levels.py), on synthetic inputs.

- Every room of a "room" or "cells" space, built or held, is at the space's level + its lift + its space's relief (the front room's plane at
  its spot, FIX.914); the rooms of a space nested in it (named by the outermost space, with their own lifts) too.
- A "room" space's level is the baked floor of its front room, which may itself be a room of another space (solved first).
- The planes set flat at the floors put the land under every room at its floor (planes hold the land: a plane with no tilt at floor f).
- Two spaces never share a level: each takes its own front room's floor.
- A land room keeps its own floor; its space is only given its level.

    python3 -m unittest tests.test_miniature_levels
"""
import os
import sys
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from bake.inputs.miniature_levels import miniature_levels  # noqa: E402


def levels(rooms, spaces):
    return {"rooms": {r: {"space": s, "lift": o} for r, (s, o) in rooms.items()}, "spaces": spaces}


def planes_of(**floors):
    return {k[1:]: (f, 0.0, 0.0) for k, f in floors.items()}


class MiniatureLevels(unittest.TestCase):
    def test_room_space_stands_every_room_on_its_front_rooms_floor(self):
        # Small Street: four built rooms at one terrace floor, three held at the land's; the front room's floor says the level.
        planes = planes_of(r1=1.66, r2=1.40, r3=1.40, r4=1.30, r5=1.30, r6=1.40, r7=9.0)
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.0), "4": ("s", 0.0), "5": ("s", 0.1), "6": ("s", 0.0)}, {"s": {"by": "room", "front": "1"}})
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertEqual(space_levels, {"s": 1.66})
        self.assertEqual(floors, {"2": 1.66, "3": 1.66, "4": 1.66, "5": 1.76, "6": 1.66})

    def test_a_stepped_terrace_keeps_its_steps(self):
        # ADR 0180: a village on a slope (surface_plates.terrace_steps()): each room its step over the space's level, the level read without them
        planes = planes_of(r1=5.0, r2=7.0, r3=6.0, r4=5.0)
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.0), "4": ("s", 0.0)}, {"s": {"by": "cells"}})
        floors, space_levels, stands = miniature_levels(spec, planes, steps={"2": 2.0, "3": 1.0})
        self.assertEqual(space_levels["s"], 5.0)
        self.assertEqual(floors, {"2": 7.0, "3": 6.0, "4": 5.0})
        self.assertEqual(stands, floors)

    def test_on_the_ground_is_read_from_the_lift_not_the_relief(self):
        # FIX.366 (Entering a Damp Chamber, 101674-101676): the space stands 0.281 up inside its front room (its relief, the land's own), the
        # lift is 0; the game holds these rooms on the land (GroundHeight.lifted_off_land() reads the lift), so the bake lays the land at
        # their floor -- read with the relief, they counted as lifted, kept their plane 0.52 under the level and stood 0.8 over the land.
        # FIX.914: the relief is this bake's front room plane at the space's spot (relief_at, 4.496 units north of its middle).
        planes = planes_of(r2=9.38, r3=9.38, r4=9.38)
        planes["1"] = (9.9055, 0.0, 0.0625)
        spec = {"rooms": {"2": {"space": "s", "lift": 0.0}, "3": {"space": "s", "lift": 0.0}, "4": {"space": "s", "lift": 1.007}},
                "spaces": {"s": {"by": "room", "front": "1", "relief_at": (0.0, 4.496)}}}
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertEqual(space_levels["s"], 9.9055)
        self.assertEqual(floors, {"2": 10.1865, "3": 10.1865}, "on the ground: the land is laid at level + relief")
        self.assertEqual(stands["2"], floors["2"], "and the room stands where the land is")
        self.assertNotIn("4", floors, "a room lifted by its lift keeps its plane under it")
        self.assertAlmostEqual(stands["4"], 9.9055 + 0.281 + 1.007, places=4)

    def test_the_relief_is_read_off_this_bakes_land_alone(self):
        # FIX.914: the relief follows the plane the bake solved for the front room, never a number found.json carried from the last bake
        # (an old answer's `offset` is not read): two lands give two reliefs, one answer.
        spec = {"rooms": {"2": {"space": "s", "lift": 0.0, "offset": 3.0}}, "spaces": {"s": {"by": "room", "front": "1", "relief_at": (8.0, -2.0)}}}
        for gx, gy, want in ((0.0, 0.0, 5.0), (0.1, 0.0, 5.8), (0.05, 0.2, 5.0)):
            floors, _, _ = miniature_levels(spec, {"1": (5.0, gx, gy), "2": (5.0, 0.0, 0.0)})
            self.assertAlmostEqual(floors["2"], want, places=4)
        floors, _, _ = miniature_levels({"rooms": spec["rooms"], "spaces": {"s": {"by": "room", "front": "1"}}}, {"1": (5.0, 0.3, 0.3), "2": (5.0, 0.0, 0.0)})
        self.assertEqual(floors["2"], 5.0, "no spot (not on its ground inside its front room): no relief")

    def test_built_and_held_rooms_of_one_level_get_the_same_floor(self):
        planes = planes_of(r1=5.0, r2=5.5, r3=4.2)       # r2 built (held at a terrace), r3 held (the land's)
        floors, _, _ = miniature_levels(levels({"2": ("s", 0.0), "3": ("s", 0.0)}, {"s": {"by": "room", "front": "1"}}), planes)
        self.assertEqual(floors["2"], floors["3"])

    def test_every_room_is_ground_plus_offset(self):
        planes = planes_of(r1=61.875, r2=62.2, r3=62.0, r4=66.5)
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.0), "4": ("s", 4.6)}, {"s": {"by": "room", "front": "1"}})
        floors, space_levels, stands = miniature_levels(spec, planes)
        for room, offset in (("2", 0.0), ("3", 0.0), ("4", 4.6)):
            self.assertAlmostEqual(stands[room], space_levels["s"] + offset, places=3)
        self.assertEqual(set(floors), {"2", "3"})

    def test_a_stand_under_the_rooms_own_land_is_not_written(self):
        # a lifted room (offset beyond LIFT_OFF_LAND) whose level + offset is below its plane keeps the plane (main's floor); one above keeps its stand
        planes = planes_of(r1=10.0, r2=11.0, r3=4.0, r4=9.0, r5=10.0)
        spec = levels({"2": ("s", 0.35), "3": ("s", -1.39), "4": ("s", -2.0), "5": ("s", 2.0)}, {"s": {"by": "room", "front": "1"}})
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertEqual(space_levels["s"], 10.0)
        self.assertNotIn("2", stands)           # 10.35 against a plane of 11.0: sunk 0.65, keeps the plane
        self.assertEqual(stands["3"], 8.61)     # above its plane of 4.0: kept
        self.assertNotIn("4", stands)           # 8.0 against 9.0: sunk a storey
        self.assertEqual(stands["5"], 12.0)     # a loft above its plane keeps its stand
        self.assertEqual(floors, {})            # none is on its ground

    def test_a_room_dug_under_its_entrance_stands_under_its_land(self):
        # FIX.716: a room on a storey under its miniature's entrance (`storey` -1: a cellar its hut's way down leads to) is dug under the land:
        # its stand is written though it is below its plane, so the way down climbs; the same offset on the entrance's storey keeps the plane
        planes = planes_of(r1=7.5, r2=7.5, r3=7.5)
        spec = levels({"2": ("s", -1.913), "3": ("s", -1.913)}, {"s": {"by": "room", "front": "1"}})
        spec["rooms"]["2"]["storey"] = -1
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertEqual(stands["2"], 5.587)    # the cellar, under its hut's floor
        self.assertNotIn("3", stands)           # sunk on its own storey: keeps the plane (FIX.366)
        self.assertEqual(floors, {})            # the land over the cellar stays: it is no room on its ground

    def test_land_under_every_room_equals_its_floor(self):
        # the caller sets each room's plane flat at its floor: the plane's value at the room is the floor, with no tilt
        planes = planes_of(r1=3.0, r2=3.7, r3=2.1)
        floors, _, _ = miniature_levels(levels({"2": ("s", 0.0), "3": ("s", 0.0)}, {"s": {"by": "room", "front": "1"}}), planes)
        flat = {**planes, **{r: (f, 0.0, 0.0) for r, f in floors.items()}}
        self.assertEqual({flat[r] for r in floors}, {(3.0, 0.0, 0.0)})

    def test_cells_space_takes_the_median_of_the_land_under_its_rooms(self):
        planes = planes_of(r2=10.0, r3=10.4, r4=20.0)     # r4 a loft a storey over its ground
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.0), "4": ("s", 9.8)}, {"s": {"by": "cells", "front": "1"}})
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertAlmostEqual(space_levels["s"], 10.2, places=3)
        self.assertAlmostEqual(stands["4"], 20.0, places=3)
        self.assertNotIn("4", floors)

    def test_front_room_of_another_space_is_solved_first(self):
        planes = planes_of(r1=7.0, r2=7.3, r3=7.5)
        spec = levels({"2": ("a", 0.0), "3": ("b", 0.0)}, {"a": {"by": "room", "front": "1"}, "b": {"by": "room", "front": "2"}})
        floors, space_levels, stands = miniature_levels(spec, planes)
        self.assertEqual(space_levels, {"a": 7.0, "b": 7.0})
        self.assertEqual(floors, {"2": 7.0, "3": 7.0})

    def test_two_spaces_never_share_a_level(self):
        planes = planes_of(r1=1.0, r2=1.2, r3=4.0, r4=4.3)
        spec = levels({"2": ("a", 0.0), "4": ("b", 0.0)}, {"a": {"by": "room", "front": "1"}, "b": {"by": "room", "front": "3"}})
        _, space_levels, _ = miniature_levels(spec, planes)
        self.assertEqual(space_levels, {"a": 1.0, "b": 4.0})

    def test_a_land_room_keeps_its_floor(self):
        planes = planes_of(r2=5.3, r3=5.3)
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.5)}, {"s": {"by": "cells", "front": ""}})
        floors, space_levels, stands = miniature_levels(spec, planes, land_rooms={"2", "3"})
        self.assertEqual(floors, {})
        self.assertIn("s", space_levels)

    def test_cells_space_with_land_rooms_takes_their_level_for_all_its_rooms(self):
        # Hobbiton Square: land rooms at 2.25, built plate rooms solved at the terrace 1.4: the whole ground is 2.25
        planes = planes_of(r2=2.25, r3=2.26, r4=1.4, r5=1.4, r6=1.4)
        spec = levels({r: ("s", 0.0) for r in "23456"}, {"s": {"by": "cells", "front": ""}})
        floors, space_levels, stands = miniature_levels(spec, planes, land_rooms={"2", "3"})
        self.assertAlmostEqual(space_levels["s"], 2.255, places=3)
        self.assertEqual(set(floors), {"4", "5", "6"})
        self.assertTrue(all(abs(f - 2.255) < 1e-6 for f in floors.values()))

    def test_rooms_on_one_rectangle_have_one_land_floor(self):
        # FIX.764: a tower lifted off its ground on the same rectangle as a room on its ground (101676 over 101674) keeps where it stands,
        # but the land under the rectangle is one: its floor is its partner's, not its own plane (the field stamps one floor there)
        planes = planes_of(r1=10.0, r2=10.1, r3=9.4, r4=9.0, r5=9.0, r6=12.0)
        spec = levels({"2": ("s", 0.0), "3": ("s", 0.8), "4": ("s", 0.0), "5": ("s", 0.6), "6": ("s", 0.5)}, {"s": {"by": "room", "front": "1"}})
        rects = {"2": [5, 5, 2, 2], "3": [5, 5, 2, 2], "4": [8, 5, 2, 2], "5": [8, 5, 2, 2], "6": [8, 5, 2, 2]}
        floors, space_levels, stands = miniature_levels(spec, planes, rects=rects)
        self.assertEqual(floors["3"], floors["2"])          # the lifted tower on its partner's land
        self.assertEqual(stands["3"], 10.8)                 # standing where its offset puts it
        self.assertEqual(floors["5"], floors["4"])
        self.assertEqual(floors["6"], floors["4"])          # a stand under its plane (not written): it stands on its plane still
        self.assertEqual(stands["6"], 12.0)
        for rect in ({tuple(r) for r in rects.values()}):
            self.assertEqual(len({floors[m] for m, r in rects.items() if tuple(r) == rect}), 1)
        alone, _, _ = miniature_levels(spec, planes)       # without rectangles no room is moved off its plane
        self.assertNotIn("3", alone)

    def test_a_lifted_room_on_a_land_rooms_rectangle_takes_its_floor(self):
        planes = planes_of(r2=5.3, r3=4.8)
        spec = levels({"2": ("s", 0.0), "3": ("s", 1.0)}, {"s": {"by": "cells", "front": ""}})
        floors, _, stands = miniature_levels(spec, planes, land_rooms={"2"}, rects={"2": [1, 1, 1, 1], "3": [1, 1, 1, 1]})
        self.assertEqual(floors, {"3": 5.3})
        self.assertEqual(stands["3"], 6.3)

    def test_a_space_with_no_room_in_the_planes_has_no_level(self):
        floors, space_levels, stands = miniature_levels(levels({"2": ("s", 0.0)}, {"s": {"by": "room", "front": "1"}}), {})
        self.assertEqual((floors, space_levels), ({}, {}))


class LandSlopesDownToALevelledSpace(unittest.TestCase):
    """The plane solve runs a second time with the space's on-ground rooms held at their level, so the free land outside slopes down to it."""
    LEVEL, N = 7.0, 40

    def solve(self, level_the_space):
        from bake.inputs import miniature_levels as ml
        from bake.surface import surface_bake as sb
        from bake.planes import room_planes as rp

        def room(x):
            return {"id": str(x), "x": x, "y": 3, "terrain": "FIELD", "f": 10.0, "name": "A Field", "sides": "FFFF",
                    "exits": [("east", [str(x + 1)], []), ("west", [str(x - 1)], [])]}
        box = {"west": 0, "east": self.N + 4, "south": 0, "north": 7}
        inputs = sb.synthetic(box, [room(x) for x in range(2, 2 + self.N)], land=10.0)
        mid = [str(x) for x in range(2 + self.N // 2 - 1, 2 + self.N // 2 + 2)]
        floors = {r: self.LEVEL for r in mid} if level_the_space else {}
        fake = lambda levels, planes, land=(), steps=None, rects=None, sources=None: (floors, {"s": self.LEVEL}, dict(floors))      # noqa: E731
        with mock.patch.object(ml, "miniature_levels", fake):
            return rp.solve(inputs, {}, set(), {}, say=lambda m: None), mid

    def test_no_step_at_the_edge_beyond_the_join_slope_and_far_rooms_unchanged(self):
        before, _ = self.solve(False)
        after, mid = self.solve(True)
        first, last = int(mid[0]), int(mid[-1])

        def edge(a, b):                                     # the planes' difference on the side the two rooms share (half a cell = 8 plane units)
            west, east = sorted((a, b))
            (fw, gxw, _), (fe, gxe, _) = after[str(west)], after[str(east)]
            return abs((fw + gxw * 8.0) - (fe - gxe * 8.0))
        drop = 10.0 - self.LEVEL
        for outside, inside in ((first - 1, first), (last + 1, last)):
            self.assertLess(edge(outside, inside), drop / 2, "the land beside the space still steps %.2f" % edge(outside, inside))
        for r in mid:
            self.assertEqual(after[r], (self.LEVEL, 0.0, 0.0))        # held rooms stay exactly at their level
        for r in before:
            if abs(int(r) - first) > 8 and abs(int(r) - last) > 8:
                self.assertAlmostEqual(after[r][0], before[r][0], places=2, msg="room %s far from the space moved" % r)


class AHandStatementBeatsTheLevelPin(unittest.TestCase):
    """FIX.976 round 5 (HS.56): a hand `above` naming a room laid at a miniature's level is kept by the plane solve: the front room the level
    is read from is solved under the statement's gap and the level follows it, so the room keeps the gap after the level re-solve."""
    GAP, N = 3.0, 12

    def solve(self, statements):
        from bake.surface import surface_bake as sb
        from bake.planes import room_planes as rp

        def room(x):
            return {"id": str(x), "x": x, "y": 3, "terrain": "FIELD", "f": 10.0, "name": "A Field", "sides": "FFFF",
                    "exits": [("east", [str(x + 1)], []), ("west", [str(x - 1)], [])]}
        box = {"west": 0, "east": self.N + 4, "south": 0, "north": 7}
        inputs = sb.synthetic(box, [room(x) for x in range(2, 2 + self.N)], land=10.0)
        inputs["levels"] = levels({"7": ("s", 0.0)}, {"s": {"by": "room", "front": "6"}})
        result = {}
        planes = rp.solve(inputs, {}, {"9"}, {}, say=lambda m: None, result=result, statements=statements)
        return planes, result

    def test_the_miniatures_room_keeps_the_statements_gap(self):
        above = [{"id": "HS.1", "kind": "above", "rooms": ["9", "7"], "by_at_least": self.GAP, "storey": False}]
        planes, result = self.solve(above)
        self.assertGreaterEqual(planes["9"][0] - planes["7"][0], self.GAP - 0.06)
        self.assertEqual(planes["7"][0], result["levels"]["7"][0])
        self.assertAlmostEqual(planes["7"][0], planes["6"][0], places=2)

    def test_without_a_statement_the_level_is_the_fronts_floor(self):
        planes, result = self.solve([])
        self.assertLess(planes["9"][0] - planes["7"][0], self.GAP)
        self.assertAlmostEqual(planes["7"][0], planes["6"][0], places=2)


if __name__ == "__main__":
    unittest.main()
