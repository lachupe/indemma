"""The land is written through a point mask one way (bake/shared/land_mask.py, FEAT.517 needles; the user: "would be great to find what leads to
the needles. This points to some mistake or issue with calculation"): a pass that writes new heights over some points of the land leaves
no point standing more than NEEDLE over (or under) all eight round it that was not so before (bake/shared/needles.py owns the word).

- the rule: clean() closes and opens a mask by one point; write() on made-up steep land with a mask of one-point islands, holes and a
  jagged edge makes no needle and no pit (the raw write it replaces makes both), keeps the held points and the bounds;
- each pass on made-up land: the drain's let down, the crags and a whole made-up build stage by stage;
- the contract: no bake module writes the land in place, under its own name or through a view of it, but through land_mask.py
  (tests/land_writes.py reads the syntax tree and follows the views and the calls). Each pass's own case: tests/test_land_stages.py.

    python3 -m unittest tests.test_land_mask
"""
import os
import sys
import textwrap
import typing
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.shared import land_mask as lm  # noqa: E402
from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH  # noqa: E402
from bake.shared.needles import spikes, spikes_at  # noqa: E402
from tests import land_writes  # noqa: E402

OWNER = "shared/land_mask.py"
MADE_UP_LAND = ("land_fixture.py",)


def new_spikes(before, after):
    n0, p0 = spikes(before)
    n1, p1 = spikes(after)
    return int((n1 & ~n0).sum()), int((p1 & ~p0).sum())


def steep_land(rows=60, cols=60, slope=0.9, seed=5):
    """A steep, rippled slope with no needle or pit of its own."""
    J, I = np.mgrid[0:rows, 0:cols].astype(np.float64)
    land = 50.0 + slope * 2.0 * J + 2.0 * np.sin(I / 5.0) + 1.5 * np.cos((I + J) / 7.0)
    assert spikes(land)[0].sum() == 0 and spikes(land)[1].sum() == 0
    return land.astype(np.float32)


def ragged_mask(shape, seed=7):
    """A blob with one-point islands, one-point holes and a jagged edge."""
    rng = np.random.default_rng(seed)
    J, I = np.mgrid[0:shape[0], 0:shape[1]]
    r = np.hypot(J - shape[0] / 2, I - shape[1] / 2)
    m = r + 3.0 * rng.random(shape) < shape[0] / 3
    m |= rng.random(shape) < 0.03
    m &= rng.random(shape) > 0.03
    return m


class Clean(unittest.TestCase):
    def test_a_hole_joins_a_lone_point_leaves(self):
        m = np.zeros((7, 7), bool)
        m[1:6, 1:4] = True
        m[3, 2] = False
        m[3, 5] = True
        got = lm.clean(m)
        self.assertTrue(got[3, 2])
        self.assertFalse(got[3, 5])
        self.assertTrue((got[1:6, 1:4]).all())

    def test_a_held_point_neither_joins_nor_leaves(self):
        m = np.zeros((7, 7), bool)
        m[1:6, 1:4] = True
        m[3, 2] = False
        m[3, 5] = True
        keep = np.zeros((7, 7), bool)
        keep[3, 2] = keep[3, 5] = True
        got = lm.clean(m, keep)
        self.assertFalse(got[3, 2])
        self.assertTrue(got[3, 5])


