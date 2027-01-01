# tier: fast
"""FIX.371: a way over the ground whose face is taller than a ladder climbs (way_shape.ladder_most()) is a ledge, the switchback cut up
the face in lanes, never one tall ladder; the hand's kind and a ladder the words name still win (ADR 0408). Made-up cliffs on a made-up land.

    python3 -m unittest tests.test_long_climb_ramp
"""
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import way_shape  # noqa: E402
from bake.ways import ground_between, ground_faces, ground_piece, ledge_course  # noqa: E402

EDGE = 8.0
RUN = 16.0


class Land:
    def __init__(self, height):
        self.height = height

    def at(self, x, z):
        return self.height(x, z)

    def at_many(self, xs, zs):
        return [self.height(x, z) for x, z in zip(xs, zs)]


def sheer(tall):
    return lambda x, z: tall if x >= EDGE else 0.0


def scarp(tall, run=4.0):
    return lambda x, z: max(0.0, min(tall, (x - EDGE) * tall / run))


def sloping(tall, foot, rim):
    return lambda x, z: tall + rim * z if x >= EDGE else foot * z


def planned(height, said="", hand="", wide=True):
    return ground_between.between(Land(height), (0.0, 0.0, 0.0), (RUN, height(RUN, 0.0), 0.0), True, hand, said=said, wide=wide)


def lanes(course):
    turns, heading = 0, 0.0
    for a, b in zip(course[1:-2], course[2:-1]):
        step = b[2] - a[2]
        if abs(step) > 1e-6:
            if heading and math.copysign(1.0, step) != heading:
                turns += 1
            heading = math.copysign(1.0, step)
    return turns + 1


class LongClimb(unittest.TestCase):
    def test_a_ladder_is_at_most_about_eight_units_tall(self):
        self.assertGreater(way_shape.ladder_most(), ground_piece.stair_most())
        self.assertLessEqual(way_shape.ladder_most(), 8.5)

    def test_a_sheer_face_taller_than_a_ladder_is_a_switchback_ledge(self):
        for tall in (way_shape.ladder_most() + 0.5, 19.0, 27.5):
            way = planned(sheer(tall))
            self.assertEqual(way["piece"], "ledge", tall)
            course = list(way["course"])
            self.assertTrue(ledge_course.ledge_whole(course), tall)
            self.assertEqual(course[0][1], 0.0)
            self.assertAlmostEqual(course[-1][1], tall, places=4)
            self.assertGreaterEqual(lanes(course), 3, tall)

    def test_every_lane_climbs_no_steeper_than_a_lane_grade(self):
        course = list(planned(sheer(27.5))["course"])
        heights = [p[1] for p in course]
        self.assertEqual(heights, sorted(heights))
        for a, b in zip(course[1:-2], course[2:-1]):
            level = math.hypot(b[0] - a[0], b[2] - a[2])
            self.assertLessEqual(b[1] - a[1], ledge_course.LANE_GRADE * level + 1e-6)

    def test_a_steep_scarp_taller_than_a_ladder_is_a_ledge_too(self):
        self.assertEqual(planned(scarp(14.0, 2.0))["piece"], "ledge")

    def test_a_sheer_face_a_ladder_can_climb_stays_a_ladder(self):
        way = planned(sheer(way_shape.ladder_most() - 0.5))
        self.assertEqual(way["piece"], "ladder")
        self.assertTrue(way["stages"])

    def test_the_hand_and_a_named_ladder_keep_a_tall_face_a_ladder(self):
        self.assertEqual(planned(sheer(27.5), hand="ladder")["piece"], "ladder")
        way = planned(sheer(27.5), said="a rickety ladder leans against the cliff")
        self.assertEqual((way["piece"], way["chosen_by"]), ("ladder", "words"))

    def test_the_face_and_not_the_rooms_width_decides_over_a_tall_face(self):
        self.assertEqual(planned(sheer(27.5), wide=False)["piece"], "ledge")
        self.assertEqual(planned(scarp(6.0, 2.0), wide=False)["piece"], "ladder")

    def test_a_tall_face_too_narrow_for_lanes_keeps_the_ladder(self):
        way = planned(lambda x, z: 27.5 if x >= EDGE and abs(z) < 1.0 else 0.0)
        self.assertEqual((way["piece"], way["chosen_by"]), ("ladder", ground_between.NO_COURSE))

    def test_a_tall_face_whose_foot_and_rim_slope_along_it_holds_a_course(self):
        for tall in (way_shape.ladder_most() + 1.0, 15.0, 27.5):
            for foot, rim in ((0.3, 0.3), (-0.3, -0.3), (0.3, 0.0), (0.0, 0.3), (0.25, -0.25)):
                land = sloping(tall, foot, rim)
                way = planned(land)
                self.assertEqual(way["piece"], "ledge", (tall, foot, rim))
                self.assertTrue(ledge_course.holds(land, list(way["course"]), way["legs"]), (tall, foot, rim))

    def test_a_ladders_face_that_slopes_along_it_is_planned_as_before(self):
        self.assertEqual(planned(sloping(6.0, 0.4, 0.4), hand="ledge")["piece"], "ladder")

    def test_the_tallest_face_is_measured_face_by_face(self):
        section = [(i * ground_faces.SAMPLE, h, 0.0) for i, h in enumerate([0.0, 0.0, 6.0, 6.0, 6.0, 6.0, 6.0, 12.0, 12.0])]
        self.assertEqual(ground_piece.tallest_face(section, [[1, 2], [6, 7]]), 6.0)
        self.assertEqual(ground_piece.tallest_face(section, []), 0.0)


if __name__ == "__main__":
    unittest.main()
