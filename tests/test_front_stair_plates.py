"""A front stair (FrontStairs, front_stairs.json) never moves: the planes stage makes its room's plate where it stands
(bake/planes/planes_region.py core_holding_stairs()), by the game's footing check of a way's opening (RoomGround.opening_on():
surface_plates.box_on_plate()). Rules on made-up cores and stairs, not the map's numbers."""
from __future__ import annotations

import gzip
import json
import os
import tempfile
import unittest

os.environ.setdefault("PYTHONHASHSEED", "0")

from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes import planes_region as R  # noqa: E402
from bake.surface import surface_plates as S  # noqa: E402
from bake.shared import surface_math  # noqa: E402
from bake.ways import way_records as W  # noqa: E402

MARGIN = 0.5
CORE = (17, 21, 17, 21)
CI = CJ = 18.5
HOLE = (-1.3, -1.3, 1.3, 1.3)


def flat(points):
    return 0.0


def at(x, y, box=HOLE):
    return (x + box[0], y + box[1], x + box[2], y + box[3])


def end(direction, x, y, **flags):
    return dict({"at": [x, y], "facing": 0.0, "size": [2.0, 2.0], "way": "hole", "footprint_off": [-1.0, -1.0, 1.0, 1.0],
                 "opening_off": list(HOLE), "arrow_off": [0.0, 1.0], "keep_spot": True}, **flags)


class Footing(unittest.TestCase):
    def test_a_box_on_the_plate_and_one_off_it(self):
        rim = [4.0] * S.RIM_BEARINGS
        self.assertTrue(S.box_on_plate(rim, (0.0, 0.0), at(0.0, 0.0), MARGIN))
        self.assertFalse(S.box_on_plate(rim, (0.0, 0.0), at(2.5, 0.0), MARGIN))
        self.assertTrue(S.box_on_plate(rim, (2.5, 0.0), at(2.5, 0.0), MARGIN))

    def test_the_rim_is_read_as_the_client_eases_it(self):
        rim = [float(k % 2) for k in range(S.RIM_BEARINGS)]
        step = 2.0 * 3.141592653589793 / S.RIM_BEARINGS
        self.assertAlmostEqual(float(surface_math.rim_radius(rim, step * 0.5)), 0.5)
        self.assertAlmostEqual(float(surface_math.rim_radius(rim, step)), 1.0)


class LevelByHand(unittest.TestCase):
    ENTRY = {"core": [12, 14, 12, 14], "inset": [1, 2, 2, 2]}

    def test_the_whole_block_is_level_but_one_point_a_side(self):
        self.assertEqual(R.level_core(self.ENTRY), (11, 15, 12, 15))

    def test_a_smaller_inset_is_never_widened(self):
        self.assertEqual(R.level_core({"core": [10, 14, 12, 14], "inset": [0, 2, 2, 0]}), (10, 15, 12, 15))

    def test_a_whole_cell_is_level_five_units_from_its_middle_on_every_side(self):
        c0, c1, c2, c3 = R.level_core({"core": [10, 14, 10, 14], "inset": [2, 2, 2, 2]})
        middle = (8 + 16 - 1) / 2.0
        for edge in (middle - c0, c1 - 1 - middle, middle - c2, c3 - 1 - middle):
            self.assertGreaterEqual(edge * pf.UNIT, 5.0)