class Write(unittest.TestCase):
    def test_a_ragged_mask_on_steep_land_leaves_no_needle_or_pit(self):
        for seed in range(6):
            for step in (-8.0, -2.5, 3.0):
                land = steep_land(seed=seed)
                mask = ragged_mask(land.shape, seed)
                new = land + step + np.where(np.random.default_rng(seed).random(land.shape) < 0.5, 0.0, 0.7 * step)
                raw = land.copy()
                raw[mask] = new[mask]
                if seed == 0 and step == -8.0:
                    self.assertGreater(sum(new_spikes(land, raw)), 0, "the raw write makes needles (the test bites)")
                h = land.copy()
                lm.write(h, new, mask)
                self.assertEqual(new_spikes(land, h), (0, 0), "seed %d step %.1f" % (seed, step))

    def test_held_points_stay_and_the_change_gives_way(self):
        land = steep_land()
        mask = ragged_mask(land.shape, 3)
        keep = np.zeros(land.shape, bool)
        keep[20:24, 20:24] = True
        mask &= ~keep
        mask[18:26, 18:26] |= ~keep[18:26, 18:26]
        new = land - 9.0
        h = land.copy()
        stats = lm.write(h, new, mask, keep=keep)
        self.assertTrue((h[keep] == land[keep]).all(), "held points never move")
        self.assertEqual(stats["held"], new_spikes(land, h)[0] + new_spikes(land, h)[1])
        self.assertEqual(new_spikes(land, h), (0, 0))

    def test_a_point_without_a_new_height_keeps_its_own(self):
        land = steep_land()
        mask = np.zeros(land.shape, bool)
        mask[10:20, 10:20] = True
        mask[15, 15] = False
        new = np.where(mask, land - 0.3, np.nan)
        h = land.copy()
        lm.write(h, new, mask)
        self.assertTrue(np.isfinite(h).all())
        self.assertEqual(h[15, 15], land[15, 15])

    def test_land_tried_in_a_window_is_put_back(self):
        h = steep_land()
        before = h.copy()
        with lm.put_back(h, (10, 20, 5, 30)):
            h[12:18, 6:20] += 7.0
            self.assertGreater(float(np.abs(h - before).max()), 6.0)
        np.testing.assert_array_equal(h, before)
        with self.assertRaises(ValueError), lm.put_back(h, (10, 20, 5, 30)):
            h[11, 7] = 99.0
            raise ValueError("stopped")
        np.testing.assert_array_equal(h, before)

    def test_bounds_hold(self):
        land = steep_land()
        mask = lm.clean(ragged_mask(land.shape, 4))
        new = land - 6.0
        floor = np.full(land.shape, np.nan, np.float32)
        floor[~mask] = land[~mask] - 0.25
        h = land.copy()
        lm.write(h, new, mask, floor=floor)
        self.assertTrue((h[~mask] >= land[~mask] - 0.25 - 1e-5).all())

    def test_a_window_reads_round_it_and_writes_only_in_it(self):
        land = steep_land()
        h = land.copy()
        win = (10, 40, 12, 44)
        new = land[10:40, 12:44] - 7.0
        mask = ragged_mask(new.shape, 2)
        lm.write(h, new, mask, win=win)
        out = np.ones(land.shape, bool)
        out[10:40, 12:44] = False
        self.assertTrue((h[out] == land[out]).all())
        self.assertEqual(new_spikes(land, h), (0, 0))

    def test_a_bound_is_read_at_its_own_point_of_the_window(self):
        for name, value in (("floor", 0.8), ("ceiling", 0.2)):
            h, new, bound = np.zeros((12, 12), np.float32), np.zeros((6, 6), np.float32), np.full((6, 6), np.nan, np.float32)
            new[2, 2], bound[2, 2] = 5.0, value
            lm.write(h, new, None, win=(3, 9, 4, 10), **{name: bound})
            self.assertAlmostEqual(float(h[5, 6]), value, places=5, msg=name)

    def test_the_settling_looks_only_at_the_points_changed_and_those_beside_them(self):
        land, asked = steep_land(), []

        def seen(h, j, i, **how):
            asked.append(len(j))
            return spikes_at(h, j, i, **how)
        mask = np.zeros(land.shape, bool)
        with mock.patch.object(lm, "spikes_at", seen):
            lm.write(land.copy(), land - 5.0, mask)
            mask[20:22, 20] = mask[40, 50:52] = True
            lm.write(land.copy(), land, mask)
            self.assertEqual(asked, [], "nothing changed: nothing to look at")
            h = land.copy()
            self.assertEqual(lm.write(h, land - 5.0, mask)["written"], 4)
        self.assertLessEqual(max(asked), 4 * 9)
        self.assertEqual(new_spikes(land, h), (0, 0))


    def test_a_cut_face_stands_and_a_needle_beside_it_does_not(self):
        cuts = np.zeros((12, 12), np.uint8)
        cuts[:, 5] = CUT_EAST
        land = np.zeros((12, 12), np.float32)
        face = land.copy()
        face[:, 6:] = 8.0
        h = land.copy()
        self.assertEqual(lm.write(h, face, cuts=cuts)["settled"], 0)
        self.assertTrue((h == face).all())
        needle = face.copy()
        needle[6, 5] = 5.0
        h = face.copy()
        lm.write(h, needle, win=None, cuts=cuts)
        self.assertEqual(float(h[6, 5]), lm.SETTLE, "5 under the face it is cut from, and a needle on the ground it stands on")
        cuts[6, 5] |= CUT_SOUTH
        cuts[5, 5] |= CUT_SOUTH
        cuts[6, 4] |= CUT_EAST
        h = face.copy()
        lm.write(h, needle, cuts=cuts)
        self.assertEqual(float(h[6, 5]), 5.0, "cut off all round")

    def test_a_point_just_outside_the_window_is_held_and_judged(self):
        land = np.full((12, 12), 3.0, np.float32)
        land[5, 4] = 0.0
        land[5, 5] = 0.5
        new = land[5:6, 5:6] + 4.0
        h = land.copy()
        self.assertEqual(lm.write(h, new, win=(5, 6, 5, 6))["gave_way"], 1)
        self.assertEqual(new_spikes(land, h), (0, 0))
        self.assertEqual(float(h[5, 4]), 0.0)

    def test_with_the_still_land_named_the_rest_beside_a_window_settles(self):
        land = np.full((16, 16), 3.0, np.float32)
        land[5, 5:7] = land[10, 5:7] = 7.0
        still = np.zeros(land.shape, bool)
        still[10, 6] = True
        down = np.full((7, 1), 3.0, np.float32)
        h = land.copy()
        stats = lm.write(h, down, win=(4, 11, 5, 6), ceiling=down, still=still)
        self.assertEqual((stats["settled"], stats["held"]), (1, 1))
        self.assertEqual(float(h[5, 6]), 3.0 + lm.SETTLE, "the free half of a crag comes down with the written half")
        self.assertEqual(float(h[10, 6]), 7.0, "the still one does not")
        self.assertEqual(np.count_nonzero(h != land), 3)

    def test_held_land_put_back_moves_only_land_named_free(self):
        land = np.full((12, 12), 3.0, np.float32)
        land[5, 5:7] = 7.0
        held, still = np.zeros(land.shape, bool), np.zeros(land.shape, bool)
        held[5, 5] = True
        for known, want in ((None, 7.0), (still, 3.0 + lm.SETTLE), (held, 3.0 + lm.SETTLE), (land > 5.0, 7.0)):
            h = land.copy()
            lm.hold_points(h, [5], [5], [3.0], held, known)
            self.assertEqual((float(h[5, 5]), float(h[5, 6])), (3.0, want))

    def test_a_written_point_keeps_over_its_own_floor(self):
        h = np.zeros((12, 12), np.float32)
        lm.write_points(h, [3, 8], [3, 8], [5.0, 5.0], floor=[0.75, np.nan])
        self.assertEqual((float(h[3, 3]), float(h[8, 8])), (0.75, lm.SETTLE))

    def test_points_spread_over_the_land_are_settled_after_all_are_in(self):
        land = np.zeros((300, 300), np.float32)
        cols = np.arange(20, 280)
        rows = np.full(len(cols), lm.BLOCK)
        ridge = np.concatenate([rows, rows - 1]), np.concatenate([cols, cols])
        h = land.copy()
        stats = lm.write_points(h, *ridge, np.full(2 * len(cols), 6.0))
        self.assertEqual((stats["written"], stats["settled"]), (2 * len(cols), 0), "a two-point ridge over four blocks is no needle")
        self.assertEqual(np.count_nonzero(h), 2 * len(cols))
        held = np.zeros(land.shape, bool)
        held[200, 200] = True
        lm.write_points(h, [200, 220, 240], [200, 200, 200], [5.0, 5.0, np.nan], keep=held)
        self.assertEqual((float(h[200, 200]), float(h[220, 200]), float(h[240, 200])), (5.0, lm.SETTLE, 0.0))

    def test_a_finished_window_is_copied_as_it_is(self):
        h = np.zeros((12, 12), np.float16)
        block = np.random.default_rng(2).normal(0.0, 9.0, (5, 6)).astype(np.float16)
        lm.lay_window(h, (3, 8, 2, 8), block)
        self.assertTrue((h[3:8, 2:8] == block).all())
        self.assertEqual(np.count_nonzero(h), np.count_nonzero(block))


