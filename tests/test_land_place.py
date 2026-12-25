# tier: fast
import json
import os
import sys
import tempfile
import unittest
import zlib
from types import MappingProxyType, SimpleNamespace
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land_place_fixture import PAIR, TILES, Land, blank_at, blank_mask, composed, made_up_file, mini, no_home, other_ground, painted, points_at, summaries_of, weaker_far, write_made_up_file  # noqa: E402

from bake.far import far_geometry, far_rasters, land_drawn, land_place, land_place_check  # noqa: E402
from bake.far import land_place_file as lpf  # noqa: E402
from bake.paint import paint_tiles, secret_walks, surface_paint  # noqa: E402
from bake.shared.store import Store  # noqa: E402

WEST_TILE, EAST_TILE = (0, 0), (1, 0)
BOX = {"west": -4, "north": 4, "east": 35, "south": -35}
ALL_CELLS = {(cx, cy) for cx in range(-40, 80) for cy in range(-40, 80)}


def by_layer(doc, key, picture):
    shares = picture[:lpf.SHARE_LAYERS].transpose(0, 3, 1, 2).reshape(-1, lpf.SIDE, lpf.SIDE)
    return dict(zip(doc.tiles[key].grounds, shares, strict=False))


def whole_near(layers):
    return lpf.near_crop(layers, (0, 0), (lpf.WHOLE, lpf.WHOLE))


class Shares(unittest.TestCase):
    def test_a_texel_sums_to_what_is_covered(self):
        shares = np.random.default_rng(1).integers(0, 40, (6, 8, 8), np.uint8)
        shares[:, 0, 0] = 0
        shares[:4, 0, 1] = 0
        out = land_place.share_layers([1, 2, 3, 4, 5, 6], shares, [1, 2, 3, 4], np.ones((4, 8, 8), bool), 1)
        total = shares.sum(0)
        total[0, 1] = 0
        self.assertTrue(np.array_equal(out.sum((0, 3), dtype=np.int64), total))

    def test_a_layer_left_out_gives_its_share_to_those_beside_it_in_proportion(self):
        out = land_place.share_layers([1, 2, 3], np.array([100, 50, 90], np.uint8).reshape(3, 1, 1), [1, 2], np.ones((2, 1, 1), bool), 1)
        self.assertEqual(out[0, 0, 0].tolist(), [160, 80, 0, 0])

    def test_the_tiles_own_shares_sum_to_what_the_painter_covered(self):
        land = Land()
        doc, pictures = composed(land)
        for key in TILES:
            held = pictures[key][:lpf.SHARE_LAYERS].astype(np.int64).sum((0, 3))
            self.assertTrue(np.array_equal(held, land.tile(key).shares.sum(0, dtype=np.int64)))


class Palette(unittest.TestCase):
    def test_a_material_strong_at_the_line_is_held_on_both_sides(self):
        def strong_at_the_line(weight, _land):
            weight[15] = 0.0
            weight[15, :, 2 * (land_place.TILE_POINTS + 2) + 8 - 16:2 * (land_place.TILE_POINTS + 2) + 8] = 60.0
        land = Land(change=strong_at_the_line)
        held = land_place.palettes({key: land_place.summary(key, land.tile(key)) for key in TILES})
        for key in TILES:
            self.assertIn(30, held[key])
            self.assertEqual(held[key], sorted(set(held[key])))
            self.assertLessEqual(len(held[key]), lpf.PALETTE)

    def test_a_field_alone_on_its_ground_is_held_before_traces_at_the_lines(self):
        side = lpf.SIDE
        ids = list(range(20))
        shares = np.zeros((len(ids), side, side), np.uint8)
        shares[0] = 255
        shares[1:19, :, lpf.APRON:lpf.APRON + 8] = 13
        shares[0, :, lpf.APRON:lpf.APRON + 8] = 21
        shares[:, 100:132, 100:132] = 0
        shares[19, 100:132, 100:132] = 255
        lines = land_place.line_shares((0, 0), [(ids, shares)], side)
        held = land_place.palettes({(0, 0): (land_place.weights_of(ids, shares), lines)})
        self.assertIn(19, held[0, 0])
        self.assertEqual(len(held[0, 0]), lpf.PALETTE)

    def test_a_tile_without_any_spot_kind_holds_none(self):
        side = lpf.POINTS
        empty = np.zeros((0, side, side), np.uint8)
        lines = land_place.line_shares((0, 0), [([], empty)], side)
        self.assertEqual(land_place.palettes({(0, 0): (land_place.weights_of([], empty), lines)}), {(0, 0): []})

    def test_what_a_neighbour_would_lose_at_the_line_counts(self):
        many = {layer: 10.0 for layer in range(lpf.PALETTE)}
        alone = land_place.palettes({(0, 0): (many, {})})
        beside = land_place.palettes({(0, 0): (many, {}), (1, 0): ({20: 500.0}, {((1, 0), (0, 0)): {20: 50.0}})})
        self.assertNotIn(20, alone[0, 0])
        self.assertIn(20, beside[0, 0])

    def test_a_material_only_one_side_holds_is_shown_on_neither_side_of_their_line(self):
        held = {(0, 0): list(range(1, 13)), (1, 0): list(range(12))}
        shown = land_place.shown_layers((1, 0), held)[0]
        self.assertFalse(shown[:, :2 * lpf.APRON].any())
        self.assertTrue(shown[:, 2 * lpf.APRON:].all())

    def test_spot_kinds_are_held_by_the_same_rule(self):
        held = land_place.palettes({key: land_place.summary(key, Land().tile(key), (), land_place.SPOTS) for key in TILES})
        for key in TILES:
            self.assertLessEqual(len(held[key]), lpf.PALETTE)
            self.assertEqual(held[key], sorted(set(held[key])))


