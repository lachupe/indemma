import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_strewn as strewn
from tests.test_side_pieces import flat_ground, land

WORDS = "A steep slope covered by fallen boulders blocks your way south."


def laid(text, ground, extra=None, framed=False):
    rooms = {"g%d" % x: {"x": x, "y": 0, "z": 0, "terrain": "MOUNTAINS", "region": "r", "floor": 10.0, "text": text} for x in range(4)}
    edges = [{"a": r, "b": "", "dir_a": s, "dir_b": "", "kind": "closed", "key": "%s:%s|" % (r, s), "closure_a": {"kind": "none"}}
             for r in rooms for s in ("north", "south")]
    rooms.update(extra or {})
    world = pw.make_world(rooms)
    world["plates"] = {}
    world["framed"] = framed
    composed = sc.compose(world, edges)
    result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground)
    every = [p for ps in result["pieces"].values() for p in ps]
    return [p for p in every if p.role == "small" and p.ar == 0.0], every


class Strewn(unittest.TestCase):
    def test_boulders_lie_on_the_slope_beyond_the_closed_side(self):
        slope = land(lambda X, Y: 10.0 - 0.5 * np.clip(-8.0 - Y, 0.0, None))
        ps, _ = laid(WORDS, slope)
        self.assertGreater(len([p for p in ps if p.y < -12.0]), 8)
        for p in ps:
            self.assertLess(p.y, -8.0, "only beyond the named side")
            self.assertLessEqual(p.z, float(slope.at(p.x, p.y)), "on the ground, never over it")

    def test_words_without_boulders_on_a_slope_strew_nothing(self):
        for text in ("A steep slope blocks your way south.", "Boulders block your way south.",
                     "A steep slope covered by fallen boulders blocks your way north."):
            ps, _ = laid(text, flat_ground())
            self.assertEqual([p for p in ps if p.y < -8.0], [], text)

    def test_no_boulder_stands_in_another_room(self):
        below = {"s%d" % x: {"x": x, "y": -1, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0, "text": ""} for x in range(4)}
        ps, _ = laid(WORDS, flat_ground(), below)
        self.assertEqual(ps, [])

    def test_no_boulder_stands_in_water(self):
        wet = flat_ground()
        wet.sheet = np.full(wet.fine.shape, 11.0)
        ps, _ = laid(WORDS, wet)
        self.assertEqual(ps, [])

    def test_a_frame_has_no_land_to_strew(self):
        ps, _ = laid(WORDS, flat_ground(), framed=True)
        self.assertEqual(ps, [])

    def test_the_sentence_rule(self):
        for amount in ("occasional sharp-edged", "a few", "some large"):
            self.assertFalse(strewn.names("The slope to the south has %s boulders." % amount, "south"), amount)
        self.assertTrue(strewn.names("Down to the south you see a long steep slope filled with rocks and boulders.", "south"))
        self.assertFalse(strewn.names("The western hillside has boulders, the ground farther south is unsteady.", "south"))
        self.assertFalse(strewn.names("The wall slopes down to the east beyond the pile of boulders.", "east"))


if __name__ == "__main__":
    unittest.main()
