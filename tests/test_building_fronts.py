"""bake/planes/building_fronts.py (FEAT.224 tower entrances): the way into a building drawn as a model stands on its room's side line, on made-up land.

A flat room (floor 15): a tower's front east of it gets its footprint on the side line, the land under it the floor, nothing raised over
FILL_MOST; land beyond that falls away a little is filled (no spike: never more than FILL_MOST over the land as it was), and where it falls
away far the footprint shrinks, or the front is `unlaid` with the reason (nothing laid). A tower's model is the culture's pick.

    python3 -m unittest tests/test_building_fronts.py
"""
import json
import os
import re
import sys
import types
import unittest
import unittest.mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import folk  # noqa: E402
from bake.layout_py import overlay_check
from bake.planes import building_fronts as bf  # noqa: E402
from bake.planes import front_rules
from bake.planes import house_faults as hf  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.shared.grid import east_cells, north_cells  # noqa: E402

BOX = {"west": 0, "north": 10}
PLATE = {"c": [5.0, 5.0], "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}
SHAPE = (100, 100)


def lay(letter="e", land_at=None, held_at=None, piece="tower", plate=None, hand=None, set_into="", wet_at=None, core_at=None, houses=(), on_water=False, gated=False, classes_dry=False):
    m = {"key": "100:%s|2:x" % letter, "room": "100", "side": letter, "piece": piece, "set_into": set_into}
    if on_water:
        m["on_water"] = True
    if gated:
        m["gated"] = True
    if hand:
        m["hand"] = hand
    win = bf.window(plate or PLATE, m, BOX)
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    ex, ny = east_cells(BOX, ii), north_cells(BOX, jj)
    land = np.full(SHAPE, 15.0, np.float32) if land_at is None else land_at(ex, ny).astype(np.float32)
    held = np.zeros((j1 - j0, i1 - i0), bool) if held_at is None else held_at(ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
    out, along, _run = ml.frame(plate or PLATE, letter, ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
    wet = None
    if wet_at is not None:      # the water is held land as well (lay_all(): keep = held | wet)
        wet = wet_at(ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
        held = held | wet
    core = None if core_at is None else core_at(ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])     # the room's own walkable core (lay_all(): own_core)
    new, row, laid = bf.lay(m, plate or PLATE, land[j0:j1, i0:i1], win, BOX, held, m["key"], wet, None, core, houses,
                           np.zeros(held.shape, bool) if classes_dry else None)
    return land[j0:j1, i0:i1], new, row, laid, out, along



def _whole():
    jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    return east_cells(BOX, ii), north_cells(BOX, jj)


def _grid(letter):
    win = ml.window_of(PLATE, letter, BOX, bf.WINDOW_IN)
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    return east_cells(BOX, ii)[j0:j1, i0:i1], north_cells(BOX, jj)[j0:j1, i0:i1]


def bf_rim(new, laid):
    from bake.planes import mouth_land as ml
    return ml.rim_steps(new, laid)


def bf_rim_most():
    from bake.planes import mouth_land as ml
    return ml.rim_most("outcrop")


class Fronts(unittest.TestCase):
    def test_the_footprint_is_on_the_side_line_at_the_floor(self):
        for letter in "nsew":
            before, new, row, laid, out, along = lay(letter)
            self.assertNotIn("unlaid", row, letter)
            box = bf.rect(out, along, 0.0, row["width"], row["depth"])
            self.assertTrue(box.any())
            self.assertAlmostEqual(float(out[box].min()), 0.0, delta=ml.UNIT)        # starts on the line
            self.assertTrue(np.allclose(new[box], 15.0, atol=1e-3), letter)
            self.assertTrue(laid[box].all())

    def test_a_drop_beyond_is_filled_no_higher_than_the_face(self):
        dip = lambda ex, ny: np.where(ex > 5.5 + 3.0 / 16.0, 13.0, 15.0)         # 2 under the floor from 3 units past the east side
        before, new, row, _laid, out, along = lay("e", dip)
        self.assertNotIn("unlaid", row)
        self.assertLessEqual(float((new - before).max()), bf.FILL_MOST + 1e-3)
        box = bf.rect(out, along, 0.0, row["width"], row["depth"])
        self.assertTrue(np.allclose(new[box], 15.0, atol=1e-3))

    def test_a_gorge_beyond_shrinks_the_footprint_or_lays_nothing(self):
        gorge = lambda ex, ny: np.where(ex > 5.5 + 6.0 / 16.0, 0.0, 15.0)       # the land falls 15 from 6 units past the side
        _b, new, row, _laid, _o, _a = lay("e", gorge)
        # no pad on the gorge's edge, a cliff of its own (87 E, 2026-11-12: 7.5 over the gorge): no seat beyond, said why, and the bake's last
        # resort stands it inside against the wall (ADR 0163)
        self.assertTrue("cliff of its own" in row["outside"] or "falls away" in row["outside"], row)
        self.assertTrue(row["inside"])
        ledge = lambda ex, ny: np.where(ex > 5.5 + 6.0 / 16.0, 13.0, 15.0)      # a step of 2 from 6 units past the side: no cliff
        _b, new, row, laid, _o, _a = lay("e", ledge)
        self.assertNotIn("unlaid", row)
        self.assertLessEqual(row["depth"], 8.0)
        up, down = bf_rim(new, laid)
        up_most, down_most = bf_rim_most()
        self.assertLessEqual(up, up_most)
        self.assertLessEqual(down, down_most)
        cliff = lambda ex, ny: np.where(ex > 5.5 + 1.0 / 16.0, 0.0, 15.0)       # at once
        _b, new, row, laid, _o, _a = lay("e", cliff)
        self.assertIn("falls away", row["outside"])
        self.assertTrue(row["inside"], "no seat beyond: the model stands inside the room, never on a spike")

    def test_a_front_set_into_a_cliff_is_cut_into_the_rock_it_names(self):
        # 115363 E (FIX.513): the dark tower off the Stone Bridge, "a huge steel gate in the spire's western wall": the spire 11 over the
        # floor from 3 units past the side. Read as an outcrop's, the cut is a cliff of its own and the tower stood inside, on the deck
        spire = lambda ex, ny: np.where(ex > 5.5 + 3.0 / 16.0, 26.0, 15.0)
        _b, new, row, _laid, _o, _a = lay("e", spire)
        self.assertIn("cliff of its own", row["outside"])
        self.assertTrue(row["inside"])
        _b, new, row, laid, out, along = lay("e", spire, set_into="cliff")
        self.assertNotIn("unlaid", row)
        self.assertEqual((row["width"], row["depth"], row["set_into"]), (8.0, 8.0, "cliff"))
        self.assertTrue(np.allclose(new[bf.rect(out, along, 0.0, 8.0, 8.0)], 15.0, atol=1e-3), "the tower's whole box at the floor")
        up, down = bf_rim(new, laid)
        self.assertLessEqual(down, bf.rim_of("cliff")[1])
        self.assertGreater(down, bf_rim_most()[1], "the spire stands behind it, higher than an outcrop")
        self.assertEqual(bf.rim_of("cliff")[0], bf_rim_most()[0], "its pad over the land beside it stays an outcrop's: no pad rim over a gorge")
        self.assertEqual(bf.rim_of("hillside"), bf_rim_most())
        gorge = lambda ex, ny: np.where(ex > 5.5 + 6.0 / 16.0, 0.0, 15.0)
        _b, new, row, _laid, _o, _a = lay("e", gorge, set_into="cliff")
        self.assertTrue(row["inside"], "set into a cliff or not, no pad on a gorge's edge")
        sites = {"sites": {"s": [{"entrances": [{"way": "1:east|2:west", "set_into": "cliff"}]}]}}
        self.assertEqual((bf.set_into_of(sites, "1:east|2:west"), bf.set_into_of(sites, "9:east|2:west"), bf.set_into_of(None, "x")), ("cliff", "", ""))

    def test_a_door_in_the_rock_is_cut_into_a_face_however_high_it_stands(self):
        # MAPEDIT.1142, 15279 E ("To the east you notice a sheer rock face"): Caradhras stands 35-39 over the trail from the side line; the
        # door's recess cut into it was refused as "a cliff of its own" (38.9 down) and the door stood free on the path. The face was there
        # before the cut: the recess is laid, its floor at the room's
        mountain = lambda ex, ny: np.where(ex > 5.5, 15.0 + 36.0 + (ex - 5.5) * 16.0 * 0.5, 15.0)
        _b, new, row, laid, out, along = lay("e", mountain, piece=front_rules.ROCK_DOOR, hand={"width": 4.5, "depth": 4.0}, set_into="cliff")
        self.assertNotIn("unlaid", row, row)
        self.assertTrue(np.allclose(new[bf.rect(out, along, 0.0, row["width"], row["depth"])], 15.0, atol=1e-3))
        self.assertGreater(row["face"], 36.0, "the row says the face it was cut into")
        # --verify holds the laid land to the same rule (verify.mouth_rims(), E21): green with the row's face, red without it
        from bake.tools import verify
        runs = " ".join("%d:%d-%d" % (j, i, i + 1) for j, i in zip(*np.nonzero(laid)))
        doc = {"laid": {"100:east": runs}, "buildings": {"100:east": {"piece": front_rules.ROCK_DOOR, "set_into": "cliff", "face": row["face"]}}}
        self.assertEqual(verify.mouth_rims([], doc, new, None), [])
        doc["buildings"]["100:east"].pop("face")
        self.assertEqual(len(verify.mouth_rims([], doc, new, None)), 1, "without the face it was cut into, E21 stays strict")
        # strict everywhere else: no face, or a front not set into a cliff, keeps its cap
        self.assertEqual(bf.rim_of("cliff", 0.0), bf.rim_of("cliff"))
        self.assertEqual(bf.rim_of("", 40.0), bf_rim_most())
        flat = lambda ex, ny: np.full(ex.shape, 15.0)
        _b, new, row, _laid, _o, _a = lay("e", flat, piece=front_rules.ROCK_DOOR, hand={"width": 4.5, "depth": 4.0}, set_into="cliff")
        self.assertIsNone(row, "no rock at the door: nothing is cut (the game's ladder takes it from there)")

    def test_a_door_in_the_rock_slides_to_a_free_spot_at_the_floor_or_is_unlaid_by_the_land(self):
        # B3 step 2b-1 (113001 W): the seat at the doorway on another's walk slides along the side to a free spot, its threshold at the floor
        mountain = lambda ex, ny: np.where(ex > 5.5, 15.0 + 20.0, 15.0)
        walk = lambda ex, ny: (np.abs(ny - 5.0) < 0.2) & (ex > 5.0)       # another's walk at the doorway
        hand = {"width": 4.5, "depth": 4.0}
        _b, new, row, _laid, out, along = lay("e", mountain, held_at=walk, piece=front_rules.ROCK_DOOR, hand=hand, set_into="cliff")
        self.assertNotIn("unlaid", row, row)
        self.assertNotEqual(row.get("slid", 0.0), 0.0, "the doorway's own spot is held: the door slid")
        at = row["along"]
        self.assertTrue(np.allclose(new[bf.rect(out, along, at, row["width"], row["depth"])], 15.0, atol=1e-3), "threshold at the floor")
        # nothing free along the whole side: unlaid, the land draws the way, never a seat on the held land
        everywhere = lambda ex, ny: np.ones(ex.shape, bool) & (ex > 5.0)
        _b, new, row, laid, _o, _a = lay("e", mountain, held_at=everywhere, piece=front_rules.ROCK_DOOR, hand=hand, set_into="cliff")
        self.assertIsNone(laid)
        self.assertIn("land draws the way", row["unlaid"])
        self.assertTrue(row["by_land"])
        self.assertNotIn("inside", row)

    def test_a_door_off_a_bridge_keeps_off_the_decks_water_texel(self):
        # 118836 E (2026-11-12): the Guardroom's front stood in the classes.bin texel the deck's water fills (the game sees it as river)
        bridge = dict(PLATE, kind="bridge")
        k = bf.CLASS_K
        bf.CLASS_K = 5              # texels that straddle the side line, as 118836's did (its line ran through a texel)
        try:
            _b, new, row, laid, out, along = lay("e", plate=bridge)
        finally:
            bf.CLASS_K = k
        bf.CLASS_K = 5
        self.assertNotIn("unlaid", row)
        self.assertGreater(row.get("gap", 0.0), 0.0)
        win = ml.window_of(bridge, "e", BOX, bf.WINDOW_IN)
        jj, ii = np.mgrid[win[0]:win[1], win[2]:win[3]]
        deck = bf.deck_texels(out, jj, ii)
        bf.CLASS_K = k
        self.assertFalse((bf.rect(out - row["gap"], along, 0.0, row["width"], row["depth"]) & deck).any())
        doc = bf.write({}, [dict(row, footprint=[(1, 2, 3)])])
        self.assertEqual(doc["buildings"]["100:east"]["gap"], row["gap"], "the gap reaches the game (mouth_seats.json)")
        _b, new, row, laid, out, along = lay("e")
        self.assertNotIn("gap", row, "no gap off a plain room")

    def test_the_games_samples_of_a_bridge_front_read_no_deck_texel(self):
        bridge = dict(PLATE, kind="bridge", part=[11.0, 16.0], middle=[5.0, 5.0])
        _b, _new, row, _laid, out, along = lay("e", plate=bridge, classes_dry=True)
        self.assertNotIn("unlaid", row)
        win = bf.window(bridge, {"side": "e", "piece": "tower"}, BOX)
        jj, ii = np.mgrid[win[0]:win[1], win[2]:win[3]]
        deck = bf.deck_texels(out, jj, ii)
        at = row.get("along", 0.0)
        self.assertFalse(bf.box_wet(deck, out - row["gap"], along - at, row["depth"], row["width"], (win[0], win[2])), row)

    def test_anothers_land_under_it_is_never_moved(self):
        walk = lambda ex, ny: np.abs(ny - 5.0) < 0.6
        _b, new, row, _laid, _o, _a = lay("e", held_at=walk)
        self.assertIsNone(new)
        self.assertIn("another's", row["unlaid"])

    def test_another_fronts_door_threshold_is_held_for_a_front(self):
        # lay_all(): the door of another front (front_doors) is held, whole, for every front but its own: the strip never moves it
        letter = "e"
        win = ml.window_of(PLATE, letter, BOX, bf.WINDOW_IN)
        j0, j1, i0, i1 = win
        jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
        ex, ny = east_cells(BOX, ii), north_cells(BOX, jj)
        fine = np.where(ex > 5.5, 14.5, 14.9).astype(np.float32)          # the room's floor a hair under the door's: levelled, no more
        door = (ex > 5.5 - 5.0 / 16.0) & (ex < 5.5 - 1.0 / 16.0) & (np.abs(ny - 5.0) < 3.0)
        fine[door] = 12.5
        front = {"key": "100:e|2:x", "room": "100", "side": letter, "piece": "tower"}
        shape = fine.shape
        held_beyond = np.zeros(shape, bool)
        held_beyond[ex > 5.5] = True
        mask = door[j0:j1, i0:i1]
        both = lambda doors: bf.lay_all([front], {"100": PLATE}, fine.copy(), BOX, np.zeros(shape, bool), [], [], held_beyond.copy(), None, doors)
        self.assertIn("footprint", both([])[0], "without the neighbour's door the strip is laid")
        rows = both([(("200", letter), win, mask)])
        self.assertNotIn("footprint", rows[0], "the strip would cover the neighbour's door: refused")
        self.assertIn("another's land", rows[0]["unlaid"])
        self.assertIn("footprint", both([(("100", letter), win, mask)])[0], "a front's own door is no obstacle to it")

    def test_a_hand_model_with_no_plate_is_moved_and_named(self):
        # ADR 0216 widened (Fable's night plan H2b, 2026-12-03): a hand's model whose doorway room the land has no plate for (a place inside
        # another's frame: 120664 E, 1647 N) is moved to its side and says so; a front with no hand model keeps its plain unlaid row
        fine = np.full((40, 40), 15.0, np.float32)
        hand = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "hut", "model_file": "res://a.glb", "hand": {"width": 7.0, "depth": 4.0}}
        plain = dict(hand, key="101:e|3:x", room="101", model_file="")
        rows = bf.lay_all([hand, plain], {}, fine, BOX, np.zeros(fine.shape, bool), [], [], np.zeros(fine.shape, bool), None, ())
        self.assertIn(bf.AT_ITS_SIDE, rows[0]["moved"])
        self.assertIn("moved", bf.census(rows))
        self.assertTrue(any(line.startswith("100:e") for line in bf.census(rows)["moved"]))
        self.assertNotIn("moved", rows[1])

    def test_a_front_on_water_has_no_ground_and_says_so(self):
        # FIX.659 (Shelter 1152 off the lake at 1151 E): water beyond the line and over the room's floor by the side, at the floor's own height:
        # no seat beyond, no strip inside: never dropped (ADR 0216), the model is moved to its doorway on the water, the row says why
        lake = lambda ex, ny: ex > 5.5 - 8.0 / 16.0
        for piece in ("house", "hut"):
            _b, new, row, laid, _o, _a = lay("e", wet_at=lake, piece=piece)
            self.assertNotIn("inside", row, piece)
            self.assertNotIn("no_ground", row, piece)
            self.assertIn(bf.WATER_UNDER, row.get("moved", ""), "%s: %s" % (piece, row))
            self.assertTrue(row.get("on_water"), "moved over the water it rests on its surface: %s" % row)
        # water only beyond the line: the front stands inside on its dry floor, on ground
        _b, new, row, laid, _o, _a = lay("e", wet_at=lambda ex, ny: ex > 5.5, piece="house")
        self.assertTrue(row["inside"])
        self.assertNotIn("no_ground", row)
        # dry land: on ground
        self.assertNotIn("no_ground", lay("e", piece="house")[2])

    def test_a_house_its_words_stand_over_the_water_stands_there_last(self):
        # FIX.785 slice 2 (REQ-49, the elven boathouse at 21446 E: "Now it's gone again"): a boathouse, a mill or a pier house by its words
        # stands over the water at its doorway where no seat on land holds, no land laid; where a seat on land holds it takes that seat
        lake = lambda ex, ny: ex > 5.5 - 8.0 / 16.0
        _b, new, row, laid, _o, _a = lay("e", wet_at=lake, piece="house", on_water=True)
        self.assertTrue(row.get("on_water"), row)
        self.assertNotIn("no_ground", row)
        self.assertIsNone(new)
        self.assertIsNone(laid)
        dry = lay("e", piece="house", on_water=True)[2]
        self.assertNotIn("on_water", dry, "on dry land it takes its seat on land")
        self.assertNotIn("no_ground", dry)
        other = lay("e", wet_at=lake, piece="house")[2]
        self.assertIn("moved", other, "a house its words do not stand over the water is moved there last, never dropped (ADR 0216)")
        self.assertNotIn("no_ground", other)

    def test_the_water_words_and_their_mark(self):
        self.assertTrue(bf.on_water_words("Hythe on the Celebrant. this structure is designed to house a variety of slender boats and barges"))
        self.assertTrue(bf.on_water_words("The Boathouse"))
        self.assertTrue(bf.on_water_words("Inside the Old Water Mill"))
        self.assertFalse(bf.on_water_words("A Windmill on the Hill"))
        self.assertFalse(bf.on_water_words("A small stone cottage"))
        fronts = [{"piece": "house", "into": "1"}, {"piece": "house", "into": "2"}, {"piece": "tower", "into": "1"}]
        bf.mark_on_water(fronts, {"1": "The Boathouse", "2": "A Cottage"})
        self.assertEqual([bool(f.get("on_water")) for f in fronts], [True, False, False])

    def test_ground_of_reads_the_rows_own_box(self):
        out, along = np.meshgrid(np.arange(-16.0, 16.01, 2.0), np.arange(-16.0, 16.01, 2.0))
        land = np.full(out.shape, 15.0)
        row = {"width": 6.0, "depth": 5.0, "along": 0.0, "inside": True, "back": bf.BACK_IN}
        self.assertEqual(bf.ground_of(land, None, out, along, 15.0, row), "")
        self.assertEqual(bf.ground_of(land, out < -3.0, out, along, 15.0, row), bf.WATER_UNDER, "an inside row's box is the room's own floor")
        self.assertEqual(bf.ground_of(land, out > 0.0, out, along, 15.0, row), "", "water past the line is not under an inside box")
        beyond = {"width": 6.0, "depth": 5.0, "along": 0.0}
        wet = (out > 8.0)
        self.assertEqual(bf.ground_of(land, wet, out, along, 15.0, beyond), "", "water past the box is no water under it")
        self.assertEqual(bf.ground_of(land, out > 3.0, out, along, 15.0, beyond), bf.WATER_UNDER)

    def test_the_land_laid_is_a_little_larger_than_the_model_it_is_fitted_to(self):
        # the game draws a hut's box wider and deeper than its fit (5.6 x 5.1 on 5.25 x 4.5): the floor is laid past it
        dip = lambda ex, ny: np.where(ex > 5.5 + (4.5 + 1.0) / 16.0, 14.0, 15.0)
        _b, new, row, laid, out, along = lay("e", dip, piece="hut")
        self.assertNotIn("unlaid", row)
        wide = (out >= 0.0) & (out <= row["depth"] + bf.BACK_PAD) & (np.abs(along) <= row["width"] / 2.0 + bf.SIDE_PAD)
        self.assertTrue(np.allclose(new[wide], 15.0, atol=1e-3))

    def test_every_fine_point_a_sample_of_the_box_reads_is_at_the_floor(self):
        # the game reads 5 x 5 samples on the model's box, each on a triangle of fine points that reach up to POINT past the box's edge
        # (ModelFooting.ground_under()): those points are laid at the floor, whatever the grid's phase (FIX.595: the tent of 101283 N read
        # 0.96 of air at its back, a fine point 1.3 past the row left under the floor by BACK_PAD 1.25)
        low = lambda ex, ny: np.where(ex > 5.5, 14.0, 15.0)
        for piece in ("hut", "house", "tower"):
            _b, new, row, _laid, out, along = lay("e", low, piece=piece)
            self.assertNotIn("unlaid", row, piece)
            read = (out >= 0.0) & (out <= row["depth"] + bf.POINT) & (np.abs(along - row.get("along", 0.0)) <= row["width"] / 2.0 + bf.POINT)
            self.assertTrue(np.allclose(new[read], 15.0, atol=1e-3), "%s: %s" % (piece, row))

    def test_a_shrunk_front_keeps_its_pads_and_is_never_narrower_than_least(self):
        # only the model shrinks, never the land laid round it: a share of the padded box less the pad left a house 1.0 wide on 4.25
        # (117736 S, FIX.614); no share narrows a model under LEAST
        flat = np.zeros((20, 20))
        out, along = np.meshgrid(np.linspace(-2.0, 18.0, 20), np.linspace(-10.0, 10.0, 20))
        for width, depth in ((4.0, 8.0), (10.0, 8.0), (7.0, 6.0)):
            for share in bf.SHRINK:
                size, _why = bf.seat(flat, out, along, 0.0, np.zeros(flat.shape, bool), width, depth, shares=(share,),
                                     pad=(2.0 * bf.SIDE_PAD, bf.BACK_PAD))
                if size is None:
                    continue
                self.assertAlmostEqual(size[0] - 2.0 * bf.SIDE_PAD, width * share, msg="%s at %s" % ((width, depth), share))
                self.assertAlmostEqual(size[1] - bf.BACK_PAD, depth * share)
                self.assertGreaterEqual(size[0] - 2.0 * bf.SIDE_PAD, bf.LEAST - 1e-9)

    def test_a_front_shallower_than_least_keeps_its_own_depth(self):
        # FIX.785: a hand's 3.85 x 2.1 house (18265 W) was refused as "no footprint" for being under LEAST deep at full size; it seats at
        # its own size, and still shrinks no further than that
        flat = np.zeros((40, 40))
        out, along = np.meshgrid(np.linspace(-2.0, 18.0, 40), np.linspace(-10.0, 10.0, 40))
        size, why = bf.seat(flat, out, along, 0.0, np.zeros(flat.shape, bool), 3.85, 2.1, pad=(2.0 * bf.SIDE_PAD, bf.BACK_PAD))
        self.assertIsNotNone(size, why)
        self.assertAlmostEqual(size[1] - bf.BACK_PAD, 2.1)
        self.assertEqual(bf.least_of(2.1), 2.1)
        self.assertEqual(bf.least_of(8.0), bf.LEAST)

    def test_box_air_reads_the_lowest_sample_of_the_box(self):
        _b, _n, _r, _l, out, along = lay("e")
        flat = np.full(out.shape, 15.0)
        self.assertEqual(bf.box_air(flat, out, along, 15.0, 5.0, 5.0), 0.0)
        pit = flat.copy()
        pit[(out > 1.5) & (out < 4.5) & (np.abs(along) < 2.5)] = 12.0
        self.assertGreater(bf.box_air(pit, out, along, 15.0, 5.0, 5.0), 0.5)

    def test_no_seat_hangs_over_what_the_game_lets(self):
        # FIX.708: the game's check lets a model hang FOOT_LEAST + 0.05 over the lowest of its 25 samples (rules_build_smoke); the bake kept
        # seats up to 0.65 and four houses floated 0.6. A seat is kept up to the game's FOOT_LEAST, whatever the drop behind its back.
        import re
        with open(os.path.join(ROOT, "src/runtime/world/model_footing.gd"), encoding="utf-8") as handle:
            foot = float(re.search(r"const FOOT_LEAST: float = ([0-9.]+)", handle.read()).group(1))
        self.assertLessEqual(bf.AIR_KEEP, foot)
        for drop in (0.9, 1.0, 1.1, 1.15, 1.2, 1.3, 1.5):
            land = lambda ex, ny, drop=drop: np.where((ex - 5.5) * 16.0 > 6.0, 15.0 - drop, 15.0)
            held = lambda ex, ny: (ex - 5.5) * 16.0 > 6.0                   # the land behind the model, another's: never levelled
            before, new, row, _laid, out, along = lay("e", land, held, piece="hut")
            self.assertNotIn("unlaid", row, drop)
            air = bf.box_air(new if new is not None else before.astype(float), out, along - row.get("along", 0.0), 15.0, row["depth"], row["width"])
            self.assertLessEqual(air, bf.AIR_KEEP + 1e-6, "drop %.2f: %s" % (drop, row))
        _b, _n, row, _l, _o, _a = lay("e", lambda ex, ny: np.where((ex - 5.5) * 16.0 > 6.0, 15.0 - 1.15, 15.0), lambda ex, ny: (ex - 5.5) * 16.0 > 6.0, piece="hut")
        self.assertLess(row["depth"], front_rules.SIZES["hut"][1], "0.57 of air under the full hut is not kept: a smaller share stands")

    def test_a_plates_wandering_point_does_not_move_the_rooms_middle(self):
        # 15687's plate point stood 5/16 cell north of its room's middle: the half-cell snap took the half cell north of it, 8 units along the
        # side. The planes stage records the room's middle beside the point it moves (bake/planes/planes_faces.py `middle`): the front is framed there.
        plate = {"c": [5.0, 5.0 - 0.3125], "middle": [5.0, 5.0], "f": 15.0, "tilt": [0.0, -0.1284], "part": [16.0, 16.0]}
        self.assertEqual(ml.middle(plate), (5.0, 5.0))
        self.assertAlmostEqual(ml.door_floor(plate), 15.0 + (-0.1284) * (0.3125 * ml.CELL), places=4)
        out, along, _run = ml.frame(plate, "e", np.array([5.5]), np.array([5.0]))
        self.assertEqual((float(out[0]), float(along[0])), (0.0, 0.0), "the side line is the room's rectangle's")

    def test_the_tower_model_is_the_cultures(self):
        from bake.room_rules import model_pool
        self.assertIn(bf.pick("tower", "dwarven", "intact"), model_pool.pieces_of("tower_dwarven"))
        self.assertIn(bf.pick("tower", "mannish", "ruined"), model_pool.pieces_of("ruined_tower_mannish"))
        self.assertEqual(bf.pick("house", "dwarven", ""), "")

    def test_every_word_for_a_people_takes_that_peoples_picks(self):
        # the site vocabulary says "dunedain", the place readings and the model catalogue say "numenorean": one people, one row, any word
        for word in ("numenorean", "Numenorean", "dunadan", "arnorian", "Men of Westernesse", "dunedain"):
            self.assertEqual(folk.people_word(word), "dunedain", word)
            self.assertEqual(bf.pick("tower", word, "ruined"), bf.pick("tower", "dunedain", "ruined"), word)
            self.assertEqual(bf.pick("tower", word, "intact", "", "9:north|10:south"), bf.pick("tower", "dunedain", "intact", "", "9:north|10:south"), word)
            self.assertEqual(bf.look_of("gate", word, ""), bf.GATE_LOOK["dunedain"], word)
        self.assertEqual(folk.people_word("elven"), "elven")
        self.assertEqual(folk.people_word(None), "")
        self.assertTrue(bf.pick("tower", "numenorean", "intact", "", "9:north|10:south"), "an intact Numenorean tower has a model")

    def test_a_fronts_people_is_its_buildings_room_and_its_state_its_sites(self):
        # O1: the people is the owner's (bake/inputs/folk.py), the building's room's, never the site's culture word
        sites = {"sites": {"space:x": [{"culture": "mannish", "state": "intact", "entrances": [{"way": "1:east|2:west"}]}]}}
        self.assertEqual(bf.state_of(sites, "1:east|2:west"), "intact")
        self.assertEqual(bf.people_of_front({"2": "dunedain", "1": "mannish"}, {"room": "1", "into": "2"}), "dunedain")
        self.assertEqual(bf.people_of_front({"1": "mannish"}, {"room": "1", "into": "2"}), "mannish")

    def test_every_pick_key_is_a_picks_key(self):
        # every row is keyed by a people row of data/folk_sizes.json (the owner's words, O1), never a synonym
        for table in (bf.TOWER_LOOK, bf.HOUSE_LOOK, bf.GATE_LOOK):
            for word in table:
                self.assertEqual(folk.people_word(word), word, "%s is no people row; key it by %s" % (word, folk.people_word(word)))

    def test_a_look_with_several_models_gives_one_by_the_fronts_key(self):
        # the user, 2026-11-19: several models of one people's tower are all used, each front keeps its own in every bake; FIX.797 step 3c: the
        # rule names the look, the catalogue's pool holds its models and model_pool.pool_pick() is the one pick
        from bake.room_rules import model_pool
        pools = {look: model_pool.pieces_of(look) for row in bf.TOWER_LOOK.values() for look in row.values() if look}
        several = {look: pool for look, pool in pools.items() if len(pool) > 1}
        self.assertTrue(several, "some people's tower has several models")
        for look, pool in several.items():
            seen = {model_pool.pick(look, "%d:east|%d:west" % (n, n + 1)) for n in range(64)}
            self.assertEqual(seen, set(pool), look)
            self.assertEqual(model_pool.pick(look, "7:north|8:south"), model_pool.pick(look, "7:north|8:south"))

    def test_every_look_a_rule_names_has_a_model(self):
        # a look with no installed piece draws nothing: every look the tables name is a pool of at least one installed model
        from bake.room_rules import model_pool
        named = {look for row in list(bf.TOWER_LOOK.values()) + list(bf.HOUSE_LOOK.values()) for look in row.values() if look}
        named |= set(bf.GATE_LOOK.values()) | {bf.BURNED_LOOK}
        for look in sorted(named):
            self.assertTrue(model_pool.pieces_of(look), look)

    def test_a_gate_is_the_cultures_gate_in_a_wall(self):
        # FIX.522: a gate front takes the city's gate by its culture, any culture; a way with a look of its own (a skull gate) keeps it
        from bake.room_rules import model_pool
        self.assertIn(bf.pick("gate", "elven", ""), model_pool.pieces_of(bf.GATE_LOOK["elven"]))
        self.assertIn(bf.pick("gate", "dunedain", "ruined"), model_pool.pieces_of(bf.GATE_LOOK["dunedain"]))
        self.assertIn(bf.pick("gate", "orc", ""), model_pool.pieces_of(bf.GATE_LOOK[""]))
        self.assertEqual(bf.pick("gate", "mannish", "", "evil"), "")

    def test_fronts_of_takes_the_building_fronts_and_walled_towns_with_a_model(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "tower", "by": "front"}},
                 {"key": "3:north|4:south", "a": "3", "b": "4", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "cut", "by": "front"}},
                 {"key": "5:west|6:east", "a": "5", "b": "6", "dir_a": "west", "dir_b": "east", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "town", "by": "front", "model": "res://x.glb"}},
                 {"key": "7:west|8:east", "a": "7", "b": "8", "dir_a": "west", "dir_b": "east", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "gate", "by": "hand"}}]
        got = [(f["room"], f["side"], f["piece"]) for f in front_rules.fronts_of(edges)]
        self.assertEqual(got, [("1", "e", "tower"), ("5", "w", "town")])

    def test_a_gated_front_is_no_side_model_to_beyond_and_keeps_its_hand_model(self):
        edge = {"key": "1:south|2:north", "a": "1", "b": "2", "dir_a": "south", "dir_b": "north", "way_kind": "portal",
                "portal": {"face": "a", "look": "model", "piece": "house", "by": "hand", "model": "res://x.glb", "gated": True}}
        plain = {**edge, "portal": {**edge["portal"], "gated": False}}
        self.assertIsNone(front_rules.beyond(edge, "1"))
        self.assertTrue(front_rules.fronts_of([edge])[0]["gated"])
        self.assertIsNotNone(front_rules.beyond(plain, "1"))
        self.assertNotIn("gated", front_rules.fronts_of([plain])[0])

    def test_a_gated_house_stands_behind_the_gap_of_a_course_gate_never_on_the_fence_line(self):
        _l, _n, plain, _laid, _o, _a = lay("s", piece="house")
        _l, _n, gated, _laid, _o, _a = lay("s", piece="house", gated=True)
        self.assertFalse(plain.get("gap"), plain)
        self.assertGreaterEqual(gated.get("gap", 0.0), bf.COURSE_GAP, gated)

    def test_a_rock_door_front_belongs_to_the_room_that_states_the_look(self):
        for face, room, side in (("a", "1", "n"), ("b", "2", "s")):
            edge = {"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "way_kind": "door",
                    "door": {"face": face, "look": "rockdoor", "size": 1.0}}
            front = front_rules.fronts_of([edge])[0]
            self.assertEqual((front["room"], front["side"], front["piece"]), (room, side, front_rules.ROCK_DOOR))
            self.assertTrue(front_rules.rock_laid(edge, {(room, side): {(0, 0)}}))
            self.assertFalse(front_rules.rock_laid(edge, {("2" if room == "1" else "1", side): {(0, 0)}}))

    def test_a_hand_size_and_place_reach_the_drawn_front(self):
        # MAPEDIT.623: the hand's smaller tower, moved, never showed; every front the bake draws takes the hand's size and `along`
        edges = [{"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "dark_tower", "by": "front",
                             "hand_front": {"along": 2.0, "width": 5.0, "depth": 6.0}}}]
        m = front_rules.fronts_of(edges)[0]
        self.assertEqual(front_rules.size_of(m), (5.0, 6.0))
        for letter in "nsew":
            _b, _new, row, _laid, out, along = lay(letter, piece="dark_tower", hand=dict(m["hand"]))
            self.assertNotIn("inside", row, letter)
            self.assertEqual((row["width"], row["depth"], row["along"]), (5.0, 6.0, 2.0), letter)

    def test_the_land_may_shrink_a_hand_front_and_the_census_says_it_kept_the_hand(self):
        hand = {"along": 3.0, "width": 7.0, "depth": 9.0}
        for land in (lambda ex, ny: np.where(ex > 5.5 + 6.0 / 16.0, 13.0, 15.0), lambda ex, ny: np.where(ex > 5.5 + 1.0 / 16.0, 0.0, 15.0), None):
            _b, _new, row, _laid, _o, _a = lay("e", land, hand=dict(hand))
            self.assertFalse(bf.hand_ignored(row, hand), row)
            self.assertEqual(bf.census([row])["hand_ignored"], 0)
        self.assertTrue(bf.hand_ignored({"width": 8.0, "depth": 8.0, "along": 0.0}, hand))
        self.assertTrue(bf.hand_ignored({"width": 8.0, "depth": 9.5, "along": 3.0, "inside": True}, hand), "an inside row never grows past the hand")

    def test_a_front_two_cells_wide_is_drawn_at_its_size_over_both_cells(self):
        for letter in "nsew":
            _land, _new, row, _laid, _out, _along = lay(letter, piece="house", hand={"along": 8.0, "width": 32.0, "depth": 16.0})
            self.assertEqual((row["width"], row["depth"], row["along"]), (32.0, 16.0, 8.0), letter)
            self.assertNotIn("unlaid", row, letter)

    def test_a_hand_along_stays_within_the_side(self):
        m = {"piece": "tower", "hand": {"along": 40.0}}
        self.assertEqual(bf.along_of(m, 8.0, 6.0), 5.0)
        self.assertEqual(bf.along_of({"piece": "tower"}, 8.0, 6.0), 0.0)

    def test_a_house_leans_to_its_plots_closed_flank(self):
        # 114553 (94, -53) south into house-119768's plot (94, -54): 112685 (95, -54) east of the plot has no exit west (MAPEDIT.1326)
        plate = {"c": [94.0, -53.0], "f": 0.0}
        m = {"piece": "house", "side": "s", "room": "114553"}
        rooms_at = {(95, -54): "112685", (93, -54): "112684"}
        exits = {("112684", "east")}
        self.assertEqual(bf.lean_of(m, plate, rooms_at, exits), 1, "toward the closed east flank")
        self.assertEqual(bf.lean_of(m, plate, rooms_at, exits | {("112685", "west")}), 0, "both open: the middle")
        self.assertEqual(bf.lean_of(m, plate, rooms_at, set()), 0, "both closed: the middle, the plot's course closes the rest")
        self.assertEqual(bf.lean_of(m, plate, {(93, -54): "112684"}, set()), -1, "toward the west flank, the only room there")
        self.assertEqual(bf.lean_of(dict(m, piece="tower"), plate, rooms_at, exits), 0, "a tower stands where it is")
        self.assertEqual(bf.lean_of({"piece": "hut", "side": "e", "room": "r"}, plate, {(95, -52): "n"}, set()), 1, "an east front: north is higher")
        self.assertEqual(bf.along_of(dict(m, lean=1), 8.0, 10.0), 3.0, "against the end, the model within the side")
        self.assertEqual(bf.along_of(dict(m, lean=1), 8.0, 12.0), 0.0, "a model 11 units or wider stays in the middle")
        self.assertEqual(bf.along_of(dict(m, lean=1, hand={"along": -2.0}), 8.0, 10.0), -2.0, "a hand's along wins")

    def test_no_front_takes_its_kinds_size_past_the_hand(self):
        hand = {"width": 5.0, "depth": 6.0}
        for piece in front_rules.PIECES:
            front = {"piece": piece, "size": (7.0, 4.0), "hand": hand}
            self.assertEqual(front_rules.size_of(front), (5.0, 6.0), piece)
            _, _, row, _, _, _ = lay(piece=piece, hand=hand)
            self.assertEqual((row["width"], row["depth"]), (5.0, 6.0), piece)


