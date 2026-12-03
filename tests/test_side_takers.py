"""A hold is the spans its taker stands on (bake/side_takers.py, side_checks.holds_cover(); FEAT.271 plot, FIX.793 T4).

Rules, not map state: a model on the land closes the stretch of a line its wall stands on (within ACROSS), the rest of the line is the side
pass's course, and a line is held whole only where the spans leave no open stretch over GAP_MOST."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import side_checks as chk  # noqa: E402
from bake import side_takers as st  # noqa: E402
from bake.side_pieces import Geo  # noqa: E402

COURSE = {"wave": 10.0, "swell": 20.0, "phase": 0.0, "amp": 0.0}


def north_line(x0=-8.0, y=8.0):
    """The north side of the room at cell (0, 0): world units x -8..8 at y 8, face a's outside to the north."""
    return Geo("r:north|", (x0, y), (x0 + 16.0, y), (0.0, 1.0), -1.0, 1.0, COURSE)


class TestSpans(unittest.TestCase):
    def test_a_front_box_stands_beyond_its_side_line(self):
        self.assertEqual(st.front_box((0, 0, 1, 1), "north", 0.0, 10.0, 8.0), (-5.0, 8.0, 5.0, 16.0))
        self.assertEqual(st.front_box((0, 0, 1, 1), "east", 2.0, 6.0, 4.0), (8.0, -1.0, 12.0, 5.0))
        self.assertEqual(st.front_box((0, 0, 1, 1), "south", 0.0, 4.0, 3.0, inside=True), (-2.0, -7.75, 2.0, -4.75))

    def test_a_model_on_the_line_takes_its_width_and_leaves_the_rest_to_the_course(self):
        g = north_line()
        house = (st.front_box((0, 0, 1, 1), "north", 0.0, 10.4, 8.7), "front r:north")
        spans = st.spans_on(g, [house])
        self.assertEqual(spans, [(2.8, 13.2)])
        self.assertFalse(chk.holds_cover(spans, g.L), "2.8 units open at each end: the side pass lays the course there")

    def test_a_model_a_little_off_the_line_still_takes_it_one_farther_does_not(self):
        g = north_line()
        near = ((-8.0, 10.0, 8.0, 20.0), "near")           # its wall 2 units past the line (within ACROSS)
        far = ((-8.0, 11.0, 8.0, 20.0), "far")             # 3 units past it
        self.assertTrue(chk.holds_cover(st.spans_on(g, [near]), g.L))
        self.assertEqual(st.spans_on(g, [far]), [])

    def test_a_line_is_held_whole_only_where_no_open_stretch_passes_gap_most(self):
        self.assertTrue(chk.holds_cover([(0.0, 7.5), (8.0, 16.0)], 16.0))
        self.assertFalse(chk.holds_cover([(0.0, 7.0), (8.0, 16.0)], 16.0))
        self.assertTrue(chk.holds_cover([(0.0, 7.0)], 16.0, ways=[(7.0, 16.0)]), "a way crossing the rest is no open side")
        self.assertFalse(chk.holds_cover([], 16.0))

    def test_icon_and_gem_holds_need_their_spans_and_open_air_is_no_proof(self):
        for why in chk.SPAN_HOLDERS:
            self.assertFalse(chk.holder_stands(why, "r", air=True), why)
            self.assertFalse(chk.holder_stands(why, "r", spans=[(2.8, 13.2)], length=16.0), why)
            self.assertTrue(chk.holder_stands(why, "r", spans=[(0.0, 16.0)], length=16.0), why)
        self.assertEqual(st.ICON, "icon")

    def test_a_turned_gem_takes_its_turned_box(self):
        for got, want in ((st.gem_box((0.0, 0.0), (26.0, 10.0), 90.0), (-5.0, -13.0, 5.0, 13.0)),
                          (st.gem_box((1.0, 0.0), (26.0, 10.0), 0.0), (3.0, -5.0, 29.0, 5.0))):
            for a, b in zip(got, want):
                self.assertAlmostEqual(a, b)


class TestYard(unittest.TestCase):
    """The rest of a plot's line is one built line of the side's own family, never a scatter one walks through."""

    def test_a_plots_course_is_a_built_line_of_its_family_with_no_loose_stretch(self):
        bramble = {"blocker": "bramble", "family": "wood", "secondary": [{"kind": "boulder_field", "from": 1.0, "to": 8.0}]}
        got = st.yard(bramble)
        self.assertEqual((got["blocker"], got["secondary"]), ("hedgerow", []))
        self.assertEqual(st.yard({"blocker": "field_fence", "family": "fence", "secondary": [{"kind": "bramble"}]})["secondary"], [])
        self.assertEqual(st.yard({"blocker": "boulder_field", "family": "rock"})["blocker"], "drystone_wall")
        self.assertEqual(st.yard({"blocker": "ruined_wall", "family": "ruin"})["blocker"], "ruined_wall")

    def test_every_yard_kind_is_a_straight_built_line_the_side_pass_lays(self):
        from bake import side_pieces as sp
        for kind in set(st.YARD_KINDS) | set(st.YARD_OF.values()):
            self.assertIn(kind, sp.SPEC, kind)
        for kind in set(st.YARD_OF.values()):
            self.assertIn(kind, st.YARD_KINDS, kind)

    def test_a_water_side_keeps_its_own_course(self):
        shore = {"blocker": "reed_bed", "family": "water", "secondary": []}
        self.assertIs(st.yard(shore), shore)


if __name__ == "__main__":
    unittest.main()