class Spots(unittest.TestCase):
    LOOK = MappingProxyType({1: (0, (1.0, 0.0, 0.0)), 2: (0, (0.0, 0.0, 1.0)), 3: (2, (0.0, 0.0, 0.9)), 4: (1, (0.5, 0.5, 0.5))})

    def test_a_left_out_kind_goes_to_the_nearest_held_one(self):
        spots = {kind: np.full((2, 2), 40, np.uint8) for kind in self.LOOK}
        told = np.full((2, 2, 4), 7, np.uint8)
        out = land_place.spot_layer(spots, [1, 3, 4], np.ones((3, 2, 2), bool), told, self.LOOK.get)
        flat = out.reshape(2, 2, 16)
        self.assertEqual(flat[0, 0, :3].tolist(), [80, 40, 40])
        self.assertEqual(flat[0, 0, 12:].tolist(), [7, 7, 7, 7])
        self.assertEqual(int(flat[..., :12].sum(-1)[0, 0]), 160)

    def test_a_kind_the_neighbour_does_not_hold_is_shown_as_the_nearest_shown_one(self):
        spots = {1: np.full((1, 1), 50, np.uint8), 3: np.full((1, 1), 30, np.uint8)}
        shown = np.array([False, True]).reshape(2, 1, 1)
        out = land_place.spot_layer(spots, [1, 3], shown, np.zeros((1, 1, 4), np.uint8), self.LOOK.get).reshape(16)
        self.assertEqual(out[:2].tolist(), [0, 80])

    def test_the_sum_of_the_spot_shares_of_a_tile_stays(self):
        land = Land()
        _doc, pictures = composed(land)
        for key in TILES:
            held = sum(int(part[..., :].astype(np.int64).sum()) for part in lpf.quadrants(pictures[key][lpf.SPOTS])[:3])
            drawn = land.tile(key)
            self.assertEqual(held, sum(int(share.astype(np.int64).sum()) for share in drawn.spots.values()))


