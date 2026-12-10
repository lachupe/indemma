"""FIX.548: no cave mouth raises a mound alone on flat land (bake/planes/mouth_relief.py, asked by bake/planes/mouth_land.py lay_all()); made-up land."""
import math
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.planes import mouth_frames  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.planes import mouth_relief as mr  # noqa: E402
from bake.planes.mouth_faults import mouth_faults  # noqa: E402
from bake.tools.verify import mouth_rims  # noqa: E402
from tests.test_mouth_land import BOX, PLATE, SHAPE, core_rows, flanked, grid, seats_of  # noqa: E402

import entrance_report  # noqa: E402

MOUTH = {"key": "100:north|7:south", "room": "100", "side": "n"}


def lay_all(value, fine, wet=None, **m):
    fine = fine.astype(np.float32)
    before = fine.copy()
    rows, laid = ml.lay_all([dict(MOUTH, value=value, **m)], {"100": PLATE}, fine, BOX,
                            np.zeros(SHAPE, bool) if wet is None else wet, [], [])
    return rows[0], laid, fine, before


class Flat(unittest.TestCase):
    def test_on_flat_land_no_raising_mouth_is_laid_and_the_way_is_marked(self):
        for value in ml.RAISING:
            row, laid, fine, before = lay_all(value, np.full(SHAPE, 15.0))
            self.assertEqual((row.get("unlaid"), laid), (mr.ALONE, 0), value)
            self.assertNotIn("seat", row)
            self.assertTrue(np.array_equal(fine, before), "nothing raised: " + value)

    def test_land_falling_away_is_no_relief_to_set_a_mound_into(self):
        _ex, ny = grid()
        row, laid, _fine, _before = lay_all("outcrop", np.where(ny > 5.5, 12.0, 15.0))
        self.assertEqual((row.get("unlaid"), laid), (mr.ALONE, 0))

    def test_existing_relief_beside_or_behind_the_side_keeps_the_raise(self):
        _ex, ny = grid()
        for fine in (flanked(np.full(SHAPE, 15.0)), np.where(ny > 6.2, 19.0, 15.0)):
            row, laid, _fine, _before = lay_all("outcrop", fine)
            self.assertEqual(laid, 1, row)
            self.assertIn("seat", row)

    def test_an_earlier_reason_stands(self):
        """Water before a dry room's side stays its own reason (the game draws nothing there, the closed rock elsewhere)."""
        _ex, ny = grid()
        wet = (ny > 5.5) & (ny < 5.75)
        row, _laid, _fine, _before = lay_all("outcrop", np.where(wet, 14.0, 15.0), wet)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["water"])

    def test_a_crawl_opening_and_a_hands_site_are_not_mounds(self):
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        flat = np.zeros(SHAPE)
        self.assertTrue(mr.alone_on_flat({"value": "outcrop"}, PLATE, flat, out, along))
        self.assertFalse(mr.alone_on_flat({"value": "outcrop", "crawl": True}, PLATE, flat, out, along))
        self.assertFalse(mr.alone_on_flat({"value": "outcrop", "crawl": True}, PLATE, flat, out, along, mr.ALONE_RAISE - 0.5))
        self.assertFalse(mr.alone_on_flat({"value": "outcrop", "hand": {"inside": True}}, PLATE, flat, out, along))
        self.assertFalse(mr.alone_on_flat({"value": "outcrop"}, dict(PLATE, water=15.0), flat, out, along))

    def test_the_census_counts_by_the_same_rule(self):
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        mine = (out > 2.0) & (out < 10.0) & (np.abs(along) < 6.0)
        over = np.where(mine, 4.6, 0.0)
        self.assertTrue(entrance_report.alone_of(over, out, along, mine))
        self.assertEqual(entrance_report.alone_of(over, out, along, mine), mr.flat_round(over, out, along, mine, behind=False))
        hill = np.where(out > 8.0, 5.0, over)
        self.assertFalse(entrance_report.alone_of(hill, out, along, mine))


    def test_a_crawl_body_raised_high_on_flat_land_is_a_mound(self):
        """FIX.548, 2026-11-28 (11011 S, 13137 N): a crawl opening's body that rises ALONE_RAISE or more is a mound like any other's."""
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        flat = np.zeros(SHAPE)
        self.assertTrue(mr.alone_on_flat({"value": "hump", "crawl": True}, PLATE, flat, out, along, mr.ALONE_RAISE))
        hill = np.where((out > 2.0) & (out <= 6.0) & (np.abs(along) <= 3.0), 8.0, 0.0)
        self.assertFalse(mr.alone_on_flat({"value": "hump", "crawl": True}, PLATE, hill, out, along, mr.ALONE_RAISE))

    def test_raise_is_measured_over_the_floor_where_the_lay_raised(self):
        before = np.full((4, 4), 15.0)
        new = before.copy()
        new[1, 1], new[2, 2] = 19.0, 15.02
        self.assertEqual(int(mr.raised_mask(new, before).sum()), 1)
        self.assertAlmostEqual(mr.rise_of(new, before, 14.5), 4.5)
        self.assertEqual(mr.rise_of(before, before, 14.5), 0.0)

    def test_the_census_with_the_raise_reads_the_bakes_rule(self):
        """With mouth_seats.json `raised` the census asks flat_round() with the relief behind, outside footprint and raise: the mouth's own
        body past its footprint is no relief, real relief beyond it is."""
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        mine = (out > 2.0) & (out < 6.0) & (np.abs(along) < 3.0)
        body = (out > 2.0) & (out < 12.0) & (np.abs(along) < 6.0)
        over = np.where(body, 4.6, 0.0)
        self.assertTrue(entrance_report.alone_of(over, out, along, mine, body))
        self.assertEqual(entrance_report.alone_of(over, out, along, mine, body), mr.flat_round(over, out, along, mine | body))
        cliff = np.where((out >= 12.0) & (out < 16.0) & (np.abs(along) <= 4.0), 6.0, over)
        self.assertFalse(entrance_report.alone_of(cliff, out, along, mine, body))
        low = np.where(body, mr.ALONE_RAISE - 0.5, 0.0)
        self.assertFalse(entrance_report.alone_of(low, out, along, mine, body))