OVER_LINE = types.MappingProxyType({"width": 8.0, "depth": 10.0, "over_line": 4.0})


class OverTheLine(unittest.TestCase):
    def lay(self, on_water=True, held_at=None):
        ground = lambda ex, ny: np.where(ex > 5.5, 17.0, 13.0)
        return lay("e", land_at=ground, wet_at=lambda ex, ny: ex < 5.5, piece="house", hand=OVER_LINE, on_water=on_water, held_at=held_at)

    def test_a_house_from_the_water_stands_partly_over_its_own_room(self):
        before, new, row, laid, out, along = self.lay()
        self.assertEqual((row["gap"], row["width"], row["depth"]), (-4.0, 8.0, 10.0))
        self.assertTrue(row["on_water"])
        for key in ("inside", "moved", "unlaid", "no_ground"):
            self.assertNotIn(key, row)
        under = (out >= -4.0) & (out <= 6.0 + bf.POINT / 2.0) & (np.abs(along) <= 4.0) & (before > 15.0)
        self.assertTrue(under.any())
        self.assertTrue((laid == under).all())
        self.assertTrue((new[under] == 15.0).all())
        self.assertTrue((new[~under] == before[~under]).all())

    def test_held_land_under_it_is_not_cut(self):
        walk = lambda ex, ny: ex > 5.5 + 3.0 / 16.0
        before, new, _row, laid, _o, _a = self.lay(held_at=walk)
        jj = walk(*_grid("e"))
        self.assertTrue(laid.any())
        self.assertFalse((laid & jj).any())
        self.assertTrue((new[jj] == before[jj]).all())

    def test_the_line_is_refused_for_a_house_that_does_not_stand_from_the_water(self):
        with self.assertRaises(ValueError):
            self.lay(on_water=False)

    def lay_all(self, depth, classes_wet=None):
        ex, ny = _whole()
        fine = np.where(ex > 5.5, 17.0, 13.0).astype(np.float32)
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house", "on_water": True,
                 "hand": {"width": 6.0, "depth": depth, "over_line": 4.0}}
        rows = bf.lay_all([front], {"100": PLATE}, fine, BOX, ex < 5.5, [], [], np.zeros(SHAPE, bool), None, (), None, classes_wet)
        out, along, _run = ml.frame(PLATE, "e", ex, ny)
        return fine, rows[0], out, along

    def row_past(self, least):
        out = ml.frame(PLATE, "e", *_whole())[0]
        return float(np.unique(out[out >= least]).min())

    def test_no_land_shows_under_a_back_edge_just_short_of_a_point_row(self):
        row_at = self.row_past(2.0)
        fine, row, out, along = self.lay_all(row_at + 4.0 - 0.01)
        under = (out >= 0.0) & (out <= row_at + 1e-6) & (np.abs(along) <= 3.0)
        self.assertTrue((out[under] > row_at - 0.01).any())
        self.assertTrue((fine[under] == 15.0).all(), row)
        self.assertTrue((fine[out > row_at + 1e-6] != 15.0).all(), "never the row after it")

    def test_dry_land_in_a_water_texel_is_cut(self):
        ex = _whole()[0]
        texels = np.ones(SHAPE, bool)
        fine, row, out, along = self.lay_all(7.0, texels)
        under = (out >= 0.0) & (out <= 3.0) & (np.abs(along) <= 3.0)
        self.assertTrue(under.any() and (ex[under] > 5.5).all())
        self.assertTrue((fine[under] == 15.0).all(), row)

    def test_the_line_is_a_hand_key_and_no_house_stands_wholly_behind_it(self):
        self.assertIn("over_line", front_rules.HAND_KEYS)
        with self.assertRaises(ValueError):
            lay("e", piece="house", hand=dict(OVER_LINE, over_line=10.0), on_water=True)


