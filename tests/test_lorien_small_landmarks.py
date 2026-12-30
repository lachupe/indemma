# reads: world
import functools
import json
import math
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path

import numpy as np

from tests.test_tharbad_small import coplanar_overlaps
from tools.house_lab import lorien_small as small
from tools.house_lab import small_ground
from tools.house_lab import small_mallorns as mallorns

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"
LEVELS = ("", "_LOD1", "_LOD2")
BAKED = (WORLD / "frame_land.bin").is_file()
TALAN_FOOT = "22009"


@functools.lru_cache(maxsize=1)
def baked():
    return small.load_lorien_data(WORLD)


@functools.lru_cache(maxsize=3)
def parts_of(lod):
    return [(name, part) for name, part in small.build_parts(baked(), lod) if part.indices]


@functools.lru_cache(maxsize=3)
def land_of(lod):
    return small.land_of(baked(), lod)


@functools.lru_cache(maxsize=1)
def trees_of():
    return small.trees_of(baked(), land_of(0))


def triangles(builder):
    return np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)]


def standing(builder):
    out = triangles(builder).astype(float)
    out[:, :, (0, 2)] *= -1
    return out


def installed(suffix):
    document, points, normals, colours, ids = small_ground.read_glb((OUT / f"lorien{suffix}.glb").read_bytes())
    way = np.array([-1.0, 1.0, -1.0])
    return document, (points * way)[ids], (normals * way)[ids], colours.astype(float)[:, :3][ids]


def view_from(turn, tilt):
    towards = np.array([np.cos(tilt) * np.cos(turn), np.sin(tilt), np.cos(tilt) * np.sin(turn)])
    right = np.array([-np.sin(turn), 0.0, np.cos(turn)])
    return right, np.cross(towards, right), towards


def seen(tris, axes, step):
    right, up, towards = axes
    flat, depth = np.stack((tris @ right, tris @ up), axis=2), tris @ towards
    facing = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]) @ towards
    low, size = np.array([-9.0, -8.0]), np.array([round(18 / step), round(16 / step)])
    front, back, owner = np.full(size, -np.inf), np.full(size, -np.inf), np.full(size, -1)
    for index, (corners, deep, face) in enumerate(zip(flat, depth, facing, strict=True)):
        a, u, v = corners[0], corners[1] - corners[0], corners[2] - corners[0]
        area = u[0] * v[1] - u[1] * v[0]
        i0, j0 = np.ceil((corners.min(axis=0) - low) / step - 0.5).astype(int)
        i1, j1 = np.floor((corners.max(axis=0) - low) / step - 0.5).astype(int)
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, size[0] - 1), min(j1, size[1] - 1)
        if abs(area) < 1e-9 or i1 < i0 or j1 < j0:
            continue
        x, y = np.meshgrid(low[0] + (np.arange(i0, i1 + 1) + 0.5) * step - a[0], low[1] + (np.arange(j0, j1 + 1) + 0.5) * step - a[1], indexing="ij")
        s, t = (x * v[1] - y * v[0]) / area, (y * u[0] - x * u[1]) / area
        found = np.where((s >= 0) & (t >= 0) & (s + t <= 1), deep[0] + s * (deep[1] - deep[0]) + t * (deep[2] - deep[0]), -np.inf)
        window = (slice(i0, i1 + 1), slice(j0, j1 + 1))
        if face > 0:
            owner[window][found > front[window]] = index
        held = front if face > 0 else back
        held[window] = np.maximum(held[window], found)
    return front, back, owner


