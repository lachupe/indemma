"""A hold is the spans its taker stands on (bake/side_pieces/side_takers.py, hold_proofs.holds_cover(); FEAT.271 plot, FIX.793 T4).

Rules, not map state: a model on the land closes the stretch of a line its wall stands on (within ACROSS), the rest of the line is the side
pass's course, and a line is held whole only where the spans leave no open stretch over GAP_MOST."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import hold_proofs  # noqa: E402
from bake.side_pieces import side_takers as st  # noqa: E402
from bake.side_pieces.side_pieces import Geo  # noqa: E402

COURSE = {"wave": 10.0, "swell": 20.0, "phase": 0.0, "amp": 0.0}


def north_line(x0=-8.0, y=8.0):
    """The north side of the room at cell (0, 0): world units x -8..8 at y 8, face a's outside to the north."""
    return Geo("r:north|", (x0, y), (x0 + 16.0, y), (0.0, 1.0), -1.0, 1.0, COURSE)


class TestSpans(unittest.TestCase):
    def test_a_front_box_stands_beyond_its_side_line(self):
        self.assertEqual(st.front_box((0, 0, 1, 1), "north", 0.0, 10.0, 8.0), (-5.0, 8.0, 5.0, 16.0))
        self.assertEqual(st.front_box((0, 0, 1, 1), "east", 2.0, 6.0, 4.0), (8.0, -1.0, 12.0, 5.0))
        self.assertEqual(st.front_box((0, 0, 1, 1), "south", 0.0, 4.0, 3.0, inside=True), (-2.0, -7.75, 2.0, -4.75))

    def test_a_front_box_starts_its_gap_from_the_line(self):
        self.assertEqual(st.front_box((0, 0, 1, 1), "east", 0.0, 6.0, 7.0, gap=-4.0), (4.0, -3.0, 11.0, 3.0))

    def test_a_model_on_the_line_takes_its_width_and_leaves_the_rest_to_the_course(self):
        g = north_line()
        house = (st.front_box((0, 0, 1, 1), "north", 0.0, 10.4, 8.7), "front r:north")
        spans = st.spans_on(g, [house])
        self.assertEqual(spans, [(2.8, 13.2)])
        self.assertFalse(hold_proofs.holds_cover(spans, g.L), "2.8 units open at each end: the side pass lays the course there")

    def test_a_model_a_little_off_the_line_still_takes_it_one_farther_does_not(self):
        g = north_line()
        near = ((-8.0, 10.0, 8.0, 20.0), "near")           # its wall 2 units past the line (within ACROSS)
        far = ((-8.0, 11.0, 8.0, 20.0), "far")             # 3 units past it
        self.assertTrue(hold_proofs.holds_cover(st.spans_on(g, [near]), g.L))
        self.assertEqual(st.spans_on(g, [far]), [])

    def test_a_line_is_held_whole_only_where_no_open_stretch_passes_gap_most(self):
        self.assertTrue(hold_proofs.holds_cover([(0.0, 7.5), (8.0, 16.0)], 16.0))
        self.assertFalse(hold_proofs.holds_cover([(0.0, 7.0), (8.0, 16.0)], 16.0))
        self.assertTrue(hold_proofs.holds_cover([(0.0, 7.0)], 16.0, ways=[(7.0, 16.0)]), "a way crossing the rest is no open side")
        self.assertFalse(hold_proofs.holds_cover([], 16.0))

    def test_icon_and_gem_holds_need_their_spans_and_open_air_is_no_proof(self):
        for why in hold_proofs.SPAN_HOLDERS:
            self.assertFalse(hold_proofs.holder_stands(why, "r", air=True), why)
            self.assertFalse(hold_proofs.holder_stands(why, "r", spans=[(2.8, 13.2)], length=16.0), why)
            self.assertTrue(hold_proofs.holder_stands(why, "r", spans=[(0.0, 16.0)], length=16.0), why)
        self.assertEqual(st.ICON, "icon")


def gem_row(**more):
    """A drawn socket row (surface.json `sockets`) of a gem 12 x 12 on the cell north of north_line()'s room: its south edge 2 units past
    the line."""
    return dict({"id": "gem.test", "drawn": True, "centre": [0.0, 1.0], "size": [12.0, 12.0], "turn": 0.0, "scale": 1.0, "piece": None}, **more)


RECORDS = {"wall": {"width": 4.0, "depth": 1.0, "height": 4.0}, "house": {"width": 6.0, "depth": 4.0, "height": 4.0},
           "flowers": {"width": 6.0, "depth": 4.0, "height": 0.5}}


