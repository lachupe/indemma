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
            small.add_cage(cage_mesh, data, cage, lod)
            self.assertLess(max(-v[0] for v in cage_mesh.verts), road_line)
            self.assertEqual(coplanar_overlaps(geometry(cage_mesh).astype(float)), [])
            fountain_mesh = small.MeshBuilder()
            small.add_fountain(fountain_mesh, data, fountain, bear, lod)
            self.assertEqual(coplanar_overlaps(geometry(fountain_mesh).astype(float)), [])
        x, z, width, depth, _, _ = small.landmark_geometry(data, fountain)
        x0, z0 = small.town_to_bed(data, fountain["rect"][0], fountain["rect"][1])
        x1, z1 = small.town_to_bed(data, fountain["rect"][2], fountain["rect"][3])
        self.assertGreater(min(x - width / 2 - x0, x1 - x - width / 2, z - depth / 2 - z0, z1 - z - depth / 2), .25)
        watch_x, watch_z = small.town_to_bed(data, *data["watchtower"]["centre"])
        self.assertFalse(any(overlaps((watch_x - .48, watch_z - .48, watch_x + .48, watch_z + .48), g[:4]) for g in geometries.values()))


if __name__ == "__main__":
    unittest.main()
