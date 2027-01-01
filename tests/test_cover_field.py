import os
import sys
import unittest
import struct
import zlib
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake.surface import cover_field as cf, cover_stage as cs, land_table
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.shared.tile_pieces import digest_of  # noqa: E402

NEAR = land_table.NEAR_FADE

NATURAL = [n for n, row in enumerate(cc.BASE_ROWS) if n > 0 and not row["grass"] and row["name"] not in cc.CROP_KINDS]
CROPS = [cc.B[k] for k in cc.CROP_KINDS]


def made_up(seed, cols, rows, left=0, top=0, crops=0.1, sharp=0.15, soft=0.3):
    rng = np.random.default_rng(seed)
    shape = (rows, cols)
    kinds = np.array(NATURAL + [cc.B["grass"], cc.B["meadow"]])
    ka, kb = rng.choice(kinds, shape), rng.choice(kinds, shape)
    field = rng.random(shape) < crops
    ka = np.where(field, rng.choice(CROPS, shape), ka)
    base = cc.pack_base(ka, kb, rng.random(shape), rng.integers(0, len(cc.STATES), shape), rng.random(shape) < 0.2,
        rng.integers(0, 3, shape), np.where(field, rng.integers(0, cc.ROW_STEPS, shape), 0))
    base[..., 3] |= np.where(rng.random(shape) < sharp, cc.SHARP_EAST, 0).astype(np.uint8)
    base[..., 3] |= np.where(rng.random(shape) < sharp, cc.SHARP_SOUTH, 0).astype(np.uint8)
    sides = np.where(~field & (rng.random(shape) < soft), rng.integers(0, 16, shape), 0)
    across = np.where(field, 0, rng.integers(0, len(cc.EDGE_KINDS), shape))
    base[..., 0] |= ((sides & 7) << cc.EDGE_SHIFT).astype(np.uint8)
    base[..., 1] |= ((((sides >> 3) & 1) << cc.EDGE_SHIFT) | (across << cc.EDGE_KIND_SHIFT)).astype(np.uint8)
    region = cc.pack_region(rng.choice(kinds, shape), rng.choice(kinds, shape), rng.random(shape), rng.integers(0, len(cc.PATCHES), shape))
    accent = np.zeros(shape + (4,), np.uint8)
    for slot in range(cc.ACCENT_SLOTS):
        on = rng.random(shape) < 0.4
        accent[..., slot] = np.where(on, cc.accent_byte(rng.integers(1, len(cc.ACCENT_KINDS), shape), rng.integers(1, len(cc.SIZES), shape),
            rng.random(shape) < 0.5), 0)
    return cf.Window(base, accent, region, left, top)


def uniform(kind, cols=8, rows=8, patch="whole"):
    shape = (rows, cols)
    base = cc.pack_base(np.full(shape, kind), np.full(shape, kind), np.ones(shape), np.zeros(shape, int))
    region = cc.pack_region(np.full(shape, kind), np.full(shape, kind), np.ones(shape), np.full(shape, cc.PATCHES.index(patch)))
    return cf.Window(base, np.zeros(shape + (4,), np.uint8), region, 0, 0)



