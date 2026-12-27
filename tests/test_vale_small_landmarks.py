# reads: world
import gzip
import json
import unittest

import numpy as np

from tests.test_tharbad_small import coplanar_overlaps
from tools.blender import glb_share_picture
from tools.house_lab import vale_small as small

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


def geometry(builder):
    return np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)]


def overlaps(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


class ValeMiniatureWall(unittest.TestCase):
    def test_the_wall_stands_on_the_edges_of_the_frame_the_gem_takes(self):
        piece = json.loads((small.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]["vale_ingrove_small"]
        half = min(piece["gem"]["size"]) / 2
        wall = small.MeshBuilder()
        small.add_palisade(wall, {}, 0)
        verts = np.asarray(wall.verts)
        for axis in (0, 2):
            for sign in (-1, 1):
                reach = float((verts[:, axis] * sign).max())
                self.assertLessEqual(reach, half)
                self.assertGreater(reach, half - .25)
        for suffix in ("", "_LOD1", "_LOD2"):
            document, _ = glb_share_picture.read((OUT / f"vale_ingrove{suffix}.glb").read_bytes())
            position = document["accessors"][0]
            for axis in (0, 2):
                self.assertAlmostEqual(position["max"][axis] - position["min"][axis], min(piece["gem"]["size"]), places=2)
        self.assertEqual((piece["width"], piece["depth"]), tuple(piece["gem"]["size"]))


def rendered_mesh(document, binary):
    pview, iview = document["bufferViews"][0], document["bufferViews"][3]
    vertices = np.frombuffer(binary, "<f4", count=document["accessors"][0]["count"] * 3,
                             offset=pview["byteOffset"]).reshape(-1, 3).astype(float)
    indices = np.frombuffer(binary, "<u4", count=document["accessors"][3]["count"],
                            offset=iview["byteOffset"]).reshape(-1, 3)
    vertices[:, (0, 2)] *= -1
    return vertices[indices]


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
        raise ValueError(f"no rendered terrain triangle at {(x, z)}")


class ValeMiniatureLandmarks(unittest.TestCase):
    def test_installed_lods_include_cage_fountain_watchtree_and_fitted_houses(self):
        source = small.landmark_sources()
        previous = float("inf")
        for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
            path = OUT / f"vale_ingrove{suffix}.glb"
            document, binary = glb_share_picture.read(path.read_bytes())
            extras = document["asset"]["extras"]
            self.assertEqual(extras["watchtower"], source["watchtower"])
            self.assertIn(extras["open_fence"], source["fences"])
            self.assertEqual(source["fences"][extras["open_fence"]]["height"], 0)
            self.assertEqual(len(document["meshes"][0]["primitives"]), 1)
            count = document["accessors"][3]["count"] // 3
            self.assertLess(count, previous, path.name)
            previous = count
            self.assertLessEqual(count, (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
            self.assertTrue({"vale_bear_cage", "vale_fountain_basin", "made_statue_bear"} <= set(extras["visible_landmarks"]))
            if lod < 2:
                self.assertEqual(set(extras["visible_landmarks"]), small.LANDMARK_PIECES | {"rustic_barrel"})
            view = document["bufferViews"][2]
            colours = np.frombuffer(binary, "<f4", count=document["accessors"][2]["count"] * 4,
                                    offset=view["byteOffset"]).reshape(-1, 4)[:, :3]
            for appearance in (small.IRON, small.FOLIAGE, small.WATER, small.BEAR_STONE):
                self.assertTrue(np.any(np.all(np.isclose(colours, appearance), axis=1)), path.name)

    def test_fitted_house_groups_and_open_street_landmark_clearances(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = small.load_vale_data(WORLD)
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
                x0, z0 = small.town_to_bed(data, r[0] * small.CELL, -(r[1] + r[3]) * small.CELL)
                x1, z1 = small.town_to_bed(data, (r[0] + r[2]) * small.CELL, -r[1] * small.CELL)
                self.assertFalse(overlaps(g[:4], (x0, z0, x1, z1)))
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

    def test_installed_terrain_supports_houses_and_watchtree_at_all_lods(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = small.load_vale_data(WORLD)
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        source = small.landmark_sources()
        rows = edges["frames"]["space:homestead-road"]["rooms"]
        lower_floor = rows[source["watchtower_ground"]][5]
        highest_ground = max(row[5] for row in rows.values() if row[4] == 0)
        ground_ceiling = max(0.0, (highest_ground - data["base_floor"]) * data["scale"] * small.RISE + small.LIFT)
        for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
            doc, binary = glb_share_picture.read((OUT / f"vale_ingrove{suffix}.glb").read_bytes())
            tris = rendered_mesh(doc, binary)
            lod_data = small.with_terrain(data, lod)
            steps = small.GROUND_STEPS[lod]
            terrain = RenderedTerrain(tris[:2 * steps * steps])
            palisade = small.MeshBuilder()
            small.add_palisade(palisade, lod_data, lod)
            offset = len(terrain.triangles) + len(palisade.indices) // 3
            for house in data["houses"]:
                builder = small.MeshBuilder()
                small.add_house(builder, lod_data, house, lod)
                count = len(builder.indices) // 3
                body = tris[offset:offset + 10]
                x0, base, z0 = body.min(axis=(0, 1))
                x1, top, z1 = body.max(axis=(0, 1))
                for x in np.linspace(x0, x1, 9):
                    for z in np.linspace(z0, z1, 9):
                        ground = terrain.height(x, z)
                        self.assertLessEqual(base, ground + .001, (lod, house["id"], x, z))
                        self.assertGreaterEqual(top - ground, house["eave"] * small.upright_scale(data) - .005,
                                                (lod, house["id"], x, z))
                        self.assertAlmostEqual(ground, small.ground_height(lod_data, x, z), places=5)
                offset += count
            sides = 6 if lod < 2 else 4
            trunk = tris[offset:offset + 2 * sides]
            foot = trunk[:, :, 1].min()
            bases = trunk[trunk[:, :, 1] < foot + 1e-5]
            for x, y, z in bases:
                self.assertLessEqual(y, terrain.height(x, z) + .001, (lod, x, z))
            x, z = small.town_to_bed(data, *data["watchtower"]["centre"])
            ground = terrain.height(x, z)
            expected = max(0.0, (lower_floor - data["base_floor"]) * data["scale"] * small.RISE + small.LIFT)
            expected *= 1.0 - small.smoothstep(small.SLOPE_FADE_IN, small.SLOPE_FADE_OUT, max(abs(x), abs(z)))
            self.assertLess(abs(ground - expected), .06, f"LOD{lod}: elevated tree station was drawn as terrain")
            self.assertLessEqual(float(terrain.triangles[:, :, 1].max()), ground_ceiling + .06,
                                 f"LOD{lod}: elevated tree height spread outside the village")

    def test_washing_line_has_a_continuous_cord_and_cloth_attachment(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = small.load_vale_data(WORLD)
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