class Edges(unittest.TestCase):
    def test_two_tiles_agree_in_the_apron_within_one_step(self):
        line = land_place.TILE_POINTS
        changed = (line - 20, 30, 40, 24)
        minis = [mini("space:a", changed, Land(change=other_ground(changed, 14, 150.0)))]
        window = (line - 9, 50)
        rank = np.ones((12, 18), np.uint8)
        pairs = [(PAIR, window, np.random.default_rng(8).integers(0, 256, (12, 18, 8), np.uint8), rank)]
        figures, faults = {}, {}
        for laid in ((), ("space:a", PAIR)):
            for codec in (1, 2):
                doc, pictures = composed(Land(), minis, pairs, laid=laid, codec=codec)
                for here, there, side in ((0, 0), (1, 0), "east"), ((0, 1), (1, 1), "east"), ((0, 0), (0, 1), "south"), ((1, 0), (1, 1), "south"):
                    one, two = doc.tiles[here], doc.tiles[there]
                    first = land_place_check.line_of(one.grounds, one.spots, pictures[here], side)
                    second = land_place_check.line_of(two.grounds, two.spots, pictures[there], land_place_check.OPPOSITE[side])
                    faults[here, side, laid, codec] = land_place_check.line_parts(first, second, codec == 2)
                    for name, a, b in zip(land_place_check.TONES, first[3], second[3], strict=True):
                        figures.setdefault((codec, name), []).append(land_place_check.tone_figures(a, b))
        for (codec, name), rows in sorted(figures.items()):
            print("EDGE FIGURES codec %d %s: mean %.3f (by the worst channel %.3f), within 4 %.5f, most %d" % (codec, name, max(r["mean"] for r in rows),
                max(r["worst mean"] for r in rows), min(r["within"] for r in rows), max(r["most"] for r in rows)))
        self.assertEqual({at: found for at, found in faults.items() if found}, {})
        for (codec, _name), rows in figures.items():
            if codec == 1:
                self.assertTrue(all(row["most"] <= 1 for row in rows))

    def test_a_tile_that_differs_at_the_line_is_told(self):
        doc, pictures = composed(Land())
        moved = pictures[EAST_TILE].copy()
        moved[lpf.FACTS, 100, 2] ^= 64
        one, two = doc.tiles[WEST_TILE], doc.tiles[EAST_TILE]
        found = land_place_check.line_parts(land_place_check.line_of(one.grounds, one.spots, pictures[WEST_TILE], "east"),
                                            land_place_check.line_of(two.grounds, two.spots, moved, "west"))
        self.assertEqual(found, {"facts": 1})

    def test_a_seam_past_the_limits_of_the_packed_pictures_is_told(self):
        doc, pictures = composed(Land())
        one, two = doc.tiles[WEST_TILE], doc.tiles[EAST_TILE]
        sheer = np.ones((lpf.SIDE, lpf.SIDE), np.uint8)
        first = land_place_check.line_of(one.grounds, one.spots, pictures[WEST_TILE], "east", sheer)
        whole, near = slice(None), slice(lpf.NEAR, lpf.NEAR + lpf.SQUARES)
        for layer, name, rows, step, told in ((lpf.FAR, "far", slice(20, 22), 90, False), (lpf.FAR, "far", slice(20, 100), 90, True), (lpf.FAR, "far", whole, 5, True),
                                              (near, "near", whole, 5, True), (lpf.CLIFF, "cliff", slice(20, 21), 90, True), (0, "materials", slice(20, 24), 90, False),
                                              (0, "materials", slice(20, 40), 90, True), (0, "materials", whole, 12, True)):
            with self.subTest(name=name, rows=rows, step=step):
                moved = pictures[EAST_TILE].copy()
                there = moved[layer][..., rows, :, :3].astype(int)
                moved[layer][..., rows, :, :3] = np.where(there < 128, there + step, there - step)
                found = land_place_check.line_parts(first, land_place_check.line_of(two.grounds, two.spots, moved, "west", sheer), True)
                self.assertEqual(name in found, told, found)

    def test_the_squares_are_cut_from_the_one_whole_near_picture(self):
        land = Land()
        _doc, pictures = composed(land)
        drawn = land.tile(WEST_TILE)
        self.assertTrue(np.array_equal(whole_near(pictures[WEST_TILE])[4:524, 4:524], drawn.near[4:524, 4:524]))


