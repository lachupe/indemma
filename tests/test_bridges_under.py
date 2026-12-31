"""FIX.271: a bridge always spans something (the user, 2026-10-25, at 15265 Bridge in the Pass: "if there is a bridge, it has to be over
something. Description strongly suggests a canyon below"; at A Bridge over the Tributary 875: "the river actually does connect under the
bridge ... So we just need a river connection under the bridge"; at the Lhun by Iron Bridge 238: "Strange steps in the water").

  - water_bake.water_links(): rooms of water BRIDGE_GAP off a bridge's sides are joined under its deck (875's 104453 and 104347, 5 units
    off its cell each); rooms of water joined by a way a little apart (WATER_GAP) are one water (104396 and 104397, 2 units apart);
  - canyon_gorge.gorge_ends(): the gorge runs each way as far as the words say (15265: short to the north, opening out south);
  - surface_recipe.BRIDGE_CUT_WORDS: a dip, a gully, a crevice is a cut as a gorge is;
  - bake/water/bridges_under.py: the check the bake's verify runs, water or a cut under every deck the rule covers.

    python3 -m unittest tests.test_bridges_under
"""
import os
import sys
import types
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.water import water_bake as wb  # noqa: E402
from bake.land import deck_floor  # noqa: E402
from bake.water import bridges_under as BU  # noqa: E402
from bake.shared import land_codecs as LC  # noqa: E402
from bake.water import water_verdict as WV  # noqa: E402
from bake.surface.canyon_gorge import gorge_ends  # noqa: E402
from bake.shared.surface_recipe import BRIDGE_CUT_WORDS  # noqa: E402


def wet(rect, exits=()):
    w, s, ww, hh = rect
    return {"rect": rect, "cx": w + ww / 2.0, "cy": s + hh / 2.0, "exits": list(exits)}


class Links(unittest.TestCase):
    def test_the_river_runs_on_under_a_bridge_a_little_apart(self):
        """875 at (63, -54): 104453 west of it at x 61.19..62.19, 104347 east at 63.81..64.81, each 0.31 of a cell off the deck."""
        rooms = {"104453": wet((61.1875, -54.4375, 1.0, 1.0)), "104347": wet((63.8125, -54.625, 1.0, 1.0))}
        bridges = {"875": wet((62.5, -54.5, 1.0, 1.0))}
        links, bridge_links, _ = wb.water_links(rooms, bridges)
        self.assertIn(("104347", "104453"), links)
        self.assertEqual(bridge_links.get(("104347", "104453")), "875")

    def test_not_past_the_gap(self):
        rooms = {"1": wet((60.8, -54.5, 1.0, 1.0)), "2": wet((64.2, -54.5, 1.0, 1.0))}
        links, _, _ = wb.water_links(rooms, {"9": wet((62.5, -54.5, 1.0, 1.0))})
        self.assertNotIn(("1", "2"), links, "0.7 of a cell off the deck: no water beside it")

    def test_rooms_of_water_joined_by_a_way_a_little_apart(self):
        """104396 (63, -58.875) and 104397 (62.94, -60.0): 0.125 of a cell apart, joined by their exits: one water."""
        rooms = {"104396": wet((62.5, -59.375, 1.0, 1.0), [("south", ["104397"], [])]),
                 "104397": wet((62.4375, -60.5, 1.0, 1.0), [("north", ["104396"], [])]),
                 "5": wet((64.0, -60.5, 1.0, 1.0))}          # beside 104397 a little apart, no way between: apart
        links, _, _ = wb.water_links(rooms, {})
        self.assertIn(("104396", "104397"), links)
        self.assertNotIn(("104397", "5"), links)


class Cuts(unittest.TestCase):
    REDHORN = ("Wise travelers would only cross this bridge in the few months of summer, when it is not iced over and covered with snow. "
               "The wind whips through the canyon neck below, down out of the mountain. It runs a short distance farther north, then is "
               "lost to the mountain. South it opens up and the path can be seen to wind along its side.")

    def test_the_redhorn_gorge_runs_by_its_words(self):
        k_north, k_south = gorge_ends(self.REDHORN, "north", "south")
        self.assertLess(k_north, 1.0, "a short distance north, then lost to the mountain")
        self.assertGreater(k_south, 1.0, "south it opens up")
        self.assertEqual(gorge_ends("A rope bridge spans a deep ravine.", "west", "east"), (1.0, 1.0))

    def test_cut_words(self):
        for text in ("A steep dip ... A wooden bridge spans the dip", "a small gully where water collects", "a yawning crevice", self.REDHORN):
            self.assertTrue(BRIDGE_CUT_WORDS.search(text), text)
        self.assertFalse(BRIDGE_CUT_WORDS.search("The bridge has been constructed to easily support a heavy load."))


