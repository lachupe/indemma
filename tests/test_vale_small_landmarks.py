# reads: world
import functools
import gzip
import json
import unittest

import numpy as np

from tests.test_tharbad_small import coplanar_overlaps
from tools.house_lab import small_ground
from tools.house_lab import vale_small as small

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


@functools.lru_cache(maxsize=1)
def baked():
    return small.load_vale_data(WORLD)


@functools.lru_cache(maxsize=3)
def parts_of(lod):
    return small.build_parts(baked(), lod)


def geometry(builder):
    return np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)]


def overlaps(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


class ValeMiniatureWall(unittest.TestCase):
    def test_the_wall_stands_on_the_edges_of_the_frame_the_gem_takes(self):
        piece = json.loads((small.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]["vale_ingrove_small"]
        half = min(piece["gem"]["size"]) / 2
        flat = {"scale": .09, "terrain_coords": np.array([-small.BED_HALF, small.BED_HALF]), "terrain_heights": np.zeros((2, 2))}
        for lod in (0, 1, 2):
            wall = small.MeshBuilder()
            small.add_living_wall(wall, flat, lod)
            verts = np.asarray(wall.verts)
            for axis in (0, 2):
                for sign in (-1, 1):
                    reach = float((verts[:, axis] * sign).max())
                    self.assertLessEqual(reach, half)
                    self.assertGreater(reach, half - .4)
        for suffix in ("", "_LOD1", "_LOD2"):
            document = installed(suffix)[0]
            position = document["accessors"][document["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
            for axis in (0, 2):
                self.assertLessEqual(position["max"][axis] - position["min"][axis], min(piece["gem"]["size"]) + .001)
        self.assertEqual((piece["width"], piece["depth"]), tuple(piece["gem"]["size"]))


def rendered_mesh(shown):
    return (shown[1].astype(float) * (-1.0, 1.0, -1.0))[shown[4]]


class RenderedTerrain:
    def __init__(self, triangles):
        self.triangles = triangles
        planar = triangles[:, :, (0, 2)]
        self.low = planar.min(axis=1)
        self.high = planar.max(axis=1)
        self.origins = planar[:, 0]
        edges = np.stack((planar[:, 1] - self.origins, planar[:, 2] - self.origins), axis=2)
        self.inverse = np.linalg.inv(edges)

    def height(self, x, z):
        point = np.array([x, z])
        candidates = np.flatnonzero(np.all(self.low - 1e-6 <= point, axis=1) & np.all(self.high + 1e-6 >= point, axis=1))
        for i in candidates:
            uv = self.inverse[i] @ (point - self.origins[i])
            weights = np.array([1.0 - uv.sum(), *uv])
            if weights.min() >= -1e-5:
                return float(weights @ self.triangles[i, :, 1])
        return None


def view_from(turn, tilt):
    towards = np.array([np.cos(tilt) * np.cos(turn), np.sin(tilt), np.cos(tilt) * np.sin(turn)])
    right = np.array([-np.sin(turn), 0.0, np.cos(turn)])
    return right, np.cross(towards, right), towards


def seen_depths(triangles, axes, step):
    right, up, towards = axes
    flat = np.stack((triangles @ right, triangles @ up), axis=2)
    depth = triangles @ towards
    facing = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0]) @ towards
    low = flat.min(axis=(0, 1))
    size = np.ceil((flat.max(axis=(0, 1)) - low) / step).astype(int) + 1
    front, back = (np.full(size, -np.inf) for _ in range(2))
    owner = np.full(size, -1)
    for index, (corners, deep, face) in enumerate(zip(flat, depth, facing, strict=True)):
        a, u, v = corners[0], corners[1] - corners[0], corners[2] - corners[0]
        area = u[0] * v[1] - u[1] * v[0]
        if abs(area) < 1e-9:
            continue
        i0, j0 = np.ceil((corners.min(axis=0) - low) / step - .5).astype(int)
        i1, j1 = np.floor((corners.max(axis=0) - low) / step - .5).astype(int)
        if i1 < i0 or j1 < j0:
            continue
        x, y = np.meshgrid(low[0] + (np.arange(i0, i1 + 1) + .5) * step - a[0], low[1] + (np.arange(j0, j1 + 1) + .5) * step - a[1], indexing="ij")
        s, t = (x * v[1] - y * v[0]) / area, (y * u[0] - x * u[1]) / area
        hit = (s >= 0) & (t >= 0) & (s + t <= 1)
        found = np.where(hit, deep[0] + s * (deep[1] - deep[0]) + t * (deep[2] - deep[0]), -np.inf)
        held = front if face > 0 else back
        if face > 0:
            owner[i0:i1 + 1, j0:j1 + 1][found > front[i0:i1 + 1, j0:j1 + 1]] = index
        held[i0:i1 + 1, j0:j1 + 1] = np.maximum(held[i0:i1 + 1, j0:j1 + 1], found)
    return front, back, owner


def installed(suffix):
    return small_ground.read_glb((OUT / f"vale_ingrove{suffix}.glb").read_bytes())


class ValeMiniatureLandmarks(unittest.TestCase):
    def test_installed_lods_include_cage_fountain_watchtree_and_fitted_houses(self):
        source = small.landmark_sources()
        previous = float("inf")
        for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
            path = OUT / f"vale_ingrove{suffix}.glb"
            document, _points, _normals, colours, faces = installed(suffix)
            extras = document["asset"]["extras"]
            self.assertEqual(extras["watchtower"], source["watchtower"])
            self.assertIn(extras["open_fence"], source["fences"])
            self.assertEqual(source["fences"][extras["open_fence"]]["height"], 0)
            self.assertEqual([row["name"] for row in document["materials"]], ["ValeSmall", small_ground.MATERIAL])
            count = len(faces)
            self.assertLess(count, previous, path.name)
            previous = count
            self.assertLessEqual(count, (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
            self.assertTrue({"vale_bear_cage", "vale_fountain_basin", "made_statue_bear"} <= set(extras["visible_landmarks"]))
            if lod < 2:
                self.assertEqual(set(extras["visible_landmarks"]), small.LANDMARK_PIECES | {"rustic_barrel"})
            colours = colours[:, :3]
            for appearance in (small.IRON, small.FOLIAGE, small.WATER, small.BEAR_STONE):
                self.assertTrue(np.any(np.all(np.isclose(colours, appearance), axis=1)), path.name)

    def test_fitted_house_groups_and_open_street_landmark_clearances(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = baked()
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        rows = edges["frames"]["space:homestead-road"]["rooms"]
        roofed = {rid for rid, row in rows.items() if row[4] == 0 and row[8] == "roofed"}
        grouped = [rid for h in data["houses"] for rid in h["rooms"]]
        self.assertEqual(set(grouped), roofed)
        self.assertEqual(len(grouped), len(roofed))
        geometries = {h["id"]: small.house_geometry(data, h) for h in data["houses"]}
        one_storey = [geometries[h["id"]][5] - geometries[h["id"]][7] for h in data["houses"] if h["storeys"] == 1]
        two_storey = [geometries[h["id"]][5] - geometries[h["id"]][7] for h in data["houses"] if h["storeys"] > 1]
        self.assertTrue(two_storey)
        self.assertGreater(min(two_storey), 1.8 * max(one_storey))
        open_rooms = [r for r in rows.values() if r[4] == 0 and r[8] == "open"]
        for g in geometries.values():
            for r in open_rooms:
                middle = ((r[0] + r[2] / 2) * small.CELL, -(r[1] + r[3] / 2) * small.CELL)
                by = [(middle[i] - (data["cx"], data["cz"])[i]) * (small.SPREAD[i] - 1) for i in (0, 1)]
                x0, z0 = small.town_to_bed(data, r[0] * small.CELL + by[0], -(r[1] + r[3]) * small.CELL + by[1])
                x1, z1 = small.town_to_bed(data, (r[0] + r[2]) * small.CELL + by[0], -r[1] * small.CELL + by[1])
                proud = .8 * data["scale"]
                self.assertFalse(overlaps(g[:4], (x0 + proud, z0 + proud, x1 - proud, z1 - proud)))
        cage = next(p for p in data["landmarks"] if p["piece"] == "vale_bear_cage")
        fountain = next(p for p in data["landmarks"] if p["piece"] == "vale_fountain_basin")
        bear = next(p for p in data["landmarks"] if p["piece"] == "made_statue_bear")
        self.assertTrue(any(f"{cage['room']}:east" == face for face in data["open_fence"].split("|")))
        _, _, max_x, _ = cage["rect"]
        road_line = small.town_to_bed(data, max_x, 0)[0]
        for lod in range(3):
            cage_mesh = small.MeshBuilder()
            lod_data = small.with_terrain(data, lod)
            small.add_cage(cage_mesh, lod_data, cage, lod)
            self.assertLess(max(-v[0] for v in cage_mesh.verts), road_line)
            self.assertEqual(coplanar_overlaps(geometry(cage_mesh).astype(float)), [])
            fountain_mesh = small.MeshBuilder()
            small.add_fountain(fountain_mesh, lod_data, fountain, bear, lod)
            self.assertEqual(coplanar_overlaps(geometry(fountain_mesh).astype(float)), [])
        x, z, width, depth, _, _ = small.landmark_geometry(data, fountain)
        x0, z0 = small.town_to_bed(data, fountain["rect"][0], fountain["rect"][1])
        x1, z1 = small.town_to_bed(data, fountain["rect"][2], fountain["rect"][3])
        self.assertGreater(min(x - width / 2 - x0, x1 - x - width / 2, z - depth / 2 - z0, z1 - z - depth / 2), .25)
        watch_x, watch_z = small.town_to_bed(data, *data["watchtower"]["centre"])
        self.assertFalse(any(overlaps((watch_x - .48, watch_z - .48, watch_x + .48, watch_z + .48), g[:4]) for g in geometries.values()))

    def test_a_house_keeps_its_miniature_when_a_whole_house_takes_over_its_plot(self):
        plots = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))["plots"]
        whole = {rid for house in json.loads(small.WHOLE_HOUSES.read_text())["houses"] for rid in house["rooms"]}
        roofed = {rid for house in baked()["houses"] for rid in house["rooms"]}
        left = [plot for plot in plots if not whole & set(plot["rooms"])]
        standing = small.houses_standing(left, roofed)
        self.assertEqual(sorted(rid for house, _plan in standing for rid in house["rooms"] if rid in roofed), sorted(roofed))
        for house, plan in standing:
            if house in left:
                continue
            form = small.SmallLogHouse(plan, next(h["roof"] for h in baked()["houses"] if h["rooms"] == house["rooms"]), small.house_tones({}), 0.0, house["rooms"][0])
            self.assertEqual({side for side, face in form.wall.items() if face > 0.0}, {"west", "east", "north", "south"})
            self.assertTrue(form.build(0))

    def test_installed_terrain_supports_houses_and_watchtree_at_all_lods(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = baked()
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        source = small.landmark_sources()
        rows = edges["frames"]["space:homestead-road"]["rooms"]
        lower_floor = rows[source["watchtower_ground"]][5]
        highest_ground = max(row[5] for row in rows.values() if row[4] == 0)
        ground_ceiling = max(0.0, (highest_ground - data["base_floor"]) * data["scale"] * small.RISE + small.LIFT)
        for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
            tris = rendered_mesh(installed(suffix))
            lod_data = small.with_terrain(data, lod)
            terrain = RenderedTerrain(tris[:len(parts_of(lod)[0][1].indices) // 3])
            offset = 0
            spans = {}
            for name, part in parts_of(lod):
                spans[name] = tris[offset:offset + len(part.indices) // 3]
                offset += len(part.indices) // 3
            self.assertEqual(offset, len(tris))
            for house in data["houses"]:
                body = spans["house:" + house["id"]]
                x0, z0, x1, z1, base, top, _, _ = small.house_geometry(lod_data, house)
                self.assertEqual(base, 0.0)
                self.assertAlmostEqual(float(body[:, :, 1].min()), 0.0, places=5)
                self.assertGreaterEqual(float(body[:, :, 1].max()), top)
                for x in np.linspace(x0, x1, 9):
                    for z in np.linspace(z0, z1, 9):
                        ground = terrain.height(x, z)
                        if lod == 2 and ground is None:
                            continue
                        self.assertIsNotNone(ground, (lod, house["id"], x, z))
                        self.assertGreaterEqual(top - ground, house["roof"].top * small.upright_scale(data),
                                                (lod, house["id"], x, z))
                        self.assertAlmostEqual(ground, small.ground_height(lod_data, x, z), delta=(.003, .02, .035)[lod])
            trunk = spans["tree:watch"]
            foot = trunk[:, :, 1].min()
            bases = trunk[trunk[:, :, 1] < foot + 1e-5]
            for x, y, z in bases:
                self.assertLessEqual(y, (terrain.height(x, z) or 0.0) + .001, (lod, x, z))
            x, z = small.town_to_bed(data, *data["watchtower"]["centre"])
            ground = terrain.height(x, z) or 0.0
            expected = max(0.0, (lower_floor - data["base_floor"]) * data["scale"] * small.RISE + small.LIFT)
            expected *= 1.0 - small.smoothstep(small.SLOPE_FADE_IN, small.SLOPE_FADE_OUT, max(abs(x), abs(z)))
            self.assertLess(abs(ground - expected), .06, f"LOD{lod}: elevated tree station was drawn as terrain")
            self.assertLessEqual(float(terrain.triangles[:, :, 1].max()), ground_ceiling + .06,
                                 f"LOD{lod}: elevated tree height spread outside the village")

    def test_surfaces_face_outward_and_have_an_area(self):
        for suffix in ("", "_LOD1", "_LOD2"):
            _document, _points, normals, _colours, indices = installed(suffix)
            triangles = rendered_mesh(installed(suffix))
            crossed = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0])
            self.assertGreater(float(np.linalg.norm(crossed, axis=1).min()), 1e-9, suffix)
            normals = normals * (-1.0, 1.0, -1.0)
            np.testing.assert_allclose(np.linalg.norm(normals, axis=1), 1.0, atol=1e-4)
            self.assertGreater(float(np.einsum("ij,ij->i", normals[indices].sum(axis=1), crossed).min()), 0.0, suffix)

    def test_no_view_from_above_shows_the_back_of_a_surface(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        for lod in range(3):
            solid = small.joined([row for row in parts_of(lod) if row[0] != "landmark:vale_bear_cage"])
            triangles = geometry(solid).astype(float)
            triangles[:, :, (0, 2)] *= -1
            for turn in np.arange(8) * np.pi / 4 + .1:
                for tilt in (.3, .9):
                    front, back, _owner = seen_depths(triangles, view_from(turn, tilt), .03)
                    shown = np.isfinite(front) | np.isfinite(back)
                    holes = shown & (back > front + .004)
                    self.assertLess(holes.sum() / shown.sum(), .001, (lod, turn, tilt))

    def test_living_wall_opens_only_where_the_west_lane_meets_it(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = baked()
        for lod in range(3):
            lod_data = small.with_terrain(data, lod)
            builder = small.MeshBuilder()
            small.add_living_wall(builder, lod_data, lod)
            triangles = geometry(builder).astype(float)
            triangles[:, :, (0, 2)] *= -1
            crest, gate = [], []
            for turn in np.linspace(0, 2 * np.pi, 361):
                way = np.array([np.cos(turn), np.sin(turn)])
                across = np.array([-way[1], way[0]])
                flat = triangles[:, :, (0, 2)]
                side, ahead = flat @ across, flat @ way
                near = (side.min(axis=1) <= 0) & (side.max(axis=1) >= 0) & (ahead.max(axis=1) > 0)
                heights = []
                for corners, off in zip(triangles[near], side[near], strict=True):
                    for a, b in ((0, 1), (1, 2), (2, 0)):
                        if off[a] * off[b] <= 0 and off[a] != off[b]:
                            heights.append(corners[a, 1] + (corners[b, 1] - corners[a, 1]) * off[a] / (off[a] - off[b]))
                mouth = np.cos(turn) < 0 and abs(np.tan(turn)) * small.WALL_HALF < small.OPENING + .9
                (gate if mouth else crest).append(max(heights, default=0.0))
            self.assertGreater(min(crest), .75 * np.mean(crest), lod)
            if lod < 2:
                self.assertEqual(min(gate), 0.0, lod)

    def test_houses_are_drawn_from_their_real_designs(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = baked()
        for house in data["houses"]:
            plan = house["plan"]
            rows = [*plan["miniature_ground"], *plan["placements"]]
            for lod in (0, 1):
                form = small.SmallLogHouse(plan, house["roof"], house["tones"], 0.0, house["id"])
                form.tones = {**form.tones, "log_mean": form.tones["log"], "thatch_mean": form.tones["thatch"]}
                faces = form.build(lod)
                kinds = {kind: [face.points for face in faces if face.kind == kind] for kind in {face.kind for face in faces}}
                doors = [row for row in plan["miniature_ground"] if row["part"] == "door" and row["key"].endswith("/lintel")]
                leaves = [points.mean(axis=0) for points in kinds["door"]]
                for row in doors:
                    self.assertTrue(any(np.hypot(leaf[0] - row["origin"][0], leaf[2] - row["origin"][2]) < 1.0 for leaf in leaves), (house["id"], row["key"]))
                for leaf in leaves:
                    self.assertTrue(any(np.hypot(leaf[0] - row["origin"][0], leaf[2] - row["origin"][2]) < 1.0 for row in doors), house["id"])
                for hidden in plan.get("doors", []):
                    for row in hidden["ground"]:
                        if row["part"] == "door":
                            self.assertFalse(any(np.hypot(leaf[0] - row["origin"][0], leaf[2] - row["origin"][2]) < 1.0 for leaf in leaves), house["id"])
                panes = [points.mean(axis=0) for points in kinds.get("pane", [])]
                glass = [row for row in rows if row["part"] == "blind_glass"]
                self.assertEqual(len(panes), len(glass))
                for row in glass:
                    self.assertTrue(any(np.linalg.norm(pane - row["origin"]) < 1.0 for pane in panes), (house["id"], row["key"]))
                self.assertEqual("stack" in kinds, any(row["part"] == "chimney" for row in rows))
                walls = np.concatenate(kinds["log"])
                past = [side for side, (axis, way, _yaw) in small.log_houses.SIDES.items() if (way * walls[:, axis]).max() > form.wall[side] + .4]
                self.assertGreaterEqual(len(past), 2, house["id"])
                straw = np.concatenate(kinds["thatch"])
                roof = house["roof"]
                rim = [y for x, y, z in straw if roof.x0 - .01 <= x <= roof.x0 + .3 and roof.z0 - .01 <= z <= roof.z0 + .3]
                self.assertGreater(max(rim) - min(rim), .8 * small.log_houses.THICK, house["id"])
                if lod == 0:
                    courses = {row["key"].rpartition("/")[0].split("-")[0] for row in rows if row["part"] == "vale_log" and "/log/" in row["key"]}
                    drawn = {round(face.points[:, 1].max(), 1) for face in faces if face.kind == "log"}
                    self.assertGreaterEqual(len(drawn), len({course.split("/")[-1] for course in courses}), house["id"])
                    ridge = [y for x, y, z in straw if abs((z if roof.axis == "x" else x) - sum(roof.cross) / 2) < .02]
                    self.assertGreater(np.ptp(ridge), .02, house["id"])

    def test_the_gate_stands_open_and_the_road_reaches_it(self):
        data = small.load_vale_data(WORLD)
        for lod in (0, 1):
            made = small.MeshBuilder()
            small.add_brush_gate(made, small.with_terrain(data, lod), lod)
            tris = np.asarray(made.verts)[np.asarray(made.indices).reshape(-1, 3)] * (-1.0, 1.0, -1.0)
            low, high = tris.min(axis=1), tris.max(axis=1)
            clear = (np.array([-8.0, .1, -.38]), np.array([-6.8, .85, .38]))
            self.assertFalse(np.any(np.all(np.minimum(high, clear[1]) >= np.maximum(low, clear[0]), axis=1)), lod)
            self.assertGreater(high[:, 1].max(), 1.0)
        road = np.array(small.small_ways.curved(small.ROAD_IN, .1))
        self.assertLess(np.hypot(road[:, 0] + small.CELL, road[:, 1]).min(), 1.5)
        self.assertLess(abs(road[np.abs(road[:, 0] + small.WALL_HALF).argmin()][1]), .1)

    def test_levels_keep_one_outline_and_one_colour(self):
        outlines, tones = [], []
        for suffix in ("", "_LOD1", "_LOD2"):
            _document, points, _normals, colours, faces = installed(suffix)
            triangles = rendered_mesh(installed(suffix))
            outlines.append((points.min(axis=0), points.max(axis=0)))
            colours = colours[:, :3][faces].mean(axis=1)
            seen = []
            for turn in np.arange(4) * np.pi / 2 + .4:
                axes = view_from(turn, .7)
                _front, _back, owner = seen_depths(triangles, axes, .02)
                inner = owner[owner >= 0]
                inner = inner[np.abs(triangles[inner].mean(axis=1)[:, (0, 2)]).max(axis=1) < 4.3]
                seen.append(colours[inner].mean(axis=0))
            tones.append(np.mean(seen, axis=0))
        for low, high in outlines[1:]:
            np.testing.assert_allclose(low[[0, 2]], outlines[0][0][[0, 2]], atol=.06)
            self.assertLess(abs(low[1] - outlines[0][0][1]), .2)
            np.testing.assert_allclose(high[1:], outlines[0][1][1:], atol=.12)
            self.assertLess(abs(high[0] - outlines[0][1][0]), .5)
        for tone in tones[1:]:
            np.testing.assert_allclose(tone, tones[0], atol=.03)

    def test_two_builds_are_the_same_bytes(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        for lod in range(3):
            first, second = (small.glb_bytes("vale", mesh, {})[0] for mesh in (small.joined(parts_of(lod)), small.build_lod(small.load_vale_data(WORLD), lod)))
            self.assertEqual(first, second)

    def test_washing_line_has_a_continuous_cord_and_cloth_attachment(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = baked()
        for lod in (0, 1):
            lod_data = small.with_terrain(data, lod)
            for item in data["landmarks"]:
                if item["piece"] != "vale_washing_line":
                    continue
                builder = small.MeshBuilder()
                small.add_small_landmark(builder, lod_data, item, lod)
                vertices, colors = np.asarray(builder.verts), np.asarray(builder.cols)[:, :3]
                rope = vertices[np.all(np.isclose(colors, (.73, .65, .49)), axis=1)]
                cloth = vertices[np.all(np.isclose(colors, (.88, .85, .72)), axis=1)]
                x, z, width, _, _, _ = small.landmark_geometry(lod_data, item)
                self.assertAlmostEqual(float(rope[:, 2].min()), -(z + width / 2))
                self.assertAlmostEqual(float(rope[:, 2].max()), -(z - width / 2))
                for sample in np.linspace(-(z + width / 2), -(z - width / 2), 11):
                    self.assertTrue(any(min(tri[:, 2]) <= sample + 1e-5 and max(tri[:, 2]) >= sample - 1e-5
                                        for tri in rope.reshape(-1, 3, 3)))
                self.assertLess(abs(rope[:, 0].mean() + x), .001)
                for sample in np.unique(cloth[:, 2]):
                    top = cloth[np.isclose(cloth[:, 2], sample), 1].max()
                    surrounding = sorted((v for v in rope if v[2] <= sample + 1e-5), key=lambda v: v[2])[-1]
                    following = sorted((v for v in rope if v[2] >= sample - 1e-5), key=lambda v: v[2])[0]
                    rope_height = np.interp(sample, (surrounding[2], following[2]), (surrounding[1], following[1]))
                    self.assertLess(abs(top - rope_height), .012)


if __name__ == "__main__":
    unittest.main()