class KnobSide(unittest.TestCase):
    """FIX.548, 106051 W (re-picture 2026-12-02): a way the game draws as the rock with its hole (the bake's word, mouth_seats.json `drawn`:
    knob, free_rock, water_rock; fact wayin.drawn) lays no side pieces on its own face, as a laid mouth's (side_small.under_mouth()): the
    side's green bank stood along the line under the rock. A pocket, a waterfall's opening, a model or none lays them as before."""

    def test_a_closed_rocks_own_face_lays_no_side_pieces(self):
        import json
        import tempfile
        from bake.side_pieces import side_small
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, ml.SEATS), "w") as handle:
                json.dump({"drawn": {"100:north": {"drawn": "knob"}, "101:west": {"drawn": "free_rock"}, "102:east": {"drawn": "water_rock"},
                                     "103:south": {"drawn": "pocket"}, "104:north": {"drawn": "fall_opening"},
                                     "105:west": {"drawn": "none", "why": "under water"}}}, handle)
            knobs = side_small.mouth_knobs_of(tmp)
        self.assertEqual(knobs, {("100", "n"), ("101", "w"), ("102", "e")}, "only the rock's ways: the others' sides as before")
        self.assertTrue(side_small.under_mouth({"kind": "drawn", "key": "100:north|"}, {}, None, 0, 0, knobs))
        self.assertTrue(side_small.under_mouth({"kind": "opening", "key": "101:west|"}, {}, None, 0, 0, knobs))
        self.assertFalse(side_small.under_mouth({"kind": "drawn", "key": "104:north|"}, {}, None, 0, 0, knobs))
        self.assertFalse(side_small.under_mouth({"kind": "drawn", "key": "100:east|"}, {}, None, 0, 0, knobs), "another side of the room")
        self.assertFalse(side_small.under_mouth({"kind": "closed", "a": "100", "b": "7"}, {}, ((0, 0), (16, 0)), 0, 0, knobs),
                         "a closed side has no footprint of the rock to lie in")


