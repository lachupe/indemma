"""tools/massifs.py: the hand's massifs (FEAT.71) -- plateaus parted by cut faces.

A synthetic row of rooms pins lay()'s rules: two massif rooms with no exit between them and floors 10 apart meet in a cut face that
wanders off their cell line; a walked pair has no cut on its side; the stand areas keep the solved land; a room's plateau is its own
plane; the land rises over another room's stand area no faster than the cone; the overlay's `off` entries are not drawn.

    python3 -m unittest tests/test_massifs.py
"""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.planes import massifs  # noqa: E402
from bake.planes import planes_join  # noqa: E402
from bake.water import fall_cliff  # noqa: E402

BOX = {"west": 0, "north": 4}


def room(rid, x, y, f, exits=(), tall=1):
    return rid, {"id": rid, "rect": (x - 0.5, y - 0.5 - (tall - 1) / 2.0, 1.0, float(tall)), "cx": float(x), "cy": float(y), "exits": list(exits), "f": f}


class FallSides(unittest.TestCase):
    """A massif room's step into a fall: a cliff right past the side's line, nothing raised, the land beyond its reach untouched."""

    def setUp(self):
        xs = np.arange(-6.0, 7.0, 0.125)
        self.ex, self.ny = np.meshgrid(xs, xs)
        self.rect = (-0.5, -0.5, 1.0, 1.0)
        self.h = np.full(self.ex.shape, 95.0)       # a high shoulder round a plateau at 100
        self.out = fall_cliff.land(self.h, self.ex, self.ny, self.rect, {"n", "e", "w"}, 100.0, np.zeros(self.ex.shape, bool))

    def test_it_only_lowers_the_land(self):
        self.assertTrue((self.out <= self.h).all())

    def test_the_land_right_past_a_drop_stands_well_under_the_plateau(self):
        for x, y in ((0.0, 0.625), (0.625, 0.0), (-0.625, 0.0)):
            k = np.unravel_index(np.argmin((self.ex - x) ** 2 + (self.ny - y) ** 2), self.ex.shape)
            self.assertLessEqual(self.out[k], 100.0 - fall_cliff.DROP)

    def test_the_room_and_the_side_with_no_drop_keep_their_land(self):
        inside = (abs(self.ex) <= 0.5) & (abs(self.ny) <= 0.5)
        self.assertTrue((self.out[inside] == self.h[inside]).all())
        k = np.unravel_index(np.argmin(self.ex ** 2 + (self.ny + 1.0) ** 2), self.ex.shape)
        self.assertEqual(self.out[k], self.h[k])

    def test_held_land_and_land_past_the_reach_stay(self):
        held = self.ny > 0.5
        out = fall_cliff.land(self.h, self.ex, self.ny, self.rect, {"n"}, 100.0, held)
        self.assertTrue((out[held] == self.h[held]).all())
        far = (fall_cliff.REACH + fall_cliff.EASE) / 16.0 + 0.5
        self.assertTrue((self.out[self.ny > far] == self.h[self.ny > far]).all())

    def test_a_flat_platform_is_level_to_its_lines_but_a_walk(self):
        rough = self.h + 3.0 * np.sin(self.ex * 7.0)
        walk = (abs(self.ex) < 0.1) & (self.ny < 0.0)
        out = fall_cliff.level(rough, self.ex, self.ny, self.rect, 100.0, walk)
        inside = (abs(self.ex) <= 0.5) & (abs(self.ny) <= 0.5)
        self.assertTrue((out[inside & ~walk] == 100.0).all())
        self.assertTrue((out[walk] == rough[walk]).all())
        self.assertTrue((out[~inside] == rough[~inside]).all())

    def test_only_a_step_into_a_fall_is_a_drop(self):
        exits = [("north", ["f"], []), ("east", ["r"], []), ("west", ["f"], ["NO_EXIT"]), ("down", ["f"], [])]
        self.assertEqual(fall_cliff.letters(exits, {"f"}), {"n"})

    def test_a_lone_point_past_the_edge_is_no_tooth(self):
        ex, ny = self.ex.copy(), self.ny.copy()
        k = np.unravel_index(np.argmin((ex - 0.0) ** 2 + (ny - 0.625) ** 2), ex.shape)
        ny[k] = 0.25                                # the wandering line carries one point of the land past the north line onto the rect
        low = np.full(ex.shape, 60.0)
        out = fall_cliff.level(low, ex, ny, self.rect, 100.0, np.zeros(ex.shape, bool))
        self.assertEqual(out[k], 60.0)


RELIEF = 2.0