class FrontRow(unittest.TestCase):
    """Every key of a front row the game reads reaches it (written(); facts.json `building.front_row` `game_reads`, the game's
    BuildingFront.ROW_KEYS). A whitelist of the written keys dropped `on_water`: the boathouse of 21446 E stood under the river."""

    def game_reads(self):
        with open(os.path.join(ROOT, "docs", "contracts", "facts.json"), encoding="utf-8") as f:
            rows = {r["id"]: r for r in json.load(f)["rows"]}
        return rows["building.front_row"]["game_reads"]

    def test_no_key_the_game_reads_stays_in_the_bake(self):
        self.assertFalse(set(self.game_reads()) & bf.INTERNAL)

    def test_a_row_with_every_read_key_is_written_with_each(self):
        row = {"key": "1:east|2:west", "room": "1", "side": "e", "footprint": [(0, 0, 1)]}
        row.update({k: 1.0 for k in self.game_reads() if k != "laid"})
        entry = bf.written(row)
        for k in self.game_reads():
            self.assertIn(k, entry, k)
        self.assertTrue(entry["laid"])
        for k in bf.INTERNAL:
            self.assertNotIn(k, entry, k)

    def test_a_house_over_the_water_says_so_to_the_game(self):
        doc = bf.write({}, [{"key": "21446:east|21921:west", "room": "21446", "side": "e", "piece": "house", "along": 0.0, "width": 10.0,
                             "depth": 8.0, "on_water": True, "outside": "water under the model"}])
        row = doc["buildings"]["21446:east"]
        self.assertTrue(row["on_water"])
        self.assertFalse(row["laid"])
        json.dumps(doc)


