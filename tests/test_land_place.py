# tier: fast
import os
import sys
import unittest
from types import SimpleNamespace

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.far import far_geometry, land_place, land_place_check, land_place_file as lpf  # noqa: E402
from bake.paint import secret_walks, surface_paint  # noqa: E402

UNITS = 256
SPAN = 3 * lpf.SIDE
WEST_TILE, EAST_TILE = (0, 0), (1, 0)
TILES = [(x, s) for s in (0, 1) for x in (0, 1)]
PAIR = ("9", "10")
OTHER = ("10", "11")


class Land:
    def __init__(self, layers=16, seed=3, change=None):
        rng = np.random.default_rng(seed)
        weight = rng.random((layers, SPAN // 24, SPAN // 24)).repeat(24, 1).repeat(24, 2)
        weight[layers // 2:] *= 0.05
        self.noise = {name: rng.integers(0, 256, (SPAN, SPAN, 4), np.uint8) for name in ("facts", "tone", "marks")}
        self.ids = [2 * n for n in range(layers)]
        if change is not None:
            change(weight, self.noise)
        whole = np.floor(255 * weight / weight.sum(0)).astype(np.uint8)
        whole[0] += (255 - whole.sum(0, dtype=np.int64)).astype(np.uint8)
        self.shares = whole

    def cut(self, left, top, wide, high):
        fine = slice(2 * top + 8, 2 * (top + high) + 8), slice(2 * left + 8, 2 * (left + wide) + 8)
        coarse = slice(top + 4, top + high + 4), slice(left + 4, left + wide + 4)
        return SimpleNamespace(ids=self.ids, shares=self.shares[(slice(None),) + fine], facts=self.noise["facts"][fine], tone=self.noise["tone"][coarse],
                               marks=self.noise["marks"][coarse], tone_texel=2)

    def tile(self, key):
        return self.cut(*land_place.corner_of(key), lpf.POINTS, lpf.POINTS)


def no_home():
    side = (lpf.POINTS, lpf.POINTS)
    return land_place.Way(np.full(side, np.inf), np.zeros((*side, 2)), np.zeros(side), np.zeros(side, bool))


def painted(seed=5):
    points = np.random.default_rng(seed).integers(0, 256, (SPAN, SPAN, 8), np.uint8)
    return points


def points_at(points, key):
    left, top = land_place.corner_of(key)
    held = points[top + 4:top + 4 + lpf.POINTS, left + 4:left + 4 + lpf.POINTS]
    return held[..., :4], held[..., 4:]


def weaker_far(rect, x, y):
    west, south, wide, high = rect
    return np.clip(np.maximum(np.maximum(west - x, x - west - wide), np.maximum(south - y, y - south - high)), 0.0, 1.0)


def composed(land, minis=(), pairs=(), points=None, homes=None, laid=()):
    points = painted() if points is None else points
    summaries = {key: land_place.summary(key, land.tile(key), minis) for key in TILES}
    held = land_place.palettes(summaries)
    tiles = [land_place.built(key, land.tile(key), land_place.neighbours(held, key), *points_at(points, key), (homes or {}).get(key) or no_home(), pairs, minis, weaker_far)
             for key in TILES]
    exits = {pair: [("9", "north", True)] for pair, *_ in pairs}
    doc = lpf.read_file(lpf.pack_file(lpf.Shape(), tiles, land_place.words_of(tiles, exits, minis)))
    return doc, {key: lpf.compose(doc, key, set(laid)) for key in TILES}


def by_layer(doc, key, picture):
    shares = picture[:doc.shape.shares].transpose(0, 3, 1, 2).reshape(-1, lpf.SIDE, lpf.SIDE)
    return dict(zip(doc.tiles[key].palette, shares, strict=False))


def mini(name, rect_points, land):
    left, top, wide, high = rect_points
    rect = (2 * (left + 4) / 16, -2 * (top + high - 4) / 16, 2 * (wide - 8) / 16, 2 * (high - 8) / 16)
    return land_place.Mini(name, rect, "FIELD", (left, top), land.cut(left, top, wide, high))


def other_ground(at, layer, tone):
    left, top, wide, high = at

    def change(weight, noise):
        weight[:, 2 * top + 8:2 * (top + high) + 8, 2 * left + 8:2 * (left + wide) + 8] = 0.0
        weight[layer, 2 * top + 8:2 * (top + high) + 8, 2 * left + 8:2 * (left + wide) + 8] = 1.0
        noise["tone"][top + 4:top + high + 4, left + 4:left + wide + 4] = tone
    return change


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


class Palette(unittest.TestCase):
    def test_neighbours_hold_the_same_materials_at_their_line(self):
        def rare_at_the_line(weight, _noise):
            weight[15] = 0.0
            weight[15, :, 2 * (land_place.TILE_POINTS + 2) + 8 - 6:2 * (land_place.TILE_POINTS + 2) + 8] = 0.4
        land = Land(change=rare_at_the_line)
        held = land_place.palettes({key: land_place.summary(key, land.tile(key)) for key in TILES})
        for key in TILES:
            self.assertIn(30, held[key])
            self.assertEqual(held[key], sorted(set(held[key])))
            self.assertLessEqual(len(held[key]), 4 * lpf.SHARE_LAYERS)

    def test_more_materials_at_the_lines_than_the_tile_holds_stop_the_bake(self):
        lines = {((0, 0), (1, 0)): set(range(4 * lpf.SHARE_LAYERS + 1))}
        with self.assertRaisesRegex(ValueError, "materials at its lines"):
            land_place.palettes({(0, 0): ({}, lines)})


class Edges(unittest.TestCase):
    def test_two_tiles_agree_in_the_apron_within_one_step(self):
        line = land_place.TILE_POINTS
        changed = (line - 20, 30, 40, 24)
        minis = [mini("space:a", changed, Land(change=other_ground(changed, 14, 9)))]
        window = (line - 9, 50)
        rank = np.ones((12, 18), np.uint8)
        pairs = [(PAIR, window, np.random.default_rng(8).integers(0, 256, (12, 18, 8), np.uint8), rank)]
        for laid in ((), ("space:a", PAIR)):
            doc, pictures = composed(Land(), minis, pairs, laid=laid)
            for here, there, side in ((0, 0), (1, 0), "east"), ((0, 1), (1, 1), "east"), ((0, 0), (0, 1), "south"), ((1, 0), (1, 1), "south"):
                self.assertEqual(self.faults(doc, here, pictures[here], there, pictures[there], side), 0, (here, side, laid))

    @staticmethod
    def faults(doc, here, picture, there, other, side):
        return land_place_check.line_faults(land_place_check.line_of(doc.shape, doc.tiles[here].palette, picture, side),
                                            land_place_check.line_of(doc.shape, doc.tiles[there].palette, other, land_place_check.OPPOSITE[side]))

    def test_a_tile_that_differs_at_the_line_is_told(self):
        doc, pictures = composed(Land())
        moved = pictures[EAST_TILE].copy()
        moved[doc.shape.shares, 100, 2] ^= 64
        self.assertEqual(self.faults(doc, WEST_TILE, pictures[WEST_TILE], EAST_TILE, moved, "east"), 1)


class Ways(unittest.TestCase):
    def test_the_way_points_are_the_bakes_own(self):
        points = painted()
        doc, pictures = composed(Land(), points=points)
        for key in TILES:
            paint, ways = points_at(points, key)
            _tone, way_a, way_b, marks = lpf.quadrants(doc.shape, pictures[key])
            self.assertTrue(np.array_equal(way_b, ways) and np.array_equal(way_a[..., 1:], paint[..., 1:]))
            self.assertTrue(np.array_equal(way_a[..., 0], Land().tile(key).marks[..., 3]))
            self.assertFalse(marks[..., 3].any())

    def home(self, roads, offsets=(128, 128, 128, 128), owned=False):
        shape = (3, 3)
        held = np.zeros((*shape, 4), np.uint8)
        held[1, 1] = roads
        return land_place.home_paths(held, np.broadcast_to(np.array(offsets, np.uint8), (*shape, 4)), np.full(shape, owned), 2, -2, (0, 0))

    def quadrants(self, home):
        paint, ways = np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8), np.zeros((lpf.POINTS, lpf.POINTS, 4), np.uint8)
        paint[..., 1], ways[..., :2] = 255, 255
        return land_place.way_quadrants(paint, ways, np.zeros((lpf.POINTS, lpf.POINTS), np.uint8), home)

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

    def test_an_arm_ends_at_its_own_offset(self):
        _way_a, way_b, taken = self.quadrants(self.home((0, 0, 32, 0), (128, 128, 160, 128)))
        row, column = (50 + 3 + 0) // 2, (48 + 7 + 3) // 2
        self.assertTrue(taken[row, column])
        self.assertAlmostEqual(2 * row - 3 + (int(way_b[row, column, 1]) - 128) / 16, 50, delta=0.2)

    def test_owned_land_has_no_home_path(self):
        self.assertFalse(self.quadrants(self.home((32, 0, 32, 0), owned=True))[2].any())

    def test_the_steps_are_the_paints(self):
        self.assertEqual((land_place.PATH_FAR, land_place.OFFSET_STEP), (surface_paint.PATH_RANGE, surface_paint.WAY_SCALE))


class Miniatures(unittest.TestCase):
    BOX = (30, 40, 30, 20)

    def test_a_lone_miniature_laid_equals_the_painter_with_it(self):
        changed = Land(change=other_ground(self.BOX, 14, 9))
        minis = [mini("space:a", self.BOX, changed)]
        doc, pictures = composed(Land(), minis, laid=("space:a",))
        summaries = {key: land_place.summary(key, Land().tile(key), minis) for key in TILES}
        held = land_place.palettes(summaries)
        whole = land_place.built(WEST_TILE, changed.tile(WEST_TILE), land_place.neighbours(held, WEST_TILE), *points_at(painted(), WEST_TILE), no_home(), (), (), weaker_far)
        self.assertTrue(np.array_equal(pictures[WEST_TILE], lpf.pictures(doc.shape, whole)))

    def test_the_nearer_of_two_wins_even_where_it_is_as_the_land_was(self):
        near, far = self.BOX, (46, 40, 30, 20)
        minis = [mini("space:near", near, Land()), mini("space:wide", far, Land(change=other_ground(far, 14, 9)))]
        _doc, pictures = composed(Land(), minis, laid=("space:near", "space:wide"))
        tone = pictures[WEST_TILE][lpf.SHARE_LAYERS + 1, 50 + 2]
        self.assertTrue(np.array_equal(tone[52], Land().tile(WEST_TILE).tone[52, 52]))
        self.assertTrue((tone[70 + 2] == 9).all())

    def test_its_ground_is_among_the_materials_of_the_tile(self):
        changed = Land(change=other_ground(self.BOX, 15, 9))
        doc, _pictures = composed(Land(), [mini("space:a", self.BOX, changed)])
        self.assertIn(30, doc.tiles[WEST_TILE].palette)


class Patches(unittest.TestCase):
    def pair(self, corner, rank):
        return (PAIR, corner, np.random.default_rng(8).integers(0, 256, (*rank.shape, 8), np.uint8), rank)

    def test_no_patch_is_empty_and_a_tiles_patches_are_no_larger_than_the_tile(self):
        rank = np.zeros((9, 200), np.uint8)
        rank[4, 5] = 1
        unchanged = mini("space:a", (30, 40, 30, 20), Land())
        doc, _pictures = composed(Land(), [unchanged], [self.pair((20, 20), rank)])
        rows = {key: [(patch.subject, patch.rect) for patch in tile.patches] for key, tile in doc.tiles.items()}
        self.assertEqual(rows, {(0, 0): [(PAIR, (27, 26, 1, 1))], (1, 0): [], (0, 1): [], (1, 1): []})
        self.assertEqual(doc.words["miniatures"], [])
        with self.assertRaisesRegex(ValueError, "more than its own"):
            composed(Land(), (), [(("9", str(n)), (0, 0), np.zeros((128, 128, 8), np.uint8), np.ones((128, 128), np.uint8)) for n in range(10, 20)])

    def test_a_pair_leaves_the_own_share_and_a_home_path_alone(self):
        side = (lpf.POINTS, lpf.POINTS)
        home = no_home()
        home.cells[30:32, 30:32], home.distance[30:32, 30:32], home.half[30:32, 30:32] = True, 0.0, 1.0
        points = painted()
        points[..., 1] = 255
        pair = self.pair((20, 20), np.ones((30, 30), np.uint8))
        doc, pictures = composed(Land(), (), [pair], points, {WEST_TILE: home}, laid=(PAIR,))
        way_a = lpf.quadrants(doc.shape, pictures[WEST_TILE])[1]
        self.assertEqual(way_a.shape[:2], side)
        self.assertTrue(np.array_equal(way_a[..., 0], Land().tile(WEST_TILE).marks[..., 3]))
        self.assertFalse(way_a[30:32, 30:32, 1].any())
        self.assertTrue(np.array_equal(way_a[34:40, 34:40, 1:3], pair[2][12:18, 12:18, 1:3]))

    def test_a_kept_tile_is_the_tile_that_was_made(self):
        minis = [mini("space:a", (30, 40, 30, 20), Land(change=other_ground((30, 40, 30, 20), 14, 9)))]
        doc, _pictures = composed(Land(), minis, [self.pair((20, 20), np.ones((3, 4), np.uint8))])
        held = doc.tiles[WEST_TILE]
        self.assertEqual(land_place.unpack_tile(land_place.tile_name(WEST_TILE), land_place.pack_tile(doc.shape, held)), (doc.shape, held))
        self.assertEqual({patch.kind for patch in held.patches}, {lpf.PAIR, lpf.MINIATURE})


class Near(unittest.TestCase):
    def test_a_tile_is_near_when_land_within_its_reach_of_a_room_has_its_middle_in_it(self):
        land, rooms = np.ones((60, 60), bool), np.zeros((60, 60), bool)
        rooms[20, 20] = True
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
        window = (30, 40, 50, 58)
        held, _ways = points.cut((0, 0))
        (tile, there) = land_place.meeting((0, 0), points.corner((46, 56, 74, 82)), (8, 10))
        self.assertTrue(np.array_equal(held[tile], paint[30:40, 50:58][there]))
        x, south = 16 * box["west"] + 2 * (area[2] + 50) + 1 - 8, -16 * box["north"] + 2 * (area[0] + 30) + 1 - 8
        self.assertEqual((2 * tile[1].start - 3, 2 * tile[0].start - 3), (x, south))


if __name__ == "__main__":
    unittest.main()