class Ways(unittest.TestCase):
    def test_the_way_points_are_the_bakes_own(self):
        points = painted()
        doc, pictures = composed(Land(), points=points)
        for key in TILES:
            paint, ways = points_at(points, key)
            way_a, way_b = lpf.quadrants(pictures[key][lpf.WAYS])[:2]
            blank = blank_at(key)
            self.assertTrue(np.array_equal(way_b[~blank], ways[~blank]) and np.array_equal(way_a[~blank][..., 1:], paint[~blank][..., 1:]))
            self.assertFalse(way_a[blank].any() or way_b[blank].any())
        self.assertTrue(any(blank_at(key).any() for key in TILES))

    def test_way_a_red_is_the_width_of_a_marked_way_and_the_paints_own_for_the_rest(self):
        land = Land()
        points = painted()
        _doc, pictures = composed(land, points=points)
        key = WEST_TILE
        paint, _ways = points_at(points, key)
        way_a = lpf.quadrants(pictures[key][lpf.WAYS])[0]
        marked = (paint[..., 2] >= land_place.MARKED) & ~blank_at(key)
        self.assertTrue(marked.any() and (~marked).any())
        stony = land.tile(key).stony.astype(np.float64)
        self.assertTrue(np.array_equal(way_a[marked][:, 0], land_place.byte(127.5 * (1.0 + 0.2 * stony / 255.0))[marked]))
        self.assertTrue(((way_a[marked][:, 0] >= 128) & (way_a[marked][:, 0] <= 153)).all())
        loose = ~marked & ~blank_at(key)
        self.assertTrue(np.array_equal(way_a[loose][:, 0], land_place.byte(paint[loose][:, 0] / 255.0 * 127.5)))

    def home(self, roads, offsets=(128, 128, 128, 128), owned=False):
        shape = (3, 3)
        held = np.zeros((*shape, 4), np.uint8)
        held[1, 1] = roads
        return land_place.home_paths(held, np.broadcast_to(np.array(offsets, np.uint8), (*shape, 4)), np.full(shape, owned), 2, -2, (0, 0))

    def quadrants(self, home, blank=None):
        paint, ways = np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8), np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8)
        paint[..., 1], ways[..., :2] = 255, 255
        blank = np.zeros((lpf.POINTS, lpf.POINTS), bool) if blank is None else blank
        return land_place.way_quadrants(paint, ways, np.zeros((lpf.POINTS, lpf.POINTS), np.uint8), home, blank)

    def test_a_path_outside_owned_land_is_drawn(self):
        way_a, way_b, taken = self.quadrants(self.home((32, 0, 32, 0)))
        rows, columns = np.nonzero(taken)
        east, south = 2 * columns - 3, 2 * rows - 3
        self.assertTrue(((abs(east - 48) < 8) & (abs(south - 48) < 8)).all())
        on_line = taken & (np.abs(2 * np.arange(lpf.POINTS) - 3 - 48) < 2)[:, None]
        self.assertEqual(on_line.sum(), 16)
        self.assertTrue((way_a[on_line, 1] < 80).all())
        self.assertTrue((way_b[on_line, 2] == 32).all() and (way_b[on_line, 3] == 255).all())
        reached = south + (way_b[rows, columns, 1].astype(int) - 128) / 16
        self.assertTrue((abs(reached - 48) < 0.1).all())

    def test_a_path_in_a_water_rooms_cell_is_left_blank(self):
        home = self.home((32, 0, 32, 0))
        blank = np.zeros((lpf.POINTS, lpf.POINTS), bool)
        blank[:, :] = True
        way_a, way_b, taken = self.quadrants(home, blank)
        self.assertFalse(taken.any() or way_a.any() or way_b.any())

    def test_an_arm_ends_at_its_own_offset(self):
        _way_a, way_b, taken = self.quadrants(self.home((0, 0, 32, 0), (128, 128, 160, 128)))
        row, column = (50 + 3 + 0) // 2, (48 + 7 + 3) // 2
        self.assertTrue(taken[row, column])
        self.assertAlmostEqual(2 * row - 3 + (int(way_b[row, column, 1]) - 128) / 16, 50, delta=0.2)

    def test_owned_land_has_no_home_path(self):
        self.assertFalse(self.quadrants(self.home((32, 0, 32, 0), owned=True))[2].any())

    def test_the_steps_are_the_paints(self):
        self.assertEqual((land_place.PATH_FAR, land_place.OFFSET_STEP), (surface_paint.PATH_RANGE, surface_paint.WAY_SCALE))

    def test_rooms_of_the_kinds_four_to_six_are_the_water_cells(self):
        grounds = np.zeros((1, 8, 4), np.uint8)
        grounds[0, :, 3] = [0, 28 * 1, 28 * 4, 28 * 5, 28 * 6, 28 * 7, 28 * 8, 28 * 3]
        self.assertEqual(land_place.watery_cells(grounds)[0].tolist(), [False, False, False, True, True, True, False, False])


class Rooms(unittest.TestCase):
    def owner_cells(self, key, owner):
        cx, cy = lpf.field_cells(*key)
        said = owner.astype(np.int64) - 1
        return cx[None, :] + said % 3 - 1, cy[:, None] + said // 3 - 1

    def test_all_lit_is_the_base_and_none_lit_is_the_drawing_without_rooms(self):
        land = Land()
        doc, plain = composed(land)
        _doc, lit = composed(land, lit=ALL_CELLS)
        _doc, dark = composed(land, lit=set())
        for key in TILES:
            drawn = land.tile(key)
            self.assertTrue(np.array_equal(lit[key], plain[key]))
            owner = drawn.owner > 0
            self.assertTrue(np.array_equal(dark[key][lpf.FAR][owner][:, :3], drawn.far_bare[owner]))
            self.assertTrue((np.abs(dark[key][lpf.FAR][~owner][:, :3].astype(int) - drawn.far_bare[~owner]) <= 2).all())
            half = owner.repeat(2, 0).repeat(2, 1)
            seen = whole_near(dark[key])[4:524, 4:524]
            wanted = np.where(half[..., None], drawn.near_bare, drawn.near)[4:524, 4:524]
            self.assertTrue((np.abs(seen.astype(int) - wanted) <= 2).all())
            self.assertTrue(np.array_equal(seen[half[4:524, 4:524]], drawn.near_bare[4:524, 4:524][half[4:524, 4:524]]))

    def test_in_between_each_texel_follows_its_owner_cell(self):
        land = Land()
        lit = {cell for cell in ALL_CELLS if cell[0] % 3 == 0}
        _doc, pictures = composed(land, lit=lit)
        for key in TILES:
            drawn = land.tile(key)
            ox, oy = self.owner_cells(key, drawn.owner)
            dark = (drawn.owner > 0) & (ox % 3 != 0)
            self.assertTrue(dark.any() and (drawn.owner > 0)[~dark].any())
            self.assertTrue(np.array_equal(pictures[key][lpf.FAR][dark][:, :3], drawn.far_bare[dark]))
            self.assertTrue(np.array_equal(pictures[key][lpf.FAR][~dark][:, :3], drawn.far[~dark]))

    def test_a_cell_that_differs_by_two_or_less_is_not_written(self):
        land = Land()
        drawn = land.tile(WEST_TILE)
        drawn.near_bare, drawn.far_bare = drawn.near.copy(), drawn.far.copy()
        self.assertIsNone(land_place.room_patch(WEST_TILE, drawn))
        drawn.far_bare = np.clip(drawn.far.astype(np.int16) + 2, 0, 255).astype(np.uint8)
        self.assertIsNone(land_place.room_patch(WEST_TILE, drawn))
        drawn.far_bare = np.clip(drawn.far.astype(np.int16) + 3, 0, 255).astype(np.uint8)
        self.assertIsNotNone(land_place.room_patch(WEST_TILE, drawn))

    def test_a_tile_without_a_room_has_no_rooms_patch(self):
        drawn = Land().tile(WEST_TILE)
        drawn.owner = drawn.near_bare = drawn.far_bare = None
        self.assertIsNone(land_place.room_patch(WEST_TILE, drawn))


