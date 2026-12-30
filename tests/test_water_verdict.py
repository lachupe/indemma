"""bake/water/water_verdict.py (water track S1): each rule's fault function on made-up grids, failing before and passing after, with no
map numbers. The shipped land's faults are counted by the verify, not here."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.water import water_verdict as V  # noqa: E402
from bake.water import outlines  # noqa: E402
from bake.shared import land_codecs  # noqa: E402

BOX = {"west": 0, "east": 5, "south": -5, "north": 2}
LEVELS = np.array([np.nan, 5.0], np.float32)       # reach 1 stands at 5


def grid(rows=40, cols=40, land=4.0):
    return np.full((rows, cols), land, np.float16), np.zeros((rows, cols), np.int32)


class LeftRun(unittest.TestCase):
    def test_a_run_the_passes_left_is_broken_by_one_point_of_its_own_water(self):
        final = np.zeros((24, 24), np.int32)
        final[9:14, 3:11] = 1
        land = np.zeros(final.shape, np.float16)
        sheet = np.full(final.shape, 0.3, np.float32)
        exempt = np.zeros(final.shape, bool)
        self.assertEqual([("h", 9, 3, 8)], V.outline_faults(final > 0)["runs"])
        points, _ = outlines.break_left(land, final, sheet, exempt.copy(), exempt)
        self.assertEqual(1, points)
        self.assertEqual([], V.outline_faults(final > 0)["runs"])
        self.assertGreaterEqual(float(land[final == 0].max()), 0.39)


class Bank(unittest.TestCase):
    def test_a_river_beside_land_under_its_level_is_a_fault_until_the_land_rises(self):
        land, labels = grid()
        labels[:, 18:22] = 1
        land[labels > 0] = 3.0
        faults = V.bank_faults(land, labels, LEVELS)
        self.assertTrue(faults)
        reach = int(V.BANK_REACH / V.POINT_UNITS)
        self.assertTrue(all(abs(i - 20) <= reach + 2 for _j, i, _d in faults))      # only land within the reach
        self.assertFalse(any(i < 18 - reach or i >= 22 + reach for _j, i, _d in faults))
        land[:, :18] = 5.5
        land[:, 22:] = 5.5
        self.assertEqual(V.bank_faults(land, labels, LEVELS), [])

    def test_land_beyond_the_reach_may_fall_away(self):
        land, labels = grid()
        labels[:, 18:22] = 1
        reach = int(V.BANK_REACH / V.POINT_UNITS)
        land[:, :] = 6.0
        land[:, :18 - reach - 1] = 0.0
        self.assertEqual(V.bank_faults(land, labels, LEVELS), [])

    def test_an_exempt_point_is_left_to_its_rule(self):
        land, labels = grid()
        labels[10:12, 10:12] = 1
        exempt = np.ones(land.shape, bool)
        self.assertTrue(V.bank_faults(land, labels, LEVELS))
        self.assertEqual(V.bank_faults(land, labels, LEVELS, exempt=exempt), [])

    def test_the_shore_ring_is_over_the_sheet(self):
        land, labels = grid(land=6.0)
        labels[10:14, 10:14] = 1
        self.assertEqual(V.shore_faults(land, labels, LEVELS), [])
        land[9, 10] = 4.0
        self.assertEqual([(j, i) for j, i, _ in V.shore_faults(land, labels, LEVELS)], [(9, 10)])

    def test_one_measure_of_a_drop_for_the_bank_pass_and_the_verdict_in_r1_and_r2(self):
        from bake.water import banks
        land = np.full((40, 60), 5.0 - V.DROP_MOST - 0.1, np.float16)         # a ledge: the sheet stands over the land by more than a drop
        labels = np.zeros((40, 60), np.int32)
        labels[:, 28:32] = 1
        sheet = np.where(labels > 0, np.float32(5.0), np.float32(np.nan))
        levels = np.array([np.nan, 5.0], np.float32)
        found = {"R1": V.bank_faults(land, labels, levels, sheet=sheet), "R2": V.shore_faults(land, labels, levels, sheet=sheet),
                 "R3": {"runs": [], "corners": []}, "R4": {"clear": [], "dry": []}, "R5": [], "R6": {}, "R7": {}, "R8": [], "R9": [], "R10": {}}
        counts = V.counts(found)
        self.assertEqual((counts["R1"], counts["R2"]), (0, 0))
        self.assertGreater(counts["R1 ledge"], 0)
        self.assertGreater(counts["R2 ledge"], 0)
        self.assertEqual(banks.settle(land, labels, sheet, np.zeros(land.shape, bool))["raised"], 0)      # the bank pass builds nothing there
        self.assertEqual(V.over_drop(5.0, 5.0 - V.DROP_MOST - 0.1).item(), True)
        self.assertEqual(V.over_drop(5.0, 5.0 - V.DROP_MOST + 0.1).item(), False)

    def test_a_float16_rounding_under_the_sheet_is_no_fault_but_a_real_deficit_is(self):
        land, labels = grid(land=5.0)
        labels[:, 10:14] = 1
        levels = np.array([np.nan, 0.2815], np.float32)
        land = np.where(labels > 0, np.float16(0.0), np.float16(0.28076)).astype(np.float16)      # 3 steps under 0.2815: held land rounded
        self.assertEqual(V.bank_faults(land, labels, levels), [])
        self.assertEqual(V.shore_faults(land, labels, levels), [])
        land = np.where(labels > 0, np.float16(0.0), np.float16(0.2)).astype(np.float16)
        self.assertTrue(V.bank_faults(land, labels, levels))
        self.assertTrue(V.shore_faults(land, labels, levels))

    def test_the_reach_is_one_named_threshold(self):
        land, labels = grid()
        labels[20, 20] = 1
        few = V.bank_faults(land, labels, LEVELS, reach=4.0)
        many = V.bank_faults(land, labels, LEVELS, reach=12.0)
        self.assertLess(len(few), len(many))


class Beds(unittest.TestCase):
    def test_a_bed_not_under_its_sheet_is_a_fault(self):
        land, labels = grid(land=9.0)
        labels[5:8, 5:8] = 1
        land[labels > 0] = 4.9
        self.assertEqual(len(V.bed_faults(land, labels, LEVELS)), 9)
        land[labels > 0] = 5.0 - V.SHEET_BED - 0.1
        self.assertEqual(V.bed_faults(land, labels, LEVELS), [])


class Outline(unittest.TestCase):
    def test_a_straight_edge_on_a_cell_line_is_a_run_and_a_wandering_one_is_not(self):
        wet = np.zeros((48, 48), bool)
        wet[8:30, 10:16] = True                      # edges at columns 10 and 16, not cell lines (8, 16: 16 is one)
        wet[8:30, 10:20] = True
        runs = V.outline_faults(wet)["runs"]
        self.assertFalse(any(a == "v" and x == 10 for a, x, _s, _n in runs))
        wet[:, :] = False
        wet[8:30, 8:20] = True                       # the west edge on the line x = 8
        runs = V.outline_faults(wet)["runs"]
        self.assertTrue(any(a == "v" and x == 8 and n >= V.STRAIGHT_RUN for a, x, _s, n in runs))
        for j in range(8, 30):                       # the same edge wandering in and out by two points
            wet[j, 8:10] = (j // 3) % 2 == 0
        runs = V.outline_faults(wet)["runs"]
        self.assertFalse(any(a == "v" and x == 8 and n >= V.STRAIGHT_RUN for a, x, _s, n in runs))

    def test_a_square_corner_on_a_cell_corner_is_a_fault_and_a_round_one_is_not(self):
        wet = np.zeros((48, 48), bool)
        wet[16:30, 16:30] = True
        self.assertIn((16, 16), V.outline_faults(wet)["corners"])
        wet[16, 16:19] = False
        wet[17, 16] = False
        wet[18, 16] = False
        wet[16:19, 16] = False
        self.assertNotIn((16, 16), V.outline_faults(wet)["corners"])

    def test_polish_breaks_a_run_and_a_corner_without_a_bank_under_the_sheet(self):
        final = np.zeros((64, 64), np.int32)
        final[16:48, 16:48] = 1
        land = np.full(final.shape, 4.0, np.float16)
        sheet = np.where(final > 0, 5.0, 0.0).astype(np.float32)
        keep = np.zeros(final.shape, bool)
        self.assertTrue(V.outline_faults(final > 0)["runs"])
        report = outlines.polish(land, final, sheet, keep)
        self.assertEqual(report["left"], 0)
        self.assertEqual(V.outline_faults(final > 0), {"runs": [], "corners": []})
        let_go = (sheet > 0) & (final == 0)
        self.assertTrue(let_go.any())
        self.assertTrue((land[let_go] >= 5.0).all())
        self.assertTrue(final[32, 32] > 0)

    def test_polish_leaves_the_kept_points_and_a_narrow_water(self):
        final = np.zeros((64, 64), np.int32)
        final[16:48, 16:20] = 1                       # four points wide: nothing can be let go and keep OUTLINE_LEFT behind
        land = np.full(final.shape, 4.0, np.float16)
        sheet = np.where(final > 0, 5.0, 0.0).astype(np.float32)
        outlines.polish(land, final, sheet, np.zeros(final.shape, bool))
        self.assertTrue((final[24:40, 16:20] > 0).any(axis=1).all())      # (its square corners may go, some water stays along its length)


class Channel(unittest.TestCase):
    # two rooms of water side by side, west and east, a river running through both (BOX: cell x 1 is points 8..16, x 2 is 16..24; y 0 is rows 16..24)
    PLATES = {"1": {"c": [1.0, 0.0], "water": 5.0, "f": 5.0}, "2": {"c": [2.0, 0.0], "water": 5.0, "f": 5.0}}

    def river(self, width):
        wet = np.zeros((40, 40), bool)
        wet[20 - width // 2:20 - width // 2 + width, 6:26] = True
        return wet

    def test_rooms_side_by_side_are_linked(self):
        links = V.water_links(self.PLATES, BOX, (40, 40))
        self.assertEqual([(a, b) for a, b, _, _ in links], [("1", "2")])

    def test_a_river_cut_across_is_apart_and_one_narrowed_is_narrow(self):
        wet = self.river(5)
        self.assertEqual(V.channel_faults(wet, self.PLATES, BOX), {"apart": [], "narrow": []})
        cut = wet.copy()
        cut[:, 16] = False
        self.assertEqual(V.channel_faults(cut, self.PLATES, BOX)["apart"], [("1", "2")])
        thread = wet.copy()
        thread[:, 15:18] = False
        thread[20, 15:18] = True                      # one point across: joined, but under CHANNEL_LEAST
        self.assertEqual(V.channel_faults(thread, self.PLATES, BOX)["narrow"], [("1", "2")])

    def test_a_pair_with_a_marsh_room_is_not_judged(self):
        cut = self.river(5)
        cut[:, 16] = False
        self.assertEqual(V.channel_faults(cut, self.PLATES, BOX, marsh={"1"}), {"apart": [], "narrow": []})
        self.assertEqual(V.channel_faults(cut, self.PLATES, BOX)["apart"], [("1", "2")])

    def test_the_channel_half_width_about_any_line_is_neither_apart_nor_narrow(self):
        rows, columns = np.mgrid[0:40, 0:40]
        for from_row, to_row in ((19.5, 19.5), (19.0, 19.0), (17.5, 21.5), (21.3, 18.2)):
            along = np.clip((columns - 11.5) / 9.0, 0.0, 1.0)
            away = np.hypot(columns - (11.5 + 9.0 * along), rows - (from_row + (to_row - from_row) * along))
            wet = away <= V.CHANNEL_HALF / V.POINT_UNITS
            wet[16:24, 8:12] = True
            wet[16:24, 20:24] = True
            self.assertEqual(V.channel_faults(wet, self.PLATES, BOX), {"apart": [], "narrow": []}, (from_row, to_row))

    def test_a_rill_narrower_than_the_least_is_joined_at_its_own_width(self):
        self.assertEqual(V.channel_faults(self.river(2), self.PLATES, BOX), {"apart": [], "narrow": []})

    def test_the_polish_never_parts_or_narrows_the_channel(self):
        wet = self.river(5)
        links = V.water_links(self.PLATES, BOX, wet.shape)
        drop = np.zeros(wet.shape, bool)
        drop[:, 16] = True                            # a cut across the river: given back
        drop[2, 2] = True                             # far from the channel's window: still let go
        outlines.channel_guard(wet, drop, links)
        self.assertFalse(drop[16:24, 16].any())
        self.assertTrue(drop[2, 2])
        final = np.where(self.river(6), 1, 0).astype(np.int32)        # six points along a cell line: the polish may take one side in
        land = np.full(final.shape, 4.0, np.float16)
        sheet = np.where(final > 0, 5.0, 0.0).astype(np.float32)
        outlines.polish(land, final, sheet, np.zeros(final.shape, bool), links=links)
        self.assertEqual(V.channel_faults(final > 0, self.PLATES, BOX), {"apart": [], "narrow": []})

    def test_water_narrower_than_the_keep_is_left_to_the_stream(self):
        final = np.where(self.river(outlines.CHANNEL_KEEP - 1), 1, 0)
        self.assertTrue(outlines.thin_water(final)[20, 6:26].all())
        final = np.where(self.river(outlines.CHANNEL_KEEP), 1, 0)
        self.assertFalse(outlines.thin_water(final)[20, 10:22].any())


class Decks(unittest.TestCase):
    PLATES = {"1": {"kind": "bridge", "f": 10.0, "c": [0.0, 1.0], "along": "y"}}

    def test_land_near_the_deck_is_a_fault_and_land_a_clearance_under_is_not(self):
        land, labels = grid(land=10.0 - V.DECK_CLEAR - 0.25)
        wet = labels > 0
        self.assertEqual(V.deck_faults(land, wet, BOX, self.PLATES)["clear"], {})
        land[11, 3] = 10.0 - 0.15                    # the old FIX.293 clearance is a fault now
        self.assertEqual(list(V.deck_faults(land, wet, BOX, self.PLATES)["clear"]), ["1"])

    def test_water_in_the_footprint_is_no_fault_and_the_walked_ends_are_left(self):
        land, labels = grid(land=10.0)
        labels[8:16, 0:8] = 1
        self.assertEqual(V.deck_faults(land, labels > 0, BOX, self.PLATES)["clear"], {})
        land, labels = grid(land=10.0 - 3)
        land[8, :] = 10.0 - V.WALK_CLEAR - 0.01      # the north end strip of a bridge along y, under the deck's underside (B8: not 0.02 under its top)
        self.assertEqual(V.deck_faults(land, labels > 0, BOX, self.PLATES)["clear"], {})
        land[8, :] = 10.0                            # at the deck's top itself it fights the deck (FIX.525: one walking surface)
        self.assertEqual(list(V.deck_faults(land, labels > 0, BOX, self.PLATES)["clear"]), ["1"])

    def test_earth_under_a_dock_below_its_water_is_a_fault(self):
        plates = {"2": {"f": 8.0, "c": [0.0, 1.0], "deck": 10.0}}
        land, labels = grid(land=8.0)
        self.assertEqual(list(V.deck_faults(land, labels > 0, BOX, plates, dock_levels={"2": 9.5})["dry"]), ["2"])
        self.assertEqual(V.deck_faults(land, labels > 0, BOX, plates, dock_levels={"2": 7.0})["dry"], {})


class Docks(unittest.TestCase):
    """S8: a dock is a deck over water: water under it but its last units at the land, none of the land inside the slab."""

    def test_a_deck_high_over_its_water_still_has_water_under_it(self):
        # FIX.481 (17243 A Landing): the deck 0.5 over the dock's level, its reach's shipped level lower; let down from the top alone (to 9.4)
        # the land stood over that reach's level, every point dry, earth under the planks (R4 dry)
        plates = {"2": {"f": 8.0, "c": [2.5, -1.0], "deck": 10.0}}
        doc = {"docks": [{"room": "2", "reach": 1, "floor": 10.0, "level": 9.5}], "reaches": [{"id": 1, "level": 9.35}], "steps": [], "rooms": {}}
        land, labels = grid(land=12.0)
        j0, j1, i0, i1 = V._points_of(V._rect(plates["2"]), BOX, land.shape)
        labels[:, i0 + 1:] = 1
        land[:, i0 + 1:] = 5.0
        labels[j0:j1, i0:i1] = 0
        land[j0:j1, i0:i1] = 12.0                    # the dock's own ground high: let down to the cap
        V.decks(land, labels, BOX, plates, doc)
        self.assertEqual(V.deck_faults(land, labels > 0, BOX, plates, dock_levels={"2": 9.5}), {"clear": {}, "dry": {}})

    def test_the_footprint_is_water_but_the_end_at_the_land(self):
        plates = {"2": {"f": 8.0, "c": [2.5, -1.0], "deck": 10.0}}
        doc = {"docks": [{"room": "2", "reach": 1, "floor": 10.0, "level": 9.5}]}      # (a dock's top stands 0.5 over its water: every dock of the map; its land end rests 0.4 under the top)
        land, labels = grid(land=12.0)               # high land everywhere
        j0, j1, i0, i1 = V._points_of(V._rect(plates["2"]), BOX, land.shape)
        labels[:, i0 + 1:] = 1                       # water north, south and east of the dock's cell, land to its west
        labels[j0:j1, i0:i1] = 0
        land[:, i0 + 1:] = 5.0
        made = V.decks(land, labels, BOX, plates, doc)
        self.assertGreater(made["2"], 0)
        self.assertEqual((plates["2"]["kind"], plates["2"]["f"]), ("deck", 10.0))
        self.assertNotIn("deck", plates["2"])
        self.assertEqual(V.deck_faults(land, labels > 0, BOX, plates, dock_levels={"2": 9.5}), {"clear": {}, "dry": {}})
        self.assertTrue((labels[j0:j1, i1 - 1] == 1).all() and (labels[j0:j1, i0 + 2] == 1).all(), "the water side is water")
        self.assertTrue((labels[j0:j1, i0] == 0).all(), "the land end stays dry")
        wet_in = labels[j0:j1, i0:i1] > 0
        self.assertTrue((land[j0:j1, i0:i1][wet_in].astype(np.float64) <= 9.5 - V.SHEET_BED + 0.01).all(), "its bed is under the sheet")

    def test_the_dock_bed_is_under_the_reachs_shipped_level_not_the_docks_copy(self):
        # b9, the Sirannon's streambed: the dock's copy of the level stood 0.008 over the reach's, and the bed made under it was 0.007 short (R8)
        plates = {"2": {"f": 8.0, "c": [2.5, -1.0], "deck": 10.0}}
        doc = {"docks": [{"room": "2", "reach": 1, "floor": 10.0, "level": 9.708}], "reaches": [{"id": 1, "level": 9.7}], "steps": [], "rooms": {}}
        land, labels = grid(land=12.0)
        j0, j1, i0, i1 = V._points_of(V._rect(plates["2"]), BOX, land.shape)
        labels[:, i0 + 1:] = 1
        labels[j0:j1, i0:i1] = 0
        land[:, i0 + 1:] = 5.0
        V.decks(land, labels, BOX, plates, doc)
        self.assertEqual(V.bed_faults(land.astype(np.float16), labels, np.array([0.0, 9.7], np.float32)), [])

    def test_the_dock_root_meets_higher_land_off_the_cell_line(self):
        # the user's rule, nothing natural on a cell line: a dock filling its cell, higher land beyond its land side (105294 by 105295)
        from bake import straight_faces
        plates = {"2": {"f": 8.0, "c": [2.0, -1.0], "deck": 10.0}, "1": {"f": 14.0, "c": [1.0, -1.0], "class": "hills", "rim": [3.0]}}
        doc = {"docks": [{"room": "2", "reach": 1, "floor": 10.0, "level": 9.7}]}
        land, labels = grid(rows=64, cols=48, land=14.0)
        j0, j1, i0, i1 = V._points_of(V._rect(plates["2"]), BOX, land.shape)
        labels[:, i1:] = 1                           # water east of the dock's cell, land west of it four metres over the deck
        land[:, i1:] = 5.0
        stand = land.copy()
        V.decks(land, labels, BOX, plates, doc)
        runs = straight_faces.faces(land, BOX, plates, np.ones((8, 6), bool))["cell"]
        self.assertEqual([r for r in runs if r["cells"] == [[1, -1], [2, -1]] and r["points"] >= straight_faces.RUN_FAIL], [])
        self.assertLess(float(land[j0:j1, i0 - 2:i0].min()), 14.0, "the root's land let down beyond the side somewhere")
        from bake.water import dock_root
        held = dock_root.keep_mask(land.shape, BOX, plates)
        self.assertTrue((land[held] == stand[held]).all(), "no plate's stand is let down")

    def test_a_dock_deck_stands_its_planks_clear_of_its_water(self):
        # FIX.481 (709 "the pier is still under water"): the deck's top DOCK_OVER over the water, the planks (DECK_THICKNESS) all above it
        from bake.water import water_bake
        from bake.shared import land_codecs
        self.assertGreater(water_bake.DOCK_OVER, land_codecs.DECK_THICKNESS)
        self.assertEqual(water_bake.DOCK_OVER, land_codecs.DECK_OVER_WATER)

    def test_the_dock_root_never_lets_a_bank_down_under_the_sheet_beside_it(self):
        # q2 of 2026-11-03 (105294): the root let the bank, raised by the bank pass, down to the deck's top, under the water beside it
        plates = {"2": {"f": 8.0, "c": [2.0, -1.0], "deck": 10.0}, "1": {"f": 14.0, "c": [1.0, -1.0], "class": "hills", "rim": [3.0]}}
        doc = {"docks": [{"room": "2", "reach": 1, "floor": 10.0, "level": 10.3}], "reaches": [{"id": 1, "level": 10.3}], "steps": [], "rooms": {}}
        land, labels = grid(rows=64, cols=48, land=14.0)
        j0, j1, i0, i1 = V._points_of(V._rect(plates["2"]), BOX, land.shape)
        labels[:, i1:] = 1
        land[:, i1:] = 5.0
        labels[:j0 - 1, :i1] = 1                     # a river along the north of the root's land, its sheet over the deck's top
        land[:j0 - 1, :i1] = 5.0
        V.decks(land, labels, BOX, plates, doc)
        levels = np.array([np.nan, 10.3], np.float32)
        exempt = V.deck_mask(plates, BOX, land.shape)
        self.assertEqual([f for f in V.bank_faults(land, labels, levels, exempt=exempt) if f[0] < j0], [])      # (the dock's own water has no bank here)
        self.assertLess(float(land[j0:j1, i0 - 2:i0].min()), 14.0, "the root still lets the land down")

    def test_clearance_is_the_clients_slab_and_a_margin(self):
        from bake.shared import land_codecs
        self.assertGreaterEqual(V.DECK_CLEAR, land_codecs.DECK_THICKNESS + V.DECK_MARGIN - 1e-9)
        with open(os.path.join(os.path.dirname(__file__), "..", "src", "shared", "map", "land_codecs.gd")) as handle:
            gd = handle.read()
        self.assertIn("const DECK_THICKNESS: float = %r" % land_codecs.DECK_THICKNESS, gd)


class Documents(unittest.TestCase):
    DOC = {"rooms": {"1": 1, "2": 1}, "closed_sides": [["1", "east"]]}

    def test_a_water_room_off_its_reach_level_is_a_fault(self):
        heights = {"rooms": {"1": {"floor": 5.0}, "2": {"floor": 4.2}}}
        self.assertEqual([r for r, _f, _l in V.level_faults(heights, self.DOC, LEVELS)], ["2"])
        heights["rooms"]["2"]["floor"] = 5.0
        self.assertEqual(V.level_faults(heights, self.DOC, LEVELS), [])
        heights["water"] = {"1": 5.0}
        self.assertEqual([r for r, _f, _l in V.level_faults(heights, self.DOC, LEVELS)], ["water"])

    def test_levels_sets_every_water_room_to_its_reach_level_and_the_rule_then_holds(self):
        doc = {"rooms": {"1": 1, "2": 2}, "reaches": [{"id": 1, "sea": True}, {"id": 2}]}
        levels = np.array([np.nan, 5.0, 9.0], np.float32)
        heights = {"rooms": {"1": {"floor": 3.1}, "2": {"floor": 7.0}}}
        plates = {"1": {"f": 3.1, "water": 5.0}, "2": {"f": 7.0, "water": 9.0}}
        self.assertEqual(V.levels(heights, doc, plates, levels), 2)
        self.assertEqual((heights["rooms"]["1"]["floor"], plates["1"]["f"]), (5.0, 5.0))
        self.assertEqual((heights["rooms"]["2"]["floor"], plates["2"]["f"]), (9.0, 9.0))
        self.assertEqual(V.level_faults(heights, doc, levels), [])

    def test_a_dock_is_made_wet_at_its_water_rooms_reach(self):
        doc = {"rooms": {"1": 1}, "reaches": [{"id": 1}], "docks": [{"room": "9", "reach": 1, "level": 5.0, "water_room": "1"}]}
        heights = {"rooms": {"1": {"floor": 5.0}}}
        self.assertEqual(V.level_faults(heights, doc, LEVELS), [])
        doc["docks"][0]["level"] = 9.0                  # the surface stage's reach number, stale once the tiles numbered the reaches again
        self.assertEqual([r for r, _f, _l in V.level_faults(heights, doc, LEVELS)], ["9"])

    def test_a_plate_must_read_its_floor_at_its_centre(self):
        land, _labels = grid(land=4.0)
        plates = {"7": {"f": 4.0, "c": [2.0, -1.0]}, "8": {"f": 4.0, "c": [3.0, -2.0], "water": 4.0}}
        self.assertEqual(V.plate_faults(land, BOX, plates, {}), [])
        land[:, :] = 5.0                                     # the land stepped under it after the plate was written
        self.assertEqual([r for r, _f, _v in V.plate_faults(land, BOX, plates, {})], ["7"])      # a room of water is no plate of the land

    def test_a_closed_side_needs_its_bank_its_letter_and_its_listing(self):
        plates = {"1": {"c": [0.0, 1.0], "part": [16.0, 16.0]}}
        land, _labels = grid(land=5.3)               # 0.3 over the water: a lip
        heights = {"rooms": {"1": {"floor": 5.0, "sides": "FSFF"}}}
        bad = V.closed_faults(land, BOX, plates, heights, self.DOC, LEVELS)
        self.assertEqual([x[:2] for x in bad["bank"]], [("1", "east")])
        self.assertEqual(bad["letter"], [("1", "east")])
        self.assertEqual(bad["listed"], [("1", "east")])
        land[:] = 5.0 + V.CLOSED_BANK + 0.5
        heights = {"rooms": {"1": {"floor": 5.0, "sides": "FCFF", "closed": "e"}}}
        good = V.closed_faults(land, BOX, plates, heights, self.DOC, LEVELS)
        self.assertEqual(good, {"bank": [], "letter": [], "listed": [], "back": []})

    def test_a_bank_without_a_back_is_reported(self):
        plates = {"1": {"c": [0.0, 1.0], "part": [16.0, 16.0]}}
        land, _labels = grid(land=5.0)
        j0, j1, i0, i1 = V._points_of(V._rect(plates["1"]), BOX, land.shape)
        land[j0:j1, i1] = 5.0 + V.CLOSED_BANK
        heights = {"rooms": {"1": {"floor": 5.0, "sides": "FCFF", "closed": "e"}, "3": {"floor": 5.0, "core": [i1 + 2, i1 + 5, j0 + 2, j0 + 5]}}}
        found = V.closed_faults(land, BOX, plates, heights, self.DOC, LEVELS)
        self.assertEqual([x[:2] for x in found.get("back") or []], [("1", "east")], "a crest with a dry room's low ground a point behind it")
        land[j0:j1, i1 + 1:] = 5.0 + V.CLOSED_BANK
        self.assertEqual(V.closed_faults(land, BOX, plates, heights, self.DOC, LEVELS).get("back"), [], "high ground behind the crest")

    def test_the_bank_beside_an_open_river_end_is_measured_without_the_corner_it_joins(self):
        plates = {"1": {"c": [0.0, 1.0], "part": [16.0, 16.0]}}
        land, _labels = grid(land=5.0 + V.CLOSED_BANK + 0.5)
        heights = {"rooms": {"1": {"floor": 5.0, "sides": "FCFF", "closed": "e"}}}
        j0, j1, i0, i1 = V._points_of(V._rect(plates["1"]), BOX, land.shape)
        land[j0:j0 + 3, i1] = 5.0       # the river's own channel turning away through the open end at the side's north corner
        self.assertEqual([x[:2] for x in V.closed_faults(land, BOX, plates, heights, self.DOC, LEVELS)["bank"]], [("1", "east")], "a closed corner holds its bank")
        doc = dict(self.DOC, open_corners=[["1", "east", "north"]])
        self.assertEqual(V.closed_faults(land, BOX, plates, heights, doc, LEVELS)["bank"], [], "an open end's corner is not measured")
        land[j1 - 1, i1] = 5.0          # but a hole at the far end, which no open end joins, still counts
        self.assertEqual([x[:2] for x in V.closed_faults(land, BOX, plates, heights, doc, LEVELS)["bank"]], [("1", "east")])

    def test_open_corners_are_listed_from_the_decider(self):
        def room(x):
            return {"rect": (x, 0.0, 1.0, 1.0), "cx": x + 0.5, "cy": 0.5, "exits": [], "terrain": "RIVER"}
        water = {"1": room(0.0), "2": room(1.0)}
        ends = {"enclosed": set(), "rects": [w["rect"] for w in water.values()], "hand": [[(1.5, 1.0), (1.5, 11.0)]]}
        from bake.water import water_ends
        listed = water_ends.open_corners(V.closed_sides(water, set(), {}, {}, [], ends))
        self.assertIn(["2", "east", "north"], listed)
        self.assertTrue(all(perp in ("north", "south", "west", "east") for _r, _s, perp in listed))
        self.assertEqual(water_ends.open_corners(V.closed_sides(water, set(), {}, {}, [], dict(ends, hand=[]))), [])

    def test_the_decider_closes_a_side_with_no_way_out_and_ships_it(self):
        def room(x, exits):
            return {"rect": (x, 0.0, 1.0, 1.0), "cx": x + 0.5, "cy": 0.5, "exits": exits}
        # two rooms of water side by side, an exit east from 2, the north of both and 1's south open to the hand
        water = {"1": room(0.0, [("east", ["2"], [])]), "2": room(1.0, [("west", ["1"], []), ("east", ["9"], [])])}
        closed = V.closed_sides(water, set(), {}, {}, [("1", "south")])
        sides = {(z["room"], z["side"]) for z in closed}
        self.assertEqual(sides, {("1", "north"), ("1", "west"), ("2", "north"), ("2", "south")})
        self.assertEqual(V.closed_sides(water, {"1", "2"}, {}, {}, []), [], "the sea keeps what it has")
        heights = {"rooms": {"1": {"sides": "FFSF"}, "2": {"sides": "FFFF"}}}
        V.ship_closed(heights, sorted(sides))
        self.assertEqual(heights["rooms"]["1"], {"sides": "CFSC", "closed": "nw"})
        self.assertEqual(heights["rooms"]["2"], {"sides": "CFCF", "closed": "ns"})

    def test_an_open_river_end_is_no_closed_side(self):
        def room(x, terrain="RIVER", exits=()):
            return {"rect": (x, 0.0, 1.0, 1.0), "cx": x + 0.5, "cy": 0.5, "exits": list(exits), "terrain": terrain}
        # a river of two rooms running east out of the mapped rooms: its far end has no room across it
        water = {"1": room(0.0), "2": room(1.0)}
        ends = {"enclosed": {"INDOORS"}, "rects": [w["rect"] for w in water.values()], "hand": []}
        everything = {("1", "north"), ("1", "south"), ("2", "north"), ("2", "south"), ("2", "east")}
        sides = lambda **kw: {(z["room"], z["side"]) for z in V.closed_sides(water, set(), {}, {}, [], dict(ends, **kw))}
        self.assertEqual(sides(), everything | {("1", "west")}, "no course: the old closed rule, water behind a side opens nothing")
        self.assertEqual(sides(), {(z["room"], z["side"]) for z in V.closed_sides(water, set(), {}, {}, [])})
        # a course leaving through the far end opens that side only
        east = [[(2.0, 0.5), (12.0, 0.5)]]
        self.assertEqual(sides(hand=east), (everything | {("1", "west")}) - {("2", "east")})
        self.assertNotIn(("1", "west"), sides(hand=[[(-10.0, 0.5), (0.0, 0.5)]]), "a course ends in the side too")
        self.assertIn(("2", "north"), sides(hand=east), "the banks along the river stay")
        banks = {(z["room"], z["side"]): z["join"] for z in V.closed_sides(water, set(), {}, {}, [], dict(ends, hand=east))}
        self.assertEqual(banks[("2", "north")][1], True, "a bank runs full up to the corner of an open end")
        self.assertEqual({(z["room"], z["side"]): z["join"] for z in V.closed_sides(water, set(), {}, {}, [], ends)}[("2", "north")][1], True,
                         "(closed east side: joined as before)")
        # a course far from the side opens nothing
        self.assertIn(("2", "east"), sides(hand=[[(5.0, 0.5), (12.0, 0.5)]]))
        # a land room across the end closes it again, an enclosed water's end keeps the rule
        self.assertIn(("2", "east"), sides(hand=east, rects=ends["rects"] + [(2.0, 0.0, 1.0, 1.0)]))
        water["2"]["terrain"] = "INDOORS"
        self.assertIn(("2", "east"), sides(hand=east))

    def test_a_fall_has_a_flag_that_is_the_one_decider_and_an_entry(self):
        step = {"upper": 1, "lower": 2, "drop": 3.5, "named": False, "across": True}
        bad = V.fall_faults({"steps": [step]})
        self.assertEqual((bad["flag"], bad["entry"]), ([0], [0]))
        step = dict(step, fall=True)
        self.assertEqual(V.fall_faults({"steps": [step], "falls": [{"upper": 1, "lower": 2}]}), {"flag": [], "entry": []})
        quiet = dict(step, drop=0.4, fall=True)                 # flagged a fall though not one
        self.assertEqual(V.fall_faults({"steps": [quiet]})["flag"], [0])


def river_doc(drops=(1.0,), fall=None):
    """A water.json of reaches 1..n running down in steps of `drops` (reach k+1 `drops[k]` under reach k), 20 points of water each."""
    levels = [10.0]
    for d in drops:
        levels.append(levels[-1] - d)
    steps = [{"upper": k + 1, "lower": k + 2, "drop": d, "named": False, "across": True, "kind": "cascade"} for k, d in enumerate(drops)]
    return {"reaches": [{"id": k + 1, "level": lv} for k, lv in enumerate(levels)], "steps": steps}


def river_labels(n, length=20):
    labels = np.zeros((30, length * n + 10), np.int32)
    for k in range(n):
        labels[10:16, 5 + k * length:5 + (k + 1) * length] = k + 1
    return labels


class Sheet(unittest.TestCase):
    """water_sheet.bin: the bake's one sheet, its shore ring, the file's runs, and the falls (rules R7, R8 as the file shows them)."""

    def sheet_of(self, doc, labels):
        runs, heights = V.sheet_arrays(labels, doc)
        return land_codecs.sheet_points(runs, heights, labels.shape), runs, heights

    def test_a_step_that_is_no_fall_is_a_ramp_never_over_the_water_above_it_nor_under_the_water_below(self):
        doc = river_doc((1.0,))
        labels = river_labels(2)
        (reach, height), _runs, _h = self.sheet_of(doc, labels)
        wet = reach > 0
        self.assertTrue((height[wet] <= 10.0 + V.RISE_MOST + 1e-3).all())
        self.assertTrue((height[wet] >= 9.0 - 1e-3).all())
        row = height[12]
        self.assertTrue((np.diff(row[wet[12]]) <= 1e-3).all(), "the sheet runs down the river, never up")
        self.assertLess(float(row[24]), 10.0 - 0.3)                  # the ramp reaches up from the step

    def test_a_fall_parts_the_sheet_and_each_reach_stays_at_its_level(self):
        doc = river_doc((4.0,))
        labels = river_labels(2)
        (reach, height), _r, _h = self.sheet_of(doc, labels)
        self.assertTrue(np.allclose(height[reach == 1], 10.0, atol=0.01))
        self.assertTrue(np.allclose(height[reach == 2], 6.0, atol=0.01))

    def test_the_shore_ring_is_the_dry_points_beside_the_water_at_the_lowest_sheet_beside_them(self):
        doc = river_doc((1.0,))
        labels = river_labels(2)
        (reach, height), _r, _h = self.sheet_of(doc, labels)
        ring = (reach < 0)
        wet = labels > 0
        near = np.zeros(wet.shape, bool)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy or dx:
                    near |= V._shifted(wet, dy, dx, False)
        self.assertTrue(np.array_equal(ring, near & ~wet), "dry and 8-adjacent to water, and only those")
        for j, i in zip(*np.nonzero(ring)):
            beside = [height[j + dy, i + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if reach[j + dy, i + dx] > 0]
            self.assertAlmostEqual(float(height[j, i]), float(min(beside)), delta=1e-3)

    def test_the_file_round_trips_through_its_bytes(self):
        doc = river_doc((1.0, 0.5))
        labels = river_labels(3)
        runs, heights = V.sheet_arrays(labels, doc)
        raw = land_codecs.encode_sheet(runs, heights)
        back_runs, back_heights = land_codecs.decode_sheet(raw, len(runs), len(heights))
        self.assertTrue(np.array_equal(back_runs, runs))
        self.assertTrue(np.array_equal(back_heights, heights))
        self.assertEqual(len(raw), len(runs) * 16 + len(heights) * 2)
        self.assertEqual(int(runs[:, 2].sum()), len(heights))

    def test_the_bed_is_let_down_under_the_sheet_by_the_one_sheet(self):
        doc = river_doc((1.0,))
        labels = river_labels(2)
        (reach, height), _r, _h = self.sheet_of(doc, labels)
        land = np.full(labels.shape, 20.0, np.float32)
        land[labels > 0] = np.where(labels[labels > 0] == 1, 10.0, 9.0) - V.SHEET_BED       # carved under each reach's own level
        V.sheet_beds(land, labels, doc)
        wet = labels > 0
        self.assertTrue((land[wet] <= height[wet] - V.SHEET_BED + 0.01).all(), "R8: every bed under the shipped sheet")

    def test_a_bed_a_hair_short_is_let_down_whatever_stage_left_it_and_a_held_bed_is_not(self):
        labels = river_labels(1)
        wet = labels > 0
        level = np.float32(10.0)
        for short, kind, lowered in ((0.02, "river", True), (0.5, "river", False), (0.02, "shallow", False)):
            doc = river_doc(())
            doc["reaches"][0]["kind"] = kind
            land = np.full(labels.shape, 20.0, np.float32)
            land[wet] = level - V.SHEET_BED + short
            land = land.astype(np.float16)
            before = land.copy()
            V.sheet_beds(land, labels, doc)
            self.assertEqual(bool((land[wet] < before[wet]).all()), lowered, (short, kind))
            if lowered:
                self.assertEqual(V.bed_faults(land, labels, np.array([0.0, level], np.float32)), [])

    def test_one_decider_marks_the_falls_and_lists_the_curtains(self):
        doc = river_doc((4.0, 0.5))
        doc["steps"][0]["lip"] = [[24, 12]]
        self.assertEqual(V.mark_falls(doc), 1)
        self.assertEqual([s["fall"] for s in doc["steps"]], [True, False])
        self.assertEqual([(f["upper"], f["lower"], f["top"], f["bottom"]) for f in doc["falls"]], [(1, 2, 10.0, 6.0)])
        self.assertEqual(V.fall_faults(doc), {"flag": [], "entry": []})


if __name__ == "__main__":
    unittest.main()