def unpack_file(data):
    magic, version, side, width, count = struct.unpack_from(cf.HEAD, data, 0)
    if magic != cf.MAGIC or version != cf.VERSION:
        raise ValueError("not a ground field of version %d" % cf.VERSION)
    tiles = {}
    for n in range(count):
        x, s, at_byte, length = struct.unpack_from(cf.ENTRY, data, struct.calcsize(cf.HEAD) + n * struct.calcsize(cf.ENTRY))
        layers = np.frombuffer(zlib.decompress(data[at_byte:at_byte + length]), np.uint8).reshape(width // 4, side, side, 4)
        tiles[(x, s)] = np.ascontiguousarray(layers.transpose(1, 2, 0, 3)).reshape(side, side, width)
    return tiles


class WhatAPointHolds(unittest.TestCase):
    def setUp(self):
        self.window = made_up(11, 40, 40, -12, -12)
        self.tile = cf.tile(self.window, 0, 0, NEAR)
        self.read = cf.split(self.tile)

    def test_the_grounds_take_at_most_the_whole_point(self):
        self.assertLessEqual(int(self.tile[..., cf.WEIGHTS:cf.WEIGHTS + cf.ENTRIES].astype(int).sum(-1).max()), 255)
        self.assertGreater(float(self.read["weights"].sum(-1).mean()), 0.2)

    def test_every_ground_named_is_a_drawn_kind_of_the_table(self):
        held = self.read["weights"] > 0.0
        kinds = self.read["kinds"][held]
        self.assertTrue(np.all((kinds > 0) & (kinds < len(cc.BASE_KINDS))))
        self.assertFalse(np.any(cf.GRASS[kinds]), "the land's own grass is the rest of the point, never an entry")
        self.assertTrue(np.all(self.read["kinds"][~held] == 0))

    def test_a_ground_is_named_once(self):
        keys = np.sort(self.tile[..., cf.KEYS:cf.KEYS + cf.ENTRIES].astype(int), axis=-1)
        twice = (keys[..., 1:] == keys[..., :-1]) & (keys[..., 1:] > 0)
        self.assertFalse(np.any(twice))

    def test_states_and_accents_are_the_tables(self):
        self.assertLess(int(self.read["state_a"].max()), len(cc.STATES))
        self.assertLess(int(self.read["state_b"].max()), len(cc.STATES))
        self.assertLess(int(self.read["accents"].max()), len(cc.ACCENT_KINDS))
        self.assertTrue(np.all((self.read["accents"] > 0) == (self.read["accent_shares"] > 0.0)))
        self.assertTrue(np.all(~self.read["few"] | (self.read["accents"] > 0)))

    def test_the_heaviest_ground_comes_first(self):
        w = self.tile[..., cf.WEIGHTS:cf.WEIGHTS + cf.ENTRIES].astype(int)
        self.assertTrue(np.all(w[..., :-1] + 1 >= w[..., 1:]))


class ACellWithNoGround(unittest.TestCase):
    def test_a_cell_with_no_ground_keeps_the_accents_written_in_it(self):
        base = np.zeros((8, 8, 4), np.uint8)
        accent = np.zeros((8, 8, 4), np.uint8)
        accent[3, 4, 0] = cc.accent_byte(cc.A["fallen_trees"], cc.S["few"], True)
        window = cf.Window(base, accent, base.copy(), 0, 0)
        tiles = cf.tiles_of(window)
        self.assertIn((4 // cf.TILE_CELLS, 3 // cf.TILE_CELLS), tiles)
        points = cf.split(cf.at_points(window, [4 * cf.CELL], [3 * cf.CELL], NEAR))
        held = points["accents"][0] == cc.A["fallen_trees"]
        self.assertTrue(held.any())
        self.assertGreater(float(points["accent_shares"][0][held].max()), 0.0)


class TheGrass(unittest.TestCase):
    def test_lush_natural_ground_keeps_its_tint_in_the_region_and_patch(self):
        for kind in ("tall_grass", "heath", "moss"):
            for patch in ("none", "whole"):
                window = uniform(cc.B[kind], patch=patch)
                window.base[..., 3] |= cc.VARIANT_WILD << cc.VARIANT_SHIFT
                point = cf.split(cf.at_points(window, [64.0], [64.0], NEAR))
                self.assertEqual(point["kinds"][0, 0], cc.B[kind])
                self.assertEqual(point["variants"][0, 0], cc.VARIANT_WILD)
                self.assertAlmostEqual(point["weights"][0, 0], 1.0)

    def test_lush_grass_does_not_colour_gravel_mixed_into_its_region(self):
        window = uniform(cc.B["tall_grass"], patch="none")
        window.base[..., 3] |= cc.VARIANT_WILD << cc.VARIANT_SHIFT
        window.region[..., 1] = cc.B["gravel"]
        window.region[..., 2] = 160
        point = cf.split(cf.at_points(window, [64.0], [64.0], NEAR))
        self.assertEqual(list(point["kinds"][0, :2]), [cc.B["tall_grass"], cc.B["gravel"]])
        self.assertEqual(list(point["variants"][0, :2]), [cc.VARIANT_WILD, cc.VARIANT_PLAIN])


    def setUp(self):
        self.window = made_up(11, 24, 24)
        pe, ps = np.meshgrid(np.arange(16.0, 360.0, 3.0), np.arange(16.0, 360.0, 3.0))
        self.points = cf.split(cf.at_points(self.window, pe, ps, NEAR))

    def test_the_grass_and_the_named_grounds_take_at_most_the_whole_point(self):
        named = self.points["weights"].sum(axis=-1) + self.points["grass"]
        self.assertLessEqual(float(named.max()), 1.0 + 6.0 / 255.0)

    def test_the_grass_names_only_the_grass_family(self):
        held = self.points["grass"] > 0.0
        for key in ("grass_a", "grass_b"):
            kinds = self.points[key][held]
            self.assertTrue(bool(cf.GRASS[kinds].all()), sorted(set(kinds.tolist()) - set(np.nonzero(cf.GRASS)[0].tolist())))

    def test_a_meadow_is_its_own_grass_and_a_heath_holds_none(self):
        meadow = cf.split(cf.at_points(uniform(cc.B["meadow"]), np.array([64.0]), np.array([64.0]), NEAR))
        self.assertEqual(int(meadow["grass_a"][0]), cc.B["meadow"])
        self.assertGreater(float(meadow["grass"][0]), 0.95)
        heath = cf.split(cf.at_points(uniform(cc.B["heath"]), np.array([64.0]), np.array([64.0]), NEAR))
        self.assertEqual(float(heath["grass"][0]), 0.0)

    def test_a_planted_rooms_core_holds_no_grass(self):
        field = uniform(CROPS[0])
        field.base[..., 3] &= ~np.uint8(cc.VARIANT_MASK << cc.VARIANT_SHIFT)
        points = cf.split(cf.at_points(field, np.array([64.0]), np.array([64.0]), NEAR))
        self.assertEqual(float(points["grass"][0]), 0.0)


def wood_beside(across, cols=8, rows=8):
    window = uniform(cc.B["heath"], cols, rows)
    window.base[3, 3, 0] |= np.uint8((4 & 7) << cc.EDGE_SHIFT)
    window.base[3, 4, 1] |= np.uint8(across << cc.EDGE_KIND_SHIFT)
    return window


def across_line(window, ps=48.0):
    pe = np.arange(44.0, 68.0, 0.05)
    return pe, cf.split(cf.at_points(window, pe, np.full(len(pe), ps), NEAR))


class ThePull(unittest.TestCase):
    def test_no_soft_side_no_pull(self):
        pe, ps = np.meshgrid(np.arange(4.0, 120.0, 3.0), np.arange(4.0, 120.0, 3.0))
        points = cf.split(cf.at_points(uniform(cc.B["heath"]), pe, ps, NEAR))
        self.assertEqual(float(points["pull"].max()), 0.0)

    def test_the_pull_meets_the_line_of_a_soft_side_with_the_across_kind(self):
        for name in ("open", "road", "brush"):
            _pe, points = across_line(wood_beside(cc.EDGE_KINDS.index(name)))
            most = int(np.argmax(points["pull"]))
            self.assertGreater(float(points["pull"][most]), 0.97, name)
            self.assertEqual(int(points["pull_kind"][most]), cc.EDGE_KINDS.index(name), name)

    def test_a_bank_follows_the_shore_not_the_wander(self):
        points = cf.split(cf.at_points(wood_beside(cc.EDGE_KINDS.index("water")), np.array([55.95]), np.array([48.0]), NEAR))
        self.assertGreater(float(points["pull"][0]), 0.9)
        self.assertEqual(int(points["pull_kind"][0]), cc.EDGE_KINDS.index("water"))

    def test_cells_away_from_any_soft_side_hold_no_pull(self):
        pe, ps = np.meshgrid(np.arange(4.0, 24.0, 1.0), np.arange(4.0, 24.0, 1.0))
        points = cf.split(cf.at_points(wood_beside(cc.EDGE_KINDS.index("open")), pe, ps, NEAR))
        self.assertEqual(float(points["pull"].max()), 0.0)

    def test_a_planted_point_holds_no_pull_and_every_kind_is_an_edge_kind(self):
        window = made_up(5, 24, 24, crops=0.3, soft=0.6)
        pe, ps = np.meshgrid(np.arange(16.0, 360.0, 2.5), np.arange(16.0, 360.0, 2.5))
        pe, ps = pe.ravel(), ps.ravel()
        points = cf.split(cf.at_points(window, pe, ps, NEAR))
        home = np.floor(np.stack([pe / cf.CELL + 0.5, ps / cf.CELL + 0.5], -1)).astype(np.int64)
        crop = cf.is_crop(window.read(window.base, home[:, 0], home[:, 1]))
        self.assertTrue(bool(crop.any()) and bool((points["pull"] > 0.0).any()))
        self.assertEqual(float(points["pull"][crop].max()), 0.0)
        self.assertLess(int(points["pull_kind"].max()), len(cc.EDGE_KINDS))


class WhereAPointLooks(unittest.TestCase):
    def test_a_tile_is_its_own_cells_and_two_around(self):
        window = made_up(5, 48, 48, -16, -16)
        first = cf.tile(window, 0, 0, NEAR)
        far = made_up(6, 48, 48, -16, -16)
        near = slice(16 - cf.REACH, 32 + cf.REACH)
        for name in ("base", "accent", "region"):
            getattr(far, name)[near, near] = getattr(window, name)[near, near]
        self.assertTrue(np.array_equal(first, cf.tile(far, 0, 0, NEAR)))

    def test_a_tile_does_not_follow_the_box(self):
        window = made_up(5, 48, 48, -16, -16)
        grown = window.cut(-40, -23, 90, 77)
        for tile_x, tile_s in ((0, 0), (1, 0), (-1, 1)):
            self.assertTrue(np.array_equal(cf.tile(window, tile_x, tile_s, NEAR), cf.tile(grown, tile_x, tile_s, NEAR)))

    def test_tiles_meet_on_the_points_a_map_of_them_would_hold(self):
        pe, ps = cf.tile_points(0, 0)
        qe, qs = cf.tile_points(1, -1)
        self.assertEqual(float(qe[0, 0] - pe[0, -1]), 1.0)
        self.assertEqual(float(pe[0, 0] - qs[-1, 0]), 1.0)
        self.assertEqual(float(pe[0, 0]), 0.5 - cf.CELL / 2)


class TheWholeMapsPictures(unittest.TestCase):
    def test_contiguous_pictures_give_the_cuts_bytes_and_digests_of_the_cover_files_own_rows(self):
        drawn = made_up(5, 30, 20)
        texels = np.stack([drawn.base, drawn.accent, drawn.region], axis=2).reshape(20, 30 * cc.TEXELS_PER_CELL, 4)
        plots = [{"cell": [-5, -3], "bounds": [2.0, 1.0, 9.0, 16.0]}]
        held = cf.Window.from_cover(texels, {"west": -7, "north": 4}, plots)
        plain = cf.Window(texels[:, 0::cc.TEXELS_PER_CELL], texels[:, 1::cc.TEXELS_PER_CELL], texels[:, 2::cc.TEXELS_PER_CELL], -7, -4, plots)
        self.assertEqual((held.left, held.top, held.plots), (plain.left, plain.top, plain.plots))
        for name in ("base", "accent", "region"):
            got, want = getattr(held, name), getattr(plain, name)
            self.assertTrue(got.flags.c_contiguous and not want.flags.c_contiguous, name)
            self.assertEqual((got.dtype, got.shape, got.tobytes()), (want.dtype, want.shape, want.tobytes()), name)
        for rect in ((-7, -4, 30, 20), (-3, 0, 9, 7), (-10, -6, 8, 8), (19, 12, 9, 9), (60, 60, 4, 4)):
            got, want = held.cut(*rect), plain.cut(*rect)
            self.assertEqual(digest_of(cf.digest_inputs(got)), digest_of(cf.digest_inputs(want)), rect)
            self.assertEqual((got.left, got.top, got.plots), (want.left, want.top, want.plots), rect)


class Sides(unittest.TestCase):
    def two_lands(self, sharp):
        west, east = cc.B["sand"], cc.B["gravel"]
        shape = (10, 10)
        kind = np.full(shape, west)
        kind[:, 5:] = east
        base = cc.pack_base(kind, kind, np.ones(shape), np.zeros(shape, int))
        if sharp:
            base[:, 4, 3] |= cc.SHARP_EAST
        region = cc.pack_region(kind, kind, np.ones(shape), np.full(shape, cc.PATCHES.index("plain")))
        window = cf.Window(base, np.zeros(shape + (4,), np.uint8), region, 0, 0)
        pe, ps = np.meshgrid(np.arange(40.0, 104.0, 0.5), np.arange(40.0, 104.0, 0.5))
        read = cf.split(cf.at_points(window, pe, ps, NEAR))
        of = lambda k: np.where(read["kinds"] == k, read["weights"], 0.0).sum(-1)
        return of(west), of(east)

    def test_no_share_crosses_a_sharp_side(self):
        west, east = self.two_lands(True)
        self.assertFalse(np.any((west > 0.0) & (east > 0.0)))
        self.assertTrue(np.any(west > 0.9) and np.any(east > 0.9))

    def test_a_soft_side_blends(self):
        west, east = self.two_lands(False)
        self.assertTrue(np.any((west > 0.1) & (east > 0.1)))


class Fields(unittest.TestCase):
    def test_split_crop_bounds_follow_disjoint_core_sides_and_box_origin(self):
        cell = (682, 420)
        records = {"crop": {"base": [("crop_grain", 1.0)]}, "west": {"base": [("grass", 1.0)]},
                   "north": {"base": [("grass", 1.0)]}}
        rooms = {"crop": {"core": [5461, 5463, 3365, 3367]},
                 "west": {"core": [5457, 5459, 3365, 3367]},
                 "north": {"core": [5461, 5463, 3361, 3363]}}
        placed = [(rid, cell, 0) for rid in records]
        plots = cs.split_crop_plots({cell: "crop"}, rooms, records, placed, {"west": -360, "north": 181})
        self.assertEqual(plots, [{"cell": [322, 239], "bounds": [8.0, 8.0, 16.0, 16.0]}])

    def test_touching_core_endpoints_define_a_split_without_shrinking_the_other_axis(self):
        cell = (519, 266)
        records = {"crop": {"base": [("crop_grain", 1.0)]}, "grass": {"base": [("grass", 1.0)]}}
        rooms = {"crop": {"core": [4150, 4156, 2126, 2136]}, "grass": {"core": [4156, 4160, 2128, 2136]}}
        placed = [(rid, cell, 0) for rid in records]
        plots = cs.split_crop_plots({cell: "crop"}, rooms, records, placed, {"west": 0, "north": 0})
        self.assertEqual(plots, [{"cell": [519, 266], "bounds": [0.0, 0.0, 8.0, 16.0]}])

    def test_overlapping_cores_do_not_write_a_full_cell_plot(self):
        cell = (5, 6)
        records = {"crop": {"base": [("crop_grain", 1.0)]}, "grass": {"base": [("grass", 1.0)]}}
        rooms = {"crop": {"core": [40, 44, 48, 52]}, "grass": {"core": [42, 46, 50, 54]}}
        placed = [(rid, cell, 0) for rid in records]
        self.assertEqual(cs.split_crop_plots({cell: "crop"}, rooms, records, placed, {"west": 0, "north": 0}), [])

    def test_a_split_crop_cell_keeps_rows_only_inside_its_midpoint_bounds(self):
        crop = cc.B["crop_grain"]
        grass = cc.B["grass"]
        window = uniform(crop, 8, 8)
        window.region[...] = cc.pack_region(grass, grass, 1.0, 0)
        window.plots[(4, 4)] = (8.0, 0.0, 16.0, 16.0)
        pe = np.array([60.0, 64.0, 68.0])
        ps = np.full(pe.shape, 64.0)
        read = cf.split(cf.at_points(window, pe, ps, NEAR))
        crop_weight = np.where(read["kinds"] == crop, read["weights"], 0.0).sum(axis=1)
        self.assertEqual(float(crop_weight[0]), 0.0)
        self.assertGreater(float(crop_weight[2]), 0.95)
        self.assertGreater(float(read["grass"][0]), 0.95)

    def test_plot_bounds_survive_only_their_own_cut(self):
        window = uniform(cc.B["crop_grain"], 16, 16)
        window.plots[(5, 6)] = (8.0, 0.0, 16.0, 16.0)
        inside = window.cut(4, 5, 4, 4)
        outside = window.cut(8, 8, 4, 4)
        self.assertEqual(inside.plots, {(5, 6): (8.0, 0.0, 16.0, 16.0)})
        self.assertEqual(outside.plots, {})

    def test_a_planted_rooms_core_is_all_its_crop(self):
        window = made_up(21, 12, 12, crops=0.0)
        crop = cc.B["crop_grain"]
        window.base[5, 6] = cc.pack_base(crop, crop, 1.0, 0)
        core = (0.5 - cc.FIELD_MARGIN - cc.FIELD_EDGE_BAND) * cf.CELL
        along = np.arange(-core + 0.01, core, 0.25)
        pe, ps = np.meshgrid(6 * cf.CELL + along, 5 * cf.CELL + along)
        points = cf.at_points(window, pe, ps, NEAR)
        read = cf.split(points)
        self.assertTrue(np.all(read["kinds"][:, 0] == crop))
        self.assertTrue(np.all(points[:, cf.WEIGHTS] == 255))
        self.assertTrue(np.all(points[:, cf.WEIGHTS + 1:cf.WEIGHTS + cf.ENTRIES] == 0))

    def test_a_field_keeps_a_straight_edge(self):
        window = uniform(cc.B["sand"])
        crop = cc.B["orchard"]
        window.base[4, 4] = cc.pack_base(crop, crop, 1.0, 0)
        ps = np.arange(4 * cf.CELL - 7.5, 4 * cf.CELL + 8.0, 0.5)
        for pe in (4 * cf.CELL - 8.5, 4 * cf.CELL + 8.5):
            read = cf.split(cf.at_points(window, np.full(ps.shape, pe), ps, NEAR))
            self.assertFalse(np.any((read["kinds"] == crop) & (read["weights"] > 0.0)), "a field past its room's line")


class SoftEdges(unittest.TestCase):
    def test_the_open_grounds_grass_comes_in_only_at_a_soft_side(self):
        window = uniform(cc.B["forest_floor"] if "forest_floor" in cc.B else NATURAL[0])
        pe, ps = np.meshgrid(np.arange(32.0, 96.0, 1.0), np.arange(32.0, 96.0, 1.0))
        closed = cf.split(cf.at_points(window, pe, ps, NEAR))
        self.assertEqual(float(closed["open"].max()), 0.0)
        window.base[:, 3, 0] |= 4 << cc.EDGE_SHIFT
        window.region[:, 4:] = cc.pack_region(cc.B["grass"], cc.B["grass"], 1.0, 0)
        window.base[:, 4:] = cc.pack_base(cc.B["grass"], cc.B["grass"], 1.0, 0)
        soft = cf.split(cf.at_points(window, pe, ps, NEAR))
        self.assertGreater(float(soft["open"].max()), 0.5)


class InBlocks(unittest.TestCase):
    def test_blocks_give_the_bytes_of_the_whole_tile(self):
        window = cf.tile_window(made_up(31, 24, 24, -4, -4), 0, 0)
        pe, ps = cf.tile_points(0, 0)
        for fade, other in ((NEAR, 1000), (land_table.FAR_FADE, 4099)):
            whole = cf.block_at(window, pe.ravel(), ps.ravel(), fade)
            for size in (cf.BLOCK, other):
                with self.subTest(fade=fade, block=size), mock.patch.object(cf, "BLOCK", size):
                    self.assertEqual(cf.at_points(window, pe, ps, fade).tobytes(), whole.tobytes())


class PointsWithoutCover(unittest.TestCase):
    def one_cell(self, x, s, layer="base", cols=14, rows=12, left=-5, top=-7):
        full = made_up(8, cols, rows, left, top, crops=0.0, sharp=0.0, soft=1.0)
        window = cf.Window(np.zeros_like(full.base), np.zeros_like(full.accent), np.zeros_like(full.region), left, top)
        kept = {"base": ("base", "region"), "crop": ("base", "region"), "region": ("region",), "accent": ("accent",)}[layer]
        for name in kept:
            getattr(window, name)[s - top, x - left] = getattr(full, name)[s - top, x - left]
        if layer == "crop":
            window.base[s - top, x - left, :2] = CROPS[0]
            window.base[s - top, x - left, 3] = 0
        self.assertTrue(any(getattr(window, name).any() for name in kept))
        return window

    def points(self, x0, x1, s0, s1):
        along = np.concatenate([(np.arange(7) + 0.5) / 7, [0.0, np.nextafter(1.0, 0.0)]]) - 0.5
        east = (np.arange(x0, x1)[:, None] + along).ravel() * cf.CELL
        south = (np.arange(s0, s1)[:, None] + along).ravel() * cf.CELL
        east = np.concatenate([east, np.nextafter(east[7::9], -np.inf)])
        return tuple(at.ravel() for at in np.meshgrid(east, south))

    def same(self, window, pe, ps):
        for fade in (NEAR, land_table.FAR_FADE):
            got, want = cf.at_points(window, pe, ps, fade), cf.block_at(window, pe, ps, fade)
            self.assertEqual((got.dtype, got.shape, got.tobytes()), (want.dtype, want.shape, want.tobytes()))
            self.assertTrue(got.flags.writeable and got.flags.c_contiguous and got.flags.owndata)
        return want

    def test_points_round_one_covered_cell_are_the_plain_sums_out_to_reach_and_past_it(self):
        for x, s in ((0, 0), (2, -3), (4, 1)):
            for layer in ("base", "crop", "region", "accent"):
                with self.subTest(x=x, s=s, layer=layer):
                    window = self.one_cell(x, s, layer)
                    pe, ps = self.points(x - 4, x + 5, s - 4, s + 5)
                    held = self.same(window, pe, ps).any(-1)
                    away = np.maximum(np.abs(np.floor(pe / cf.CELL + 0.5) - x), np.abs(np.floor(ps / cf.CELL + 0.5) - s))
                    self.assertTrue(held.any())
                    self.assertFalse(held[away > cf.REACH].any())
                    self.assertTrue(np.array_equal(cf.beside_cover(window, pe, ps), away <= cf.REACH))

    def test_a_point_that_takes_cover_from_a_cell_at_reach_exactly_keeps_it(self):
        rim = np.arange(-100000, 100000) * cf.CELL + cf.CELL / 2 - 0.5
        farthest = rim[np.argmax(cf.wander(rim, np.full(len(rim), 3.0))[0])]
        cell = int(np.floor(farthest / cf.CELL + 0.5))
        window = self.one_cell(cell + cf.REACH, 0, left=cell - 3, top=-4)
        self.assertTrue(self.same(window, np.array([farthest]), np.array([3.0])).any())

    def test_points_in_and_past_a_windows_corner_are_the_plain_sums(self):
        for x, s in ((-5, -7), (8, -7), (-5, 4), (8, 4)):
            with self.subTest(x=x, s=s):
                self.same(self.one_cell(x, s), *self.points(x - 4, x + 5, s - 4, s + 5))
        full = made_up(9, 6, 5, 3, -2)
        self.same(full, *self.points(-2, 13, -7, 8))

    def test_points_with_no_cover_at_all_are_zeros_and_ask_for_no_sum(self):
        bare = np.zeros((9, 9, 4), np.uint8)
        window = cf.Window(bare, bare, bare, -4, -4)
        pe, ps = self.points(-7, 8, -7, 8)
        self.assertFalse(self.same(window, pe, ps).any())
        with mock.patch.object(cf, "block_at", side_effect=AssertionError("a sum over no cover")):
            self.assertFalse(cf.at_points(window, pe, ps, NEAR).any())

    def test_the_sum_reads_no_cell_farther_than_reach(self):
        self.assertLess(sum(amp for amp, _, _ in cc.COVER_WARP), cf.CELL)
        window = made_up(10, 24, 24, -12, -12)
        rng = np.random.default_rng(3)
        pe, ps = rng.uniform(-400.0, 400.0, (2, 20000))
        home = np.floor(np.stack([pe, ps]) / cf.CELL + 0.5)
        far, read = [], window.read

        def noted(texels, x, s):
            far.append(int(max(np.abs(x - home[0]).max(), np.abs(s - home[1]).max())))
            return read(texels, x, s)
        window.read = noted
        cf.natural(window, pe, ps, cf.rooms_at(pe, ps), NEAR)
        self.assertEqual(max(far), cf.REACH)


class ManyPointsAtOnce(unittest.TestCase):
    def test_crop_and_wild_points_of_one_block_are_what_each_is_alone(self):
        window = cf.tile_window(made_up(17, 24, 24, -4, -4, crops=0.5), 0, 0)
        pe, ps = (at.ravel()[::97] for at in cf.tile_points(0, 0))
        home = np.floor(np.stack([pe, ps], -1) / cf.CELL + 0.5).astype(np.int64)
        crop = cf.is_crop(window.read(window.base, home[:, 0], home[:, 1]))
        self.assertTrue(crop.any() and not crop.all())
        alone = np.concatenate([cf.block_at(window, pe[n:n + 1], ps[n:n + 1], NEAR) for n in range(len(pe))])
        self.assertTrue(np.array_equal(cf.block_at(window, pe, ps, NEAR), alone))

    def test_cracked_earth_elsewhere_in_the_window_changes_no_point(self):
        plain = uniform(NATURAL[0], 16, 16)
        cracked = uniform(NATURAL[0], 16, 16)
        cracked.base[15, 15, 3] |= cc.VARIANT_CRACKED << cc.VARIANT_SHIFT
        along = (np.arange(64) + 0.5) / 64 * 4 * cf.CELL + 4 * cf.CELL
        pe, ps = (at.ravel() for at in np.meshgrid(along, along))
        self.assertTrue(np.array_equal(cf.block_at(plain, pe, ps, NEAR), cf.block_at(cracked, pe, ps, NEAR)))


class TheFile(unittest.TestCase):
    def test_what_is_written_is_what_is_read_and_bare_tiles_take_no_room(self):
        window = made_up(9, 40, 40, -4, -4)
        tiles = {(0, 0): cf.tile(window, 0, 0, NEAR), (1, 0): cf.tile(window, 1, 0, NEAR), (-3, 7): np.zeros((cf.TILE, cf.TILE, cf.BYTES), np.uint8)}
        read = unpack_file(cf.pack_file(tiles))
        self.assertEqual(sorted(read), [(0, 0), (1, 0)])
        for at in read:
            self.assertTrue(np.array_equal(read[at], tiles[at]))

    def test_the_bytes_do_not_follow_the_order_tiles_were_made_in(self):
        window = made_up(9, 40, 40, -4, -4)
        a, b = cf.tile(window, 0, 0, NEAR), cf.tile(window, 1, 0, NEAR)
        self.assertEqual(cf.pack_file({(0, 0): a, (1, 0): b}), cf.pack_file({(1, 0): b, (0, 0): a}))


if __name__ == "__main__":
    unittest.main()


class TilesInTheStore(unittest.TestCase):
    def setUp(self):
        import tempfile
        from bake.shared import store as store_mod
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.window = made_up(31, 70, 54, -23, -9)
        self.lines = []
        self.real_tile = cf.tile
        cf.tile = self.cheap_tile

    def cheap_tile(self, window, tile_x, tile_s, fade):
        cut = cf.tile_window(window, tile_x, tile_s)
        points = np.zeros((cf.TILE, cf.TILE, cf.BYTES), np.uint8)
        points[...] = (int(cut.base.sum()) + 3 * int(cut.accent.sum()) + 7 * int(cut.region.sum())) % 251
        return points

    def tearDown(self):
        cf.tile = self.real_tile
        self.store.close()
        self.tmp.cleanup()

    def build(self, window, code="k"):
        from tests.step_codes import codes
        with codes({"cover_field": code}):
            return cf.build(window, "cover_field.t", 1, self.lines.append, self.store)

    def solved(self, window, code="k"):
        made = []
        real = cf.solve
        cf.solve = lambda w, todo, workers, done=None: made.extend(todo) or real(w, todo, workers, done)
        try:
            return self.build(window, code), made
        finally:
            cf.solve = real

    def test_the_stored_build_is_the_plain_build(self):
        self.assertEqual(self.build(self.window), cf.build(self.window))
        self.assertEqual(self.solved(self.window), (cf.build(self.window), []))

    def test_the_file_holds_every_point_of_the_tiles_made_whole(self):
        cf.tile = self.real_tile
        window = made_up(32, 6, 5, 13, -19)
        tiles = unpack_file(cf.build(window))
        self.assertGreater(len(cf.tiles_of(window)), 1)
        for at in cf.tiles_of(window):
            whole = cf.tile(window, at[0], at[1], NEAR)
            self.assertTrue(np.array_equal(tiles[at], whole) if np.any(whole) else at not in tiles)

    def test_one_cell_changed_solves_only_the_tiles_that_read_it(self):
        self.build(self.window)
        for cell in ((5, 5), (0, 16), (30, 31)):
            changed = cf.Window(self.window.base.copy(), self.window.accent.copy(), self.window.region.copy(), self.window.left, self.window.top)
            row, col = cell[1] - self.window.top, cell[0] - self.window.left
            changed.base[row, col, 0] = cc.B["sand"] if changed.base[row, col, 0] & cc.KIND_MASK != cc.B["sand"] else cc.B["grass"]
            data, made = self.solved(changed)
            reach = {((cell[0] + dx) // cf.TILE_CELLS, (cell[1] + ds) // cf.TILE_CELLS) for dx in (-cf.REACH, cf.REACH) for ds in (-cf.REACH, cf.REACH)}
            self.assertEqual(set(made), reach)
            self.assertEqual(data, cf.build(changed))
            self.build(self.window)

    def test_one_plot_changed_solves_only_the_tiles_that_read_it(self):
        row, col = 5 - self.window.top, 5 - self.window.left
        self.window.base[row, col] = cc.pack_base(cc.B["crop_grain"], cc.B["crop_grain"], 1.0, 0)
        self.window.region[row, col] = cc.pack_region(cc.B["grass"], cc.B["grass"], 1.0, 0)
        self.build(self.window)
        changed = cf.Window(self.window.base.copy(), self.window.accent.copy(), self.window.region.copy(),
                            self.window.left, self.window.top, [{"cell": [5, 5], "bounds": [8.0, 0.0, 16.0, 16.0]}])
        _data, made = self.solved(changed)
        self.assertEqual(set(made), {(0, 0)})

    def test_the_map_moved_whole_solves_nothing_where_tiles_keep_their_cells(self):
        first = self.build(self.window)
        wider = self.window.cut(self.window.left - 40, self.window.top - 40, 150, 134)
        self.assertEqual(self.solved(wider), (first, []))

    def test_other_code_solves_every_tile(self):
        self.build(self.window)
        data, made = self.solved(self.window, "other")
        self.assertEqual(set(made), set(cf.tiles_of(self.window)))
        self.assertEqual(data, cf.build(self.window))

    def test_a_tile_no_cell_reaches_any_more_leaves_the_file(self):
        self.build(self.window)
        less = self.window.cut(self.window.left, self.window.top, 20, 20)
        self.assertEqual(self.build(less), cf.build(less))
        self.assertEqual(set(unpack_file(self.build(less))), set(unpack_file(cf.build(less))))