class NeverDropped(unittest.TestCase):
    """ADR 0216 (the user, 2026-12-02: "We should never drop hand crafted models, unless hand-dropped"): no seat rule drops a model."""

    def test_with_every_spot_blocked_the_model_is_moved_to_its_doorway_never_dropped(self):
        everything = lambda ex, ny: np.ones_like(ex, bool)
        for piece in ("house", "hut", "chapel", "tower"):
            _b, new, row, laid, _o, _a = lay("e", held_at=everything, piece=piece)
            self.assertNotIn("no_ground", row, piece)
            self.assertTrue(row.get("moved"), "%s: %s" % (piece, row))
            self.assertGreater(row["width"], 0.0)
            self.assertTrue(hf.drawn(row), "the game stands it: %s" % row)

    def test_a_moved_model_never_stands_inside_a_face_beyond_its_line(self):
        # FIX.797, 7816 E: no seat anywhere, the land beyond the line a face (80 to 90 over a floor of 77): the cabin stood its front on the
        # line, its body in the rock. Moved, it stands inside its room before the face, on land no more than FACE_KEEP over its floor
        everything = lambda ex, ny: np.ones_like(ex, bool)
        for start in (0.0, -2.0):          # the face from the line, and from two units inside the room
            face = lambda ex, ny, start=start: np.where((ex - 5.5) * 16.0 > start, 25.0, 15.0)
            land, _new, row, _laid, out, along = lay("e", land_at=face, held_at=everything, piece="hut")
            self.assertTrue(row.get("moved"), row)
            self.assertTrue(row.get("inside"), row)
            box = (out >= -row["depth"] - row["back"]) & (out <= -row["back"]) & (np.abs(along - row.get("along", 0.0)) <= row["width"] / 2.0)
            self.assertLessEqual(float(land[box].max()), 15.0 + bf.FACE_KEEP, row)
            self.assertTrue(hf.drawn(row), row)

    def test_a_moved_model_on_open_land_keeps_its_doorway(self):
        everything = lambda ex, ny: np.ones_like(ex, bool)
        _l, _n, row, _laid, _o, _a = lay("e", held_at=everything, piece="hut")
        self.assertTrue(row.get("moved"))
        self.assertNotIn("inside", row)

    def test_only_a_hands_drop_stands_no_model_and_it_is_no_fault(self):
        rows = {"1:north": {"piece": "house", "width": 8.0, "depth": 6.0, "no_ground": "dropped by hand: x", "dropped": "x"},
                "2:south": {"piece": "house", "width": 8.0, "depth": 6.0, "no_ground": "no spot"}}
        got = hf.faults(rows, {}, {}, BOX)
        self.assertEqual([n for n, _d in got["no_model"]], ["2:south"], "a rule's no_ground fails; the hand's drop does not")

    def test_a_hands_drop_reaches_the_row(self):
        e = {"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
             "portal": {"face": "a", "look": "model", "piece": "house", "by": "hand", "hand_front": {"drop": "the user: no house here"}}}
        self.assertEqual(front_rules.fronts_of([e])[0]["hand"]["drop"], "the user: no house here")


