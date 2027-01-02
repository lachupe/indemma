"""tools/word_cliffs.py: the rooms' strong word cliffs (FEAT.71 step 1) -- a cut face along a wandering line on a side the words wall.

A synthetic room with a 10-unit cliff stated on its north side pins lay()'s rules: the land beyond stands the fact's height over the
floor behind a cut on the foot line, the line wanders, the room's own ground keeps its floor, a walk past the side's end keeps the
solved land and carries no cut, one through its middle skips the side, another room beyond that is not over the top cancels the side (one over it keeps it, the step its cut), and candidates() leaves out weak, walked, `rises` and
massif sides.

    python3 -m unittest tests/test_word_cliffs.py
"""
import json
import os
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.planes import word_cliffs as wc  # noqa: E402
from bake.planes.stage_folder import StageFolder  # noqa: E402
from bake.shared.surface_resume import key_parts  # noqa: E402

BOX = {"west": 0, "north": 10}
RECT = (4.5, 4.5, 1.0, 1.0)
CLIFF = {"kind": "cliff", "height": 10.0, "way": "up", "angle": 84.0, "source": "hand/cliff", "quote": "a rather high cliff towers"}


def side(fact=CLIFF, letter="n", rect=RECT, settled=()):
    st = wc.candidates({"100": {letter: dict(fact)}}, {"specs": [{"id": "100", "rect": rect}]}, BOX, settled=settled)[0]
    st.seen[:] = True
    st.planes["100"] = (15.0, 0.0, 0.0)
    st.info["100"] = {"rect": rect, "cx": rect[0] + 0.5, "cy": rect[1] + 0.5, "exits": []}
    j0, j1, i0, i1 = st.win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = BOX["west"] - 0.5 + (ii + 0.5) / 8.0
    ny = BOX["north"] + 0.5 - (jj + 0.5) / 8.0
    stand = (np.abs(ex - 5.0) < 0.3) & (np.abs(ny - 5.0) < 0.3)
    st.owner[stand] = "100"
    return st, ex, ny, np.full(ex.shape, 15.5, np.float32)


