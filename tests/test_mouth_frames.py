"""bake/planes/mouth_frames.py (FEAT.224): the bake picks each laid cave mouth's frame model, the game draws it.

Rules any table and any map satisfy: a picked frame's opening, as scaled, spans the pocket (never wider, never under SPAN_LEAST of it), stands
within the opening's heights, and the model UNDER_LAND under the land laid round its pocket (OVER_FACE over a nominal face); a mouth's kind decides the pool (its reading's style:
a dwarven or worked way the dwarven pool, a carved door of men or elves the hewn pool; a crawl the crawl pool); a natural den is never
dwarven; the same room picks the same model every time; a rock kind with no fitting model gives none (the plain frame), an earth body
whose every model would stand proud of its knoll a bare opening under its face.

    python3 -m unittest tests/test_mouth_frames.py
"""
import json
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import mouth_frames as mf  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from tests import test_mouth_land as land  # noqa: E402


def row(rid, kinds, span=2.0, high=3.0, width=4.0, tall=4.0, deep=1.0, sill=0.0):
    return {"id": rid, "kinds": kinds, "face_least": 0.0,
            "bounds": {"x": [-width / 2, width / 2], "y": [0.0, tall], "z": [-deep / 2, deep / 2]},
            "opening": {"x": [-span / 2, span / 2], "sill": sill, "top": sill + high, "depth": deep, "through": True}}