class BedUnderDeck(unittest.TestCase):
    """FIX.345 (110702 Beneath a Stone Bridge under 110559): a deck 0.12 over its river leaves the land let down under it (DECK_CLEAR below the
    top, -0.48) under the water's level 0.0. The rule: a carved bed point is wet, or not carved."""

    BOX = {"west": 0, "north": 0}
    PLATES = {"7": {"kind": "bridge", "f": 0.1191, "c": [5.0, -5.0], "part": [16.0, 16.0], "along": "x"}}

    def grid(self):
        fine = np.full((90, 90), 0.1191, np.float16)             # banks at the deck's top
        final = np.zeros(fine.shape, np.int32)
        j0, j1, i0, i1 = BU._cell_points(self.PLATES["7"], self.BOX, 8, fine.shape)
        final[j0:j1, i0:i0 + 3] = 1                              # the river reaches the cell from its west side only
        fine[j0:j1, i0:i0 + 3] = -1.0
        return fine, final, (j0, j1, i0, i1)

    def test_land_let_down_under_its_river_is_made_water(self):
        fine, final, (j0, j1, i0, i1) = self.grid()
        BU.clear_under_decks(fine, final > 0, self.BOX, self.PLATES)
        levels = np.array([np.nan, 0.0], np.float32)
        cell = (slice(j0, j1), slice(i0, i1))
        carved = (final[cell] == 0) & (fine[cell].astype(np.float32) < -0.001)
        self.assertTrue(carved.any(), "the let-down leaves dry points under the level 0.0: the case")
        made = BU.wet_under_decks(fine, final, self.BOX, self.PLATES, levels)
        self.assertEqual(made, {"7": int(carved.sum())})
        self.assertFalse(((final[cell] == 0) & (fine[cell].astype(np.float32) < -0.001)).any(), "no carved point left dry")
        self.assertTrue((fine[cell][final[cell] == 1] <= -0.3).all(), "the bed SHEET_BED under the level")

    def test_the_new_water_has_its_bank(self):
        """The water made under the deck stands at its level beside land lower than that (the bank rule ran before the decks): R1 must not
        find that land, and the deck's own points (held) stay as they are."""
        from bake.water import water_verdict as V
        fine, final, (j0, j1, i0, i1) = self.grid()
        fine[j0 - 4:j0, i0 + 4:i1] = -0.07                         # the natural land beside the cell, a little under the river's level 0.0
        held = np.zeros(fine.shape, bool)
        held[j0:j1, i0:i1] = True                                  # the deck's footprint
        levels = np.array([np.nan, 0.0], np.float32)

        def sheet_of(labels):
            return np.where(labels > 0, levels[np.clip(labels, 0, 1)], np.nan).astype(np.float32)

        before = fine.copy()
        BU.clear_under_decks(fine, final > 0, self.BOX, self.PLATES)
        deck = fine[j0:j1, i0:i1].copy()
        BU.wet_under_decks(fine, final, self.BOX, self.PLATES, levels)
        self.assertTrue(V.bank_faults(fine, final, levels, sheet=sheet_of(final)), "without the bank the land beside the new water is under it: the case")
        fine2, final2, _ = self.grid()
        fine2[j0 - 4:j0, i0 + 4:i1] = -0.07
        BU.clear_under_decks(fine2, final2 > 0, self.BOX, self.PLATES)
        BU.wet_under_decks(fine2, final2, self.BOX, self.PLATES, levels, held=held, sheet_of=sheet_of)
        self.assertEqual(V.bank_faults(fine2, final2, levels, sheet=sheet_of(final2)), [])
        self.assertEqual(V.shore_faults(fine2, final2, levels, sheet=sheet_of(final2)), [])
        self.assertTrue((fine2[j0:j1, i0:i1] == fine[j0:j1, i0:i1]).all(), "the deck's cell is the same with or without the bank")

    def test_a_deck_with_no_water_in_its_cell_is_left(self):
        fine, final, _ = self.grid()
        final[:] = 0
        before = fine.copy()
        self.assertEqual(BU.wet_under_decks(fine, final, self.BOX, self.PLATES, np.array([np.nan, 0.0], np.float32)), {})
        self.assertTrue((fine == before).all())