class Needles(unittest.TestCase):
    def test_the_points_asked_one_by_one_are_the_whole_grid_s(self):
        for seed in range(8):
            rng = np.random.default_rng(seed)
            land = rng.normal(0.0, 1.5, (50, 40)).astype(np.float32)
            land[rng.random(land.shape) < 0.02] = np.nan
            for reach in (1, 2):
                asked = np.zeros(land.shape, bool)
                asked[reach:-reach, reach:-reach] = rng.random((50 - 2 * reach, 40 - 2 * reach)) < 0.4
                j, i = np.nonzero(asked)
                whole = spikes(land, reach)
                self.assertGreater(whole[0].sum() + whole[1].sum(), 0)
                for some, every in zip(spikes_at(land, j, i, reach), whole, strict=True):
                    self.assertTrue((some == every[j, i]).all())


class Passes(unittest.TestCase):
    """Each pass on made-up land under the 1-unit rule."""

    def test_the_tiles_corridor_clip_never_moves_a_plate_point(self):
        from bake.surface import surface_tile as st
        land = np.zeros((9, 9), np.float32)
        hard = np.zeros(land.shape, bool)
        hard[4, 4] = True
        pvalue = np.where(hard, 0.8, 0.0).astype(np.float32)
        cor = np.zeros(land.shape, bool)
        cor[3:6, 3:6] = True
        cor &= ~hard
        land[cor] = 0.5
        ctarget = np.where(cor, -1.0, np.nan).astype(np.float32)
        h = st.seat(land, hard, pvalue, cor, ctarget)
        self.assertEqual(float(h[4, 4]), float(np.float32(0.8)), "the plate point holds")
        self.assertTrue((np.abs(h[cor] - ctarget[cor]) <= 0.05 + 1e-6).all(), "the corridor stays within its clip")

    def test_the_drains_let_down(self):
        from bake.surface import surface_rivers as sr
        land = steep_land(40, 40, slope=0.2)
        land[16:24, 16:24] += 6.0
        protected = np.zeros((8, 8), bool)
        protected[::2, ::3] = True
        protected[3:5, :] = True

        class C:
            rooms = {"down": {"f": land[16:24, 16:24].min() - 1.0}, "up": {"f": 0.0}}
        cells = {"up": ((0, 0), 8, 8), "down": ((1, 1), 16, 16)}
        free = lm.clean(~protected, keep=protected)
        h = land.copy()
        sr._drain_network(C, h, [("up", "down")], lambda r: cells[r], lambda r: free)
        self.assertLess(float(h[16:24, 16:24].mean()), float(land[16:24, 16:24].mean()) - 1.0, "the cell let down")
        self.assertEqual(new_spikes(land, h), (0, 0))