class ModelFit(unittest.TestCase):
    """The box a front's model is drawn in is decided once, before the land is laid (fit_models()): the row is the house the game draws,
    and the side pass's spans are where it stands (FEAT.271 plot)."""

    def test_a_model_is_drawn_at_the_largest_fit_of_its_box_and_no_taller_than_its_cap(self):
        self.assertEqual(bf.model_fit(10.0, 8.0, (5.0, 4.0, 2.0)), (10.0, 4.0))          # across fits first: the depth is the model's
        self.assertEqual(bf.model_fit(10.0, 8.0, (5.0, 4.0, 8.0)), (5.0, 8.0))           # deep fits first
        self.assertEqual(bf.model_fit(10.0, 8.0, (5.0, 4.0, 2.0), tallest=4.0), (5.0, 2.0))   # the cap holds it smaller still

    def test_the_games_fit_of_the_fitted_box_draws_the_same_model(self):
        size = (10.4, 11.1, 8.7)
        w, d = bf.model_fit(12.0, 12.0, size)
        again = bf.model_fit(w, d, size)
        self.assertLessEqual(max(w - again[0], d - again[1]), 0.03, "fitted once, the game's fit draws it again at the row")

    def test_fit_models_cuts_a_hand_models_box_to_its_model_and_leaves_the_rest(self):
        fronts = [{"key": "a", "room": "1", "piece": "house", "space": "space:s", "model_file": "res://m.glb", "hand": {"width": 10.0, "depth": 8.0}},
                  {"key": "b", "room": "2", "piece": "house", "hand": {"width": 10.0, "depth": 8.0}},
                  {"key": "c", "room": "3", "piece": "house", "space": "space:grown", "model_file": "res://m.glb", "hand": {"width": 10.0, "depth": 8.0}},
                  {"key": "d", "room": "4", "piece": "hut", "course": True, "model_file": "res://m.glb", "hand": {"width": 10.0, "depth": 8.0}}]
        fronts.append({"key": "e", "room": "5", "piece": "house", "model_file": "res://hole.glb", "hand": {"width": 10.0, "depth": 8.0}})
        fronts.append({"key": "f", "room": "6", "piece": "house", "model_file": bf.model_doors.SHELLS + "tower.json", "hand": {"width": 10.0, "depth": 8.0}})
        out = bf.fit_models(fronts, caps={"space:grown": None}, measure=lambda path: (5.0, 4.0, 2.0), smials={"res://hole.glb"})
        self.assertEqual(front_rules.size_of(out[0]), (10.0, 4.0))
        for kept in out[1:]:
            self.assertEqual(front_rules.size_of(kept), (10.0, 8.0), kept["key"])

    def test_a_place_built_as_a_plan_is_levelled_under_that_plans_own_box(self):
        fronts = [{"key": "a", "room": "1", "piece": "house", "space": "space:plan", "hand": {"width": 10.0, "depth": 4.0, "along": 1.0}},
                  {"key": "b", "room": "2", "piece": "tower", "space": "space:other", "hand": {"width": 10.0, "depth": 8.0}}]
        out = bf.fit_models(fronts, caps={}, smials=(), plans={"space:plan": (7.0, 7.5, 0.0)})
        self.assertEqual([front_rules.size_of(front) for front in out], [(7.0, 7.5), (10.0, 8.0)])
        self.assertEqual(out[0]["hand"]["along"], 1.0)
        self.assertTrue(all(min(box[:2]) > 0.0 for box in bf.plan_boxes().values()))

    def test_the_hand_models_file_reaches_the_front(self):
        e = {"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
             "portal": {"face": "a", "look": "model", "piece": "house", "by": "front", "model": "res://m.glb", "space": "space:s",
                        "hand_front": {"width": 10.0, "depth": 8.0}}}
        self.assertEqual(front_rules.fronts_of([e])[0]["model_file"], "res://m.glb")
        e["portal"]["model"] = "built"
        self.assertNotIn("model_file", front_rules.fronts_of([e])[0])


class OverHouses(unittest.TestCase):
    """A front's seat whose box lies over another house (house_faults.clash(): a miniature's built plate, a pad, an earlier front) is never taken."""

    def test_a_front_is_never_laid_over_a_miniature_houses_plate(self):
        from bake.planes import house_faults as hf
        _land, _new, free, _laid, _out, _along = lay("e")
        self.assertIn("footprint", free) if "footprint" in free else self.assertNotIn("unlaid", free)
        box = hf.box_cells(free, "e", PLATE)
        plate_all = [("200", (box[0] - 0.2, box[1] - 0.2, box[2] + 0.2, box[3] + 0.2))]
        _land, new, row, laid, _out, _along = lay("e", houses=hf.house_rects((), plate_all))
        if new is not None:         # slid or inside: its box clears every plate, at every spot tried
            self.assertIsNone(hf.clash(hf.box_cells(row, "e", PLATE), "100", hf.house_rects((), plate_all)))
            self.assertNotEqual((row.get("along"), row.get("inside")), (free.get("along"), free.get("inside")))
        else:
            self.assertIn("unlaid", row)

    def test_a_front_with_every_spot_over_a_house_is_unlaid_with_the_reason(self):
        from bake.planes import house_faults as hf
        everywhere = [("200", (-100.0, -100.0, 100.0, 100.0))]
        _land, new, row, laid, _out, _along = lay("e", houses=hf.house_rects((), everywhere))
        self.assertIsNone(new)
        self.assertIn("would stand over the miniature house of 200", row["unlaid"])
        self.assertIn("would stand over the miniature house of 200", row["moved"], "moved, never dropped (ADR 0216)")
        self.assertNotIn("no_ground", row)

    def test_the_fronts_own_miniature_room_never_blocks_it(self):
        from bake.planes import house_faults as hf
        everywhere = [("100", (-100.0, -100.0, 100.0, 100.0))]
        _land, new, row, _laid, _out, _along = lay("e", houses=hf.house_rects((), everywhere))
        self.assertNotIn("unlaid", row)

    def test_one_predicate_for_the_seat_and_the_verify(self):
        from bake.planes import house_faults as hf
        pad = {"laid": True, "centre": [5.0, 5.0], "half": [8.0, 8.0], "rooms": ["9"]}
        box = (5.2, 5.2, 6.0, 6.0)
        self.assertEqual(hf.clash(box, "1", hf.house_rects([pad], [])), "the house pad of 9")
        self.assertIsNone(hf.clash((9.0, 9.0, 10.0, 10.0), "1", hf.house_rects([pad], [])))


