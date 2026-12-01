"""The two-surfaces census's rules (tools/two_surfaces_census.py, block B8) on made-up layers: the tie rule, the slab's two faces, the
client's constants, the lattice; not the map's numbers.

    python3 -m pytest tests/test_two_surfaces_census.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import two_surfaces_census as T  # noqa: E402

GAP = T.GAP


def lattice(n=16):
    return T.Lattice(0.0, float(n) / 8, 8, (n, n))


def item(room, layer, rect, top, thick=0.0):
    return T.Item(room, layer, rect, top, thick)


class Ties(unittest.TestCase):
    def test_a_height_within_the_gap_ties_and_beyond_does_not(self):
        h = np.array([1.0, 1.0 + GAP * 0.9, 1.0 + GAP * 1.1, 0.0])
        self.assertEqual(T.tied(h, [np.array(1.0)], GAP).tolist(), [True, True, False, False])

    def test_a_slab_has_two_faces(self):
        deck = item("d", "deck", (0, 0, 1, 1), 5.0, T.DECK_THICKNESS)
        x = y = np.zeros(1)
        faces = deck.faces(x, y)
        self.assertEqual(len(faces), 2)
        self.assertTrue(T.tied(np.array([5.0 - T.DECK_THICKNESS]), faces, GAP)[0])      # land touching the underside
        self.assertFalse(T.tied(np.array([5.0 - T.DECK_THICKNESS / 2]), faces, GAP)[0])

    def test_a_plane_has_one_face_and_a_tilt_lifts_it(self):
        flat = item("p", "plate", (0, 0, 1, 1), 2.0)
        self.assertEqual(len(flat.faces(np.zeros(1), np.zeros(1))), 1)
        tilted = T.Item("p", "plate", (0, 0, 1, 1), 2.0, tilt=(0.1, 0.0), centre=(0.0, 0.0))
        self.assertAlmostEqual(float(tilted.faces(np.array([1.0]), np.array([0.0]))[0][0]), 2.0 + 0.1 * T.GRID)


class Lattices(unittest.TestCase):
    def test_a_window_holds_the_points_whose_middle_lies_in_the_rect(self):
        lat = lattice()
        j0, j1, i0, i1 = lat.window((0.0, 0.0, 0.5, 0.5))
        x, y = lat.xy(j0, j1, i0, i1)
        self.assertEqual(x.shape, (4, 4))
        self.assertTrue((x > 0.0).all() and (x < 0.5).all() and (y > 0.0).all() and (y < 0.5).all())

    def test_overlap_of_touching_rects_is_none(self):
        self.assertIsNone(T.overlap((0, 0, 1, 1), (1, 0, 2, 1)))
        self.assertEqual(T.overlap((0, 0, 1, 1), (0.5, 0.5, 2, 2)), (0.5, 0.5, 1, 1))


class Pairs(unittest.TestCase):
    def test_two_plates_at_one_height_over_one_place_are_a_hit_and_at_two_heights_not(self):
        lat = lattice()
        hits = T.Hits()
        T.pair_hits(hits, "plate_vs_plate", item("a", "plate", (0, 0, 1, 1), 3.0), item("b", "plate", (0, 0, 1, 1), 3.0 + GAP / 2), lat, GAP)
        T.pair_hits(hits, "plate_vs_plate", item("c", "plate", (0, 0, 1, 1), 3.0), item("d", "plate", (0, 0, 1, 1), 3.5), lat, GAP)
        rooms = hits.settle()["plate_vs_plate"]
        self.assertEqual(sorted(rooms), ["a", "b"])
        self.assertEqual(rooms["a"]["others"], {"b": rooms["a"]["points"]})

    def test_a_deck_over_a_deck_one_slab_apart_ties_underside_to_top(self):
        lat = lattice()
        hits = T.Hits()
        low = item("low", "deck", (0, 0, 1, 1), 2.0, T.DECK_THICKNESS)
        high = item("high", "deck", (0, 0, 1, 1), 2.0 + T.DECK_THICKNESS, T.DECK_THICKNESS)
        T.pair_hits(hits, "deck_vs_deck", low, high, lat, GAP)
        self.assertEqual(sorted(hits.settle()["deck_vs_deck"]), ["high", "low"])

    def test_a_sliver_under_the_least_points_is_no_hit(self):
        hits = T.Hits()
        mask = np.zeros((4, 4), bool)
        mask[0, :T.MIN_POINTS - 1] = True
        hits.add("deck_vs_land", "x", mask, np.zeros((4, 4)))
        self.assertEqual(hits.settle()["deck_vs_land"], {})

    def test_rects_that_only_touch_make_no_pair(self):
        items = [item("a", "plate", (0, 0, 1, 1), 1.0), item("b", "plate", (1, 0, 2, 1), 1.0), item("c", "plate", (0.5, 0.5, 1.5, 1.5), 1.0)]
        self.assertEqual(sorted(tuple(sorted(p)) for p in T.pairs_near(items)), [(0, 2), (1, 2)])


class Footprints(unittest.TestCase):
    def test_a_bridge_is_a_strip_along_its_span(self):
        x0, y0, x1, y1 = T.plate_rect({"kind": "bridge", "c": [10.0, 5.0], "along": "x"})
        self.assertAlmostEqual(x1 - x0, 1.0)
        self.assertAlmostEqual(y1 - y0, 2 * T.BRIDGE_HALF / T.GRID)

    def test_a_plate_takes_its_part(self):
        x0, y0, x1, y1 = T.plate_rect({"kind": "built", "c": [0.0, 0.0], "part": [8.0, 16.0]})
        self.assertAlmostEqual(x1 - x0, 0.5)
        self.assertAlmostEqual(y1 - y0, 1.0)

    def test_only_laid_pads_and_kind_plates_make_items(self):
        surface = {"plates": {"1": {"kind": "built", "f": 1.0, "c": [0, 0]}, "2": {"f": 1.0, "c": [0, 0]}, "3": {"kind": "bridge", "f": 2.0, "c": [5, 5], "along": "y"}},
                   "house_pads": {"list": [{"laid": False, "centre": [0, 0], "half": [1, 1], "levels": {"9": 1.0}}]}}
        plates, decks, pads = T.world_items(surface)
        self.assertEqual(([i.room for i in plates], [i.room for i in decks], pads), (["1"], ["3"], []))
        self.assertEqual(decks[0].thick, T.DECK_THICKNESS)


class Terraces(unittest.TestCase):
    """FIX.719: a miniature's rooms side by side are ONE plate at the terrace level; two rooms at one floor outside a terrace still fight."""

    def run_pass(self, surface, stands=None):
        lat = lattice()
        plates, decks, pads = T.world_items(surface, stands)
        hits = T.Hits()
        land = np.full(lat.shape if hasattr(lat, "shape") else (16, 16), -50.0, np.float32)
        T.world_pass(hits, lat, land, np.zeros(land.shape, np.uint16), np.zeros(1, np.float32), plates, decks, pads, GAP, T.terrace_of(surface))
        return hits.settle()

    def pair(self, terraces):
        return {"plates": {"1": {"kind": "built", "f": 3.0, "c": [0.5, 0.5], "part": [16, 16]}, "2": {"kind": "built", "f": 3.0, "c": [0.5, 0.5], "part": [16, 16]}},
                "terraces": {"list": terraces}}

    def test_members_of_one_terrace_are_one_surface(self):
        out = self.run_pass(self.pair([{"rooms": ["1", "2"], "level": 3.0}]))
        self.assertEqual((out["plate_vs_plate"], out["pad_vs_plate"]), ({}, {}))

    def test_two_rooms_at_one_floor_outside_a_terrace_still_count(self):
        self.assertEqual(sorted(self.run_pass(self.pair([]))["plate_vs_plate"]), ["1", "2"])
        self.assertEqual(sorted(self.run_pass(self.pair([{"rooms": ["1", "9"], "level": 3.0}]))["plate_vs_plate"]), ["1", "2"])

    def test_a_room_is_compared_where_it_stands(self):
        surface = self.pair([])
        stands = T.stands_of({"1": {"floor": 3.0, "stand": 7.0}, "2": {"floor": 3.0}, "3": {"floor": 1.0, "stand": 1.0}})
        self.assertEqual(stands, {"1": 7.0})
        self.assertEqual(self.run_pass(surface, stands)["plate_vs_plate"], {})


if __name__ == "__main__":
    unittest.main()