class PlateAtTheStair(unittest.TestCase):
    def test_a_stair_on_the_plate_leaves_the_core(self):
        self.assertEqual(R.core_holding_stairs(CORE, CI, CJ, [at(0.0, 0.0)], MARGIN, flat), CORE)

    def test_a_stair_in_the_corner_takes_the_plate_there(self):
        stairs = [at(6.7, 6.7)]
        self.assertFalse(R.core_holds(CORE, CI, CJ, stairs, MARGIN))
        made = R.core_holding_stairs(CORE, CI, CJ, stairs, MARGIN, flat)
        self.assertTrue(R.core_holds(made, CI, CJ, stairs, MARGIN))
        centre, _rim = R.core_plate(made, CI, CJ)
        self.assertGreater(centre[0], 0.0)
        self.assertGreater(centre[1], 0.0)

    def test_the_nearest_placement_of_its_own_size_first(self):
        made = R.core_holding_stairs(CORE, CI, CJ, [at(4.0, 0.0)], MARGIN, flat)
        self.assertEqual((made[1] - made[0], made[3] - made[2]), (CORE[1] - CORE[0], CORE[3] - CORE[2]))
        self.assertEqual((made[2], made[3]), (CORE[2], CORE[3]))
        for shift in range(1, made[0] - CORE[0]):
            nearer = (CORE[0] + shift, CORE[1] + shift, CORE[2], CORE[3])
            self.assertFalse(R.core_holds(nearer, CI, CJ, [at(4.0, 0.0)], MARGIN))

    def test_a_small_core_grows_to_hold_two_stairs(self):
        small = (18, 20, 18, 20)
        stairs = [at(-3.0, 0.0), at(3.0, 0.0)]
        made = R.core_holding_stairs(small, CI, CJ, stairs, MARGIN, flat)
        self.assertGreater(made[1] - made[0], small[1] - small[0])
        self.assertTrue(R.core_holds(made, CI, CJ, stairs, MARGIN))

    def test_none_where_no_core_holds_them(self):
        far = [at(-20.0, 0.0), at(20.0, 0.0)]
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, far, MARGIN, flat))

    def test_the_plate_of_a_core_is_the_moved_plates(self):
        centre, rim = R.core_plate(CORE, CI, CJ)
        self.assertEqual(centre, (0.0, 0.0))
        self.assertEqual(rim, pf.core_rim(*CORE))


class Bounds(unittest.TestCase):
    """A stair's core moves and grows within core_may_become()'s bounds, the same as a way down's (core_holding_opening())."""

    CORNER = [at(6.7, 6.7)]

    def test_the_block_is_widened_to_the_core_that_reaches_the_stair(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE)
        self.assertTrue(R.core_holds(made, CI, CJ, self.CORNER, MARGIN))

    def test_it_never_takes_another_rooms_core(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat)
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, others=[made]))

    def test_it_never_moves_past_a_side_with_a_face(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat)
        self.assertGreater(made[1], CORE[1])
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, faces=frozenset("e")))

    def test_it_never_cuts_or_fills_more_than_a_step(self):
        def steep(points):
            return pf.STEP_MAX + 0.1 if any(i >= CORE[1] for i, _j in points) else 0.0
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, steep))

    def test_the_opening_and_the_stairs_ask_one_rule(self):
        self.assertIsNone(R.core_may_become(CORE, (16, 21, 17, 21), [(16, j) for j in range(17, 21)], flat, faces=frozenset("w")))
        self.assertEqual(R.core_may_become(CORE, (16, 21, 17, 21), [(16, j) for j in range(17, 21)], flat), 0.0)