class MouthFrames(unittest.TestCase):
    def test_fit_fills_the_pocket(self):
        for crawl in (False, True):
            scale = mf.fit(row("a", ["outcrop"]), 8.0, crawl)
            self.assertIsNotNone(scale)
            target = mf.CRAWL_WIDTH if crawl else mf.POCKET_WIDTH
            lo, hi = mf.CRAWL_HEIGHT if crawl else mf.OPEN_HEIGHT
            self.assertLessEqual(2.0 * scale[0], target + 1e-6)
            self.assertGreaterEqual(2.0 * scale[0], target * mf.SPAN_LEAST - 1e-6)
            self.assertTrue(lo - 1e-6 <= 3.0 * scale[1] <= hi + 1e-6)

    def test_never_far_over_the_face(self):
        tall = row("t", ["outcrop"], span=2.0, high=3.0, tall=9.0)
        scale = mf.fit(tall, 6.0)
        if scale is not None:
            self.assertLessEqual(9.0 * scale[1], 6.0 + mf.OVER_FACE + 1e-6)
        scale = mf.fit(tall, 6.0, over=mf.EARTH_OVER)
        if scale is not None:
            self.assertLessEqual(9.0 * scale[1], 6.0 + mf.EARTH_OVER + 1e-6)

    def test_kind_decides_the_pool(self):
        rows = [row("rock", ["outcrop"]), row("hewn", [mf.WORKED_KIND]), row("dwarf", [mf.DWARVEN_KIND]), row("small", [mf.CRAWL_KIND])]
        self.assertEqual(mf.pick(rows, "outcrop", "1145", 8.0)["model"], "rock")
        self.assertEqual(mf.pick(rows, "outcrop", "1145", 8.0, styled=mf.WORKED_KIND)["model"], "hewn")
        self.assertEqual(mf.pick(rows, "outcrop", "1145", 8.0, styled=mf.DWARVEN_KIND)["model"], "dwarf")
        self.assertEqual(mf.pick(rows, "hump", "4957", 2.1, crawl=True)["model"], "small")
        self.assertIsNone(mf.pick(rows, "fissure", "1", 9.0))

    def test_a_style_that_does_not_fit_keeps_the_kind(self):
        rows = [row("rock", ["outcrop"]), row("dwarf", [mf.DWARVEN_KIND], tall=40.0)]
        self.assertEqual(mf.pick(rows, "outcrop", "1145", 8.0, styled=mf.DWARVEN_KIND)["model"], "rock")

    def test_same_room_same_model(self):
        rows = [row("a%d" % k, ["outcrop"]) for k in range(4)]
        picks = {mf.pick(rows, "outcrop", "10280", 8.0)["model"] for _ in range(5)}
        self.assertEqual(len(picks), 1)

    def test_style_reads_the_reading(self):
        # a place's dwarven culture alone makes no dwarven gate, nor a mine of men: a dwarven mine or hall, or the way's own words (MAPEDIT.887)
        self.assertEqual(mf.style({"culture": "dwarven", "type": "cave", "kind": "cave_mouth"}), "")
        self.assertEqual(mf.style({"culture": "mannish", "type": "mine"}), "")
        self.assertEqual(mf.style({"culture": "dwarven", "type": "mine"}), mf.DWARVEN_KIND)
        self.assertEqual(mf.style({"culture": "", "type": "cave", "words": "an old mine shaft"}), mf.DWARVEN_KIND)
        self.assertEqual(mf.style({"culture": "natural", "type": "cave", "words": "a dwarves' carved door"}), mf.DWARVEN_KIND)
        # carved, hewn or a stair alone say worked, not dwarven: the Shire's hidden carved opening (2718 W) is its knoll's mouth
        self.assertEqual(mf.style({"culture": "", "type": "cave_system", "words": "a hidden carved opening in the hills carving"}), "")
        self.assertEqual(mf.style({"culture": "natural", "type": "cave", "words": "a crudely carved stairway, hewn steps"}), "")
        self.assertEqual(mf.style({"culture": "elven", "type": "house", "words": "a carved door in the hill"}), mf.WORKED_KIND)
        self.assertEqual(mf.style({"culture": "mannish", "type": "barrow", "frame": "stone", "door": "hidden"}), mf.WORKED_KIND)
        # a den in the dwarves' hills is no dwarven gate, nor is the place's name or the area what decides
        self.assertEqual(mf.style({"culture": "dwarven", "type": "lair", "kind": "lair_mouth"}), "")
        self.assertEqual(mf.style({"culture": "natural", "type": "cave", "words": "a dark hole under the rocks"}), "")
        self.assertEqual(mf.style({}), "")

    def test_a_dwarven_doorless_archway_in_a_cliff_takes_the_great_arch_at_its_own_size(self):
        look = {"culture": "dwarven", "type": "underground_hall", "kind": "archway", "set_into": "cliff", "door": "none"}
        self.assertEqual(mf.style(look), mf.GREAT_ARCH_KIND)
        for other in ({"door": "leaf"}, {"set_into": "hillside"}, {"culture": "mannish"}):
            self.assertNotEqual(mf.style(dict(look, **other)), mf.GREAT_ARCH_KIND, other)
        rows = mf.table()
        got = mf.pick(rows, "rock_face", "1", 12.0, styled=mf.style(look))
        self.assertEqual(got, {"model": "dwarven_great_arch", "scale": [1.8, 1.8, 1.8]})
        self.assertNotEqual(mf.pick(rows, "rock_face", "1", 6.0, styled=mf.style(look))["model"], got["model"], "never proud of its face")

    def test_the_arch_west_of_room_87_is_seated_or_the_bake_fails(self):
        found = []

        def keep(entry):
            if entry.get("room") == 87 and entry.get("side") == "w":
                found.append(entry)
            return entry

        with open(os.path.join(ROOT, "data", "overlays", "instances_hand.json")) as handle:
            json.load(handle, object_hook=keep)
        hand = next(entry for entry in found if entry.get("kind") == "archway")
        looks = {"way": dict(hand, culture="dwarven")}
        self.assertEqual(mf.style(looks["way"]), mf.GREAT_ARCH_KIND)
        laid = {"room": "87", "side": "w", "key": "way", "value": "rock_face", "seat": [8.0, 0.0], "face_top": 9.0}
        frames, _none = mf.frames_of([laid], looks)
        self.assertEqual([got["model"] for got in frames.values()], ["dwarven_great_arch"])
        for low in (dict(laid, face_top=7.0), dict(laid, bare=True), {k: v for k, v in laid.items() if k != "seat"}):
            with self.assertRaisesRegex(RuntimeError, "must seat the dwarven great arch"):
                mf.frames_of([low], looks)

    def test_a_frame_wider_than_the_pocket_gets_a_pocket_of_its_own_opening(self):
        rows = mf.table()
        self.assertAlmostEqual(mf.pocket_half({"model": "dwarven_great_arch", "scale": [1.8, 1.8, 1.8]}, rows), 2.52)
        for plain in ({"model": "a", "scale": [1.801, 1.0, 1.0]}, {"bare": [5.0, 4.0], "open": True}, None):
            self.assertEqual(mf.pocket_half(plain, [row("a", ["outcrop"])]), mf.POCKET_WIDTH / 2.0, plain)
        look = {"culture": "dwarven", "kind": "archway", "set_into": "cliff", "door": "none"}
        m = {"key": "1:w|2:x", "room": "100", "side": "n", "value": "rock_face", "look": look}
        self.assertEqual(mf.planned_gap(dict(m, look={})), mf.POCKET_WIDTH / 2.0)
        win = ml.window_of(land.PLATE, "n", land.BOX)
        j0, j1, i0, i1 = win
        ex, ny = land.grid()
        ground = np.where(ny > 5.75, 27.0, 15.0).astype(np.float32)[j0:j1, i0:i1]
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        with mock.patch.object(ml, "pocket", wraps=ml.pocket) as cut:
            _new, _bits, laid, _footprint = ml.lay(m, land.PLATE, ground, win, land.BOX, np.zeros(ground.shape, bool), stands)
        self.assertEqual((laid.get("gap"), cut.call_args.args[-1]), (2.52, 2.52), laid)
        u, along = np.meshgrid([1.0, -0.3], [0.2, 2.2], indexing="ij")
        for gap, same in ((2.52, True), (mf.POCKET_WIDTH / 2.0, False)):
            floor = ml.pocket(np.full(u.shape, 27.0), along / ml.CELL, -u / ml.CELL, (0.0, 0.0), (0.0, -1.0), 15.0, 2.0, gap=gap)[0]
            self.assertEqual(bool(np.allclose(floor[:, 0], floor[:, 1])), same, (gap, floor))

    def test_the_table_measures_every_row(self):
        for r in mf.table():
            o = r["opening"]
            self.assertLess(o["x"][0], o["x"][1], r["id"])
            self.assertLess(o["sill"], o["top"], r["id"])
            self.assertTrue(r.get("kinds"), r["id"])

    def test_under_the_face_where_any_model_fits(self):
        # a model that fits under the face is always picked before one that would stand proud of it; where none does, the opening is
        # bare (no model), its top under the face
        low = row("low", ["hump"], span=2.0, high=3.0, tall=3.2)
        high = row("high", ["hump"], span=2.0, high=3.0, tall=9.0)
        for room in ("1", "2", "3", "4", "5", "6"):
            got = mf.pick([low, high], "hump", room, 4.5)
            self.assertEqual(got["model"], "low")
        for face, crawl in ((2.5, False), (2.1, True)):
            got = mf.pick([high, row("small", [mf.CRAWL_KIND], tall=9.0)], "hump", "9904", face, crawl)
            self.assertNotIn("model", got)
            self.assertLessEqual(got["bare"][1], face - mf.BARE_UNDER + 1e-6)

    def test_face_is_the_land_laid_round_the_pocket(self):
        # an earth body's frame is fitted under the land the bake laid round its pocket, never higher
        self.assertLessEqual(mf.frame_face({"value": "hump", "seat": [1.0, 0.0], "face_top": 3.4}), 3.4)
        self.assertEqual(mf.frame_face({"value": "hump", "seat": [1.0, 0.0], "face_top": 30.0}),
                         mf.frame_face({"value": "hump", "seat": [1.0, 0.0]}))

    def test_a_rock_frame_stands_under_its_land(self):
        # a rock lip 4.6 high (BAND_HEIGHT) or a low face measured round the pocket: the model's top stays UNDER_LAND under it, else the
        # opening is bare (cut into the face); only a face no land was measured for lets a rock's frame stand OVER_FACE over it (FIX.511)
        rows = mf.table()
        for value in ("outcrop", "rock_face", "fissure", "hump"):
            for room in ("101888", "110231", "120965", "2212", "7498"):
                for face in (3.0, 4.6, 6.0):
                    got = mf.pick(rows, value, room, face)
                    if got and "model" in got:
                        r = next(x for x in rows if x["id"] == got["model"])
                        top = (r["bounds"]["y"][1] - r["opening"]["sill"]) * got["scale"][1]
                        self.assertLessEqual(top, face - mf.UNDER_LAND + 0.01, (value, room, face, got))
                    elif got:
                        self.assertLessEqual(got["bare"][1], face - mf.BARE_UNDER + 1e-6)
        self.assertEqual(mf.frame_face({"value": "outcrop", "seat": [1.0, 0.0], "face_top": 4.6}), 4.6)

    def test_a_frame_fills_its_pocket(self):
        # a shallow model is drawn out to the pocket's depth (no notch open to the sky behind it, MAPEDIT.892), within STRETCH
        from bake.planes import mouth_land as ml
        self.assertAlmostEqual(mf.FILL_DEPTH, ml.POCKET_DEPTH + 0.3)
        scale = mf.fit(row("thin", ["hump"], deep=1.0), 8.0)
        self.assertGreaterEqual(1.0 * scale[2], min(mf.FILL_DEPTH, scale[0] * mf.STRETCH) - 1e-3)
        self.assertLessEqual(scale[2], scale[0] * mf.STRETCH + 1e-3)

    def test_a_measured_fill_draws_a_frame_into_the_rock_behind_its_pocket(self):
        # the laid pocket's back row (fill_of()) wins over STRETCH: the frame's back reaches INTO_BACK past it at least (MAPEDIT.887)
        import numpy as np
        from bake.planes import mouth_land as ml
        jj, ii = np.mgrid[-4:5, -2:12]
        out, along = ii * 2.0, jj * 2.0
        for seat, back_row in ((3.0, 4.0), (3.5, 6.0), (4.0, 6.0)):       # the first row past POCKET_DEPTH (0.65) behind the seat
            fill = mf.fill_of(out, along, seat)
            self.assertAlmostEqual(fill, back_row - seat + mf.FRAME_AHEAD + mf.INTO_BACK)
            self.assertGreaterEqual(back_row - seat, ml.POCKET_DEPTH)
            scale = mf.fit(row("thin", ["hump"], deep=1.0), 8.0, fill=fill)
            self.assertGreaterEqual(scale[2], round(fill, 3))     # (a frame deeper of its own keeps its depth)
        self.assertIsNone(mf.fill_of(out, along, 40.0))

    def test_every_row_is_a_model_of_its_own(self):
        # the cave kit's gate rock is no frame (a smooth grey block beside the rock mouths, FEAT.224 review)
        self.assertFalse([r["id"] for r in mf.table() if "cavekit" in r.get("path", "")])


