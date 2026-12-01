# guards: bake/side_stand.py
"""B5 step 4: the floor a wall shared by two rooms stands at (bake/side_stand.py), on synthetic sides: a drop of FACE_STEP or more is the higher
room's wall on its floor; a smaller step is a course of each room's own at its own floor; floors that agree keep the land."""
import unittest

import numpy as np

from bake import side_pieces as sp, side_stand as ss


class Line:
    L = 16.0

    def xy(self, u, v):
        return u - 8.0, 0.0 + v


def land(z=0.0):
    ground = sp.Ground(np.full((8, 8), z, np.float32), 0, 0, 1, 1, per=8)
    return ground


def world(**floors):
    return {"rooms": {r: {"floor": f} for r, f in floors.items()}}


def edge(a, b, kind="closed"):
    return {"a": a, "b": b, "key": "%s:east|%s:west" % (a, b), "kind": kind}


class Courses(unittest.TestCase):
    def test_a_drop_is_the_higher_rooms_a_step_each_rooms_own(self):
        self.assertEqual(ss.courses([2.0, 2.2]), [2.0])
        self.assertEqual(ss.courses([2.0, 5.0]), [5.0], "FACE_STEP apart: the higher owns it")
        self.assertEqual(ss.courses([9.0, 2.0]), [9.0])
        self.assertEqual(ss.courses([2.0, 4.9]), [2.0, 4.9], "under FACE_STEP: two courses")
        self.assertEqual(ss.courses([2.0, None]), [])
        self.assertEqual(ss.courses([]), [])

    def test_the_face_step_is_the_one_constant(self):
        from bake import shape_checks
        self.assertIs(ss.FACE_STEP, shape_checks.FACE_STEP)
        from tools import side_closers_census
        self.assertIs(ss.FACE_STEP, side_closers_census.FACE_STEP)


class Stand(unittest.TestCase):
    def test_a_drop_stands_the_wall_level_on_the_higher_floor(self):
        w, e = world(a=0.0, b=6.0), edge("a", "b")
        ground = ss.stand(land(0.0), Line(), w, e)
        self.assertIsInstance(ground, ss.Stood)
        np.testing.assert_allclose(ground.at(np.array([-3.0, 1.0]), np.array([0.0, 0.0])), 6.0)

    def test_a_step_of_a_wall_has_two_courses_each_at_its_floor(self):
        w, e = world(a=0.0, b=1.5), edge("a", "b")
        low = ss.stand(land(0.0), Line(), w, e, 0)
        high = ss.stand(land(0.0), Line(), w, e, 1)
        self.assertEqual(float(high.at(-3.0, 0.0)), 1.5)
        self.assertEqual(float(low.at(-3.0, 0.0)), 0.0)     # the lower room's course on its own floor (the land is there)

    def test_a_natural_course_over_a_step_stays_on_the_land(self):
        w, e = world(a=0.0, b=1.5), edge("a", "b")
        ground = land(0.0)
        self.assertIs(ss.stand(ground, Line(), w, e, 1, wall=False), ground)

    def test_floors_that_agree_a_way_and_water_keep_the_land(self):
        ground = land(3.0)       # levelled to the floors they agree on
        self.assertIs(ss.stand(ground, Line(), world(a=3.0, b=3.1), edge("a", "b")), ground)
        ground = land(0.0)
        self.assertIs(ss.stand(ground, Line(), world(a=0.0, b=6.0), edge("a", "b", "opening")), ground, "a way climbs the land")
        wet = land(0.0)
        wet.sheet = np.full((8, 8), 0.5, np.float32)
        self.assertIs(ss.stand(wet, Line(), world(a=0.0, b=6.0), edge("a", "b")), wet, "a water side: the sheet decides")

    def test_a_frames_room_wall_stands_on_its_own_floor_beside_a_lower_one(self):
        ground = land(0.0)
        ground.rooms_flat = True
        own = {"a": "a", "key": "a:east|", "kind": "closed"}
        stood = ss.stand(ground, Line(), world(a=13.8), own)
        self.assertEqual(float(stood.at(-3.0, 0.0)), 13.8)
        self.assertIs(ss.stand(land(0.0), Line(), world(a=1.0), own).__class__, sp.Ground, "on the land a single room keeps it")

    def test_a_single_rooms_wall_far_over_its_land_stands_on_its_floor(self):
        """B5 step 5 (the tower 17767..17770 stacked on one cell, 14411): the land is levelled to one floor of the cell; a room HIGH_OVER (FACE_STEP)
        or more above it has no land at its own floor, its wall stands on it. A room within the step keeps the land."""
        own = {"a": "a", "key": "a:east|", "kind": "closed"}
        stood = ss.stand(land(8.3), Line(), world(a=12.97), own)
        self.assertIsInstance(stood, ss.Stood)
        self.assertEqual(float(stood.at(-3.0, 0.0)), 12.97)
        ground = land(8.3)
        self.assertIs(ss.stand(ground, Line(), world(a=10.5), own), ground)
        self.assertIs(ss.stand(land(12.97), Line(), world(a=8.3), own).__class__, sp.Ground, "a floor UNDER its land is not lifted")

    def test_a_kit_wall_of_one_room_far_over_its_land_is_lifted_to_it_and_a_shared_one_keeps_the_land(self):
        own = {"a": "a", "key": "a:east|", "kind": "closed"}
        self.assertIsInstance(ss.lifted(land(8.3), Line(), world(a=17.57), own), ss.Stood)
        ground = land(8.3)
        self.assertIs(ss.lifted(ground, Line(), world(a=17.57, b=8.3), edge("a", "b")), ground, "two rooms: side_kits.tiers() reads both floors")
        self.assertIs(ss.lifted(ground, Line(), world(a=9.0), own), ground)


if __name__ == "__main__":
    unittest.main()