class MadeUpBuild(unittest.TestCase):
    """A whole made-up map's surface (a river with FLOW exits, a lake, steep fields round them): no pass makes a needle or a pit."""

    def test_no_pass_makes_a_needle(self):
        from bake.surface import surface_bake as sb

        def room(i, x, y, terrain, f, exits=(), name="room"):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF", "name": name}
        box = {"west": 0, "east": 15, "south": 0, "north": 9}
        rooms = [room("1", 4, 5, "WATER", 30.0, [("east", ["2"], ["FLOW"])]),
                 room("2", 5, 5, "WATER", 30.0, [("east", ["3"], ["FLOW"]), ("west", ["1"], [])]),
                 room("3", 6, 5, "WATER", 27.5, [("west", ["2"], [])]),
                 room("4", 4, 6, "MOUNTAINS", 38.0), room("5", 5, 6, "HILLS", 35.0), room("6", 6, 6, "FIELD", 31.0),
                 room("7", 4, 4, "FIELD", 33.0), room("8", 5, 4, "FIELD", 31.0), room("9", 6, 4, "HILLS", 36.0),
                 room("10", 9, 5, "WATER", 20.0), room("11", 10, 5, "WATER", 20.0), room("12", 9, 4, "FIELD", 26.0)]
        made = []
        prev = {}

        def trace(say, stage, h):
            h = np.array(h, np.float32)
            if prev:
                made.append((stage,) + new_spikes(prev["h"], h))
            prev["h"] = h
        real = sb.trace
        sb.trace = trace
        try:
            inputs = sb.synthetic(box, rooms, land=32.0)
            for key, k in (("coarse", 4), ("fine_old", 1)):
                J, I = np.mgrid[0:inputs[key].shape[0], 0:inputs[key].shape[1]] * k
                inputs[key] = (inputs[key] + 4.0 * np.sin(I / 9.0) * np.cos(J / 7.0) + 0.6 * (J - 40)).astype(inputs[key].dtype)
            sb.build(inputs, "release", 2, lambda m: None)
        finally:
            sb.trace = real
        self.assertTrue(made)
        self.assertEqual([m for m in made if m[1] or m[2]], [], "(stage, new needles, new pits)")


