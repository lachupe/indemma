"""FIX.496b: see-through growth never closes a side (bake/side_pieces/side_sparse.py; decided by Fable, 2026-11-14). The user, 2026-11-14 (MAPEDIT.622):
"It seems REEDS were added as a side, which is supposed to block the way. The reeds are way too sparse for that. Just use the wall"."""
from __future__ import annotations

import random
import unittest

from bake.side_pieces import side_census as census
from bake.side_pieces import gap_rule
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_sparse as sparse
from tests.test_side_pieces import closed, flat_ground, pieces_of, room, side_geo


def gaps_of(g, ps):
    return gap_rule.widest(gap_rule.gaps(sp.blocking_spans(ps), 0.0, g.L))


class SparseGrowth(unittest.TestCase):

    def test_reeds_tufts_and_trunks_never_close_whatever_their_height(self):
        g = side_geo(16.0)
        for mesh in sparse.MESHES:
            p = sp.Piece(g, mesh, "core", 8.0, 0.0, 4.0, 8.0, 3.5, 0.0, 0x6f9450, 0.1, 0.5, "reed_bed")
            self.assertEqual(sp.blocking_spans([p]), [], mesh)

    def test_a_sparse_course_is_closed_by_scrub_and_keeps_its_growth(self):
        for kind in sparse.KINDS:
            g = side_geo()
            ps = sp.lay_course(g, random.Random(5), kind, 0.0, g.L)
            meshes = {p.mesh for p in ps}
            self.assertIn("thicket", meshes, kind)                         # the closing scrub
            self.assertTrue([p for p in ps if p.kind == kind], kind)        # the growth stays as dressing
            scrub = [p for p in ps if p.kind == sparse.CLOSER and p.mesh == "thicket" and p.role != "small"]
            self.assertTrue(all(p.h <= sparse.SCRUB_H[1] + 1e-9 for p in scrub), kind)

    def test_fillers_of_a_sparse_kind_close(self):
        g = side_geo()
        ps, left = sp.close_side(g, random.Random(2), "reed_bed", [], flat_ground(), [], __import__("collections").Counter())
        self.assertLess(left, gap_rule.GAP_MOST)
        self.assertFalse([p for p in ps if p.mesh in sparse.MESHES and p.role == "filler"])

    def test_a_reed_stretch_beside_a_wall_is_the_wall(self):
        g = side_geo()
        rec = {"blocker": "drystone_wall", "secondary": [{"kind": "reed_bed", "from": 20.0, "to": 40.0}]}
        ps = sp.lay_side(g, random.Random(7), rec)
        stretch = [p for p in ps if 20.0 <= p.u <= 40.0]
        self.assertTrue([p for p in stretch if p.mesh == "wall_broken"])           # the wall runs on
        self.assertTrue([p for p in stretch if p.mesh == "reed"])            # reeds at its foot
        self.assertFalse([p for p in stretch if p.mesh == "reed" and p.role != "small"])

    def test_every_marsh_side_ends_closed_by_what_closes(self):
        for text in ("Tall reeds grow thick to the north.", "A marsh of reeds and black pools lies to the north.", "Tussocks of sedge dot the bog."):
            rooms = {"r%d" % x: room(x, 0, "FIELD", text) for x in range(4)}
            edges = [closed("r%d" % x, "north") for x in range(4)] + [closed("r%d" % x, "south") for x in range(4)]
            world, doc, result = pieces_of(rooms, edges, flat_ground())
            self.assertEqual(result["failures"]["T0"], [], text)
            for key, gap in result["open_gaps"].items():
                self.assertLess(gap, gap_rule.GAP_MOST, (text, key))



class CrossingLine(unittest.TestCase):
    """FIX.496b (MAPEDIT.624, 117226: "north is still traversible"): a side closes where a line across it runs through closing pieces end to
    end, not where their shadow on the side's line does: boulders staggered in depth leave a way between them."""

    def boulder(self, g, u, v, r):
        return sp.Piece(g, "rock", "core", u, v, r * 0.5, r, gap_rule.CLOSE_H + 0.2, 0.0, 0x8c8679, 0.2, 0.5, "boulder_field", wr=r)

    def test_a_staggered_scatter_is_open_and_a_line_is_closed(self):
        g = side_geo(8.0)
        stagger = [self.boulder(g, 1.5, -2.0, 1.5), self.boulder(g, 4.0, 2.0, 1.5), self.boulder(g, 6.5, -2.0, 1.5)]
        self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(stagger), 0.0, g.L)), gap_rule.GAP_MOST)      # the shadow closes
        self.assertGreaterEqual(census.crossing_widest(sp, g, stagger, 1.0, [], []), gap_rule.GAP_MOST)     # but a walker passes
        row = [self.boulder(g, u, g.centre(u), 1.5) for u in (1.5, 4.0, 6.5)]
        self.assertLess(census.crossing_widest(sp, g, row, 1.0, [], []), gap_rule.GAP_MOST)

    def test_fillers_close_a_staggered_scatter(self):
        g = side_geo(8.0)
        stagger = [self.boulder(g, 1.5, -2.0, 1.5), self.boulder(g, 4.0, 2.0, 1.5), self.boulder(g, 6.5, -2.0, 1.5)]
        ps, left = sp.close_side(g, random.Random(4), "boulder_field", stagger, flat_ground(), [], __import__("collections").Counter())
        self.assertLess(left, gap_rule.GAP_MOST)
        self.assertLess(census.crossing_widest(sp, g, ps, 1.0, [], []), gap_rule.GAP_MOST)


if __name__ == "__main__":
    unittest.main()