class OwnStream(unittest.TestCase):
    """120627 Old Thickets: a bridge "crossing over a gushing stream" whose planned river was lost whole stood over a dry trench."""

    BOX = types.MappingProxyType({"west": 0, "north": 0})
    PLATES = types.MappingProxyType({"7": {"kind": "bridge", "f": 6.0, "c": [5.0, -5.0], "along": "x"},
                                     "9": {"kind": "land", "f": 6.0, "c": [6.0, -5.0]}})

    def laid(self, change=None, plates=None):
        fine = np.full((120, 120), 5.0, np.float16)
        final = np.zeros(fine.shape, np.int32)
        j0, j1, i0, i1 = BU._cell_points(self.PLATES["7"], self.BOX, 8, fine.shape)
        bed = np.zeros(fine.shape, bool)
        bed[j0:j1 + 10, i0 + 3:i0 + 5] = True
        fine[bed] = 0.0
        doc = {"reaches": [{"id": 1, "level": 1.9, "course": "GB.7", "points": 0}, {"id": 2, "level": 0.4, "course": "GB.7", "points": 0},
                           {"id": 3, "level": 0.4, "course": "RV.1", "points": 0}]}
        if change:
            change(fine, final, bed)
        return BU.wet_own_streams(fine, final, self.BOX, dict(plates or self.PLATES), doc), final, fine, bed, doc

    def test_the_lost_stream_stands_in_the_whole_of_its_bed(self):
        out, final, fine, bed, doc = self.laid()
        self.assertEqual(out, {"7": int(bed.sum())})
        self.assertTrue((final[bed] == 2).all() and not (final[~bed] > 0).any())
        js, is_ = np.nonzero(bed)
        self.assertEqual(doc["reaches"][1]["bbox"], [is_.min(), js.min(), is_.max(), js.max()])

    def test_a_stream_that_is_there_is_left(self):
        out, final, _, _, _ = self.laid(lambda fine, final, bed: final.__setitem__((60, 60), 1))
        self.assertEqual((out, int((final > 0).sum())), ({}, 1))

    def test_a_bed_that_runs_out_or_meets_other_water_stays_dry(self):
        def runs_out(fine, final, bed):
            fine[:, np.nonzero(bed.any(axis=0))[0]] = 0.0

        def meets(fine, final, bed):
            final[np.nonzero(bed.any(axis=1))[0][-1] + 1, np.nonzero(bed.any(axis=0))[0][0]] = 3
        self.assertEqual(self.laid(runs_out)[0], {})
        self.assertEqual(self.laid(meets)[0], {})

    def test_no_other_room_is_flooded(self):
        self.assertEqual(self.laid(plates={**self.PLATES, "9": {"kind": "land", "f": 0.0, "c": [5.0, -6.0]}})[0], {})