class Lay(unittest.TestCase):
    def test_wall_beyond_behind_a_cut(self):
        st, ex, ny, h = side()
        new, bits, row = wc.lay(st, h)
        self.assertNotIn("skipped", row)
        beyond = (ex > 4.8) & (ex < 5.2) & (ny > 5.75) & (ny < 6.1)
        self.assertGreaterEqual(float(np.median(new[beyond])), 15.0 + 9.5)
        self.assertGreater(row["cut_edges"], 0)
        self.assertGreaterEqual(row["middle_share_cut"], 0.9)
        # the room's own ground keeps its floor
        self.assertTrue(np.allclose(new[st.owner == "100"], 15.5))

    def test_line_wanders(self):
        st, ex, ny, h = side()
        _new, bits, _row = wc.lay(st, h)
        rows_cut = {int(j) for j in np.nonzero(bits & 2)[0]}      # south-edge cuts: the line's rows along a north side
        self.assertGreaterEqual(len(rows_cut), 2)

    def test_walk_through_the_middle_skips(self):
        st, ex, ny, h = side()
        st.keep[np.abs(ex - 5.0) < 0.08] = True
        new, _bits, row = wc.lay(st, h)
        self.assertIsNone(new)
        self.assertIn("a walk or water beyond", row["skipped"])

    def test_a_deck_up_a_tree_beyond_skips(self):
        st, ex, ny, h = side()
        st.decks[ny > 5.5] = True
        new, _bits, row = wc.lay(st, h)
        self.assertIsNone(new)
        self.assertIn("a deck up a tree beyond", row["skipped"])

    def test_a_deck_up_a_tree_beyond_skips_a_hands_wall_too(self):
        st, ex, ny, h = side(dict(CLIFF, basis="set_in: the hand"))
        st.decks[ny > 5.5] = True
        self.assertIsNone(wc.lay(st, h)[0])

    def test_the_land_under_a_deck_past_the_end_stays(self):
        st, ex, ny, h = side()
        deck = (ex > 5.5) & (ny > 5.5)
        st.decks[deck] = True
        new, bits, _row = wc.lay(st, h)
        self.assertTrue(np.allclose(new[deck], 15.5))
        self.assertEqual(int(np.count_nonzero(bits[deck])), 0)
        self.assertGreater(float(new.max()), 15.0 + 7.0)

    def test_a_settlements_own_ground_beyond_skips(self):
        for fact in (CLIFF, dict(CLIFF, basis="set_in: the hand")):
            st, _ex, _ny, h = side(fact, settled={(5, 6)})
            new, _bits, row = wc.lay(st, h)
            self.assertIsNone(new)
            self.assertIn("a settlement's own ground beyond", row["skipped"])

    def test_a_settlements_own_ground_past_the_end_stays(self):
        st, ex, ny, h = side(settled={(6, 6)})
        cell = (np.abs(ex - 6.0) < 0.5) & (np.abs(ny - 6.0) < 0.5)
        new, bits, _row = wc.lay(st, h)
        self.assertTrue(np.allclose(new[cell], 15.5))
        self.assertEqual(int(np.count_nonzero(bits[cell])), 0)
        self.assertGreater(float(new.max()), 15.0 + 7.0)

    def test_hand_face_line_stands_beside_a_walk(self):
        st, ex, ny, h = side(dict(CLIFF, basis="sides_hand a-line"))
        walk = np.abs(ex - 5.0) < 0.08
        st.keep[walk] = True
        new, bits, row = wc.lay(st, h)
        self.assertNotIn("skipped", row)
        self.assertGreater(row["cut_edges"], 0)
        self.assertTrue(np.allclose(new[walk], 15.5))
        self.assertEqual(int(np.count_nonzero(bits[walk])), 0)

    def test_walk_past_the_end_keeps_the_land_and_no_cut(self):
        st, ex, ny, h = side()
        walk = (np.abs(ex - 5.62) < 0.08)
        st.keep[walk] = True
        new, bits, _row = wc.lay(st, h)
        self.assertTrue(np.allclose(new[walk], 15.5))
        self.assertEqual(int(np.count_nonzero(bits[walk])), 0)

    def test_room_beyond_not_over_the_top_cancels(self):
        # a room beyond, not over the top, nearer than FIN_GAP to the foot line: the side is the layout's
        st, ex, ny, h = side()
        other = (np.abs(ex - 5.0) < 0.2) & (ny > 5.66) & (ny < 6.0)
        st.owner[other] = "200"
        h[other] = 16.0
        new, bits, row = wc.lay(st, h)
        self.assertIsNone(new)
        self.assertIn("a room stands beyond", row["skipped"])
        self.assertLess(row["fin_gap"], wc.FIN_GAP)

    def test_room_beyond_with_room_for_a_fin(self):
        # FEAT.91 package 9 (the 351 word cliffs once skipped): with FIN_GAP or more between the foot line and the room beyond, the
        # wall stands as a fin held short of it, falling back toward it, the room's own ground untouched, the step at the foot a cut
        st, ex, ny, h = side()
        other = (np.abs(ex - 5.0) < 0.2) & (np.abs(ny - 6.3) < 0.15)
        st.owner[other] = "200"
        h[other] = 16.0
        new, bits, row = wc.lay(st, h)
        self.assertIsNotNone(new)
        self.assertNotIn("skipped", row)
        self.assertGreaterEqual(row["fin"]["gap"], wc.FIN_GAP)
        near = (np.abs(ex - 5.0) < 0.2) & (ny > 5.55) & (ny < 5.65)          # just past the foot line
        self.assertGreater(float(np.median(new[near])), 15.0 + 7.0)
        self.assertTrue(np.allclose(new[other], 16.0))                        # the room beyond keeps its ground
        self.assertGreater(row["cut_edges"], 0)

    def test_fin_lift(self):
        o = np.array([0.0, 4.0, 8.0, 12.0])
        self.assertEqual(list(wc.fin_lift(o, 10.0, 16.0, None)), [10.0, 10.0, 10.0, 10.0])   # a wall held for its depth
        fin = wc.fin_lift(o, 10.0, 16.0, 10.0)                                 # a fin: held 6 (gap 10 less FIN_KEEP), then falling
        self.assertEqual(list(fin[:2]), [10.0, 10.0])
        self.assertAlmostEqual(float(fin[2]), 10.0 - wc.ROCK_FALL * 2.0)
        self.assertAlmostEqual(float(fin[3]), max(10.0 - wc.ROCK_FALL * 6.0, 0.0))

    def test_wall_over_a_lower_room_turns_into_its_drop(self):
        # MAPEDIT.107: an up wall whose room across stands well under the foot (15248 over 15167, 7 units) is the step down to it,
        # a sheer face on the foot line, not skipped
        st, ex, ny, h = side()
        st.info["200"] = {"rect": (4.5, 5.5, 1.0, 1.0), "cx": 5.0, "cy": 6.0, "exits": []}
        other = (np.abs(ex - 5.0) < 0.25) & (np.abs(ny - 6.0) < 0.25)
        st.owner[other] = "200"
        h[other] = 8.0
        slope = (np.abs(ex - 5.0) < 0.6) & (ny > 5.5) & ~other
        h[slope] = 12.0
        new, bits, row = wc.lay(st, h)
        self.assertNotIn("skipped", row)
        self.assertEqual(row["turned"]["down_to"], ["200"])
        self.assertAlmostEqual(row["turned"]["step"], 7.0, delta=0.6)
        self.assertGreater(row["cut_edges"], 0)
        self.assertTrue(np.allclose(new[other], 8.0))
        self.assertTrue(np.allclose(new[st.owner == "100"], 15.5))
        below = (ex > 4.8) & (ex < 5.2) & (ny > 5.6) & (ny < 5.7)
        self.assertLessEqual(float(np.median(new[below])), 9.0)

    def test_room_beyond_a_little_lower_still_cancels(self):
        st, ex, ny, h = side()
        other = (np.abs(ex - 5.0) < 0.2) & (np.abs(ny - 6.3) < 0.15)
        st.owner[other] = "200"
        h[other] = 14.0
        new, _bits, row = wc.lay(st, h)
        # a room beyond only a little under the foot is no drop (MAPEDIT.107 turns a wall only at TURN_LEAST); with room for it the
        # wall stands as package 9's fin, else the side is skipped
        self.assertNotIn("turned", row)
        if new is None:
            self.assertIn("a room stands beyond", row["skipped"])
        else:
            self.assertIn("fin", row)

    def test_room_across_over_the_top_is_cut(self):
        st, ex, ny, h = side()
        st.info["200"] = {"rect": (4.5, 5.5, 1.0, 1.0), "cx": 5.0, "cy": 6.0, "exits": []}
        other = (np.abs(ex - 5.0) < 0.25) & (np.abs(ny - 6.0) < 0.25)
        st.owner[other] = "200"
        h[other] = 27.0
        new, bits, row = wc.lay(st, h)
        self.assertNotIn("skipped", row)
        self.assertEqual(row["across"], ["200"])
        self.assertGreater(row["cut_edges"], 0)
        self.assertTrue(np.allclose(new[other], 27.0))
        self.assertTrue(row["_probe"] and row["_inner"])

    def test_drop(self):
        st, ex, ny, h = side(dict(CLIFF, way="down", height=8.0), letter="s")
        new, bits, row = wc.lay(st, h)
        below = (ex > 4.8) & (ex < 5.2) & (ny < 4.25) & (ny > 3.9)
        self.assertLessEqual(float(np.median(new[below])), 15.0 - 7.5)
        self.assertGreater(row["cut_edges"], 0)


