# reads: world
import gzip
import json
import unittest

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab import havens_small as small

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


def overlaps(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


def glb_colours(document, binary):
    view = document["bufferViews"][2]
    return np.frombuffer(binary, "<f4", count=document["accessors"][2]["count"] * 4,
                         offset=view["byteOffset"]).reshape(-1, 4)[:, :3]


class HavensMiniatureLandmarks(unittest.TestCase):
    def test_installed_lods_keep_lighthouse_and_glazed_roof_colours_within_budget(self):
        roofs = json.loads((small.ROOT / "data/house_kit/elven_roofs.json").read_text())["roofs"]
        assets = {}
        for half, space in small.LIGHTHOUSE_SPACES.items():
            previous = float("inf")
            for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
                path = OUT / f"havens_{half}{suffix}.glb"
                doc, binary = glb_share_picture.read(path.read_bytes())
                extras = doc["asset"]["extras"]
                self.assertEqual(extras["lighthouse"], space)
                self.assertEqual(len(doc["meshes"][0]["primitives"]), 1)
                count = doc["accessors"][3]["count"] // 3
                self.assertLess(count, previous, path.name)
                previous = count
                self.assertLessEqual(count, (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
                colours = glb_colours(doc, binary)
                self.assertTrue(np.any(np.all(np.isclose(colours, small.havens_beacons.CRYSTAL), axis=1)), path.name)
                for rid in extras["glazed_halls"]:
                    self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(small.glass_colour())), axis=1)), path.name)
                    if lod < 2:
                        frame = next(p["colour"] for p in roofs[rid]["placements"] if p["part"] == "glass_frame")
                        self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(frame)), axis=1)), path.name)
                assets[half] = extras["glazed_halls"]
        expected = {rid for rid, roof in roofs.items() if roof["frame"] == "space:the-grey-havens"
                    and any(p["part"] == "glass_pane" for p in roof["placements"])}
        self.assertEqual(set(assets["harlond"]) | set(assets["forlond"]), expected)

    def test_lighthouse_sites_leave_the_existing_water_and_approaches_clear(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        rooms = edges["frames"]["space:the-grey-havens"]["rooms"]
        heights = {}
        for half in small.LIGHTHOUSE_SPACES:
            data = small.load_havens_data(WORLD, half)
            cx, cz, radius, _, height = small.lighthouse_geometry(data)
            heights[half] = height
            tower = (cx - radius, cz - radius, cx + radius, cz + radius)
            tx0, tz0, tx1, tz1 = data["lighthouse"]["rect"]
            a, b = small.town_to_bed(data, tx0, tz0)
            c, d = small.town_to_bed(data, tx1, tz1)
            self.assertTrue(a < tower[0] < tower[2] < c and b < tower[1] < tower[3] < d)
            for x in np.linspace(tower[0], tower[2], 7):
                for z in np.linspace(tower[1], tower[3], 7):
                    tx, tz = small.bed_to_town(data, x, z)
                    self.assertEqual(small.sample_frame_land(data["fl"], tx, tz)[2], 0, (half, x, z))
            x, y, w, depth = rooms[data["lighthouse"]["mouth"]][:4]
            a, b = small.town_to_bed(data, x * small.CELL, -(y + depth) * small.CELL)
            c, d = small.town_to_bed(data, (x + w) * small.CELL, -y * small.CELL)
            self.assertFalse(overlaps(tower, (a, b, c, d)), half)
            for b in data["buildings"]:
                x0, z0, x1, z1, *_ = small.hall_parts(b, data)
                self.assertFalse(overlaps(tower, (x0 - .05, z0 - .05, x1 + .05, z1 + .05)), (half, b["id"]))
            for q in data["quays"]:
                x0, z0 = small.town_to_bed(data, q["x0"], q["z0"])
                x1, z1 = small.town_to_bed(data, q["x1"], q["z1"])
                self.assertFalse(overlaps(tower, (x0, z0, x1, z1)), (half, q["id"]))
        self.assertGreater(heights["harlond"], heights["forlond"])


if __name__ == "__main__":
    unittest.main()