class FallsAreAir(unittest.TestCase):
    """A fall holds no land: what raises land late (a hand's horn) raises none in its cell, and a massif room's drop stays cut under it."""

    def setUp(self):
        self.box = {"west": 0, "north": 10}
        fall = {"name": "Falling down a Cliff", "desc": "You fall.", "exits": []}
        top = {"name": "A Peak", "desc": "", "exits": [("north", ["2"], [])]}
        self.inputs = {"deathtraps": ["2"], "map": {"1": top, "2": fall},
                       "specs": [{"id": "1", "rect": (4.5, 4.5, 1.0, 1.0)}, {"id": "2", "rect": (4.5, 5.5, 1.0, 1.0)}]}
        self.shape = (16 * fall_cliff.FINE, 16 * fall_cliff.FINE)
        self.rows = {"1": {"floor": 100.0}, "2": {"floor": 100.0}}

    def cell(self, x, y):
        f = fall_cliff.FINE
        return (self.box["north"] - y) * f + f // 2, (x - self.box["west"]) * f + f // 2

    def test_the_air_is_the_falls_whole_cell(self):
        air = fall_cliff.air_cells(self.shape, self.box, self.inputs)
        self.assertEqual(int(air.sum()), fall_cliff.FINE ** 2)
        self.assertTrue(air[self.cell(5, 6)])
        self.assertFalse(air[self.cell(5, 5)])

    def test_land_raised_over_a_drop_is_cut_again_but_the_room_and_held_land_stay(self):
        fine = np.full(self.shape, 100.0, np.float32)
        held = np.zeros(self.shape, bool)
        keep = self.cell(3, 7)
        held[keep] = True
        cut = fall_cliff.cut_again(fine, self.box, self.inputs, self.rows, {"1"}, held)
        self.assertLessEqual(fine[self.cell(5, 6)], 100.0 - fall_cliff.DROP)
        self.assertEqual(fine[self.cell(5, 5)], 100.0)
        self.assertEqual(fine[keep], 100.0)
        self.assertTrue(cut[self.cell(5, 6)])

    def test_a_ridge_the_cut_crosses_leaves_no_top_of_its_own(self):
        """LH.H2 at 38005: the cut across an arete left its far piece a second top in front of the cliff."""
        h = np.full((9, 15), 100.0)
        h[4, :] = 120.0                     # a ridge running out of the band at 120
        h[4, 5:9] = 150.0                   # the piece left standing on it
        band = np.zeros(h.shape, bool)
        band[1:8, 3:12] = True
        out = planes_join.lower_lone_tops(h, band, RELIEF)
        self.assertLessEqual(out[4, 5:9].max(), 120.0 + RELIEF)
        self.assertTrue((out <= h).all())
        self.assertTrue((out[~band] == h[~band]).all())

    def test_land_rising_out_of_the_band_keeps_its_slope(self):
        h = np.tile(np.linspace(100.0, 160.0, 15), (9, 1))      # a far wall: it rises on past the band
        band = np.zeros(h.shape, bool)
        band[:, 3:12] = True
        self.assertTrue((planes_join.lower_lone_tops(h, band, RELIEF) == h).all())

    def test_small_relief_in_the_band_stays(self):
        h = np.full((9, 15), 100.0)
        h[4, 7] = 100.0 + RELIEF
        band = np.ones(h.shape, bool)
        band[0, :] = False
        self.assertTrue((planes_join.lower_lone_tops(h, band, RELIEF) == h).all())

    def test_a_room_with_no_drop_is_not_cut(self):
        fine = np.full(self.shape, 100.0, np.float32)
        self.inputs["map"]["1"]["exits"] = []
        cut = fall_cliff.cut_again(fine, self.box, self.inputs, self.rows, {"1"}, np.zeros(self.shape, bool))
        self.assertFalse(cut.any())