class LorienMiniatureLandmarks(unittest.TestCase):
    def test_all_lods_include_guard_tower_and_crown_under_existing_budget(self):
        source = small.gate_source()
        crown = source["crown"]
        roof_colour = next(p["colour"] for p in crown["placements"] if p["key"].startswith("dome/tier-"))
        finial_colour = next(p["colour"] for p in crown["placements"] if p["part"] == "spire")
        previous = float("inf")
        for lod, suffix in enumerate(LEVELS):
            document, tris, _normals, colours = installed(suffix)
            extras = document["asset"]["extras"]
            self.assertEqual(extras["gate_tower"], crown["rooms"][0])
            self.assertEqual(set(extras["gate_platforms"]), set(source["platforms"]))
            self.assertEqual(len(document["meshes"]), 1)
            self.assertEqual([row["name"] for row in document["materials"]], ["LorienSmall", small_ground.MATERIAL])
            self.assertEqual([part["material"] for part in document["meshes"][0]["primitives"]], [0, 1])
            self.assertFalse(document.get("textures"))
            self.assertLess(len(tris), previous, suffix)
            previous = len(tris)
            self.assertLessEqual(len(tris), (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
            for appearance in (roof_colour, finial_colour):
                self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(appearance)), axis=2)), suffix)

    def test_every_level_keeps_the_place_and_height_the_map_gives_it(self):
        piece = json.loads((small.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]["lorien_small"]
        for suffix in LEVELS:
            _document, tris, _normals, _colours = installed(suffix)
            city = tris[tris[:, :, 2].max(axis=1) < 7.1]
            low, high = city.min(axis=(0, 1)), city.max(axis=(0, 1))
            box = np.array((piece["width"], piece["height"], piece["depth"]))
            self.assertAlmostEqual(high[1], piece["height"], delta=0.002, msg=suffix)
            for side in (0, 2):
                self.assertLessEqual(max(-low[side], high[side]), 7.0, suffix)
                self.assertGreater(min(-low[side], high[side]), 0.38 * box[side], suffix)
            self.assertGreater(low[1], -0.75)

    def test_surfaces_face_outward_and_have_an_area(self):
        for suffix in LEVELS:
            _document, tris, normals, _colours = installed(suffix)
            crossed = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
            self.assertGreater(float(np.linalg.norm(crossed, axis=1).min()), 1e-9, suffix)
            np.testing.assert_allclose(np.linalg.norm(normals, axis=2), 1.0, atol=1e-4)
            self.assertGreater(float(np.einsum("ij,ij->i", normals.sum(axis=1), crossed).min()), 0.0, suffix)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_gate_and_guard_platforms_keep_the_approach_and_upper_links_clear(self):
        data = baked()
        plan = small.gate_geometry(data)
        self.assertGreater(plan["tower_floor"], plan["floor"])
        platforms = sorted(plan["platforms"], key=lambda p: p["box"][0])
        for west, east in pairwise(platforms):
            self.assertAlmostEqual(west["box"][2], east["box"][0])
            self.assertNotIn("east", west["sides"])
            self.assertNotIn("west", east["sides"])
        for lod in range(3):
            gate = small.MeshBuilder()
            small.add_gate(gate, data, lod)
            small.add_bridge(gate, data, lod)
            self.assertEqual(coplanar_overlaps(triangles(gate).astype(float)), [], lod)
            for name, part in parts_of(lod):
                tris = standing(part)
                low, high = tris.min(axis=1), tris.max(axis=1)
                clear_low = np.array([-small.GATE_HALF + 0.02, 0.30, 3.60])
                clear_high = np.array([small.GATE_HALF - 0.02, plan["floor"] - 0.09, 4.85])
                self.assertFalse(np.any(np.all(np.minimum(high, clear_high) >= np.maximum(low, clear_low), axis=1)), f"LOD{lod}: {name} blocks the passage")
                if name.startswith(("trunk", "crown", "flets")):
                    for platform in platforms:
                        x0, z0, x1, z1 = platform["box"]
                        apart = (high[:, 0] < x0) | (low[:, 0] > x1) | (high[:, 2] < z0) | (low[:, 2] > z1)
                        self.assertTrue(apart.all(), (lod, name))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_the_trees_are_those_of_the_city(self):
        data = baked()
        city, plan = json.loads((small.ROOT / small.CITY).read_text()), data["plan"]
        trees = trees_of()
        great = {tuple(np.round(plan.place(*row["at"]), 6)): row["size"] for row in city["trees"]}
        self.assertEqual({tuple(np.round(tree.spot, 6)) for tree in trees if tree.great}, set(great))
        grove = {tuple(np.round(plan.place(row[0], row[1]), 6)) for row in city["grove"]}
        self.assertTrue({tuple(np.round(tree.spot, 6)) for tree in trees if not tree.great} <= grove)
        tall = {tuple(np.round(tree.spot, 6)): tree.top - tree.floor for tree in trees}
        with_stair = {tuple(np.round(plan.place(*row["at"]), 6)) for row in city["trees"] if row["stair"]}
        self.assertEqual(len(with_stair), 1)
        shares = [tall[spot] / size for spot, size in great.items() if spot not in with_stair]
        np.testing.assert_allclose(shares, shares[0])
        tallest = max(trees, key=lambda tree: tree.top)
        self.assertEqual({tuple(np.round(tallest.spot, 6))}, with_stair)
        self.assertGreater(tall[tuple(np.round(tallest.spot, 6))], 1.2 * max(tree.top - tree.floor for tree in trees if tree is not tallest))
        for lod in (0, 1, 2):
            drawn = {name: standing(part) for name, part in parts_of(lod)}
            for tree in trees:
                leaves = drawn["crown:" + tree.name]
                self.assertAlmostEqual(float(leaves[:, :, 1].max()), tree.top, delta=0.03)
                self.assertGreater(float(leaves[:, :, 1].min()), tree.floor + 0.25 * (tree.top - tree.floor))
                if not tree.great and lod == 2:
                    continue
                wood = drawn["trunk:" + tree.name]
                self.assertGreater(float(wood[:, :, 1].max()), float(leaves[:, :, 1].min()), (lod, tree.name))
                foot = wood[wood[:, :, 1] < tree.foot + 0.02]
                for x, y, z in foot:
                    self.assertLessEqual(y, land_of(lod).height(x, z) + 0.03, (lod, tree.name))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_great_trunks_are_round_flare_at_the_root_and_taper(self):
        drawn = dict(parts_of(0))
        for tree in trees_of():
            if not tree.great:
                continue
            bole = small.MeshBuilder()
            mallorns.bole(bole, tree, 12, mallorns.BOLE)
            self.assertLessEqual(bole.tri_count(), drawn["trunk:" + tree.name].tri_count())
            points = standing(bole).reshape(-1, 3)
            reach = np.hypot(points[:, 0] - tree.spot[0], points[:, 2] - tree.spot[1])
            levels = sorted(set(np.round(points[:, 1], 5)))
            around = [reach[np.isclose(points[:, 1], y, atol=1e-4)] for y in levels]
            self.assertGreaterEqual(len(set(np.round(np.arctan2(points[:, 2] - tree.spot[1], points[:, 0] - tree.spot[0]), 3))), 10)
            self.assertGreater(around[0].max(), 1.4 * around[2].mean())
            for low, high in pairwise(around):
                self.assertGreater(low.mean(), high.mean())

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_crowns_are_ragged_tiers_with_gaps_light_above_and_dark_below(self):
        for lod in (0, 1):
            drawn = dict(parts_of(lod))
            shapes = []
            for tree in trees_of():
                crown = drawn["crown:" + tree.name]
                tris, tones = standing(crown), np.asarray(crown.cols, float)[:, :3][np.asarray(crown.indices).reshape(-1, 3)].mean(axis=(1, 2))
                normals = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
                lifted = normals[:, 1] / np.linalg.norm(normals, axis=1)
                self.assertGreater(tones[lifted > 0.3].mean(), 1.3 * tones[lifted < -0.3].mean(), (lod, tree.name))
                middle = np.array([tree.spot[0], 0.0, tree.spot[1]])
                reach = np.hypot(*(tris - middle)[:, :, (0, 2)].reshape(-1, 2).T).max()
                layers, open_air, tall = [], [], tree.top - tris[:, :, 1].min()
                for x, z in np.random.default_rng(3).uniform(-reach, reach, (400, 2)) + tree.spot:
                    corners = tris[:, :, (0, 2)] - (x, z)
                    cross = [corners[:, k, 0] * corners[:, (k + 1) % 3, 1] - corners[:, k, 1] * corners[:, (k + 1) % 3, 0] for k in range(3)]
                    total = sum(cross)
                    hit = (np.all(np.array(cross) > 0, axis=0) | np.all(np.array(cross) < 0, axis=0)) & (np.abs(total) > 1e-9)
                    if not hit.any():
                        continue
                    heights = sum(np.array(cross[k])[hit] * tris[hit, (k + 2) % 3, 1] for k in range(3)) / total[hit]
                    order = np.argsort(heights)
                    heights, up = heights[order], lifted[hit][order] > 0
                    gaps = [high - low for low, high, under, over in zip(heights, heights[1:], up, up[1:], strict=False) if under and not over]
                    layers.append(1 + sum(gap > 0.03 * tall for gap in gaps))
                    open_air.append(sum(gaps) / tall)
                self.assertGreater(np.mean(layers), 1.3, (lod, tree.name))
                self.assertGreater(np.mean(open_air), 0.08, (lod, tree.name))
                turns = np.arctan2(tris[:, :, 2] - tree.spot[1], tris[:, :, 0] - tree.spot[0]).ravel()
                far = np.hypot(tris[:, :, 0] - tree.spot[0], tris[:, :, 2] - tree.spot[1]).ravel()
                sector = ((turns + np.pi) / (2 * np.pi) * 12).astype(int) % 12
                rim = np.array([far[sector == k].max() if (sector == k).any() else 0.0 for k in range(12)])
                self.assertGreater(rim.max() - rim.min(), 0.2 * rim.mean(), (lod, tree.name))
                shapes.append(tuple(np.round(rim / rim.mean(), 2)))
            self.assertEqual(len(set(shapes)), len(shapes))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_flets_hang_where_the_city_has_them(self):
        data = baked()
        design = json.loads((small.ROOT / small.FRAMES).read_text())["flets"]
        self.assertEqual(sorted(f["room"] for tree in trees_of() for f in tree.flets), sorted(design))
        document, _tris, _normals, _colours = installed("")
        self.assertEqual(document["asset"]["extras"]["flets"], sorted(design))
        high = data["city"]["stair"]["high"]
        for tree in trees_of():
            for f in tree.flets:
                self.assertLess(math.dist(f["trunk"], f["at"]), 12.0)
                self.assertLess(np.linalg.norm(data["plan"].place(*f["trunk"]) - tree.spot), 0.01)
                sizes = {}
                for rail in ("", f["rail"] or "low"):
                    made = small.MeshBuilder()
                    ring = np.array(mallorns.flet(made, tree, data["plan"], {**f, "rail": rail}, high / tree.size, [], 0))
                    sizes[rail] = made
                    middle = data["plan"].place(*f["at"])
                    np.testing.assert_allclose(ring.mean(axis=0)[[0, 2]], middle, atol=1e-6)
                    points = standing(made)
                    self.assertLess(points[:, :, 1].min(), ring[:, 1].min() - 0.02)
                    for x, y, z in ring:
                        self.assertGreater(y - mallorns.DECK_THICK * tree.upright, land_of(0).height(x, z) + 0.05, f["room"])
                bare, railed = (standing(sizes[key])[:, :, 1].max() for key in ("", f["rail"] or "low"))
                self.assertGreater(railed, bare + 0.05)
        for lod in (0, 1):
            drawn = dict(parts_of(lod))
            for tree in trees_of():
                if tree.flets:
                    tris = standing(drawn["flets:" + tree.name])
                    for f in tree.flets:
                        x, z = data["plan"].place(*f["at"])
                        over = tris[(np.abs(tris[:, :, 0].mean(axis=1) - x) < 0.35) & (np.abs(tris[:, :, 2].mean(axis=1) - z) < 0.35)]
                        self.assertTrue(len(over), (lod, f["room"]))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_the_great_talan_hangs_round_the_tallest_tree_and_its_hall_on_it(self):
        data = baked()
        design = json.loads((small.ROOT / small.FRAMES).read_text())["flets"]
        talan = {rid for rid, row in design.items() if row["frame"] == "space:on-a-great-talan"}
        self.assertEqual(len(talan), 9)
        tallest = max(trees_of(), key=lambda tree: tree.top)
        self.assertLess(np.linalg.norm(tallest.spot - data["rooms"][TALAN_FOOT]["spot"]), small.CELL * data["scale"])
        holders = [tree for tree in trees_of() if any(f["room"] in talan for f in tree.flets)]
        self.assertEqual({f["room"] for tree in holders for f in tree.flets if f["talan"]}, talan)
        self.assertGreater(sum(f["talan"] for f in tallest.flets), 4)
        self.assertEqual([f["room"] for f in tallest.flets if f["stands"]], [rid for rid in design if design[rid].get("stands") == "hall-celeborn"])
        for lod in (0, 1):
            tris = np.concatenate([standing(dict(parts_of(lod))["flets:" + tree.name]) for tree in holders])
            flat = tris[np.ptp(tris[:, :, 1], axis=1) < 1e-6]
            levels = set()
            for f in (f for tree in holders for f in tree.flets if f["talan"]):
                x, z = data["plan"].place(*f["at"])
                near = flat[np.hypot(flat[:, :, 0] - x, flat[:, :, 2] - z).max(axis=1) < 9.6 * data["scale"]]
                self.assertTrue(len(near), (lod, f["room"]))
                levels.add(f["storey"])
                over = tris[np.hypot(tris[:, :, 0] - x, tris[:, :, 2] - z).max(axis=1) < 7.5 * data["scale"]]
                if design[f["room"]].get("stands") == "hall-celeborn":
                    self.assertGreater(over[:, :, 1].max(), near[:, :, 1].max() + 5.0 * tallest.upright, lod)
            self.assertEqual(len(levels), 2)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_stair_winds_up_the_trunk_to_the_first_flet(self):
        data = baked()
        stair = data["city"]["stair"]
        for tree in (tree for tree in trees_of() if tree.stair):
            made = small.MeshBuilder()
            mallorns.stair(made, tree, 0.0, stair["steps"], stair["rise"] / tree.size, stair["turn"], 2.0, 4.7, 34)
            tris = standing(made)
            level = tris[np.ptp(tris[:, :, 1], axis=1) < 1e-6]
            heights = sorted(set(np.round(level[:, 0, 1], 5)))
            self.assertGreater(len(heights), 20)
            self.assertAlmostEqual(heights[-1], tree.floor + stair["high"] / tree.size * tree.upright, delta=0.05)
            self.assertLess(heights[0], tree.floor + 0.15)
            turns = np.arctan2(tris[:, :, 2] - tree.spot[1], tris[:, :, 0] - tree.spot[0])
            self.assertGreater(np.ptp(turns), 1.8 * math.pi)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_turf_wall_follows_the_city_wall_and_no_second_moat_lies_outside_it(self):
        data = baked()
        plan = data["plan"]
        middle = plan.points.mean(axis=0)
        crest_all = []
        for lod in range(3):
            land = land_of(lod)
            crests = []
            for spot, way in zip(plan.points[::4], plan.ways[::4], strict=True):
                if abs(spot[0]) < 0.9 and spot[1] > middle[1]:
                    continue
                offs = np.linspace(plan.reach(-9.1), plan.reach(15.0), 60)
                heights = np.array([land.height(*(spot + way * off)) for off in offs])
                top = int(heights.argmax())
                crests.append(heights[top])
                self.assertLess(abs(offs[top] - plan.reach(6.0)), 0.30, lod)
                self.assertGreater(heights[top] - heights[0], 0.35, lod)
                self.assertGreater(heights[top] - heights[-1], 0.6, lod)
                self.assertLess(float(np.diff(heights[top:]).max()), 0.03, lod)
            self.assertGreater(min(crests), 0.75 * np.mean(crests), lod)
            crest_all.append(np.array(crests))
        self.assertGreater(np.ptp(crest_all[0]), 0.05)
        for coarse in crest_all[1:]:
            self.assertLess(np.abs(coarse - crest_all[0]).mean(), 0.12)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_white_bridge_leads_from_the_gate_over_the_fosse_to_the_road(self):
        land = baked()["land"]
        for lod in range(3):
            tris = standing(dict(parts_of(lod))["bridge"]) * small.GROWN
            deck = tris[np.abs(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])[:, 1]) > 1e-4]
            self.assertLess(deck[:, :, 2].min(), small.GATE_Z * small.GROWN + 1.6, lod)
            for z in np.arange(small.BRIDGE_FROM + 0.2, small.BRIDGE_TO, 0.5):
                over = deck[(deck[:, :, 2].min(axis=1) <= z) & (deck[:, :, 2].max(axis=1) >= z)]
                self.assertGreater(len(over), 0, (lod, z))
                self.assertGreater(over[:, :, 1].max(), land(small.bridge_x(float(z)), float(z)) - 0.02, (lod, z))
            foot = tris[np.abs(tris[:, :, 2] - small.BRIDGE_TO) < 0.01][:, 1]
            self.assertLess(np.abs(foot - land(small.bridge_x(small.BRIDGE_TO), small.BRIDGE_TO)).min(), 0.06, lod)
        self.assertLess(min(land(small.bridge_x(float(z)), float(z)) for z in np.arange(7.5, 17.0, 0.5)), -2.0)
        self.assertLess(abs(land(small.bridge_x(small.BRIDGE_TO), small.BRIDGE_TO)), 0.35)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_the_bridge_runs_straight_through_the_point_where_the_walk_crosses(self):
        x, z = small.BRIDGE_CROSSING
        self.assertAlmostEqual(small.bridge_x(small.BRIDGE_FROM), 0.0)
        self.assertAlmostEqual(small.bridge_x(z), x)
        for lod in range(3):
            tris = standing(dict(parts_of(lod))["bridge"]) * small.GROWN
            for at in (small.BRIDGE_FROM, small.BRIDGE_TO):
                end = tris.reshape(-1, 3)
                end = end[np.abs(end[:, 2] - at) < 0.01][:, 0]
                self.assertAlmostEqual((end.min() + end.max()) / 2, small.bridge_x(at), delta=0.02, msg=(lod, at))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_path_leads_from_the_gate_over_the_road_rooms(self):
        data = baked()
        rooms = data["rooms"]
        reached, waiting = set(), [data["gate_room"]]
        while waiting:
            here = waiting.pop()
            if here not in reached and here != data["bridge_room"]:
                reached.add(here)
                waiting += rooms[here]["roads"]
        drawn = np.array([spot for line in small.path_lines(data) for spot in line])
        self.assertAlmostEqual(drawn[0][0], 0.0)
        for rid in reached - {data["gate_room"]}:
            self.assertLess(np.linalg.norm(drawn - rooms[rid]["spot"], axis=1).min(), small.CELL * data["scale"], rid)
        for lod in (0, 1):
            tris = standing(dict(parts_of(lod))["path"])
            for x, y, z in tris.mean(axis=1):
                self.assertGreater(y, land_of(lod).height(x, z) - 0.002, lod)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_no_view_from_above_shows_the_back_of_a_surface(self):
        for lod in range(3):
            tris = np.concatenate([standing(part) for name, part in parts_of(lod) if name != "gate"])
            for turn in np.arange(6) * math.pi / 3 + 0.1:
                for tilt in (0.3, 0.9):
                    front, back, _owner = seen(tris, view_from(turn, tilt), 0.03)
                    shown = np.isfinite(front) | np.isfinite(back)
                    self.assertLess((shown & (back > front + 0.004)).sum() / shown.sum(), 0.001, (lod, turn, tilt))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_no_view_from_below_looks_into_an_open_surface(self):
        for lod in (0, 1):
            held = [(name, standing(part)) for name, part in parts_of(lod) if name not in ("land", "path", "path-out")]
            tris = np.concatenate([part for _, part in held])
            trunk = np.concatenate([np.full(len(part), name.startswith("trunk")) for name, part in held])
            for tilt in (-0.08, -0.3, -0.7):
                for turn in np.arange(5) * math.tau / 5 + 0.1:
                    right, up, towards = view_from(turn, tilt)
                    front, _, _ = seen(tris, (right, up, towards), 0.03)
                    inside, _, owner = seen(tris[:, ::-1], (right, up, towards), 0.03)
                    rows, columns = np.nonzero((inside > front + 0.004) & ~trunk[owner])
                    spots = np.outer((rows + 0.5) * 0.03 - 9.0, right) + np.outer((columns + 0.5) * 0.03 - 8.0, up) + inside[rows, columns][:, None] * towards
                    free = sum(all(max(abs(p[0]), abs(p[2])) > 5.3 or p[1] > land_of(lod).height(p[0], p[2]) + 0.01 for p in (spot + far * towards for far in (0.0, 0.08, 0.16, 0.25))) for spot in spots)
                    self.assertLess(free / np.isfinite(front).sum(), 0.001, (lod, tilt, turn))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_no_two_faces_lie_in_one_plane_over_each_other(self):
        for lod in range(3):
            self.assertEqual(coplanar_overlaps(np.concatenate([standing(part) for _, part in parts_of(lod)])), [], lod)

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_leaves_do_not_hide_the_city(self):
        for lod in range(3):
            held = [(name, standing(part)) for name, part in parts_of(lod)]
            tris = np.concatenate([part for _, part in held])
            leaf = np.concatenate([np.full(len(part), name.startswith("crown")) for name, part in held])
            for turn in (0.2, 1.6, 3.0, 4.4):
                _front, _back, owner = seen(tris, view_from(turn, 0.8), 0.04)
                owner = owner[owner >= 0]
                inside = owner[np.hypot(*tris[owner].mean(axis=1)[:, (0, 2)].T) < 3.6]
                self.assertLess(leaf[inside].mean(), 0.5, (lod, turn))

    def test_levels_keep_one_outline_and_one_colour(self):
        held = [installed(suffix) for suffix in LEVELS]
        for turn in (0.4, 1.7, 3.0, 4.3):
            masks, tones = [], []
            for _document, tris, _normals, colours in held:
                _front, _back, owner = seen(tris, view_from(turn, 0.6), 0.04)
                masks.append(owner >= 0)
                tones.append(colours[owner[owner >= 0]].mean(axis=(0, 1)))
            for level in (1, 2):
                self.assertGreater((masks[0] & masks[level]).sum() / (masks[0] | masks[level]).sum(), (0.95, 0.88)[level - 1], (level, turn))
                np.testing.assert_allclose(tones[level], tones[0], atol=(0.04, 0.055)[level - 1], err_msg=str((level, turn)))

    @unittest.skipUnless(BAKED, "no baked frame land")
    def test_a_rebuild_gives_the_same_model(self):
        with tempfile.TemporaryDirectory() as folder:
            for lod, suffix in enumerate(LEVELS):
                fresh = small.build_lod(small.load_lorien_data(WORLD), lod)
                files = [Path(folder) / name / "lorien.glb" for name in ("one", "two")]
                small.write_glb(files[0], fresh, {})
                small.write_glb(files[1], small.build_lod(baked(), lod), {})
                self.assertEqual(files[0].read_bytes(), files[1].read_bytes())
                _document, tris, _normals, _colours = installed(suffix)
                np.testing.assert_allclose(standing(fresh), tris, atol=0.05, err_msg=suffix)


if __name__ == "__main__":
    unittest.main()