class Behind(unittest.TestCase):
    """FIX.548's re-check on the landed world (7972 N, 8743 W, 117114 W, 6777 W): real relief in the band the mouth faces counts however
    flat the round's median reads (mouth_relief.relief_behind()); a gentle plain and relief only to the sides stay the small rock."""

    def frame(self):
        ex, ny = grid()
        return (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL

    def test_a_cliff_face_right_behind_the_side_on_flat_land_is_laid(self):
        out, along = self.frame()
        wall = (out > 2.0) & (out <= 6.0) & (np.abs(along) <= 3.0)
        row, laid, _fine, _before = lay_all("outcrop", np.where(wall, 23.0, 15.0))
        self.assertEqual(laid, 1, row)
        self.assertIn("seat", row)
        narrow = (out > 0.0) & (out <= 2.0) & (np.abs(along) <= 1.5)       # two points along, one deep: the face step alone
        self.assertTrue(mr.relief_behind(np.where(narrow, 6.0, 0.0), out, along))
        self.assertFalse(mr.flat_round(np.where(narrow, 6.0, 0.0), out, along))
        self.assertTrue(mr.flat_round(np.where(narrow, 3.0, 0.0), out, along), "a step under the smallest frame is no face")

    def test_a_gentle_plain_stays_the_small_rock(self):
        out, along = self.frame()
        plain = 15.0 + np.clip(out, 0.0, None) * 0.08          # 1.6 over the floor at the reach's end
        row, laid, _fine, _before = lay_all("outcrop", plain)
        self.assertEqual((row.get("unlaid"), laid), (mr.ALONE, 0))

    def test_a_neighbours_hill_ten_units_behind_the_side_is_laid(self):
        out, along = self.frame()
        hill = (out >= 10.0) & (np.abs(along) <= 8.0)          # the cell beyond's far half: the round's median and 75th percentile miss it
        over = np.where(hill, 6.0, 0.0)
        self.assertTrue(mr.flat_round(over, out, along, behind=False))
        self.assertFalse(mr.flat_round(over, out, along))
        row, laid, _fine, _before = lay_all("outcrop", 15.0 + over)
        self.assertEqual(laid, 1, row)

    def test_relief_only_to_the_sides_is_no_setting(self):
        """Decided: a hill beside the band the mouth faces (past BEHIND_HALF, where the seat never slides) is no setting by itself; the
        round's median and 75th percentile weigh it (a broad bank beside the side does count: flanked())."""
        out, along = self.frame()
        side = (out > 0.0) & (np.abs(along) >= 12.0) & (np.abs(along) <= 15.0)
        over = np.where(side, 8.0, 0.0)
        self.assertFalse(mr.relief_behind(over, out, along))
        row, laid, _fine, _before = lay_all("outcrop", 15.0 + over)
        self.assertEqual((row.get("unlaid"), laid), (mr.ALONE, 0))

    def test_land_falling_away_behind_is_no_relief(self):
        out, along = self.frame()
        self.assertFalse(mr.relief_behind(np.where(out > 4.0, -6.0, 0.0), out, along))

class Hill(unittest.TestCase):
    """MAPEDIT.574 (12836 S, "a Hillside cave"): a way the reading sets into a hillside or a knoll, or whose words say hill, is laid into a
    small rounded natural hill even on flat land: a hump in its own E21 range, never a lip or a box, and nothing of another's moved. The path
    is behind mouth_relief.HILLS_ON_FLAT (off until the knoll is small: these tests switch it on)."""

    def setUp(self):
        self.was, mr.HILLS_ON_FLAT = mr.HILLS_ON_FLAT, True

    def tearDown(self):
        mr.HILLS_ON_FLAT = self.was

    def test_hillside_words_on_flat_land_make_a_rounded_hump(self):
        for look in ({"set_into": "hillside"}, {"set_into": "knoll"}, {"words": "a dark hole in the side of a hill"}):
            for value in ml.RAISING:
                row, laid, fine, before = lay_all(value, np.full(SHAPE, 15.0), look=look)
                self.assertEqual((laid, row.get("hill"), row.get("value")), (1, True, "hump"), (look, value, row))
                raised = (fine - before)[fine - before > 0.05]
                self.assertLessEqual(float(raised.max()), ml.HEIGHTS["hump"] + ml.CRAG["hump"] + ml.TOLERANCE)
                self.assertLess(float((raised > 0.9 * raised.max()).mean()), 0.2, "rounded, no level top: a hump, not a box")
                self.assertEqual(row["moved_others"], 0)
                m = dict(MOUTH, value="hump")
                self.assertEqual(mouth_faults([m], {"100": PLATE}, fine, BOX, seats_of(row)), (1, []))
                runs = lambda key: " ".join("%d:%d-%d" % tuple(t) for t in row.get(key) or ())
                doc = {"laid": {"100:north": runs("footprint")}, "stood": {"100:north": runs("stood")} if row.get("stood") else {}}
                self.assertEqual(mouth_rims([m], doc, fine, {"100": PLATE}), [], "E21: the rim within rim_most('hump')")

    def test_a_hill_on_flat_land_is_a_small_rounded_knoll(self):
        """FEAT.305 option 2 (the user on 118877 E: "still too massive"; FEAT.224: "a hump"): the knoll is only the hill the opening needs:
        its walls at the frame's own top, a crown over them and nothing higher; behind the opening's face no side steeper than a natural
        grade (KNOLL_STEEP) and no level top; its footprint no wider or deeper than that grade needs, clearly smaller than the 24 x 20 of
        the stamp and body it replaces (the hump stamp is gone: lay_once() raises no stamp for a hill)."""
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        frame = mr.hill_frame({})
        top = float(frame["top"]) + mouth_frames.UNDER_LAND
        for key in ("100:north|7:south", "13045:south|17827:north", "880:south|881:north"):
            row, laid, fine, before = lay_all("outcrop", np.full(SHAPE, 15.0), look={"set_into": "hillside"}, key=key)
            self.assertEqual((laid, row.get("hill")), (1, True), row)
            over = fine.astype(np.float64) - 15.0
            up = over > 0.05
            self.assertLessEqual(float(over.max()), top + 2.0 * ml.TOLERANCE + ml.KNOLL_CROWN + ml.CRAG["hump"] + ml.TOLERANCE, key)
            self.assertGreaterEqual(float(over.max()), mouth_frames.UNDER_LAND + float(frame["top"]) - ml.TOLERANCE, "the frame's top")
            width, depth = float(np.ptp(along[up])), float(np.ptp(out[up]))
            skirt = ml.knoll_skirt(top + 2.0 * ml.TOLERANCE) * (1.0 + ml.KNOLL_WARP)
            crest = math.hypot(max(float(frame["half"]) + ml.KNOLL_RIM, ml.POCKET_HALF + ml.ALONG_STEP), ml.KNOLL_MIDDLE)
            self.assertLessEqual(width, 2.0 * (crest + skirt) + ml.ALONG_STEP, key)
            self.assertLess(width, 22.0, "clearly narrower than 24: " + key)
            self.assertLess(depth, 16.0, "clearly shallower than 20: " + key)
            seat = float(row["seat"][0])
            behind = out > seat + ml.POCKET_DEPTH + ml.ALONG_STEP           # behind the walls' rows: the knoll's own flanks and back
            for axis in (0, 1):
                step = np.abs(np.diff(over, axis=axis)) / ml.CELL * 8.0     # units a unit between neighbouring points (2 units apart)
                both = np.take(behind, range(1, SHAPE[axis]), axis) & np.take(behind, range(SHAPE[axis] - 1), axis)
                self.assertLessEqual(float(step[both].max()), ml.KNOLL_STEEP + 0.1, "no straight side behind the face: " + key)
            self.assertLess(float((over[up] > 0.9 * over.max()).mean()), 0.2, "a crown, no level top: " + key)

    def test_a_hillside_way_on_land_too_low_for_a_bare_opening_takes_the_knoll_first(self):
        """FIX.548's 118877 E (Fable, 2026-12-02): land past the side 1.8 over the floor is no flat round (its median over FLAT_LAND's 1.5),
        so the bare opening was laid and stood proud with nothing behind it; with no relief behind the side (low_for_bare()) a hillside
        way is laid straight into the knoll. Another way there keeps its bare opening (counted by the census, never changed)."""
        _ex, ny = grid()
        land = np.where(ny > 5.5, 16.8, 15.0)
        out, along = (ny - 5.5) * ml.CELL, (_ex - 5.0) * ml.CELL
        self.assertFalse(mr.flat_round(land - 15.0, out, along))
        self.assertTrue(mr.low_for_bare(land - 15.0, out, along))
        row, laid, _fine, _before = lay_all("outcrop", land, look={"set_into": "hillside"})
        self.assertEqual((laid, row.get("hill"), row.get("bare")), (1, True, None), row)
        row, laid, _fine, _before = lay_all("outcrop", land, look={"set_into": "ground", "words": "a small cave"})
        self.assertEqual((laid, row.get("hill"), row.get("bare")), (1, None, True), row)

    def test_low_for_bare_is_the_relief_behind_rule_and_the_census_reads_it(self):
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        flat = np.zeros(SHAPE)
        bank = np.where((out > 4.0) & (np.abs(along) <= 6.0), mr.FLAT_LAND[1] + 0.5, 0.0)
        self.assertTrue(mr.low_for_bare(flat, out, along))
        self.assertFalse(mr.low_for_bare(bank, out, along), "a bank behind the side holds the opening")
        mine = (out > 2.0) & (out < 6.0) & (np.abs(along) < 3.0)
        raised = (out > 2.0) & (out < 12.0) & (np.abs(along) < 6.0)
        own = np.where(raised, 3.0, 0.0)            # the opening's own mound is no relief to hold it
        self.assertTrue(entrance_report.low_of(own, out, along, mine, raised))
        self.assertEqual(entrance_report.low_of(own, out, along, mine, raised), mr.low_for_bare(own, out, along, mine | raised))
        self.assertFalse(entrance_report.low_of(np.maximum(own, bank * (out > 12.0)), out, along, mine, raised))

    def test_only_this_ways_hill_words_make_a_hill(self):
        """The reading's `set_into` decides; the way's words only where it set the way into nothing (118841 E: a cottage's door "close by
        the base of a boulder-covered hill" is no hillside cave)."""
        self.assertTrue(mr.hillside({"look": {"set_into": "knoll"}}))
        self.assertTrue(mr.hillside({"look": {"words": "a narrow crack in the hillside"}}))
        self.assertFalse(mr.hillside({"look": {"set_into": "building", "words": "a cottage close by the base of a boulder-covered hill"}}))
        self.assertFalse(mr.hillside({"look": {"words": "a hole in the plain"}}))

    def test_a_hill_is_framed_by_the_smallest_knoll_model(self):
        table = {r["id"]: r for r in mouth_frames.table()}
        small = mr.hill_frame({})
        self.assertIn("hump", table[small["model"]]["kinds"])
        self.assertIn(mouth_frames.CRAWL_KIND, table[mr.hill_frame({"crawl": True})["model"]]["kinds"])
        row, laid, _fine, _before = lay_all("outcrop", np.full(SHAPE, 15.0), look={"set_into": "hillside"})
        frame = next(iter(mouth_frames.frames_of([row], {})[0].values()))
        self.assertEqual(frame.get("model"), small["model"], "the knoll's smallest frame, never the rock's arch")

    def test_other_words_on_flat_land_stay_the_closed_rock(self):
        row, laid, _fine, _before = lay_all("outcrop", np.full(SHAPE, 15.0), look={"set_into": "ground", "words": "a hole in the plain"})
        self.assertEqual((row.get("unlaid"), laid), (mr.ALONE, 0))

    def test_a_hill_beside_another_rooms_stand_area_moves_none_of_it(self):
        plates = {"100": PLATE, "101": {"c": [5.0, 6.0], "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}}
        fine = np.full(SHAPE, 15.0, np.float32)
        cores = [("101", core_rows(PLATE, 10.0, 14.0))]
        c0, c1, d0, d1 = cores[0][1]
        rows, _laid = ml.lay_all([dict(MOUTH, value="outcrop", look={"set_into": "hillside"})], plates, fine, BOX, np.zeros(SHAPE, bool),
                                 cores, [])
        self.assertTrue(rows[0].get("unlaid") or rows[0]["moved_others"] == 0, rows[0])
        self.assertTrue((fine[d0:d1, c0:c1] == 15.0).all())

    def test_the_checks_take_a_hill_as_the_hump_it_is(self):
        mouths = [dict(MOUTH, value="outcrop"), {"key": "1:east|2:west", "room": "1", "side": "e", "value": "outcrop"}]
        got = mr.as_laid(mouths, {"hill": ["100:north"]})
        self.assertEqual([m["value"] for m in got], ["hump", "outcrop"])


class HillsOff(unittest.TestCase):
    def test_with_hills_on_flat_off_a_hillside_way_on_flat_land_is_the_closed_rock(self):
        was, mr.HILLS_ON_FLAT = mr.HILLS_ON_FLAT, False
        try:
            for look in ({"set_into": "hillside"}, {"set_into": "knoll"}):
                row, laid, fine, before = lay_all("outcrop", np.full(SHAPE, 15.0), look=look)
                self.assertEqual((row.get("unlaid"), laid, row.get("hill")), (mr.ALONE, 0, None), look)
                self.assertTrue(np.array_equal(fine, before))
        finally:
            mr.HILLS_ON_FLAT = was

    def test_the_switch_is_off(self):
        """FEAT.305: the knoll failed the pictures of 2026-12-02 (big trapezoid blocks); hillside ways on flat land are the closed rock."""
        self.assertFalse(mr.HILLS_ON_FLAT)

    def test_a_hillside_way_on_land_too_low_for_a_bare_opening_is_the_closed_rock(self):
        """FIX.548's 118877 E (Fable, 2026-12-02, the knoll's fallback): land past the side 1.8 over the floor is no flat round, but too low
        for a bare opening (low_for_bare()): a hillside way there is `unlaid` ALONE, the small closed rock, before any bare liner is tried;
        another way there keeps its bare opening (counted by the census, never changed)."""
        was, mr.HILLS_ON_FLAT = mr.HILLS_ON_FLAT, False
        try:
            ex, ny = grid()
            land = np.where(ny > 5.5, 16.8, 15.0)
            out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
            self.assertFalse(mr.flat_round(land - 15.0, out, along))
            self.assertTrue(mr.low_for_bare(land - 15.0, out, along))
            row, laid, fine, before = lay_all("outcrop", land, look={"set_into": "hillside"})
            self.assertEqual((row.get("unlaid"), laid, row.get("bare"), row.get("hill")), (mr.ALONE, 0, None, None), row)
            self.assertTrue(np.array_equal(fine, before), "nothing laid")
            row, laid, _fine, _before = lay_all("outcrop", land, look={"set_into": "ground", "words": "a small cave"})
            self.assertEqual((laid, row.get("bare")), (1, True), row)
        finally:
            mr.HILLS_ON_FLAT = was


class Capped(unittest.TestCase):
    """FIX.548 (the coordinator, 2026-11-17, option 3 "cap only"): no stamp or raise stands higher than the laid frame's top, the land's
    UNDER_LAND over it and its crag; no lip raise, E21 unchanged."""

    def test_no_raise_over_the_frames_top_and_its_crag(self):
        for value in ml.RAISING:
            row, laid, fine, before = lay_all(value, flanked(np.full(SHAPE, 15.0)))
            self.assertEqual(laid, 1, (value, row))
            frames, _none = mouth_frames.frames_of([row], {})
            frame = next(iter(frames.values()))
            self.assertEqual(frame.get("model"), row.get("frame_first"), value)
            if "bare" in frame:
                top = frame["bare"][1] + mouth_frames.BARE_UNDER - mouth_frames.UNDER_LAND
            else:
                table = {r["id"]: r for r in mouth_frames.table()}[frame["model"]]
                top = frame["scale"][1] * (float(table["bounds"]["y"][1]) - float(table["opening"]["sill"]))
            raised = fine > before + 0.05
            self.assertLessEqual(float((fine[raised] - 15.0).max()), top + mouth_frames.UNDER_LAND + ml.CRAG[value] + ml.TOLERANCE, value)
            if value == "rock_face":
                self.assertLess(float((fine[raised] - 15.0).max()), ml.HEIGHTS[value], "no cliff over the frame")


if __name__ == "__main__":
    unittest.main()