class NotAtAFace(unittest.TestCase):
    """A front stair that is not at a face keeps its spot as well: its room's core reaches it, never onto another core, across a face
    side or over a step of land (FIX.1675, the user's decision of 2026-12-25)."""

    CORNER = (at(6.7, 6.7),)

    def test_a_corner_stair_is_held_by_the_reaching_core(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE)
        self.assertIsNotNone(made)
        self.assertTrue(R.core_holds(made, CI, CJ, self.CORNER, MARGIN))

    def test_one_beside_another_core_stays_unheld(self):
        other = (CORE[1] + 1, CORE[1] + 3, CORE[2], CORE[3] + 4)
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE, others=[other]))

    def test_one_across_a_face_stays_unheld(self):
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE, faces=frozenset("e")))

    def test_one_with_too_much_land_stays_unheld(self):
        def steep(points):
            return pf.STEP_MAX + 0.1 if any(i >= CORE[1] for i, _j in points) else 0.0
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, steep, within=CORE))

    def test_a_stair_at_a_face_still_ignores_the_land_on_its_side(self):
        west = [at(-6.0, 0.0)]

        def steep(points):
            return pf.STEP_MAX + 0.1 if any(i < CORE[0] for i, _j in points) else 0.0
        made = R.core_holding_stairs(CORE, CI, CJ, west, MARGIN, steep, within=CORE, faces=frozenset("w"), at_face=west)
        self.assertTrue(R.core_holds(made, CI, CJ, west, MARGIN))

    def test_another_stair_in_a_room_with_a_stair_at_a_face_asks_the_land_it_adds(self):
        west = [at(-6.0, 0.0)]
        both = west + [at(-8.0, 0.0)]
        own = R.reach_box(CORE, west, CI, CJ, MARGIN)

        def steep(points):
            return pf.STEP_MAX + 0.1 if any(i < own[0] for i, _j in points) else 0.0
        faces = frozenset("w")
        self.assertIsNotNone(R.core_reaching(CORE, CI, CJ, west, MARGIN, at_face=west, faces=faces, level=steep))
        self.assertIsNone(R.core_reaching(CORE, CI, CJ, both, MARGIN, at_face=west, faces=faces, level=steep))
        self.assertIsNotNone(R.core_reaching(CORE, CI, CJ, both, MARGIN, at_face=west, faces=faces, level=flat))

    def test_a_gems_held_bed_is_ground_no_core_reaches_onto(self):
        def gem(place):
            return {"id": "gem.x", "laid": True, "rooms": {"1": place}, "half": [3.5, 3.5], "level": 0.0, "centre": [2.4375, -1.9375], "turn": 0}
        cells = {"west": 0, "north": 0}
        self.assertEqual(R.held_bed_boxes([gem("on")], cells), [])
        bed = R.held_bed_boxes([gem("away")], cells)
        self.assertEqual(len(bed), 1)
        self.assertLess(bed[0][0], CORE[1] + 3)
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE, others=bed))
        self.assertIsNotNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE))


    def test_a_water_rooms_block_is_ground_no_core_reaches_onto(self):
        info = {"river": {"core": [22, 26, 17, 21], "inset": [0, 2, 0, 0]}, "dry": {"core": [40, 44, 17, 21], "inset": [0, 0, 0, 0]}}
        klass = {"river": "water", "dry": "natural", "plain": "natural"}
        core_box = {"river": (22, 26, 17, 21), "dry": (40, 44, 17, 21), "plain": CORE}
        water = R.water_blocks(core_box, klass, info)
        self.assertEqual(water, [(22, 28, 17, 21)])
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE, others=water))
        self.assertIsNotNone(R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE))


class AtAFace(unittest.TestCase):
    """A stair at a face keeps its spot (ADR 0287): its room's core reaches it on its side (core_reaching()), and the face and land bounds
    count from there; no room's core stops short of such a stair at its face (FIX.977)."""

    WEST = [at(-6.0, 0.0)]
    CORNER = [at(-6.0, 6.0)]

    def steep_west(self, points):
        return pf.STEP_MAX + 0.1 if any(i < CORE[0] for i, _j in points) else 0.0

    def reaches(self, made, stairs):
        west = (made[0] - CI) * pf.UNIT
        return R.core_holds(made, CI, CJ, stairs, MARGIN) and west <= min(s[0] for s in stairs) - MARGIN

    def test_a_stair_away_from_a_face_keeps_the_bounds(self):
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.WEST, MARGIN, self.steep_west, within=CORE, faces=frozenset("w")))

    def test_the_core_reaches_a_stair_past_its_face_side(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.WEST, MARGIN, self.steep_west, within=CORE, faces=frozenset("w"),
                                     at_face=self.WEST)
        self.assertTrue(self.reaches(made, self.WEST))

    def test_its_other_sides_keep_their_bounds(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.WEST, MARGIN, flat, within=CORE, faces=frozenset("wens"), at_face=self.WEST)
        self.assertEqual(made[1:], CORE[1:])

    def test_a_stair_at_a_corner_is_held_where_the_rim_eases(self):
        made = R.core_holding_stairs(CORE, CI, CJ, self.CORNER, MARGIN, flat, within=CORE, faces=frozenset("wn"), at_face=self.CORNER)
        self.assertTrue(self.reaches(made, self.CORNER))
        self.assertEqual((made[1], made[3]), (CORE[1], CORE[3]))

    def test_it_never_reaches_onto_another_rooms_core(self):
        under = int(CI + self.WEST[0][0] / pf.UNIT)
        other = (under, under + 1, CORE[2], CORE[3])
        self.assertIsNone(R.core_reaching(CORE, CI, CJ, self.WEST, MARGIN, others=[other]))
        self.assertIsNone(R.core_holding_stairs(CORE, CI, CJ, self.WEST, MARGIN, flat, at_face=self.WEST, others=[other]))

    def test_a_stair_on_the_core_leaves_it(self):
        self.assertEqual(R.core_reaching(CORE, CI, CJ, [at(0.0, 0.0)], MARGIN), CORE)