class Tone(unittest.TestCase):
    def test_the_cliff_is_flat_where_no_cliff_is_and_whole_where_it_is(self):
        drawn = Land().tile(WEST_TILE)
        flat = land_place.flat_cliff(drawn.cliff, drawn.sheer)
        near = land_place.grown(drawn.sheer > 0, land_place.CLIFF_SPREAD)
        self.assertTrue(np.array_equal(flat[near], drawn.cliff[near]))
        self.assertTrue((flat[~near] == land_place.CLIFF_FLAT).all())
        self.assertTrue((~near).any() and near.any())

    def test_a_tile_with_no_sheer_ground_has_one_cliff_colour(self):
        drawn = Land().tile(WEST_TILE)
        flat = land_place.flat_cliff(drawn.cliff, np.zeros_like(drawn.sheer))
        self.assertTrue((flat == land_place.CLIFF_FLAT).all())

    def test_the_four_squares_are_the_quarters_with_their_apron(self):
        drawn = Land().tile(WEST_TILE)
        _cliff, squares, far = land_place.tone_layers(drawn)
        for k in range(4):
            top, left = lpf.square_of(k)
            self.assertTrue(np.array_equal(squares[k][..., :3], drawn.near[top:top + lpf.SIDE, left:left + lpf.SIDE]))
        self.assertTrue((far[..., 3] == 255).all())


class Miniatures(unittest.TestCase):
    BOX = (30, 40, 30, 20)

    def test_a_lone_miniature_laid_equals_the_painter_with_it(self):
        changed = Land(change=other_ground(self.BOX, 14, 150.0))
        minis = [mini("space:a", self.BOX, changed)]
        doc, pictures = composed(Land(), minis, laid=("space:a",))
        held = tuple(land_place.palettes(part) for part in summaries_of(Land(), minis))
        whole = land_place.built(WEST_TILE, changed.tile(WEST_TILE), land_place.neighbours(held, WEST_TILE), *points_at(painted(), WEST_TILE), no_home(), blank_at(WEST_TILE), (), (),
                                 weaker_far, codec=1)
        expected = lpf.pictures(1, whole)
        for layer in range(lpf.WAYS + 1):
            self.assertTrue(np.array_equal(pictures[WEST_TILE][layer], expected[layer]), layer)
        self.assertTrue(np.array_equal(pictures[WEST_TILE][lpf.FAR], expected[lpf.FAR]))
        self.assertTrue(np.array_equal(whole_near(pictures[WEST_TILE]), whole_near(expected)))

    def test_the_nearer_of_two_wins_even_where_it_is_as_the_land_was(self):
        near, far = self.BOX, (46, 40, 30, 20)
        minis = [mini("space:near", near, Land()), mini("space:wide", far, Land(change=other_ground(far, 14, 9.0)))]
        _doc, pictures = composed(Land(), minis, laid=("space:near", "space:wide"))
        near_tone = whole_near(pictures[WEST_TILE])
        self.assertTrue(np.array_equal(near_tone[208, 216], Land().tile(WEST_TILE).near[208, 216]))
        self.assertTrue((near_tone[208, 288] == 9).all())

    def test_its_ground_is_among_the_materials_of_the_tile(self):
        changed = Land(change=other_ground(self.BOX, 15, 90.0))
        doc, _pictures = composed(Land(), [mini("space:a", self.BOX, changed)])
        self.assertIn(30, doc.tiles[WEST_TILE].grounds)

    def test_its_spots_are_laid_with_it(self):
        def other_spots(weight):
            weight[:] = 0.0
            weight[3, 44:64, 34:64] = 1.0

        box = self.BOX
        changed = Land(spot_change=other_spots)
        minis = [mini("space:a", box, changed)]
        _doc, pictures = composed(Land(), minis, laid=("space:a",))
        _doc, bare = composed(Land(), minis)
        spots = lpf.quadrants(pictures[WEST_TILE][lpf.SPOTS])
        was = lpf.quadrants(bare[WEST_TILE][lpf.SPOTS])
        self.assertFalse(all(np.array_equal(a, b) for a, b in zip(spots, was, strict=True)))