class DryPoolUnderDeck(unittest.TestCase):
    BOX = types.MappingProxyType({"west": 0, "north": 0})
    PLATES = types.MappingProxyType({"7": {"kind": "bridge", "f": 4.7, "c": [5.0, -5.0], "part": [16.0, 16.0], "along": "x"},
                                     "9": {"kind": "land", "f": -0.3, "c": [5.0, -5.0], "part": [16.0, 16.0]}})
    LEVELS = np.array([np.nan, 0.0], np.float32)

    def made(self, floors):
        fine = np.full((90, 90), 0.5, np.float16)
        final = np.zeros(fine.shape, np.int32)
        j0, j1, i0, i1 = BU._cell_points(self.PLATES["7"], self.BOX, 8, fine.shape)
        fine[j0:j1, i0:i1] = -0.3
        river = np.zeros(fine.shape, bool)
        river[j0 - 8:j0] = river[j1:j1 + 8] = True
        final[river], fine[river] = 1, -1.0
        out = BU.wet_under_decks(fine, final, self.BOX, self.PLATES, self.LEVELS, floors=floors)
        self.fine = fine
        return out, final, river, (slice(j0, j1), slice(i0, i1))

    def test_the_river_beside_stands_under_the_arches(self):
        out, final, _, cell = self.made({"9": -0.3})
        inside = final[cell] > 0
        self.assertEqual(out, {"7": int(inside.sum())})
        self.assertTrue(inside.any(axis=1).all(), "water from the one side of the deck to the other")

    def test_the_room_under_keeps_its_floor(self):
        _, _, _, (rows, cols) = self.made({"9": -0.3})
        middle = float(self.fine[(rows.start + rows.stop) // 2, (cols.start + cols.stop) // 2])
        self.assertAlmostEqual(middle, -0.3, delta=0.05)

    def test_the_new_shore_rules_no_cell_edge(self):
        _, final, river, (rows, cols) = self.made({"9": -0.3})
        window = (slice(rows.start - 4, rows.stop + 4), slice(cols.start - 8, cols.stop + 8))
        faults = WV.outline_faults((final > 0)[window], exempt=river[window])
        self.assertEqual(faults, {"runs": [], "corners": []})

    def test_a_deck_with_no_room_under_it_stays_dry(self):
        out, final, _, cell = self.made({})
        self.assertEqual(out, {})
        self.assertFalse((final[cell] > 0).any())

    def test_a_room_under_it_above_the_water_stays_dry(self):
        out = self.made({"9": 0.5})[0]
        self.assertEqual(out, {})


class StoneBridge(unittest.TestCase):
    """The user at 115363 Stone Bridge (Southern Mirkwood), 2026-10-25: "The bridge does not touch the canyon border. And the rooms 115360
    and 115361 are in general cut way too hard. The inner core of the room is also involved into canyon. And the bridge should be higher."
    115361 Hills West of a Stone Bridge: "a dangerous canyon to the east. A rough, stone bridge leads east across the canyon"."""

    BRIDGE = {"rect": (515.5, -152.5, 1.0, 1.0), "cx": 516.0, "cy": -152.0, "along": "x"}
    ROOMS = {"115361": {"rect": (514.4375, -152.5, 1.0, 1.0)}, "115360": {"rect": (514.4375, -151.5, 1.0, 1.0)},
             "115362": {"rect": (514.4375, -153.4375, 1.0, 1.0)}}

    def test_the_gorge_keeps_off_the_rooms_beside(self):
        from bake.surface.canyon_gorge import GORGE_ROOM_KEEP, gorge_clear
        half, k0, k1 = gorge_clear(None, self.BRIDGE, 6.0, 1.0, 1.0, 40.0, self.ROOMS)
        self.assertLessEqual(half, (516.0 - 515.4375) * 16.0 - GORGE_ROOM_KEEP + 1e-6, "the rooms' edges only, never their cores")
        self.assertEqual((k0, k1), (1.0, 1.0), "nothing in its way north or south")

    def test_a_room_in_its_way_stops_it(self):
        from bake.surface.canyon_gorge import GORGE_ROOM_KEEP, gorge_clear
        rooms = dict(self.ROOMS, **{"9": {"rect": (515.5, -150.5, 1.0, 1.0)}})
        _, k0, k1 = gorge_clear(None, self.BRIDGE, 6.0, 1.0, 1.0, 40.0, rooms)
        self.assertAlmostEqual(k0 * 40.0, 1.5 * 16.0 - GORGE_ROOM_KEEP, msg="short of the room to the north")
        self.assertEqual(k1, 1.0)

    def test_the_deck_at_the_rims(self):
        fixed = {"115363": {"floor": 9.8984, "kind": "bridge"}, "238": {"floor": 0.4, "kind": "bridge"}}
        rooms = {"115363": {"name": "Stone Bridge", "desc": "A rough, stone bridge leads east across the canyon.",
                            "exits": [("east", ["115420"], []), ("west", ["115361"], [])]},
                 "238": {"name": "Iron Bridge", "desc": "From below you comes the murmur of moving water.", "exits": [("north", ["237"], [])]}}
        raised = deck_floor.rim_decks(fixed, rooms, {"115361": 11.2708, "115420": 12.9, "237": 3.0})
        self.assertEqual(list(raised), ["115363"], "a deck over a cut only")
        self.assertAlmostEqual(raised["115363"][1], 11.2708, places=2, msg="at the lower rim, 115361's floor")

    def test_the_deck_over_the_room_under_it(self):
        """113774 Narrow, Wooden Rope-bridge (z 1) over Sloping Ravine 113179 (z 0): the trial of 2026-10-25 left its deck at 11.96 under
        the ravine's floor 12.37, the rims then lower than at the end."""
        fixed = {"113774": {"floor": 11.96, "kind": "bridge"}}
        rooms = {"113774": {"name": "Narrow, Wooden Rope-bridge", "desc": "constructed over a shallow but steep chasm",
                            "exits": [("east", ["113155"], []), ("west", ["113156"], [])]}}
        raised = deck_floor.rim_decks(fixed, rooms, {"113155": 11.0, "113156": 11.5}, {"113774": [12.37]})
        self.assertAlmostEqual(raised["113774"][1], 12.37 + deck_floor.UNDER_CLEAR, places=2)


class Check(unittest.TestCase):
    def test_water_or_a_cut_under_every_deck(self):
        box = {"west": 0, "north": 4}
        fine = np.full((5 * 8, 6 * 8), 10.0, np.float32)
        plates = {"1": {"kind": "bridge", "c": [1.0, 2.0], "f": 10.0},                  # over nothing: the land at the deck
                  "2": {"kind": "bridge", "c": [3.0, 2.0], "f": 10.0},                  # over a cut
                  "3": {"kind": "bridge", "c": [5.0, 2.0], "f": 10.0},                  # over water
                  "30": {"c": [4.0, 2.0], "f": 8.0, "water": 8.0}}
        j = int((box["north"] + 0.5 - 2.0) * 8)
        fine[j - 3:j + 3, int(3.5 * 8) - 3:int(3.5 * 8) + 3] = 4.0
        water = np.zeros(fine.shape, bool)
        water[j - 3:j + 3, int(5.5 * 8) - 3:int(5.5 * 8) + 3] = True
        found, covered, others = BU.under_decks(fine, water, box, plates, {"1", "2"})
        self.assertEqual(found, {"1": None, "2": "cut", "3": "water"})
        self.assertEqual(sorted(covered), ["1", "2", "3"])
        self.assertEqual(others, [])

    def test_a_narrow_cut_across_the_span(self):
        """113774 Narrow, Wooden Rope-bridge (the trial of 2026-10-25): a cut two points wide across its span, 3 under the deck, the rims
        at the deck: a cut (the square's median read it as no cut)."""
        box = {"west": 0, "north": 4}
        fine = np.full((5 * 8, 6 * 8), 10.0, np.float32)
        plates = {"1": {"kind": "bridge", "c": [2.0, 2.0], "f": 10.0, "along": "x"}}
        i = int((2.0 + 0.5) * 8 - 0.5)
        fine[:, i:i + 2] = 7.0
        found, _, _ = BU.under_decks(fine, None, box, plates, {"1"})
        self.assertEqual(found, {"1": "cut"})
        fine[:, i + 1] = 10.0
        self.assertEqual(BU.under_decks(fine, None, box, plates, {"1"})[0], {"1": None}, "one point is a crack, not a cut")

    def test_the_land_let_down_under_the_whole_top_reads_as_clear(self):
        """13669 Mountain Bridge (pkg-1112h5): the cut let down to the deck's whole top 16.515625 less CLEAR_LEAST stands 0.000025 over the
        floor surface.json keeps to 4 decimals (16.5156) less CLEAR_LEAST: still a cut."""
        box = {"west": 0, "north": 4}
        fine = np.full((5 * 8, 6 * 8), 16.515625, np.float16)
        plates = {"1": {"kind": "bridge", "c": [2.0, 2.0], "f": round(16.515625, 4), "along": "y"}}
        fine[:, int(2.5 * 8) - 3:int(2.5 * 8) + 3] = np.float16(16.515625 - BU.CLEAR_LEAST)
        self.assertEqual(BU.under_decks(fine, None, box, plates, {"1"})[0], {"1": "cut"})

    def test_words_of_water_spanned(self):
        from bake.surface.canyon_gorge import SPANS_WATER
        self.assertTrue(SPANS_WATER.search("This bridge is but a narrow arc of weather-beaten stones spanning a lively brook"))
        self.assertFalse(SPANS_WATER.search("A rushing stream continues down from the forest to the west."))

    def test_no_reading_has_reasons(self):
        for bid, why in BU.NO_READING.items():
            self.assertTrue(bid.isdigit() and len(why) > 20, bid)


class LandOffTheDeck(unittest.TestCase):
    """FIX.293, the user at 13847 Small Stone Bridge over the Brook: "Bridges like 13847 flaking, because they touch the ground texture"."""
    BOX = {"west": -2, "north": 2}

    def grid(self, level):
        return np.full((40, 40), level, np.float16)

    def test_the_land_of_the_cell_is_let_down_off_the_deck(self):
        fine = self.grid(10.0)
        wet = np.zeros(fine.shape, bool)
        wet[18, 16:24] = True                       # the brook across the cell keeps its water's ground
        fine[18, 16:24] = 8.0
        fine[19, 20] = 10.5                         # a little over the deck: through its planks
        fine[20, 20] = 13.0                         # a hill: not dug out
        plates = {"13847": {"c": [0.0, 0.0], "f": 10.0, "kind": "bridge", "along": "x"}}
        near, over = BU.deck_ground_faults(fine, wet, self.BOX, plates)
        self.assertIn("13847", near, "land at the deck inside the rim is a fault")
        done = BU.clear_under_decks(fine, wet, self.BOX, plates)
        self.assertGreater(done["13847"], 0)
        cell = fine[16:24, 16:24].astype(np.float64)
        self.assertTrue((cell[cell < 9.0] == 8.0).all(), "the water's ground stays")
        self.assertLessEqual(float(cell[3, 4]), 10.0 - BU.DECK_CLEAR)
        self.assertEqual(float(cell[4, 4]), 13.0)
        self.assertTrue((fine[:, 15] == 10.0).all() and (fine[:, 24] == 10.0).all(), "the banks beside the cell keep the deck's height")
        near, over = BU.deck_ground_faults(fine, wet, self.BOX, plates)
        self.assertEqual(near, {})
        self.assertEqual(over, {"13847": (1, 3.0)})
        self.assertEqual(BU.clear_under_decks(fine, wet, self.BOX, plates), {}, "once is enough")

    def test_high_decks_in_float16(self):
        """The grid is float16: at 300 units its step is a quarter, and 299.85 rounds to 299.75, never to 300."""
        fine = self.grid(300.0)
        plates = {"1": {"c": [0.0, 0.0], "f": 300.0, "kind": "bridge"}}
        BU.clear_under_decks(fine, None, self.BOX, plates)
        self.assertLessEqual(float(fine[20, 20]), 300.0 - BU.DECK_CLEAR)
        self.assertEqual(BU.deck_ground_faults(fine, None, self.BOX, plates)[0], {})

    def test_the_deck_rests_on_its_banks(self):
        """115363 Stone Bridge (the trial landing, "the bridge is still floating"): a cut narrower than the cell, the banks east and west
        meeting the deck, the land under the deck's ends falling into the cut. Within DECK_REST of a side the bank meets, the land comes
        up to DECK_CLEAR under the deck; the cut's middle, and the sides whose land outside does not meet the deck, stay."""
        fine = self.grid(10.0)
        fine[:, 16:24] = np.linspace(9.0, 2.0, 4).tolist() + np.linspace(2.0, 9.0, 4).tolist()  # the cut, its sides falling from the cell's edges
        fine[:16, :] = 3.0                            # north of the cell: the cut's floor, no bank
        before = fine.copy()
        plates = {"115363": {"c": [0.0, 0.0], "f": 10.0, "kind": "bridge", "along": "x"}}
        done = BU.clear_under_decks(fine, None, self.BOX, plates)
        reach = int(round(BU.DECK_REST * 8 / 16.0))
        cell = fine[16:24, 16:24].astype(np.float64)
        ramp = [10.0 - WV.WALK_CLEAR - (BU.DECK_CLEAR - WV.WALK_CLEAR) * min(k * 2.0 / BU.DECK_END, 1.0) for k in range(reach)]    # under the deck's underside at the side, DECK_CLEAR under its top DECK_END in
        deck = slice(2, 6)                            # the side's middle half: the deck's width (7 of 16) in points
        self.assertTrue(all(abs(cell[deck, k] - ramp[k]).max() < 0.2 and abs(cell[deck, -1 - k] - ramp[k]).max() < 0.2 for k in range(reach)), "the ends rest, ramped")
        self.assertLess(float(cell[4, 4]), 5.0, "the cut's middle stays")
        self.assertGreater(done["115363"], 0)
        self.assertEqual(BU.deck_ground_faults(fine, None, self.BOX, plates)[0], {})

    def test_the_rest_stays_under_the_deck(self):
        """A Creaking Bridge 8537 (MAPEDIT.1305, "a flat light-grey slab sticks out at the bridge's west end"): the land beside a deck's
        ends, past its width, and along its long sides is never raised to the deck's top, whatever meets the cell's sides outside."""
        for along in ("x", "y"):
            fine = self.grid(10.0)
            fine[16:24, 16:24] = 2.0                  # the whole cell a cut, the banks all round at the deck's top
            plates = {"8537": {"c": [0.0, 0.0], "f": 10.0, "kind": "bridge", "along": along}}
            BU.clear_under_decks(fine, None, self.BOX, plates)
            cell = fine[16:24, 16:24].astype(np.float64)
            under = np.zeros((8, 8), bool)
            if along == "x":
                under[2:6, :2] = under[2:6, 6:] = True     # the west and east ends, the deck's width
            else:
                under[:2, 2:6] = under[6:, 2:6] = True     # the north and south ends
            self.assertTrue((cell[under] > 9.0).all(), "%s: the deck's ends rest" % along)
            self.assertTrue((cell[~under] == 2.0).all(), "%s: nothing beside the deck rises to it" % along)

    def test_the_rest_keeps_off_a_door(self):
        """115326, the canyon floor under 115363, has the Narrow Passage's door on its west side: the rest leaves its threshold."""
        fine = self.grid(10.0)
        fine[:, 16:24] = np.linspace(9.0, 2.0, 4).tolist() + np.linspace(2.0, 9.0, 4).tolist()
        fine[:16, :] = 3.0
        plates = {"115363": {"c": [0.0, 0.0], "f": 10.0, "kind": "bridge"}}
        BU.clear_under_decks(fine, None, self.BOX, plates, doors=[{"x": -0.5, "y": 0.0, "side": "west", "cells": []}])
        self.assertEqual(float(fine[20, 16]), 9.0, "the door's threshold on the west side stays")
        self.assertAlmostEqual(float(fine[20, 23]), 10.0 - WV.WALK_CLEAR, delta=0.02, msg="the east end rests under the deck's underside")
        self.assertAlmostEqual(float(fine[20, 22]), 10.0 - BU.DECK_CLEAR, delta=0.2, msg="and DECK_END units in the ramp is DECK_CLEAR under it")

    def test_a_deck_end_shares_no_height_with_its_planks(self):
        """B8, FIX.620 (two baked surfaces within a float16 step flicker): the land at a deck's walked end rests under the deck's UNDERSIDE
        (top less DECK_THICKNESS) by more than the census gap and the float16 step, at any floor height; the ramp then reaches DECK_CLEAR."""
        self.assertGreaterEqual(WV.WALK_CLEAR, LC.DECK_THICKNESS + 0.05)
        for top in (2.0, 10.0, 31.0, 70.0):
            end = float(BU._f16_under(BU._envelope((8, 8), top, 8)[4:5, 0:1])[0, 0])     # as stored: the float16 never over the rest height
            self.assertGreaterEqual(top - LC.DECK_THICKNESS - end, 0.05 - 1e-9, "top %s: the land stays this far under the underside" % top)
        self.assertAlmostEqual(float(BU._envelope((8, 8), 10.0, 8)[4, 4]), 10.0 - BU.DECK_CLEAR, delta=0.01)

    def test_only_bridges(self):
        fine = self.grid(10.0)
        self.assertEqual(BU.clear_under_decks(fine, None, self.BOX, {"5": {"c": [0.0, 0.0], "f": 10.0}}), {})


class UnderTheCauseway(unittest.TestCase):
    """95762, 95761, 95760 and 99350 Under the Causeway (floor -2.0) under the decks 12139, 12138, 12133 and 12132 (3.0); the user,
    2026-11-12: "earth pieces need to provide a way UNDER the bridge". Two decks side by side here: the earth at the deck's height
    their rims and rests leave between them is let down to the rooms' floor; the far ends, where no room under walks out, keep it."""
    BOX = {"west": -2, "north": 2}

    def setup(self):
        fine = np.full((40, 40), 3.0, np.float16)                  # the deck's height everywhere: the planes' held plate
        fine[18:22, 18:22] = fine[18:22, 26:30] = -2.0              # the rooms' floors, the middles of the two cells (16..23, 24..31)
        plates = {"12139": {"c": [0.0, 0.0], "f": 3.0, "kind": "bridge"}, "12138": {"c": [1.0, 0.0], "f": 3.0, "kind": "bridge"},
                  "95762": {"c": [0.06, 0.0], "f": -2.0, "class": "mountains"}, "95761": {"c": [0.94, 0.0], "f": -2.0, "class": "mountains"},
                  "12190": {"c": [0.0, 1.0], "f": -2.1, "class": "water"}}
        floors = {"95762": -2.0, "95761": -2.0, "12190": -2.1, "12140": 2.7}
        exits = {"95762": [("east", ["95761"]), ("north", ["12190"])], "95761": [("west", ["95762"])],
                 "12139": [("east", ["12138"]), ("west", ["12140"])], "12138": [("west", ["12139"])]}
        return fine, plates, floors, exits

    def test_the_way_between_two_decks_opens(self):
        fine, plates, floors, exits = self.setup()
        done = BU.open_under_decks(fine, None, self.BOX, plates, floors, exits)
        self.assertEqual(set(done), {"12139", "12138"})
        self.assertTrue((fine[18:22, 22:26].astype(np.float64) == -2.0).all(), "no bank where the two cells meet")
        self.assertTrue((fine[16:18, 18:24].astype(np.float64) == -2.0).all(), "95762's north way to the water opens")
        self.assertTrue((fine[18:22, 16:18] == 3.0).all(), "12139's west end on the road keeps its bank: no room under walks out there")
        self.assertTrue((fine[22:24, 24:32].astype(np.float64) == -2.0).all(),
                        "95761 has no south way, nor its deck: that side is the flats, no bank along the deck (FEAT.120)")
        self.assertEqual(BU.open_under_decks(fine, None, self.BOX, plates, floors, exits), {}, "once is enough")

    def test_a_deck_end_on_its_bank_stays(self):
        """115363 over the canyon room 115326: the room's west way runs under the deck's west end, where the deck rests on its bank."""
        fine, plates, floors, exits = self.setup()
        exits["95762"].append(("west", ["12140w"]))
        floors["12140w"] = -2.0
        BU.open_under_decks(fine, None, self.BOX, plates, floors, exits)
        self.assertTrue((fine[18:22, 16:18] == 3.0).all(), "the deck's own end onto land keeps its rest")

    def test_the_flats_under_the_deck_are_level(self):
        """FEAT.120 (the user, 2026-11-15: "improve the pathway below the bridge!"): mounds at any height between the floor and the deck,
        left by the planes between the column pairs, are let down too; a way of a room under up onto the land beside keeps its bank."""
        fine, plates, floors, exits = self.setup()
        fine[18:22, 23:25] = 0.7                                    # a ridge where the two cells meet, half way up
        fine[22:24, 26] = 1.4                                       # a mound on 95761's south side, under no way
        exits["95762"].append(("south", ["oak"]))
        floors["oak"] = 2.9                                         # a grove up on the land south of 95762, over the deck's underside
        BU.open_under_decks(fine, None, self.BOX, plates, floors, exits)
        self.assertTrue((fine[18:22, 23:25].astype(np.float64) == -2.0).all(), "the ridge between the cells is gone")
        self.assertTrue((fine[22:24, 26].astype(np.float64) == -2.0).all(), "the mound south of 95761, under no way, is the flats")
        self.assertTrue((fine[22:24, 16:24] == 3.0).all(), "the way up to the grove keeps its bank on 95762's south side")

    def test_no_room_under_nothing_changes(self):
        fine, plates, floors, exits = self.setup()
        floors["95762"] = floors["95761"] = 2.8
        self.assertEqual(BU.open_under_decks(fine, None, self.BOX, plates, floors, exits), {})


class BrookUnder(unittest.TestCase):
    """FIX.293: a brook the words put under a bridge is drawn under it ("this bridge in theory also has water underneath. It is not
    reachable and exits lead to the bridge, but it must be there")."""
    SMALL_STONE = ("The remains of an old farm left in ruins for years lies here, divided in two by a brook. A stone bridge that once linked "
                   "the two parcels of land still stands even now, long after the farm has fallen into disuse. The small brook flows past "
                   "the farmyard and under the bridge, out into a larger river to the south.")
    THICKETS = ("Amidst the tangled maze, a small walkway emerges, crossing over a gushing stream. The pathway is narrow, and made of "
                "rough-hewn stones, barely visible among the lush growth.")

    def test_the_water_named_first(self):
        from bake.surface.canyon_gorge import WATER_UNDER
        self.assertTrue(WATER_UNDER.search(self.SMALL_STONE))
        self.assertTrue(WATER_UNDER.search("The river gently flows under the bridge"))
        self.assertTrue(WATER_UNDER.search("the icy waters of the river rush below the old stone bridge"))
        self.assertFalse(WATER_UNDER.search("A rushing stream continues down from the forest to the west. Under the trees it is dark."))

    def test_the_words_put_a_river_under_the_deck(self):
        from bake.surface import canyon_gorge as CG
        for name, desc in (("Small Stone Bridge over the Brook", self.SMALL_STONE), ("Old Thickets", self.THICKETS)):
            self.assertTrue(CG.river_words(name, desc, False), name)
            g = CG.gorge_words(name, desc, ["e", "w"])
            self.assertTrue(g["river"] and g["depth"] == CG.RIVER_GORGE_DEPTH, name)    # a gorge body with its river on the bed
        self.assertFalse(CG.river_words("Rope Bridge", "Ropes sway between two flets.", False))
        self.assertIsNone(CG.gorge_words("Rope Bridge", "Ropes sway between two flets.", ["n", "s"]))
        self.assertNotIn("120627", BU.NO_READING)

    def test_water_beside_the_deck_is_no_gorge(self):
        # rooms of water beside the deck: the water stage joins them under it (water_bake.water_links()), no gorge is placed
        from bake.surface import canyon_gorge as CG

        class Index:
            def near(self, *_):
                return ["w"]
        C = type("C", (), {})()
        C.index, C.rooms = Index(), {"w": {"rect": (1.0, 0.0, 1.0, 1.0), "terrain": "WATER"}}
        b = {"id": "1", "rect": (0.0, 0.0, 1.0, 1.0), "cx": 0.5, "cy": 0.5, "along": "x", "f": 10.0}
        self.assertIsNone(CG.place(C, b, {"gorge": CG.gorge_words("x", self.SMALL_STONE, ["e", "w"])}))

if __name__ == "__main__":
    unittest.main()