class InOrder(unittest.TestCase):
    """cores_at_stairs(): every core that holds its stairs, moved or not, is a stair core, a stair no core holds is named, a core moved first is
    where it moved."""

    def place(self, i, before, stairs, others):
        return R.core_holding_stairs(before, CI, CJ, stairs, MARGIN, flat, others=others)

    def test_every_holding_core_counts_and_an_unheld_stair_is_named(self):
        boxes = {"held": CORE, "moves": CORE, "lost": CORE, "none": CORE}
        stairs = {"held": [at(0.0, 0.0)], "moves": [at(6.7, 6.7)], "lost": [at(-20.0, 0.0), at(20.0, 0.0)]}
        moved, held, unheld = R.cores_at_stairs(boxes, stairs, lambda i, b, s, o: self.place(i, b, s, []))
        self.assertEqual(moved, {"moves"})
        self.assertEqual(held, {"held", "moves"})
        self.assertEqual(unheld, ["lost"])
        self.assertEqual(boxes["lost"], CORE)
        self.assertNotEqual(boxes["moves"], CORE)

    def test_a_core_moved_first_is_another_cores_where_it_moved(self):
        boxes = {"a": CORE, "b": (30, 34, 17, 21)}
        stairs = {"a": [at(6.7, 6.7)], "b": [at(6.7 - 12.0 * pf.UNIT / 2.0, 6.7)]}
        seen = {}

        def place(i, before, s, others):
            seen[i] = list(others)
            return R.core_holding_stairs(before, CI, CJ, s, MARGIN, flat, others=others) if i == "a" else before
        R.cores_at_stairs(boxes, stairs, place)
        self.assertIn(boxes["a"], seen["b"])
        self.assertNotEqual(boxes["a"], CORE)


class Boxes(unittest.TestCase):
    def test_a_way_downs_opening_and_a_way_ups_footprint_in_the_rooms_frame(self):
        with tempfile.TemporaryDirectory() as folder:
            rooms = {"1": {"down": end("down", 6.7, 6.7)}, "2": {"up": end("up", 0.25, 0.0)}, "3": {"down": end("down", 0.0, 0.0, ground=True)}}
            with gzip.open(os.path.join(folder, "edges.json.gz"), "wt") as handle:
                json.dump({"world": {"2": [0.0, 0.0, 2.0, 1.0, 0, 0.5]}, "frames": {}}, handle)
            boxes = W.front_stair_boxes(folder, rooms)
        self.assertEqual(boxes["1"], [(5.4, 5.4, 8.0, 8.0)])
        self.assertEqual(boxes["2"], [(0.0, -0.5, 1.0, 0.5)])
        self.assertNotIn("3", boxes)

    def test_only_the_stairs_at_a_face_when_asked(self):
        with tempfile.TemporaryDirectory() as folder:
            face = {"kind": "face", "at": [8.0, 0.0], "normal": [-1.0, 0.0], "side": 1}
            rooms = {"1": {"down": end("down", 6.7, 0.0, support=face)}, "2": {"down": end("down", 0.0, 0.0)}}
            with gzip.open(os.path.join(folder, "edges.json.gz"), "wt") as handle:
                json.dump({"world": {}, "frames": {}}, handle)
            boxes = W.front_stair_boxes(folder, rooms, at_face=True)
        self.assertEqual(list(boxes), ["1"])


if __name__ == "__main__":
    unittest.main()