class Patches(unittest.TestCase):
    def pair(self, corner, rank):
        return (PAIR, corner, np.random.default_rng(8).integers(0, 256, (*rank.shape, 8), np.uint8), rank)

    def kinds(self, doc, key):
        return [(patch.kind, patch.subject, patch.rect) for patch in doc.tiles[key].patches]

    def test_no_patch_is_empty_and_a_tiles_patches_are_no_larger_than_the_tile(self):
        rank = np.zeros((9, 200), np.uint8)
        rank[4, 5] = 1
        unchanged = mini("space:a", (30, 40, 30, 20), Land())
        doc, _pictures = composed(Land(), [unchanged], [self.pair((20, 20), rank)])
        pairs = {key: [row for row in self.kinds(doc, key) if row[0] == lpf.PAIR] for key in TILES}
        self.assertEqual(pairs[WEST_TILE], [(lpf.PAIR, PAIR, (27, 26, 1, 1))])
        self.assertEqual(doc.words["miniatures"], [])
        for tile in doc.tiles.values():
            self.assertTrue(all(patch.raw > 0 for patch in tile.patches))
            self.assertLessEqual(sum(patch.raw for patch in tile.patches), lpf.TILE_RAW)
        with self.assertRaisesRegex(ValueError, "more than its own"):
            composed(Land(), (), [(("9", str(n)), (0, 0), np.zeros((128, 128, 8), np.uint8), np.ones((128, 128), np.uint8)) for n in range(10, 35)])

    def test_the_rooms_patch_is_one_whole_tile_row_and_is_not_a_pair_or_miniature(self):
        doc, _pictures = composed(Land())
        for key in TILES:
            rooms = [patch for patch in doc.tiles[key].patches if patch.kind == lpf.ROOMS]
            self.assertEqual([(patch.subject, patch.rect, patch.raw) for patch in rooms], [(0, (0, 0, lpf.POINTS, lpf.POINTS), lpf.ROOMS_RAW)])

    def test_a_pair_leaves_a_home_path_and_a_water_cell_alone(self):
        home = no_home()
        home.cells[30:32, 30:32], home.distance[30:32, 30:32], home.half[30:32, 30:32] = True, 0.0, 1.0
        points = painted()
        points[..., 1] = 255
        pair = self.pair((20, 20), np.ones((30, 30), np.uint8))
        doc, pictures = composed(Land(), (), [pair], points, {WEST_TILE: home}, laid=(PAIR,))
        way_a = lpf.quadrants(pictures[WEST_TILE][lpf.WAYS])[0]
        self.assertFalse(way_a[30:32, 30:32, 1].any())
        self.assertTrue(np.array_equal(way_a[34:40, 34:40, 1:3], pair[2][12:18, 12:18, 1:3]))
        blank = blank_mask()
        self.assertTrue(blank.any())
        way_b = lpf.quadrants(pictures[WEST_TILE][lpf.WAYS])[1]
        self.assertFalse(way_b[blank_at(WEST_TILE)].any())

    def test_a_kept_tile_is_the_tile_that_was_made(self):
        minis = [mini("space:a", (30, 40, 30, 20), Land(change=other_ground((30, 40, 30, 20), 14, 9.0)))]
        doc, _pictures = composed(Land(), minis, [self.pair((20, 20), np.ones((3, 4), np.uint8))])
        held = doc.tiles[WEST_TILE]
        self.assertEqual(land_place.unpack_tile(land_place.tile_name(WEST_TILE), land_place.pack_tile(doc.codec, held)), (doc.codec, held))
        self.assertEqual({patch.kind for patch in held.patches}, {lpf.PAIR, lpf.MINIATURE, lpf.ROOMS})


class Fixture(unittest.TestCase):
    def test_the_made_up_file_holds_all_three_patch_kinds_more_than_one_tile_and_spots(self):
        doc = lpf.read_file(made_up_file())
        self.assertGreater(len(doc.tiles), 1)
        kinds = {patch.kind for tile in doc.tiles.values() for patch in tile.patches}
        self.assertEqual(kinds, {lpf.PAIR, lpf.MINIATURE, lpf.ROOMS})
        self.assertTrue(all(tile.spots and tile.grounds for tile in doc.tiles.values()))
        for key, tile in doc.tiles.items():
            self.assertTrue(lpf.quadrants(lpf.pictures(doc.codec, tile)[lpf.SPOTS])[0].any(), key)