class OpenWater(unittest.TestCase):
    """No pad raises land over a room's water along its open side or over the sea's apron (FEAT.271, 878 A Dwarven Home by the Lhun mouth): the
    fronts hold every point the verify's check reads (bake/side_plan/open_sides.py checked_mask()), one mask for the stage and the verify; and the cell a
    house's room left is its pad's ground, as its room's rect was."""
    SEA = 14.0
    WATER = {"c": [7.0, 3.0], "f": 14.0, "water": 14.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}

    def world(self):
        jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
        ex, ny = east_cells(BOX, ii), north_cells(BOX, jj)
        fine = np.where((np.abs(ex - 5.0) < 0.5) & (np.abs(ny - 5.0) < 0.5), 15.0, self.SEA - 0.5).astype(np.float32)   # the room's floor, the sea's floor round it
        return fine, {"100": PLATE, "200": self.WATER}, [{"room": "200", "side": "north"}, {"room": "200", "side": "west"}]

    def faults(self, fine, plates, sides, vacated=()):
        from bake.side_plan import open_sides as OS
        return OS.open_side_faults(fine, BOX, plates, sides, 8, sea_level=self.SEA, vacated=vacated)

    def test_the_mask_is_every_point_the_check_reads(self):
        from bake.side_plan import open_sides as OS
        fine, plates, sides = self.world()
        mask = OS.checked_mask(fine.shape, BOX, plates, sides, 8, sea_level=self.SEA)
        self.assertTrue(mask.any())
        self.assertEqual(self.faults(fine, plates, sides), [])
        self.assertEqual(self.faults(np.where(mask, fine, 40.0).astype(np.float32), plates, sides), [], "land raised off the mask: never read")
        self.assertNotEqual(self.faults(np.where(mask, 40.0, fine).astype(np.float32), plates, sides), [], "land raised on it: a fault")

    def test_a_cell_a_room_left_is_ground(self):
        fine, plates, sides = self.world()
        raised = fine.copy()
        jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
        ex, ny = east_cells(BOX, ii), north_cells(BOX, jj)
        raised[(np.abs(ex - 6.0) < 0.45) & (np.abs(ny - 4.0) < 0.45)] = self.SEA + 1.0       # a pad's ground in the cell west of the water's north side
        self.assertNotEqual(self.faults(raised, plates, sides), [], "over the sea, no room's ground")
        self.assertEqual(self.faults(raised, plates, sides, vacated=[[6, 4]]), [], "in a cell a house's room left: its pad's ground")

    def test_a_front_never_raises_a_checked_point(self):
        from bake.side_plan import open_sides as OS
        fine, plates, sides = self.world()
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house"}
        lay_with = lambda held: bf.lay_all([front], {"100": PLATE}, land := fine.copy(), BOX, np.zeros(fine.shape, bool), [], [], held, None, ()) and land
        bare = lay_with(np.zeros(fine.shape, bool))
        self.assertNotEqual(self.faults(bare, plates, sides), [], "unheld, the pad stands over the sea's apron")
        mask = OS.checked_mask(fine.shape, BOX, plates, sides, 8, sea_level=self.SEA)
        held = lay_with(mask.copy())
        self.assertTrue(np.array_equal(held[mask], fine[mask]))
        self.assertEqual(self.faults(held, plates, sides), [])


class OffADeck(unittest.TestCase):
    """A front off a room up a tree (heights.json `fixed`, kind "aloft"): the model on the land, its way in at the deck."""

    FIXED = types.MappingProxyType({"100": {"floor": 15.0, "kind": "aloft", "rect": [4.5, 4.5, 1.0, 1.0]}})
    TRUNK = "res://assets/made_up/trunk.glb"

    def stood(self, ground, size=(10.0, 8.0, 10.0), sill=0.0, hand=None, held=None, more=()):
        from bake.planes import aloft_fronts
        ex, ny = _whole()
        fine = (ground(ex, ny) if callable(ground) else np.full(SHAPE, ground)).astype(np.float32)
        before = fine.copy()
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "hut", "model_file": self.TRUNK,
                 "hand": hand or {"width": size[0], "depth": size[2]}}
        held = np.zeros(SHAPE, bool) if held is None else held(ex, ny)
        with unittest.mock.patch.object(aloft_fronts.building_size, "model_size", return_value=size), \
                unittest.mock.patch.object(aloft_fronts.model_doors, "opening", return_value={"sill": sill} if sill else {}):
            rows = bf.lay_all([front, *more], {}, fine, BOX, np.zeros(SHAPE, bool), [], [], held, aloft=aloft_fronts.frames(self.FIXED))
        self.assertTrue((fine == before).all(), "no land is laid")
        self.assertFalse(bf.hand_ignored(rows[0], front["hand"]), rows[0])
        out, along, _run = ml.frame(PLATE, "e", ex, ny)
        under = bf.rect(out, along, rows[0]["along"], rows[0]["width"], rows[0]["depth"])
        return rows, fine[under], rows[0]["width"] / size[0]

    def test_the_base_is_on_the_land_and_enough_of_the_model_over_the_deck_for_a_way_in(self):
        (row,), under, scale = self.stood(10.6)
        self.assertAlmostEqual(row["rise"], -4.4, places=3)
        self.assertAlmostEqual(15.0 + row["rise"], float(under.min()), places=3)
        self.assertGreaterEqual(8.0 * scale + row["rise"], 3.5)
        self.assertEqual((row["width"], row["depth"]), (10.0, 10.0))
        self.assertNotIn("moved", row)
        entry = bf.written(row)
        self.assertEqual((entry["rise"], entry["laid"]), (row["rise"], False))

    def test_on_a_slope_no_corner_of_the_base_hangs(self):
        (row,), under, _scale = self.stood(lambda ex, ny: 13.0 - 0.8 * (ny - 5.0))
        self.assertLessEqual(15.0 + row["rise"], float(under.min()) + 0.05)

    def test_a_model_with_a_way_in_of_its_own_is_sized_till_that_is_at_the_deck(self):
        (row,), under, scale = self.stood(11.0, size=(10.0, 12.0, 8.0), sill=5.0)
        self.assertAlmostEqual(5.0 * scale, 4.0, delta=0.06)
        self.assertAlmostEqual(row["rise"], -5.0 * scale, delta=0.01)
        self.assertAlmostEqual(15.0 + row["rise"], float(under.min()), delta=0.06)

    def test_land_too_near_the_deck_takes_the_base_and_leaves_the_way_in_at_the_deck(self):
        for near in (2.0, 2.5):
            (row,), under, scale = self.stood(15.0 - near, size=(10.0, 12.0, 8.0), sill=5.0)
            self.assertEqual(scale, bf.SHRINK[-1])
            self.assertAlmostEqual(5.0 * scale + row["rise"], 0.0, places=2)
            self.assertAlmostEqual(float(under.min()) - 15.0 - row["rise"], 5.0 * scale - near, places=2)
            self.assertNotIn("moved", row)

    def test_the_way_in_is_at_the_deck_or_the_row_says_moved(self):
        steep = [lambda ex, ny, fall=fall: 12.0 - fall * (ny - 5.0) for fall in (0.4, -0.4)]

        def pit(ex, ny):
            return np.where(ex > 7.0, 8.0, 12.5)

        moved = 0
        for ground in [*(15.0 - low for low in np.arange(0.0, 9.0, 0.5)), *steep, pit]:
            for sill in (0.0, 0.5, 2.0, 5.0):
                (row,), under, scale = self.stood(ground, size=(10.0, 12.0, 8.0), sill=sill)
                land = float(under.min()) - 15.0
                if "moved" in row:
                    moved += 1
                    self.assertAlmostEqual(row["rise"], land, delta=0.1)
                    continue
                self.assertLessEqual(row["rise"], land + 0.3, "no base hangs")
                if sill >= 1.0:
                    self.assertAlmostEqual(sill * scale + row["rise"], 0.0, delta=0.3)
                else:
                    self.assertGreaterEqual(12.0 * scale + row["rise"], 3.5 - 0.3)
        self.assertGreater(moved, 0)

    def test_a_way_in_under_the_deck_at_the_rule_size_is_moved_not_passed_off_as_any_model(self):
        (row,), _under, _scale = self.stood(9.0, size=(10.0, 12.0, 8.0), sill=5.0)
        self.assertIn("too low", row["moved"])

    def test_a_model_too_low_for_a_way_in_is_kept_on_the_land_at_its_rule_size_and_named(self):
        (row,), under, scale = self.stood(9.0)
        self.assertEqual(scale, 1.0)
        self.assertAlmostEqual(15.0 + row["rise"], float(under.min()), places=3)
        self.assertIn("too low", row["moved"])
        self.assertEqual(len(bf.census([dict(row)])["moved"]), 1)

    def test_it_slides_off_land_that_is_anothers_and_no_later_house_stands_over_it(self):
        from bake.planes import aloft_fronts, house_faults
        hand = {"width": 6.0, "depth": 6.0}
        later = {"key": "100:e|3:y", "room": "100", "side": "e", "piece": "hut", "model_file": self.TRUNK, "hand": hand}
        rows, _under, _scale = self.stood(12.0, size=(6.0, 12.0, 6.0), hand=hand, more=[later],
                                          held=lambda ex, ny: (ex > 5.5) & (ny < 4.95) & (ny > 4.85))
        self.assertGreater(rows[0]["along"], 0.0)
        self.assertAlmostEqual(rows[0]["slid"], rows[0]["along"])
        boxes = [house_faults.box_cells(row, "e", aloft_fronts.frames(self.FIXED)["100"]) for row in rows]
        self.assertFalse(house_faults.clash(boxes[1], "100", [(None, "the first", boxes[0])]), rows)

    def test_a_deck_over_water_is_no_front_up_a_tree(self):
        from bake.planes import aloft_fronts
        self.assertEqual(aloft_fronts.frames({"1": {"floor": 3.0, "kind": "bridge", "rect": [0, 0, 1, 1]}, "2": {"floor": 3.0, "kind": "aloft"}}), {})


if __name__ == "__main__":
    unittest.main()


def _core(mask):
    """(i0, i1, j0, j1) fine points of a core mask over the whole grid (heights.json `core`)."""
    jj, ii = np.nonzero(mask)
    return int(ii.min()), int(ii.max()) + 1, int(jj.min()), int(jj.max()) + 1


