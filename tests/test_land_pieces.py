"""The coarse land by block and by piece (FEAT.517 round 2, worker G): the rules, on made-up grids, no bake.

- valleys.carve_sides() block by block is gentle() taken offset by offset over the whole map, to the bit (any block size);
- land_pieces.StepPieces: water_verdict.sheet_beds() over a primed store gives the bytes of a cold one, after an edit too; the land stage's
  passes have steps of their own (land_pieces.step_of()).

    python3 -m unittest tests.test_land_pieces"""
import json
import math
import os
import random
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake import land_pieces, valleys  # noqa: E402
from bake import water_verdict as V  # noqa: E402
from bake.grid import FINE, UNIT  # noqa: E402
from bake.store import Store  # noqa: E402


def carve_sides_offset_by_offset(surface, width, rows, blue, keep, texels):
    """The rule as written before the blocks: gentle() over the whole map for each offset, the least taken."""
    river = (blue >= 150) & (blue < 240)
    land = np.asarray(surface, np.float64).reshape(rows, width)
    texel = FINE * UNIT / texels
    level = np.where(river, land, np.inf)
    reach = int(math.ceil(valleys.LIMIT / texel))
    out = land.copy()
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            dist = math.hypot(dy, dx) * texel
            if not (0 < dist <= valleys.LIMIT):
                continue
            src = np.full(land.shape, np.inf)
            src[max(dy, 0):rows + min(dy, 0), max(dx, 0):width + min(dx, 0)] = level[max(-dy, 0):rows + min(-dy, 0), max(-dx, 0):width + min(-dx, 0)]
            out = np.minimum(out, valleys.gentle(land, src, dist))
    take = ~river & ~keep & (out < land - 1e-3)
    result = land.copy()
    result[take] = out[take]
    return result.ravel().tolist(), int(take.sum())