def raw_writes(source, **others):
    """The lines of a made-up module that write the land raw."""
    sources = {"made_up.py": textwrap.dedent(source)}
    sources.update({name + ".py": textwrap.dedent(text) for name, text in others.items()})
    return land_writes.Bake(sources, OWNER).writes


class Reader(unittest.TestCase):
    """tests/land_writes.py on made-up modules: every form a write of the land can hide in, and the forms that are none."""

    CAUGHT: typing.ClassVar = {
        "the grid itself": "fine[j0:j1, i0:i1] = new",
        "a mask": "h[mask] += 1.0",
        "the whole grid": "fine += lift",
        "a window under another name": "sub = fine[a:b, c:d]\nsub[low] = cap[low]",
        "a window of a window": "sub = fine[a:b, c:d]\nrow = sub[0]\nrow[low] = 1.0",
        "two names at once": "sub, mask = fine[a:b, c:d], near[a:b, c:d]\nsub[mask] = 1.0",
        "a flat view written at once": "fine.ravel()[moved] = values[moved]",
        "a flat view under another name": "flat = np.asarray(land).reshape(rows, columns).ravel()\nflat[k] = 2.0",
        "the flat iterator": "fine.flat[k] = 2.0",
        "an attribute": "self.fine[j, i] = 2.0",
        "an attribute named land": "world.land[j, i] = 2.0",
        "a row counted out": "land[j + 1][0] = 3.0",
        "a counted row under another name": "row = land[j + 1]\nrow[0] = 3.0",
        "a match": "match kind:\n    case 1:\n        fine[j, i] = 2.0",
        "copyto by its bare name": "from numpy import copyto\ncopyto(fine, new)",
        "copyto": "sub = h[win]\nnp.copyto(sub, new, where=mask)",
        "putmask": "np.putmask(fine, mask, new)",
        "out=": "block = land[r0:r1]\nnp.maximum(block, floor, out=block)",
        "out as the third argument": "np.minimum(fine, cap, fine)",
        "a ufunc's at": "np.maximum.at(fine, (j, i), lift)",
        "fill": "fine[a:b, c:d].fill(3.0)",
        "the rows of a loop": "for row in fine[a:b]:\n    row[low] = 1.0",
        "one of two branches": "if near:\n    part = fine[a:b, c:d]\nelse:\n    part = spare.copy()\npart[low] = 1.0",
        "late in a loop": "part = spare\nfor win in windows:\n    part[low] = 1.0\n    part = fine[win]",
        "a name holding numpy's write": "down = np.copyto\ndown(fine, new)",
        "a name holding the array's fill": "flood = fine[a:b].fill\nflood(3.0)",
        "a name holding a name": "first = np.putmask\nthen = first\nthen(fine, mask, new)",
        "partial over the land": "later = functools.partial(np.copyto, fine, new)",
        "partial handed the land later": "later = functools.partial(np.copyto)\nlater(fine, new)",
        "partial of the array's fill": "run(functools.partial(fine.fill, 0.0))",
        "a lambda by name": "wipe = lambda grid: grid.fill(0.0)\nwipe(fine)",
        "a lambda called where it is made": "(lambda grid, new: np.copyto(grid, new))(fine, new)",
        "a lambda in a partial": "run(functools.partial(lambda grid: grid.fill(0.0), fine))",
        "starred written out": "np.copyto(*(fine, new))",
        "starred under a name": "pair = [fine, new]\nnp.copyto(*pair)",
        "the stored old land": "fine_old[mask] = 1.0",
        "a loaded grid under another name": "before = load_fine(folder)\nbefore[mask] = 1.0",
        "a grid read from its file": "stored = fineio.read_fine(path, codec, size).reshape(shape)\nstored[mask] = 1.0",
        "a folder's grid": "grid = world_io.read_fine_grid(folder, meta)\ngrid[mask] = 1.0",
        "a decoded grid": "grid = decode_fine(data, codec)\ngrid[mask] = 1.0",
    }
    PASSED: typing.ClassVar = {
        "a dict's entry by name": "land = {}\nfor room in rooms:\n    land[room] = 3.0",
        "a dict's entry by a written key": "land['floor'] = 3.0",
        "a dict made by another function": "land = of_area(area)\nland[name] = 1.0\n\ndef of_area(area):\n    return {'x': 1.0}",
        "a docstring": "def f():\n    \"\"\"h[b] - h[a] = gap\"\"\"",
        "a comparison": "same = fine[a:b] == new",
        "a private copy": "sub = fine[a:b, c:d].copy()\nsub[low] = 1.0",
        "another type's copy": "sub = fine[a:b, c:d].astype(np.float64)\nsub[low] = 1.0",
        "points read by a mask": "points = fine[near > 0]\npoints[0] = 1.0",
        "points off a mask": "points = fine[~near]\npoints[0] = 1.0",
        "a new grid": "new = np.where(low, cap, fine)\nnew[wet] = 1.0",
        "a file read back": "h[j0:j1, i0:i1] = np.frombuffer(data, np.float16).reshape(shape)",
        "a count": "land = 0\nland += 1",
        "a height read": "level = h[0]\nlevel -= rise",
        "a hash": "h = a ^ b\nh ^= h >> 15",
        "a name given up": "sub = fine[a:b]\nsub = np.zeros(4)\nsub[low] = 1.0",
        "the one way": "land_mask.write(fine, new, low, win)",
        "a lambda over a spare grid": "wipe = lambda grid: grid.fill(0.0)\nwipe(spare)",
        "a name given up by a function": "down = np.copyto\ndown = report\ndown(fine, new)",
        "partial that only reads": "run(functools.partial(np.maximum, fine, cap))",
    }

    def test_every_hidden_form_is_caught(self):
        for what, source in self.CAUGHT.items():
            with self.subTest(what):
                self.assertEqual({k: len(v) for k, v in raw_writes(source).items()}, {"made_up.py": 1})

    def test_the_harmless_forms_pass(self):
        for what, source in self.PASSED.items():
            with self.subTest(what):
                self.assertEqual(raw_writes(source), {})

    def test_the_land_is_followed_into_a_function_it_is_handed_to(self):
        helper = """
            def lower(grid, mask, by=1.0):
                grid[mask] -= by

            def untouched(grid):
                grid[0] = 1.0
            """
        source = "import helper\nfrom helper import untouched\nhelper.lower(fine[a:b, c:d], near)\nuntouched(other)"
        self.assertEqual(raw_writes(source, helper=helper), {"helper.py": [3]})

    def test_the_land_is_followed_through_a_name_partial_and_starred_arguments(self):
        helper = """
            def lower(grid, mask):
                grid[mask] -= 1.0

            def several(mask, *grids):
                grids[0][mask] = 1.0

            def each(*grids):
                for grid in grids:
                    grid.fill(0.0)

            def passed_on(*grids):
                each(*grids)
            """
        for source, line in (("import helper\ndown = helper.lower\ndown(fine, near)", 3),
                             ("import functools\nimport helper\nrun(functools.partial(helper.lower, fine, near))", 3),
                             ("from helper import lower\npair = (fine, near)\nlower(*pair)", 3),
                             ("import helper\nhelper.several(near, fine, spare)", 6),
                             ("import helper\nhelper.passed_on(fine)", 10)):
            with self.subTest(source):
                self.assertEqual(raw_writes(source, helper=helper), {"helper.py": [line]})

    def test_the_land_is_followed_out_of_a_function_and_onto_an_object(self):
        source = """
            def window(land, win):
                return land[win], win

            class Held:
                def __init__(self, ground):
                    self.ground = ground

                def hold(self):
                    self.ground[self.mask] = self.values

            part, where = window(fine, win)
            part[low] = 1.0
            Held(fine)
            """
        self.assertEqual(raw_writes(source), {"made_up.py": [10, 13]})


class Contract(unittest.TestCase):
    """No bake module writes the land raw, whatever name it has the land under: bake/shared/land_mask.py is the one way."""

    def test_no_raw_write_of_the_land(self):
        found = land_writes.Bake(land_writes.bake_sources(os.path.join(ROOT, "bake"), MADE_UP_LAND), OWNER).writes
        self.assertEqual(found, {}, "write the land through bake/shared/land_mask.py (module: lines)")


if __name__ == "__main__":
    unittest.main()
