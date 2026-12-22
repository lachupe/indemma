import unittest

from bake.shared.grid import CELL_UNITS
from bake.side_pieces import side_kits
from bake.tools import wall_furniture_census as census

FACE = CELL_UNITS / 2.0 - side_kits.FACE_DEPTH
NORTH = 1
STONE = 1 << (census.STONE_BIT + NORTH)


ROOM = "mume:7"


def pose(out, radius, prop="bed", surface=STONE, place="wall"):
    kinds = census.kinds_by_pose(ROOM, {"add": [prop]})
    return kinds, {state: {"place": place, "radius": radius, "depth": 0.0, "surface": surface, "slot": {"side": NORTH, "position": (0.0, 0.0, -out)}}
                   for state in kinds}


def past(made, faces=None, hanging=()):
    kinds, plan = made
    return [(kind, side, round(by, 3), stone) for kind, side, by, stone in census.past_face(plan, faces or census.faces_of(None), kinds, hanging)]


class WallFurniture(unittest.TestCase):
    def test_a_bed_at_the_line_reaches_through_the_wall(self):
        self.assertEqual(past(pose(7.25, 1.1)), [("bed", NORTH, round(7.25 + 1.1 - FACE, 3), True)])

    def test_a_bed_with_its_end_at_the_face_does_not(self):
        self.assertEqual(past(pose(FACE - 1.1, 1.1)), [("bed", NORTH, 0.0, True)])

    def test_a_shallow_rooms_wall_takes_more_of_its_depth(self):
        faces = census.faces_of((1.0, 0.5, 1.0))
        self.assertEqual(faces, [FACE, CELL_UNITS / 2.0 - 2.0 * side_kits.FACE_DEPTH] * 2)
        self.assertEqual(past(pose(FACE - 1.1, 1.1), faces), [("bed", NORTH, side_kits.FACE_DEPTH, True)])

    def test_what_hangs_is_left_out_by_its_kind_never_by_its_size(self):
        hanging = census.hanging_kinds({"vine": {"pieces": [{"hang": 1.9}]}, "barrel": {"pieces": [{"height": 0.96}]}}, True)
        self.assertEqual(hanging, {"vine"})
        self.assertEqual(past(pose(7.25, 0.45, "vine"), hanging=hanging), [])
        self.assertEqual([row[0] for row in past(pose(7.25, 0.45, "barrel:arcane"), hanging=hanging)], ["barrel"])

    def test_what_stands_free_is_left_out_and_a_hedge_is_told_apart(self):
        self.assertEqual(past(pose(7.25, 1.1, place="corner")), [])
        self.assertEqual([stone for *_, stone in past(pose(6.5, 3.6, surface=0))], [False])

    def test_a_pose_of_no_listed_item_is_counted_without_a_kind(self):
        _, plan = pose(7.25, 1.1)
        self.assertEqual([row[0] for row in past(({}, plan))], [""])


if __name__ == "__main__":
    unittest.main()