class Outside(unittest.TestCase):
    """ADR 0163 (the user, 2026-11-28): a house stands OUTSIDE its doorway ("Outside, may overlap neighbour"), slid along the side where its
    spot is taken, one model for one house ("One house, both doors"), a house of two floors levelled to its front room with a step at the
    other door ("Full size, level to 1855"), and inside against the wall only where no spot outside holds ("Inside, against the wall")."""

    def grid(self):
        jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
        return east_cells(BOX, ii), north_cells(BOX, jj)

    def lay_all(self, fronts, fine, cores=(), doors=(), plates=None, held=None, **more):
        held = np.zeros(SHAPE, bool) if held is None else held
        return bf.lay_all(fronts, plates or {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), list(cores), [], held, None, list(doors), **more)

    def test_the_water_the_game_reads_is_no_ground_for_a_model_it_moves_off_water(self):
        # FIX.708: 1151 E's Shelter stood on 25 of 25 water points of classes.bin (the water sheet had none under it): the layer the game reads
        # keeps a house off it, a town (wider than the game moves off water) is not asked
        ex, ny = self.grid()
        fine = np.full(SHAPE, 15.0, np.float32)
        tex = np.zeros((SHAPE[0] // bf.CLASS_K, SHAPE[1] // bf.CLASS_K, 4), np.uint8)
        tex[:, 12:, 2] = 200                     # every texel from the 12th (fine point 48, the side line) east is a river's
        wet = bf.class_wet(tex, SHAPE)
        self.assertTrue(wet[:, 48:].all() and not wet[:, :48].any())
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house"}
        dry = self.lay_all([front], fine.copy())[0]
        self.assertNotIn("no_ground", dry)
        row = self.lay_all([front], fine.copy(), classes_wet=wet)[0]
        self.assertTrue(row.get("no_ground") or row.get("inside"), row)
        self.assertNotIn("footprint", row if row.get("no_ground") else {})
        # decided by the size the row is laid at, the model the game draws: a hand's 14 laid no wider than CLASS_WET_LARGEST keeps off the water
        # too (bake1204: 1151 E's Shelter, its hand 12.48 drawn at 7.8, stood on 25 water points); one laid wider is not asked
        wide = dict(front, hand={"width": 14.0, "depth": 6.0})
        laid = self.lay_all([wide], fine.copy(), classes_wet=wet)[0]
        if max(float(laid.get("width", 0.0)), float(laid.get("depth", 0.0))) <= bf.CLASS_WET_LARGEST:
            self.assertTrue(laid.get("no_ground") or laid.get("inside") or laid.get("moved"), laid)
        else:
            self.assertNotIn(bf.WATER_UNDER, laid.get("no_ground", ""))
        # the rule is the laid size's (reads_class_water()): 1151 E's Shelter, its hand 12.48 x 12.46, laid 7.8 x 7.79
        self.assertTrue(bf.reads_class_water({"width": 7.8, "depth": 7.79, "hand": {"width": 12.48, "depth": 12.46}}))
        self.assertFalse(bf.reads_class_water({"width": 12.48, "depth": 7.0}))
        town = dict(front, hand={"width": 14.0, "depth": 14.0}, piece="house")
        big = self.lay_all([town], np.full(SHAPE, 15.0, np.float32), classes_wet=wet)[0]
        if max(float(big.get("width", 0.0)), float(big.get("depth", 0.0))) > bf.CLASS_WET_LARGEST:
            self.assertNotIn(bf.WATER_UNDER, big.get("no_ground", ""))
        self.assertFalse(bf.class_wet(None, SHAPE).any())

    def test_no_sample_the_game_reads_under_a_front_laid_outside_lies_in_a_water_texel(self):
        """FIX.968 item 4 (17751 E's hut, Hidden Islet): the game reads 25 samples of the model's box, edges included, each in its own classes.bin
        texel (ModelFooting.wet_points(), WorldSurface.uv_of()); a box whose edge enters a water texel past its last fine point stood on water.
        Read here as the game reads it: each sample's cell position, its texel floor((cell - west + 0.5) * 2)."""
        def game_wet(tex, row):
            gap, at = float(row.get("gap", 0.0)), float(row.get("along", 0.0))
            x0 = PLATE["c"][0] + PLATE["part"][0] / 32.0
            wet = 0
            for o in np.linspace(0.0, float(row["depth"]), 5):
                for al in np.linspace(-float(row["width"]) / 2.0, float(row["width"]) / 2.0, 5):
                    x, y = x0 + (gap + o) / 16.0, PLATE["c"][1] + (at + al) / 16.0
                    c, r = int(np.floor((x - BOX["west"] + 0.5) * 2.0)), int(np.floor((BOX["north"] - y + 0.5) * 2.0))
                    wet += int(tex[r, c, 2] > bf.CLASS_WATER)
            return wet
        rng = np.random.default_rng(968)
        laid = 0
        for _ in range(60):
            tex = np.zeros((SHAPE[0] // bf.CLASS_K, SHAPE[1] // bf.CLASS_K, 4), np.uint8)
            tex[:, :, 2] = np.where(rng.random(tex.shape[:2]) < 0.06, 255, 0)
            tex[:, :12, 2] = 0
            front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "hut"}
            row = self.lay_all([front], np.full(SHAPE, 15.0, np.float32), classes_wet=bf.class_wet(tex, SHAPE))[0]
            if row.get("inside") or row.get("no_ground") or row.get("moved") or row.get("unlaid") or row.get("on_water"):
                continue
            laid += 1
            self.assertEqual(game_wet(tex, row), 0, row)
        self.assertGreater(laid, 20)

    def test_a_deck_rooms_front_stands_at_its_deck(self):
        # FIX.708: 118302 N, a house by a pier whose room the game stands at its deck (water.json `decks`), 0.5 over the plate's plane (the water)
        plate = dict(PLATE, tilt=[0.0, -0.05])
        self.assertIs(bf.deck_plate(plate, {}, "100"), plate)
        self.assertIs(bf.deck_plate(plate, {"7": 99.0}, "100"), plate)
        decked = bf.deck_plate(plate, {"100": 15.5}, "100")
        self.assertAlmostEqual(ml.door_floor(decked), 15.5, places=6)
        self.assertEqual(decked["tilt"], plate["tilt"])
        ex, ny = self.grid()
        fine = np.full(SHAPE, 15.0, np.float32)
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house"}
        self.lay_all([front], fine, decks={"100": 15.5})
        self.assertAlmostEqual(float(fine[(ex > 5.5 + 2.0 / 16.0) & (ex < 5.5 + 5.0 / 16.0) & (np.abs(ny - 5.0) < 0.1)].max()), 15.5, places=3)

    def test_a_house_stands_on_the_neighbours_edge_strip_never_its_core(self):
        ex, ny = self.grid()
        fine = np.full(SHAPE, 15.0, np.float32)
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house"}
        # the neighbour east (room 200): its walkable core from 9 units past the line; its strip between is the house's
        core = _core((ex > 5.5 + 9.0 / 16.0) & (ex < 6.4) & (np.abs(ny - 5.0) < 0.4))
        row = self.lay_all([front], fine.copy(), [("200", core)])[0]
        self.assertIn("footprint", row)
        self.assertNotIn("inside", row)
        self.assertEqual((row["width"], row["depth"]), front_rules.SIZES["house"], "the full house, out on the neighbour's strip")
        # the neighbour's core 4 units past the line: no house fits outside; inside against the wall (the last resort)
        near = _core((ex > 5.5 + 4.0 / 16.0) & (ex < 6.4) & (np.abs(ny - 5.0) < 0.6))
        row = self.lay_all([front], fine.copy(), [("200", near)])[0]
        self.assertTrue(row.get("inside"), row)

    def test_a_taken_doorway_spot_slides_along_the_side(self):
        walk = lambda ex, ny: (ex > 5.5) & (np.abs(ny - 5.0) * 16.0 < 2.0)       # another's walk beyond the line at the doorway's middle
        _b, new, row, _laid, out, along = lay("e", held_at=walk, piece="hut")
        self.assertNotIn("inside", row)
        self.assertIn("slid", row)
        self.assertEqual(row["slid"], row["along"])
        self.assertLessEqual(abs(row["along"]), PLATE["part"][1] / 2.0 - bf.DOOR_HALF, "its door stays on its doorway's side line")
        box = bf.rect(out, along, row["along"], row["width"], row["depth"])
        self.assertFalse((box & walk(*_grid("e"))).any(), "the model's box is clear of the walk")
        self.assertEqual(bf.slides_of(0.0, 3.0)[:5], (0.0, -0.5, 0.5, -1.0, 1.0), "nearest spot first, both ways")

    def test_one_house_stands_one_model_for_both_doors(self):
        fronts = [{"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house", "space": "s:h", "by": "front"},
                  {"key": "100:n|2:x", "room": "100", "side": "n", "piece": "house", "space": "s:h", "by": "hand"}]
        rows = self.lay_all(fronts, np.full(SHAPE, 15.0, np.float32))
        self.assertIn("footprint", rows[0])
        self.assertEqual(rows[1]["with"], "100:east", "the second door stands no model: its house's is at the first")
        self.assertNotIn("footprint", rows[1])
        from bake.planes import house_faults
        self.assertFalse(house_faults.drawn(rows[1]))

    def test_a_front_with_a_model_of_its_own_is_never_a_door_of_another_house(self):
        # ADR 0216 (the user, 2026-12-02: "We should never drop hand crafted models, unless hand-dropped"); FIX.707: a hand's model at a
        # place's second way in (Jasper's stables) became a `with` door of the place's house and stood nowhere
        fronts = [{"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house", "space": "s:h", "by": "front"},
                  {"key": "100:n|2:x", "room": "100", "side": "n", "piece": "house", "space": "s:h", "by": "hand", "model_file": "res://m.glb"},
                  {"key": "100:s|2:x", "room": "100", "side": "s", "piece": "house", "space": "s:h", "by": "hand"}]
        rows = self.lay_all(fronts, np.full(SHAPE, 15.0, np.float32))
        by_key = {r["key"]: r for r in rows}
        self.assertNotIn("with", by_key["100:n|2:x"], "the hand's model stands at its own way")
        self.assertEqual(by_key["100:s|2:x"].get("with"), "100:east", "a door with no model of its own is still the house's")
        from bake.planes import house_faults
        self.assertTrue(house_faults.drawn(by_key["100:n|2:x"]))
        portal = {"space": "s:h", "piece": "house", "model": "res://m.glb"}
        self.assertEqual(front_rules.hand_model_of(portal), "res://m.glb")
        self.assertEqual(front_rules.hand_model_of(dict(portal, piece=front_rules.CITY)), "", "a city's gate pick is no way's own model")
        self.assertEqual(front_rules.hand_model_of(dict(portal, model=overlay_check.MODEL_BUILT)), "")
        edges = [{"way_kind": "portal", "a": "100", "dir_a": "North", "portal": dict(portal, face="a")},
                 {"way_kind": "portal", "a": "100", "dir_a": "East", "portal": {"space": "s:h", "piece": "house", "model": "", "face": "a"}}]
        houses = house_faults.front_spaces(edges)
        self.assertNotEqual(houses["100:north"], houses["100:east"], "two buildings of one place: no `double`")

    def test_a_plain_door_joins_its_spaces_modelled_main_front(self):
        # FIX.870: a main front with a hand's model and a plain second door of the same space are one building, in either order of the fronts;
        # a door whose own model differs from the house's stays a building of its own
        main = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house", "space": "s:h", "by": "front", "model_file": "res://m.glb"}
        plain = {"key": "100:n|2:x", "room": "100", "side": "n", "piece": "house", "space": "s:h", "by": "hand"}
        other = {"key": "100:s|2:x", "room": "100", "side": "s", "piece": "house", "space": "s:h", "by": "hand", "model_file": "res://o.glb"}
        for fronts in ([main, plain, other], [other, plain, main]):
            rows = {r["key"]: r for r in self.lay_all([dict(f) for f in fronts], np.full(SHAPE, 15.0, np.float32))}
            self.assertNotIn("with", rows["100:e|2:x"], "the main front stands its own model")
            self.assertEqual(rows["100:n|2:x"].get("with"), "100:east", "the plain door is the modelled house's door")
            self.assertNotIn("with", rows["100:s|2:x"], "a model of its own: a building of its own")
            mains = bf.main_models(fronts)
            self.assertEqual(bf.house_key(plain, mains), bf.house_key(main, mains))
            self.assertNotEqual(bf.house_key(other, mains), bf.house_key(main, mains))
        from bake.planes import house_faults
        portal = {"space": "s:h", "piece": "house", "face": "a"}
        edges = [{"way_kind": "portal", "a": "100", "dir_a": "North", "portal": dict(portal, by="hand", model="")},
                 {"way_kind": "portal", "a": "100", "dir_a": "East", "portal": dict(portal, by="front", model="res://m.glb")}]
        for order in (edges, edges[::-1]):
            houses = house_faults.front_spaces(order)
            self.assertEqual(houses["100:north"], houses["100:east"], "one building: two drawn boxes are a real `double`")

    def test_a_house_of_two_floors_is_levelled_to_its_front_room_and_the_other_door_steps(self):
        ex, ny = self.grid()
        other = {"c": [6.0, 5.0], "f": 14.2, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}     # room 300 east of 100, 0.8 lower
        fine = np.where(ex > 5.5, 14.2, 15.0).astype(np.float32)
        front = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "house", "space": "s:h", "by": "front"}
        win = ml.window_of(PLATE, "e", BOX, bf.WINDOW_IN)
        j0, j1, i0, i1 = win
        threshold = ((ex > 5.5) & (ex < 5.5 + 6.5 / 16.0) & (np.abs(ny - 5.0) * 16.0 < 5.5))[j0:j1, i0:i1]    # 300's west door, into the house
        land = fine.copy()
        row = self.lay_all([front], land, doors=[(("300", "w"), win, threshold, "s:h")], plates={"100": PLATE, "300": other})[0]
        self.assertIn("footprint", row)
        self.assertEqual((row["width"], row["depth"], row["along"]), front_rules.SIZES["house"] + (0.0,), "full size, at the doorway")
        self.assertEqual(row["steps"], {"300:west": 0.8})
        self.assertLessEqual(row["steps"]["300:west"], bf.STEP_MOST)
        box = bf.rect(*ml.frame(PLATE, "e", ex, ny)[:2], 0.0, row["width"], row["depth"])
        self.assertTrue(np.allclose(land[box], 15.0, atol=1e-3), "the house's land at the front room's floor, over the other door too")
        self.assertEqual(bf.step_of(PLATE, other), 0.8)
        self.assertIsNone(bf.step_of(PLATE, dict(other, f=15.0 - bf.STEP_MOST - 0.1)), "past the step limit: not levelled over that door")
        far = self.lay_all([front], fine.copy(), doors=[(("300", "w"), win, threshold, "s:h")], plates={"100": PLATE, "300": dict(other, f=11.0)})[0]
        self.assertNotIn("steps", far)

    def test_the_door_check_allows_the_levelled_houses_step(self):
        from bake.edges import door_sites
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        land = np.full((10 * door_sites.FINE, 10 * door_sites.FINE), 14.0)
        rooms_doc = {"r": {"floor": 14.0, "core": [20, 22, 36, 38], "inset": [0, 0, 0, 0]}}
        door = door_sites.doors_of([{"space": "s", "room": "r", "side": "east", "display": "portal", "icon": "house", "cells": [[3, 4]]}], {"r": (2.0, 4.5, 1.0, 1.0)})
        self.assertEqual(door_sites.faults(land, box, door, rooms_doc), [])
        jj, ii = np.mgrid[0:land.shape[0], 0:land.shape[1]]
        land[east_cells(box, ii) > 2.5] = 14.8       # the house past the side stands 0.8 over this room's floor
        self.assertTrue(door_sites.faults(land, box, door, rooms_doc))
        self.assertEqual(door_sites.faults(land, box, door, rooms_doc, steps={"r:east": 0.8}), [])

    def test_the_last_resort_stands_inside_on_the_rim_clear_of_the_core(self):
        from bake.planes import house_faults
        cliff = lambda ex, ny: np.where(ex > 5.5 + 1.0 / 16.0, 0.0, 15.0)       # no spot beyond the line anywhere along it
        ex, ny = self.grid()
        for gap in (6.0, 9.0):
            core = (ex < 5.5 - gap / 16.0) & (ex > 4.6) & (np.abs(ny - 5.0) < 0.45)
            _b, new, row, _laid, out, along = lay("e", cliff, piece="house", core_at=lambda e, n, g=gap: (e < 5.5 - g / 16.0) & (e > 4.6) & (np.abs(n - 5.0) < 0.45))
            self.assertTrue(row.get("inside"), row)
            self.assertNotIn("no_ground", row)
            self.assertLessEqual(row["back"] + row["depth"], house_faults.core_free(PLATE, "e", _core(core), BOX), row)
            self.assertGreaterEqual(row["depth"], bf.LEAST - 1e-9)
            self.assertEqual(house_faults.core_reach(row, "e", PLATE, _core(core), BOX), 0.0, "on the rim, never on the core")
        # the core 2 units from the side: not even the least house fits between; moved to its doorway, never dropped (ADR 0216)
        _b, new, row, _laid, _o, _a = lay("e", cliff, piece="house", core_at=lambda e, n: (e < 5.5 - 2.0 / 16.0) & (e > 4.6))
        self.assertNotIn("inside", row)
        self.assertNotIn("no_ground", row)
        self.assertIn("core lies", row["moved"])

    def test_a_hand_inside_is_refused(self):
        edges = [{"key": "1:north|2:south", "a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
                  "portal": {"face": "a", "look": "model", "piece": "house", "by": "front", "hand_front": {"along": 0.0, "inside": True}}}]
        with self.assertRaises(ValueError):
            front_rules.fronts_of(edges)
        self.assertNotIn("inside", front_rules.HAND_KEYS)


class Plans(unittest.TestCase):
    """A front whose outside is a house kit plan: the game stands the plan full size on its door, so the bake seats it there or not at all."""

    def front(self, land_at=None, window_at=(8.0, 0.0)):
        m = {"key": "100:e|2:x", "room": "100", "side": "e", "piece": "hut", "space": "space:x", "hand": {"along": 4.0}}
        m = bf.fit_models([m], caps={}, smials=frozenset(), plans={"space:x": (9.0, 6.0, 1.0)})[0]
        sides = {m["key"]: {"faces": {"a": {"room": "100", "dir": "east", "window": {"at": list(window_at)}}}}}
        m["door"] = bf.door_of(sides, m, PLATE)
        win = bf.window(PLATE, m, BOX)
        j0, j1, i0, i1 = win
        ex, ny = _whole()
        land = np.full(SHAPE, 15.0, np.float32) if land_at is None else land_at(ex, ny).astype(np.float32)
        core = ex[j0:j1, i0:i1] < -100.0
        return bf.lay(m, PLATE, land[j0:j1, i0:i1], win, BOX, np.zeros(core.shape, bool), m["key"], None, None, core)[1]

    def test_it_is_seated_at_its_door_at_full_size(self):
        row = self.front()
        self.assertEqual((row["width"], row["depth"], row["along"]), (9.0, 6.0, 1.0))
        self.assertNotIn("slid", row)

    def test_its_door_stands_at_the_ways_window_off_the_sides_middle(self):
        for at in (5.25, -5.25):
            row = self.front(window_at=(8.0, at))
            self.assertEqual(row["along"], at + 1.0)
            self.assertNotIn("slid", row)

    def test_the_window_is_stretched_over_the_rooms_rectangle(self):
        m = {"key": "k", "room": "100", "side": "w"}
        sides = {"k": {"faces": {"a": {"room": "100", "window": {"at": [-8.0, -2.88]}}}}}
        self.assertEqual(bf.door_of(sides, m, dict(PLATE, part=[16.0, 8.0])), -1.44)

    def test_it_is_never_shrunk_slid_or_stood_inside(self):
        row = self.front(lambda ex, ny: np.where(ex > ex.mean(), -40.0, 15.0))
        self.assertIn("unlaid", row)
        self.assertEqual((row["width"], row["depth"]), (9.0, 6.0))
        self.assertNotIn("inside", row)

    def test_the_box_is_measured_from_the_door(self):
        plan = {"door_side": "west", "door_foot": [-2.0, 0.0, 1.0], "low": [-2.0, 0.0, -3.0], "size": [5.0, 3.0, 6.0]}
        self.assertEqual(bf.plan_box(plan), (6.0, 5.0, 1.0))

    def test_every_plan_file_the_game_draws_is_read(self):
        with open(os.path.join(ROOT, "src", "runtime", "houses", "house_kit_crown.gd"), encoding="utf-8") as handle:
            source = handle.read()
        files = re.search(r"const OUTER_FILES[^=]*= \[(.*?)\]", source, re.S).group(1)
        drawn = set(re.findall(r'res://data/house_kit/([\w/]+\.json)', files))
        drawn.add(re.search(r'const OUTER_PATH[^=]*= "res://data/house_kit/([\w/]+\.json)"', source).group(1))
        read = {os.path.relpath(p, os.path.join(ROOT, "data", "house_kit")).replace(os.sep, "/") for p in bf.OUTER_PLANS}
        self.assertTrue(drawn)
        self.assertEqual(drawn, read)
