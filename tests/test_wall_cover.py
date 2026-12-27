import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import relief_height as rm  # noqa: E402
from bake.side_pieces import side_pieces_file, wall_cover  # noqa: E402

WEST = 0
DROP = 4.6
EDGE = "1:west|2:east"
NEAR_WEST = (-7.99, 0.0)


def floor(built=True, rows=()):
    relief = [0.0] * (rm.LIFT_AT + 10)
    relief[rm.LAND_AT] = float(1 << rm.BUILT_AT) if built else 0.0
    for at in (1 + WEST, 5, 8):
        relief[rm.LIFT_AT + at] = DROP
    return relief + [value for row in rows for value in row]


def ramp():
    return (rm.RAMP_CODE + WEST, -8.0, 8.0, DROP, DROP, DROP)


def rise(relief):
    return rm.built_lift(relief, rm.LIFT_AT, NEAR_WEST)


def levelled(relief, reach, covered):
    return rm.level_on_walls(relief, [[reach, covered], None, None, None])


def cover(spans, profile, inside=()):
    faces = {"1:west": [0.0, [(EDGE, 0.0, 1.0)]]}
    index = {"walls": [0], "layouts": [[0, profile]], "shapes": [spans]}
    return wall_cover.table(faces, [EDGE], index, set(inside)).get("1:west")


def span(start, end, kind="wall"):
    return {"from": start, "to": end, "kind": kind}


class WallCover(unittest.TestCase):
    def test_a_wall_over_the_whole_side_and_drop_is_recorded(self):
        self.assertEqual(cover([span(0.0, 16.0)], [(0, 0, 415), (0, 415, 45)]), [460, rm.WALL])

    def test_a_gate_counts_apart_from_the_wall(self):
        self.assertEqual(cover([span(0.0, 6.0), span(6.0, 10.0, "gate"), span(10.0, 16.0)], [(0, 0, 460)]), [460, rm.WALL_OR_GATE])

    def test_a_hole_covers_nothing(self):
        self.assertEqual(cover([span(0.0, 6.0), span(6.0, 10.0, "open"), span(10.0, 16.0)], [(0, 0, 460)]), [460, wall_cover.NONE])

    def test_a_course_that_does_not_stand_on_the_floor_holds_nothing(self):
        self.assertIsNone(cover([span(0.0, 16.0)], [(0, 100, 360)]))

    def test_an_inside_only_wall_stands_and_holds_nothing(self):
        self.assertEqual(cover([span(0.0, 16.0)], [(0, 0, 460)], inside=(EDGE,)), [460, wall_cover.NONE])

    def test_a_side_with_an_unwalled_edge_keeps_its_wall_and_holds_nothing(self):
        faces = {"1:west": [0.0, [(EDGE, 0.0, 0.5), ("1:west|3:east", 0.5, 1.0)]]}
        index = {"walls": [0, -1], "layouts": [[0, [(0, 0, 460)]]], "shapes": [[span(0.0, 16.0)]]}
        self.assertEqual(wall_cover.table(faces, [EDGE, "1:west|3:east"], index, set())["1:west"], [460, wall_cover.NONE])


class LevelOnWalls(unittest.TestCase):
    def test_the_floor_runs_level_to_a_wall_that_holds_the_drop(self):
        relief = floor()
        self.assertGreater(rise(relief), 4.0)
        self.assertEqual(rise(levelled(relief, 460, rm.WALL)), 0.0)

    def test_the_bank_stays_before_a_short_wall_a_gate_or_no_wall(self):
        relief = floor()
        for kept in (levelled(relief, 440, rm.WALL), levelled(relief, 460, rm.WALL_OR_GATE), levelled(relief, 460, wall_cover.NONE),
                     rm.level_on_walls(relief, [None] * 4)):
            self.assertEqual(kept, relief)

    def test_a_ramp_stays_when_the_wall_beside_its_gate_holds_the_rest(self):
        relief = floor(rows=(ramp(),))
        kept = levelled(relief, 460, rm.WALL_OR_GATE)
        self.assertNotEqual(kept, relief)
        self.assertGreater(rm.built_lift(kept, rm.LIFT_AT, (-7.99, 0.0)), 4.0)
        self.assertEqual(rm.built_lift(kept, rm.LIFT_AT, (-7.99, 7.0)), 0.0)

    def test_land_is_never_levelled(self):
        relief = floor(built=False)
        self.assertEqual(levelled(relief, 460, rm.WALL), relief)


class OldPack(unittest.TestCase):
    def test_a_pack_without_the_table_is_refused_not_read_as_not_held(self):
        with self.assertRaisesRegex(side_pieces_file.OldSidePieces, "rebake"):
            side_pieces_file.wall_cover({"schema": side_pieces_file.SCHEMA})


if __name__ == "__main__":
    unittest.main()