class MadeUp(unittest.TestCase):
    def test_the_file_the_generator_writes_is_the_file_the_reader_opens(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "land_place.bin")
            write_made_up_file(path)
            with open(path, "rb") as handle:
                doc = lpf.read_file(handle.read())
            self.assertEqual((doc.codec, sorted(doc.tiles)), (lpf.TONE_CODEC, sorted(TILES)))
            for key, tile in doc.tiles.items():
                self.assertEqual(lpf.pictures(doc.codec, tile).shape, (lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4))
                subjects = {patch.subject for patch in tile.patches}
                self.assertEqual(lpf.compose(doc, key, subjects, set()).shape, (lpf.LAYERS, lpf.SIDE, lpf.SIDE, 4))
            self.assertEqual({row["space"] for row in doc.words["miniatures"]}, {"space:hall"})
            self.assertEqual([(row["a"], row["b"]) for row in doc.words["pairs"]], [PAIR])


class Step(unittest.TestCase):
    MINI = (30, 40, 30, 20)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patched = mock.patch.object(lpf, "TONE_CODEC", 1)
        patched.start()
        self.addCleanup(patched.stop)
        self.points = painted()[:320, :320].copy()
        self.points[..., 1] = 255
        with open(os.path.join(self.tmp.name, "world.json"), "w", encoding="utf-8") as handle:
            raster = {"width": 320, "height": 320}
            json.dump({"box": BOX, "surface": {"paint": {"cells": [-4, -35, 35, 4], "points": {"file": "paint.bin", **raster}, "ways": {"file": "paint_ways.bin", **raster}}}}, handle)
        for name, part in (("paint.bin", self.points[..., :4]), ("paint_ways.bin", self.points[..., 4:])):
            with open(os.path.join(self.tmp.name, name), "wb") as handle:
                handle.write(zlib.compress(np.ascontiguousarray(part).tobytes()))

    def store(self, name, mini_tone=9.0, wide=9, home=0):
        store = Store(os.path.join(self.tmp.name, name))
        self.addCleanup(store.close)
        self.fill(store, mini_tone, wide, home)
        return store

    def fill(self, store, mini_tone, wide, home):
        changed = Land(change=other_ground(self.MINI, 14, mini_tone))
        roads = np.zeros((40, 40, 4), np.uint8)
        roads[6, 6] = (0, 0, home, 0)
        zero = np.zeros((40, 40, 4), np.uint8).tobytes()
        layers = {**dict.fromkeys(far_rasters.LAYERS, zero), "roads": roads.tobytes(), "offsets": bytes([128]) * len(zero)}
        meta = {"west": -4, "north": 4, "width": 40, "height": 40, "mask_texels": 1}
        far_rasters.put(store, meta, layers, lambda *_: None)
        with store.tx() as tx:
            for key in TILES:
                tx.put_bytes(land_place.DRAWN, land_place.tile_name(key), land_drawn.pack(Land().tile(key)), "land_drawn")
            laid = mini("space:a", self.MINI, changed)
            tx.put_bytes(land_drawn.MINI, "space:a", land_drawn.pack(laid.drawn), "land_drawn.mini")
            tx.put(land_drawn.MINI_BOX, "space:a", {"corner": list(laid.corner), "size": [30, 20]}, "land_drawn.mini")
            tx.put_bytes("land_inputs.tile", "0_0", zlib.compress(np.full((40, 40), 7, np.uint8).tobytes() + np.where(roads.any(-1), 0, 255).astype(np.uint8).tobytes()), "land_inputs")
            tx.put_bytes("paint.world.tile", "0_320_0_320", paint_tiles.tile_bytes(self.points[..., :4], self.points[..., 4:]), "paint.world")
        rank = np.ones((8, wide), np.uint8)
        patch = secret_walks.Patch(PAIR, (60, 68, 70, 70 + wide), np.full((8, wide, 8), 33, np.uint8), rank)
        secret_walks.put(store, {PAIR: secret_walks.pack(patch, [("9", "north", True)])}, "paint.world")
        self.layout = {"frames": {"spaces": {"space:a": {"front_fit": {"at": [laid.rect[0] + laid.rect[2] / 2, laid.rect[1] + laid.rect[3] / 2], "size": list(laid.rect[2:])}}}},
                       "space_grounds": {"space:a": {"mg": "FIELD"}}}

    def made(self, store):
        said = []
        exits, minis = land_place.step(store, self.layout, said.append)
        land_place.export(store, self.tmp.name, exits, minis, said.append)
        with open(os.path.join(self.tmp.name, lpf.NAME), "rb") as handle:
            return handle.read(), "\n".join(said)

    def test_an_edit_gives_the_file_of_a_cold_run_and_a_second_run_makes_nothing(self):
        store = self.store("edited.sqlite")
        first, _said = self.made(store)
        same, said = self.made(store)
        self.assertEqual(first, same)
        self.assertIn("0 of 4 tiles dirty", said)
        edits = ({"mini_tone": 40.0}, {"mini_tone": 40.0, "wide": 12}, {"mini_tone": 40.0, "wide": 12, "home": 32})
        for n, edit in enumerate(edits):
            self.fill(store, **{"mini_tone": 9.0, "wide": 9, "home": 0, **edit})
            warm, said = self.made(store)
            self.assertIn("1 of 4 tiles dirty", said)
            cold, _said = self.made(self.store("cold%d.sqlite" % n, **edit))
            self.assertEqual(warm, cold)
            self.assertNotEqual(warm, first)

    def test_the_verify_holds_the_file_to_the_pieces_and_the_paint(self):
        store = self.store("one.sqlite", home=32)
        data, _said = self.made(store)
        self.assertEqual(land_place_check.faults(self.tmp.name, store)[1], {"store": [], "ways": [], "pairs": [], "lines": []})
        doc = lpf.read_file(data)
        tile = doc.tiles[WEST_TILE]
        layers = lpf.pictures(doc.codec, tile).copy()
        lpf.quadrants(layers[lpf.WAYS])[1][20, 131] ^= 64
        spoiled = lpf.tile_of(0, 0, tile.grounds, tile.spots, layers, [patch for patch in tile.patches if patch.kind == lpf.MINIATURE], doc.codec)
        with open(os.path.join(self.tmp.name, lpf.NAME), "wb") as handle:
            handle.write(lpf.pack_file([spoiled, *(held for key, held in doc.tiles.items() if key != WEST_TILE)], doc.words, doc.codec))
        found = land_place_check.faults(self.tmp.name, store)[1]
        self.assertTrue(found["ways"] and found["pairs"] and found["lines"], found)