class TestGems(unittest.TestCase):
    """A gem closes a line where it stands something on it: its model, its ring, a part. Never its socket's empty rectangle (the user,
    2026-12-02, on a side with no exit beside a ruin built from parts: "the exit to the north still looks completelly open")."""

    def spans(self, row, g=None):
        return [(round(a, 6), round(b, 6)) for a, b in st.spans_on(g or north_line(), st.gem_boxes(row, RECORDS))]

    def test_a_gem_of_parts_takes_no_line_its_parts_do_not_stand_on(self):
        house = {"piece": "house", "at": [0.0, 0.0], "turn": 0}       # in the middle: its wall 8 units past the line
        self.assertEqual(self.spans(gem_row(parts=[house])), [], "the socket's rectangle is no wall: the land's course closes the whole line")
        self.assertEqual(self.spans(gem_row(parts=[])), [])

    def test_a_part_on_the_line_takes_its_own_width(self):
        wall = {"piece": "wall", "at": [-3.0, -5.5], "turn": 0}       # a run along the gem's south edge, x -5..-1
        self.assertEqual(self.spans(gem_row(parts=[wall])), [(3.0, 7.0)])
        across = dict(wall, turn=90)                                  # the same run turned across the line: its thickness only
        self.assertEqual(self.spans(gem_row(parts=[across])), [(4.5, 5.5)])
        self.assertEqual(self.spans(gem_row(parts=[dict(wall, scale=2.0)])), [(1.0, 9.0)], "a part is as wide as it is drawn")

    def test_a_low_part_closes_nothing(self):
        self.assertEqual(self.spans(gem_row(parts=[{"piece": "flowers", "at": [0.0, -4.0], "turn": 0}])), [])
        self.assertEqual(self.spans(gem_row(parts=[{"piece": "house", "at": [0.0, -4.0], "turn": 0, "scale": 0.2}])), [], "drawn under CLOSE_H")
        self.assertEqual(self.spans(gem_row(parts=[{"piece": "not installed", "at": [0.0, -4.0]}])), [])

    def test_a_gem_that_is_one_model_takes_its_rectangle_as_drawn(self):
        self.assertEqual(self.spans(gem_row(piece="house")), [(2.0, 14.0)])
        self.assertEqual(self.spans(gem_row(piece="house", scale=0.5)), [], "drawn at half its size its wall stands 5 units off the line")
        self.assertEqual(self.spans(gem_row(piece="house", size=[12.0, 8.0])), [], "its short side 4 units off the line")
        self.assertEqual(self.spans(gem_row(piece="house", size=[12.0, 8.0], turn=90.0)), [(4.0, 12.0)], "turned, its end is on the line")
        big = self.spans(gem_row(piece="house", size=[8.0, 8.0], scale=1.5))
        self.assertEqual(big, [(2.0, 14.0)], "a gem drawn larger than its measure reaches the line (the box was the unscaled size)")

    def test_a_ringed_gem_takes_its_ring_less_the_stretches_left_open(self):
        self.assertEqual(self.spans(gem_row(enclosure={"kind": "palisade"})), [(2.0, 14.0)])
        self.assertEqual(self.spans(gem_row(enclosure={"kind": "hedge", "inset": 0.5})), [(2.5, 13.5)], "the ring stands in from the edge")
        self.assertEqual(self.spans(gem_row(enclosure={"kind": "hedge", "open": [["south", -2.0, 6.0]]})), [(2.0, 6.0)])
        self.assertEqual(self.spans(gem_row(enclosure={"kind": "hedge", "inset": 3.0})), [], "a ring 5 units off the line is not on it")

    def test_a_turned_gem_turns_its_parts_counter_clockwise(self):
        wall = {"piece": "wall", "at": [5.5, 3.0], "turn": 270}       # along the gem's east edge at turn 0; at turn 270 that edge faces south
        self.assertEqual(self.spans(gem_row(parts=[wall], turn=0.0)), [])
        self.assertEqual(self.spans(gem_row(parts=[wall], turn=270.0)), [(9.0, 13.0)])

    def test_boxes_of_reads_a_gem_as_what_it_stands(self):
        import json
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "surface.json"), "w", encoding="utf-8") as handle:
                json.dump({"sockets": {"list": [gem_row(id="gem.parts", parts=[]), gem_row(id="gem.model", piece="house"),
                                                gem_row(id="gem.undrawn", piece="house", drawn=False)]}}, handle)
            takers = st.boxes_of(folder, {})
        self.assertEqual([name for _box, name in takers], ["gem.model"])


class TestKitWall(unittest.TestCase):
    """A building's own kit wall is its own, whatever stands on the land outside it: a model covering its line holds a land course, never
    the wall a body inside the room sees."""

    def test_a_kit_wall_on_a_plot_line_is_laid_though_a_model_covers_the_line(self):
        from bake.coarse_plan import plan_world as pw
        from bake.side_pieces import side_compose as sc
        from bake.side_pieces import side_kits as sk
        from bake.side_pieces import side_pieces as sp
        from tests import test_side_kits as tk
        import numpy as np
        rooms, edges = tk.house_map()               # the house h on cell (1, 0); the cell north of it is an instance's icon
        covering = [((8.0, 8.0, 24.0, 20.0), "front icon")]
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})
        try:
            world = pw.make_world(rooms)
            world.update(plates={}, mini_cells={(1, 1): "space:icon"}, mini_framed={"space:icon"}, mini_rooms={}, takers=covering)
            composed = sc.compose(world, edges)
            self.assertEqual(composed["sides"]["h:north|"].get("blocker"), sk.KIT)
            result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        finally:
            sk.use({"edges": []})
        self.assertIn("h:north|", result["plot_spans"], "the line is a plot's")
        self.assertTrue(hold_proofs.holds_cover(*result["plot_spans"]["h:north|"]), "and its model covers it")
        self.assertNotIn("h:north|", result["held"])
        self.assertTrue(result["pieces"].get("h:north|"), "the house keeps its wall")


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
        from bake.side_pieces import side_pieces as sp
        for kind in set(st.YARD_KINDS) | set(st.YARD_OF.values()):
            self.assertIn(kind, sp.SPEC, kind)
        for kind in set(st.YARD_OF.values()):
            self.assertIn(kind, st.YARD_KINDS, kind)

    def test_a_water_side_keeps_its_own_course(self):
        shore = {"blocker": "reed_bed", "family": "water", "secondary": []}
        self.assertIs(st.yard(shore), shore)

    def test_a_side_whose_kind_the_hand_states_keeps_it_on_a_plots_line(self):
        for kind, family in (("boulder_field", "rock"), ("gully", "bank"), ("scree", "rock")):
            stated = {"blocker": kind, "family": family, "by": "hand", "secondary": []}
            self.assertIs(st.yard(stated), stated, kind)
            self.assertIn(st.yard(dict(stated, by="words"))["blocker"], st.YARD_KINDS, kind)


if __name__ == "__main__":
    unittest.main()