class Candidates(unittest.TestCase):
    def test_only_strong_free_sides(self):
        specs = {"specs": [{"id": r, "rect": RECT} for r in ("1", "2", "3", "4", "5")]}
        facts = {"1": {"n": dict(CLIFF)}, "2": {"n": dict(CLIFF, height=4.0)}, "3": {"n": dict(CLIFF, walked=True)},
                 "4": {"n": dict(CLIFF, source="rises")}, "5": {"n": dict(CLIFF)}}
        got = [st.rid for st in wc.candidates(facts, specs, BOX, massif_rooms={"5"})]
        self.assertEqual(got, ["1"])


class Values(unittest.TestCase):
    def test_a_sides_key_names_the_rooms_of_its_window_and_not_where_they_lie_in_memory(self):
        def key(room):
            st = side()[0]
            for at in np.ndindex(st.owner.shape):
                if st.owner[at]:
                    st.owner[at] = "".join(list(room))
            return key_parts("word_cliffs", {"sides": [st.values()]})["value sides"]
        self.assertEqual(key("100"), key("100"))
        self.assertNotEqual(key("100"), key("101"))


class CutRims(unittest.TestCase):
    def test_strong_takes_a_cut_rim(self):
        # FEAT.91 package 9: a rim beside a walk the feature catalogue marks cut_rim is cut, walked or not; a low or doubtful one is not
        rim = {"kind": "cleft", "height": 9.6, "way": "up", "source": "catalogue reading", "walked": True, "order_only": True,
               "trust": "sure", "cut_rim": True}
        self.assertTrue(wc.strong(rim))
        self.assertFalse(wc.strong(dict(rim, height=4.0)))
        self.assertFalse(wc.strong(dict(rim, trust="candidate")))
        self.assertFalse(wc.strong(dict(rim, cut_rim=False)))