class Near(unittest.TestCase):
    def test_a_tile_is_near_when_land_within_its_reach_of_a_room_has_its_middle_in_it(self):
        land = np.ones((60, 60), bool)
        rooms = [(0, 0), (900, 900)]
        held = SimpleNamespace(array=land, left=-20, top=-20)
        self.assertEqual(far_geometry.near_tiles(held, rooms), [(x, s) for s in (-1, 0, 1) for x in (-1, 0, 1)])
        land[:, 36:] = False
        self.assertEqual(far_geometry.near_tiles(held, rooms), [(x, s) for s in (-1, 0, 1) for x in (-1, 0)])


class Window(unittest.TestCase):
    def test_a_pairs_corner_and_the_tiles_cut_are_the_same_points(self):
        box = {"west": -4, "north": 5}
        area = (16, 16 + 140, 24, 24 + 150)
        paint = np.random.default_rng(2).integers(0, 256, (140, 150, 4), np.uint8)
        points = land_place.Points(box, area, paint, paint[..., ::-1])
        held, _ways = points.cut((0, 0))
        tile, there = land_place.meeting((0, 0), points.corner((46, 56, 74, 82)), (8, 10))
        self.assertTrue(np.array_equal(held[tile], paint[30:40, 50:58][there]))
        x, south = 16 * box["west"] + 2 * (area[2] + 50) + 1 - 8, -16 * box["north"] + 2 * (area[0] + 30) + 1 - 8
        self.assertEqual((2 * tile[1].start - 3, 2 * tile[0].start - 3), (x, south))


class Partial(unittest.TestCase):
    def test_a_file_of_some_tiles_holds_only_those_and_their_own_pictures(self):
        land = Land()
        held = tuple(land_place.palettes(part) for part in summaries_of(land))
        points = painted()
        kept = [(0, 0), (1, 0)]
        tiles = [land_place.built(key, land.tile(key), land_place.neighbours(held, key), *points_at(points, key), no_home(), blank_at(key), (), (), weaker_far) for key in kept]
        doc = lpf.read_file(lpf.pack_file(tiles, land_place.words_of(tiles, {}, ()), lpf.TONE_CODEC))
        self.assertEqual(sorted(doc.tiles), kept)
        for key in kept:
            self.assertTrue(np.array_equal(lpf.compose(doc, key, set())[lpf.FAR], lpf.pictures(lpf.TONE_CODEC, tiles[kept.index(key)])[lpf.FAR]))


if __name__ == "__main__":
    unittest.main()