class NarrowerThanSide(unittest.TestCase):
    """pick()'s `side` (the user, 2026-11-18, 107793 E: "Yes, narrower rock"): a model wider than the room's side it stands on stands past
    the side's end whatever its seat, so the widest model no wider than the side is taken, at the lower opening too; otherwise nothing
    changes."""

    def args(self):
        rows = mf.table()
        wide = mf.pick(rows, "outcrop", "107793", 5.3, fill=1.6)
        if not wide or "model" not in wide:
            self.skipTest("no outcrop model in data/props/mouth_frames.json")
        return rows, wide, 2.0 * mf.half_of(wide, rows)

    def test_a_frame_wider_than_its_side_takes_the_widest_that_fits(self):
        rows, wide, width = self.args()
        side = width - 1.0
        got = mf.pick(rows, "outcrop", "107793", 5.3, fill=1.6, side=side)
        if got == wide:
            self.skipTest("no outcrop model narrower than %.1f" % side)
        self.assertLessEqual(2.0 * mf.half_of(got, rows), side + mf.SIDE_SLACK, got)
        narrower = [2.0 * h for r in rows if "outcrop" in r.get("kinds", ())
                    and float(r.get("face_least", 0.0)) <= 5.3 <= float(r.get("face_most", 1e9))
                    for tier in (-mf.UNDER_LAND,) for least in (None, mf.LOW_OPEN)
                    for s in (mf.fit(r, 5.3, False, tier, least, 1.6),) if s is not None
                    for h in (mf.half_of({"model": r["id"], "scale": s}, rows),) if 2.0 * h <= side + mf.SIDE_SLACK]
        self.assertAlmostEqual(2.0 * mf.half_of(got, rows), max(narrower), places=6, msg="the widest that fits the side")

    def test_a_side_long_enough_or_none_changes_nothing(self):
        rows, wide, width = self.args()
        self.assertEqual(mf.pick(rows, "outcrop", "107793", 5.3, fill=1.6, side=width + 0.5), wide)
        self.assertEqual(mf.pick(rows, "outcrop", "107793", 5.3, fill=1.6, side=None), wide)
        self.assertEqual(mf.pick(rows, "outcrop", "107793", 5.3, fill=1.6, side=0.5), wide, "no model fits: the wide one stays")


if __name__ == "__main__":
    unittest.main()