class Synthetic(unittest.TestCase):
    def setUp(self):
        # a row of rooms at y = 1: A (x 1, three cells tall, floor 10), B (x 2, three cells tall, floor 20, no exit to A), C (x 3,
        # floor 20.5, walked from B), D (x 4, floor 0, not in the massif: the cone holds off it)
        rows = [room("1", 1, 1, 10.0, tall=3), room("2", 2, 1, 20.0, [("east", ["3"], [])], tall=3), room("3", 3, 1, 20.5, [("west", ["2"], [])]),
                room("4", 4, 1, 0.0)]
        self.info = dict(rows)
        entry = {"id": "MS.T", "style": "sheer", "rooms": ["1", "2", "3"], "reason": "test", "author": "test", "made": "2026-10-20"}
        inputs = {"specs": [{"id": k, "rect": r["rect"]} for k, r in rows]}
        self.st = massifs.prepare([entry], inputs, BOX)[0]
        st = self.st
        j0, j1, i0, i1 = st.win
        jj, ii = np.mgrid[j0:j1, i0:i1]
        ex = BOX["west"] - 0.5 + (ii + 0.5) / 8.0
        ny = BOX["north"] + 0.5 - (jj + 0.5) / 8.0
        # the solved land: each room's floor round its middle, eased between (a rounded bank, as the stage leaves it)
        h = np.zeros(ex.shape)
        wsum = np.zeros(ex.shape)
        for rid, r in self.info.items():
            w = np.exp(-((ex - r["cx"]) ** 2 + (ny - r["cy"]) ** 2) / 0.12)
            h += w * r["f"]
            wsum += w
        self.h = (h / np.maximum(wsum, 1e-9)).astype(np.float32)
        for rid, r in self.info.items():
            stand = (np.abs(ex - r["cx"]) < 0.2) & (np.abs(ny - r["cy"]) < 0.2)
            st.owner[stand] = rid
            self.h[stand] = r["f"]
            st.planes[rid] = (r["f"], 0.0, 0.0)
            st.info[rid] = r
        st.seen[:] = True
        self.ex, self.ny = ex, ny
        self.new, self.bits, self.label, self.rep = massifs.lay(st, self.h)

    def cut_columns(self, x_line):
        """The columns of the points whose east cut lies within half a cell of the cell line x = x_line, along the rooms' side."""
        near = (np.abs(self.ex - x_line) < 0.5) & (np.abs(self.ny - 1.0) < (1.45 if x_line < 2.0 else 0.45))
        return set(np.nonzero(near & ((self.bits & 1) > 0))[1].tolist())

    def test_a_cut_face_between_two_plateaus(self):
        cols = self.cut_columns(1.5)
        self.assertTrue(cols, "no cut between A (10) and B (20)")
        self.assertGreater(len(cols), 1, "the face runs on one column: a straight line, not wandering")
        self.assertTrue(any(k.startswith("1|2") for k in self.rep["faces"]), self.rep["faces"])

    def test_no_cut_on_a_walked_side(self):
        self.assertFalse(self.cut_columns(2.5), "a cut on the walked side between B and C")
        self.assertIn("2|3", self.rep["walked_pairs"])

    def test_stand_areas_keep_the_solved_land(self):
        stand = self.st.owner != ""
        self.assertTrue(np.allclose(self.new[stand], self.h[stand]))

    def test_plateau_is_the_room_plane(self):
        m = (self.label == "1") & (self.st.owner == "") & (np.abs(self.ex - 1.2) < 0.15) & (np.abs(self.ny - 1.0) < 0.3)
        self.assertTrue(m.any())
        self.assertTrue(np.allclose(self.new[m], 10.0, atol=0.05), self.new[m])

    def test_cone_off_another_rooms_stand(self):
        d_o = massifs.dist_points(self.st.owner == "4", 40) * massifs.UNIT
        mine = (self.label != "4") & (self.st.owner != "4") & (d_o < massifs.CONE_REACH * massifs.UNIT)
        cone = massifs.CONE * d_o[mine]
        self.assertTrue(np.all(self.new[mine] <= np.maximum(self.h[mine], cone) + 0.05), "the massif rose over D faster than the cone")


class Flat(unittest.TestCase):
    def test_a_flat_massif_lays_its_room_level_at_the_floor(self):
        # MAPEDIT.752: a room whose plane is tilted; with `flat` its cell is one level plateau at its floor, nothing over it
        rid, r = room("1", 1, 1, 50.0)
        for flat, expect_tilt in ((False, True), (True, False)):
            entry = {"id": "MS.T", "style": "sheer", "rooms": ["1"], "reason": "test", "author": "test", "made": "2026-11-22", "flat": flat}
            st = massifs.prepare([entry], {"specs": [{"id": rid, "rect": r["rect"]}]}, BOX)[0]
            j0, j1, i0, i1 = st.win
            jj, ii = np.mgrid[j0:j1, i0:i1]
            ex = BOX["west"] - 0.5 + (ii + 0.5) / 8.0
            ny = BOX["north"] + 0.5 - (jj + 0.5) / 8.0
            h = np.full(ex.shape, 30.0, np.float32)
            st.planes[rid] = (50.0, -0.5, 0.0)          # tilted: 0.5 a unit down east
            st.info[rid] = r
            st.seen[:] = True
            new, _bits, label, _rep = massifs.lay(st, h)
            m = (label == rid) & (st.owner == "") & (np.abs(ny - 1.0) < 0.3) & (np.abs(ex - 1.0) < 0.35)
            self.assertTrue(m.any())
            if expect_tilt:
                self.assertGreater(float(new[m].max()) - float(new[m].min()), 1.0)
            else:
                self.assertTrue(np.allclose(new[m], 50.0, atol=0.05), new[m])


class Overlay(unittest.TestCase):
    def test_off_entries_are_not_drawn(self):
        doc = {"massifs": [{"id": "MS.1", "style": "sheer", "rooms": ["1"], "reason": "r", "author": "a", "made": "m"},
                           {"id": "MS.2", "style": "sheer", "rooms": ["2"], "reason": "r", "author": "a", "made": "m", "off": True}]}
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump(doc, f)
        try:
            self.assertEqual([e["id"] for e in massifs.load(f.name)], ["MS.1"])
        finally:
            os.unlink(f.name)

    def test_the_shipped_overlay_is_valid(self):
        entries = massifs.load(massifs.OVERLAY)
        self.assertIn("MS.1", [e["id"] for e in entries])
        for e in entries:
            self.assertIn(e["style"], massifs.STYLES)


if __name__ == "__main__":
    unittest.main()