class CarveSidesByBlock(unittest.TestCase):
    def test_blocks_give_the_whole_maps_bytes(self):
        rng = np.random.default_rng(3)
        rows, width, texels = 70, 90, 2
        land = (rng.random((rows, width)) * 12.0 + np.linspace(0, 8, width)[None, :]).astype(np.float64)
        blue = np.zeros((rows, width), np.uint8)
        blue[30:33, :] = 200                    # a far river across
        blue[:, 60] = 180                       # and one down
        blue[5, 5] = 255                        # the sea is no river
        box = {"west": 0, "north": rows // texels}
        rooms = [(10, rows // texels - 5)]
        keep = valleys.near_rooms((rows, width), box, rooms, texels)
        want, taken = carve_sides_offset_by_offset(land.ravel().tolist(), width, rows, blue.astype(np.float32), keep, texels)
        self.assertGreater(taken, 0)
        for block in (7, 32, 128):
            with self.subTest(block=block):
                old, valleys.SIDE_BLOCK = valleys.SIDE_BLOCK, block
                try:
                    got = land.ravel().tolist()
                    n = valleys.carve_sides(got, width, rows, blue, rooms, texels, box)
                finally:
                    valleys.SIDE_BLOCK = old
                self.assertEqual(n, taken)
                self.assertEqual(np.array(got).tobytes(), np.array(want).tobytes())


def river(columns=300, reaches=6):
    """A river of `reaches` reaches running east, a step of 0.5 between each: (labels, doc, land)."""
    labels = np.zeros((40, columns), np.int32)
    length = (columns - 20) // reaches
    for k in range(reaches):
        labels[15:22, 10 + k * length:10 + (k + 1) * length] = k + 1
    doc = {"reaches": [{"id": k + 1, "level": 10.0 - 0.5 * k, "key": "r%d" % (k + 1)} for k in range(reaches)],
           "steps": [{"upper": k + 1, "lower": k + 2, "drop": 0.5, "named": False, "across": True, "kind": "cascade"} for k in range(reaches - 1)]}
    land = np.full(labels.shape, 20.0, np.float32)
    for k in range(reaches):
        land[labels == k + 1] = 10.0 - 0.5 * k - random.Random(k).random()
    return labels, doc, land


class SheetBedsOnAStepsPieces(unittest.TestCase):
    def beds(self, path, land, labels, doc):
        store = Store(path)
        try:
            pieces = land_pieces.StepPieces("join_sheet.test", store)
            out = land.copy()
            n = V.sheet_beds(out, labels, doc, pieces=pieces)
            pieces.done()
            return out, n, dict(pieces.counts) if hasattr(pieces, "counts") else None
        finally:
            store.close()

    def test_primed_equals_cold_after_an_edit(self):
        labels, doc, land = river()
        with tempfile.TemporaryDirectory() as folder:
            plain = land.copy()
            n_plain = V.sheet_beds(plain, labels, doc)
            cold, n_cold, _ = self.beds(os.path.join(folder, "a.sqlite"), land, labels, doc)
            self.assertEqual(cold.tobytes(), plain.tobytes())
            back, n_back, _ = self.beds(os.path.join(folder, "a.sqlite"), land, labels, doc)
            self.assertEqual(back.tobytes(), plain.tobytes())
            self.assertEqual((n_cold, n_back), (n_plain, n_plain))
            edited = land.copy()
            edited[18, 250:256] += 0.3              # a bed raised at the river's lower end
            inc, n_inc, _ = self.beds(os.path.join(folder, "a.sqlite"), edited, labels, doc)
            fresh, n_fresh, _ = self.beds(os.path.join(folder, "b.sqlite"), edited, labels, doc)
            self.assertEqual(inc.tobytes(), fresh.tobytes())
            self.assertEqual(n_inc, n_fresh)


class PassSteps(unittest.TestCase):
    def test_each_pass_its_own_step(self):
        class Args:
            tile_pieces, story_shifts_only, story_shifts = "land", False, None
        a = Args()
        self.assertEqual(land_pieces.step_of(a), "land.land.real")
        a.story_shifts_only = True
        self.assertEqual(land_pieces.step_of(a), "land.land.trial-a")
        a.story_shifts = "shifts.json"
        self.assertEqual(land_pieces.step_of(a), "land.land.trial-b")
        a.tile_pieces = None
        self.assertIsNone(land_pieces.step_of(a))


if __name__ == "__main__":
    unittest.main()


class WindowSheetsShared(unittest.TestCase):
    """water_verdict.WindowSheets: a window's sheet worked out once a run and kept by its water's hash; the same bytes as sheet_window()."""

    def test_is_parted_is_isin(self):
        labels, doc, _land = river()
        doc["steps"][1]["named"], doc["steps"][1]["drop"] = True, 5.0       # a fall: one pair parted
        model = V.SheetModel(doc)
        rng = np.random.default_rng(1)
        lab, q = rng.integers(0, model.count, (50, 50)), rng.integers(0, model.count, (50, 50))
        key = np.minimum(lab, q) * model.count + np.maximum(lab, q)
        self.assertTrue(np.array_equal(model.is_parted(key), np.isin(key, model.parted)))
        want = (q > 0) & ((q == lab) | ((model.group[lab] == model.group[q]) & ~np.isin(key, model.parted)))
        self.assertTrue(np.array_equal(model.joined_with(lab, q), want))

    def test_grid_by_kept_windows_equals_plain_after_an_edit(self):
        labels, doc, _land = river(columns=700, reaches=8)
        plain = V.sheet_grid(labels, doc)
        with tempfile.TemporaryDirectory() as folder:
            def grid(path, d):
                store = Store(path)
                try:
                    sheets = V.WindowSheets(land_pieces.StepPieces("verify.sheet", store))
                    g = V.sheet_grid(labels, d, sheets)
                    sheets.done()
                    return g, sheets.counts
                finally:
                    store.close()
            cold, counts = grid(os.path.join(folder, "a.sqlite"), doc)
            self.assertEqual(cold.tobytes(), plain.tobytes())
            back, counts = grid(os.path.join(folder, "a.sqlite"), doc)
            self.assertEqual((back.tobytes(), counts["worked"]), (plain.tobytes(), 0))
            edited = json.loads(json.dumps(doc))
            edited["reaches"][6]["level"] -= 0.2
            inc, counts = grid(os.path.join(folder, "a.sqlite"), edited)
            fresh, _ = grid(os.path.join(folder, "b.sqlite"), edited)
            self.assertEqual(inc.tobytes(), fresh.tobytes())
            self.assertEqual(inc.tobytes(), V.sheet_grid(labels, edited).tobytes())
            self.assertGreater(counts["read"], 0)