def cliff_world(root, rooms=5, seed=7, fixed=None):
    """A world folder of rooms*rooms rooms two cells apart on rough land, a strong cliff on the north or east side of each: the sides
    word_cliffs.apply() lays, their windows meeting their neighbours'."""
    from bake.shared.fineio import write_fine
    side_ = rooms * 2 + 4
    box = {"west": 0, "east": side_ - 1, "south": 0, "north": side_ - 1}
    shape = (side_ * 8, side_ * 8)
    rng = np.random.default_rng(seed)
    fine = (15.0 + rng.random(shape) * 3.0).astype(np.float16)
    codec, sha, size = write_fine(os.path.join(root, "height_fine.bin"), fine, 3)
    meta = {"box": box, "height": {"file": "height.bin", "width": side_ * 4, "height": side_ * 4, "texels_per_room": 4, "min": 0, "max": 0},
            "height_fine": {"file": "height_fine.bin", "width": shape[1], "height": shape[0], "codec": codec, "sha256": sha, "bytes": size,
                            "min": 0, "max": 0},
            "surface": {"cuts": {"file": "cuts.bin", "width": shape[1], "height": shape[0]},
                        "rock": {"file": "rock.bin", "width": shape[1] // 4, "height": shape[0] // 4}}}
    with open(os.path.join(root, "cuts.bin"), "wb") as handle:
        handle.write(zlib.compress(np.zeros(shape, np.uint8).tobytes()))
    with open(os.path.join(root, "rock.bin"), "wb") as handle:
        handle.write(zlib.compress(np.zeros((shape[0] // 4, shape[1] // 4, 2), np.uint8).tobytes()))
    specs, facts, info, heights = [], {}, {}, {}
    for a in range(rooms):
        for b in range(rooms):
            rid = str(100 + a * rooms + b)
            rect = (2.5 + 2 * a, 2.5 + 2 * b, 1.0, 1.0)
            specs.append({"id": rid, "rect": rect})
            facts[rid] = {"n" if (a + b) % 2 else "e": dict(CLIFF)}
            info[rid] = {"rect": rect, "cx": rect[0] + 0.5, "cy": rect[1] + 0.5, "exits": []}
            heights[rid] = {"floor": 15.0, "sides": "oooo"}
    with open(os.path.join(root, "world.json"), "w") as handle:
        json.dump(meta, handle)
    with open(os.path.join(root, "heights.json"), "w") as handle:
        json.dump({"rooms": heights, "fixed": fixed or {}}, handle)
    sides = wc.candidates(facts, {"specs": specs}, box)
    for st in sides:
        st.seen[:] = True
        st.planes.update({rid: (15.0, 0.0, 0.0) for rid in info})
        st.info.update(info)
    return sides


class InOrderPass(unittest.TestCase):
    """The sides laid on the pool (piece_runner.in_order()): the bytes of the one-by-one pass, and no side reads land past its window."""

    def apply(self, workers, check="0"):
        with tempfile.TemporaryDirectory() as root:
            sides = cliff_world(root)
            env = {"BAKE_PIECE_WORKERS": str(workers), "BAKE_PIECE_CHECK": check}
            with mock.patch.dict(os.environ, env), mock.patch.object(wc, "report_path", lambda: os.path.join(root, "report.json")):
                folder = StageFolder(root)
                rep = wc.apply(sides, folder, say=lambda m: None)
                folder.flush()
            files = {}
            for name in sorted(os.listdir(root)):
                with open(os.path.join(root, name), "rb") as handle:
                    files[name] = handle.read()
            return rep["cut"], json.dumps(rep, sort_keys=True), files

    def test_split_equals_whole(self):
        whole = self.apply(1)
        self.assertGreater(whole[0], 8)
        self.assertEqual(self.apply(4), whole)
        self.assertEqual(self.apply(4, check="1"), whole)

    def test_the_pass_leaves_the_land_in_a_decks_cell(self):
        from bake.shared.land_samples import load_fine
        rect = [2.5, 3.5, 1.0, 1.0]
        lands = {}
        for name, fixed in (("free", {}), ("deck", {"9": {"floor": 30.0, "kind": "aloft", "rect": rect}})):
            with tempfile.TemporaryDirectory() as root, mock.patch.object(wc, "report_path", lambda root=root: os.path.join(root, "report.json")):
                sides = [st for st in cliff_world(root, fixed=fixed) if st.rid == "101" or st.rid == "100"]
                folder = StageFolder(root)
                before = np.array(load_fine(root))
                wc.apply(sides, folder, say=lambda m: None)
                folder.flush()
                after = np.array(load_fine(root))
            box = {"west": 0, "north": before.shape[0] // 8 - 1}
            jj, ii = np.mgrid[0:before.shape[0], 0:before.shape[1]]
            ex, ny = box["west"] - 0.5 + (ii + 0.5) / 8.0, box["north"] + 0.5 - (jj + 0.5) / 8.0
            cell = (np.abs(ex - 3.0) < 0.5) & (np.abs(ny - 4.0) < 0.5)
            lands[name] = (before[cell], after[cell])
        self.assertFalse(np.array_equal(*lands["free"]), "the wall reaches the cell when nothing stands over it")
        self.assertTrue(np.array_equal(*lands["deck"]))


if __name__ == "__main__":
    unittest.main()
