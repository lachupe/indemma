# reads: world
import unittest
from itertools import pairwise

import numpy as np

from tests.test_tharbad_small import coplanar_overlaps
from tools.blender import glb_share_picture
from tools.house_lab import lorien_small as small

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


def triangles(builder):
    return np.asarray(builder.verts)[np.asarray(builder.indices).reshape(-1, 3)]


class LorienMiniatureLandmarks(unittest.TestCase):
    def test_all_lods_include_guard_tower_and_crown_under_existing_budget(self):
        source = small.gate_source()
        crown = source["crown"]
        roof_colour = next(p["colour"] for p in crown["placements"] if p["key"].startswith("dome/tier-"))
        finial_colour = next(p["colour"] for p in crown["placements"] if p["part"] == "spire")
        previous = float("inf")
        for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
            path = OUT / f"lorien{suffix}.glb"
            document, binary = glb_share_picture.read(path.read_bytes())
            extras = document["asset"]["extras"]
            self.assertEqual(extras["gate_tower"], crown["rooms"][0])
            self.assertEqual(set(extras["gate_platforms"]), set(source["platforms"]))
            self.assertEqual(len(document["meshes"][0]["primitives"]), 1)
            count = document["accessors"][3]["count"] // 3
            self.assertLess(count, previous, path.name)
            previous = count
            self.assertLessEqual(count, (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
            view = document["bufferViews"][2]
            colours = np.frombuffer(binary, "<f4", count=document["accessors"][2]["count"] * 4,
                                    offset=view["byteOffset"]).reshape(-1, 4)[:, :3]
            for appearance in (roof_colour, finial_colour):
                self.assertTrue(np.any(np.all(np.isclose(colours, small.srgb_hex(appearance)), axis=1)), path.name)

    def test_gate_and_guard_platforms_keep_the_approach_and_upper_links_clear(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        data = small.load_lorien_data(WORLD)
        plan = small.gate_geometry(data)
        self.assertGreater(plan["tower_floor"], plan["floor"])
        platforms = sorted(plan["platforms"], key=lambda p: p["box"][0])
        for west, east in pairwise(platforms):
            self.assertAlmostEqual(west["box"][2], east["box"][0])
            self.assertNotIn("east", west["sides"])
            self.assertNotIn("west", east["sides"])
        for t in data["trees"]:
            for platform in platforms:
                x0, z0, x1, z1 = platform["box"]
                dx = t["bx"] - np.clip(t["bx"], x0, x1)
                dz = t["bz"] - np.clip(t["bz"], z0, z1)
                r = .62 + .22 * small.anchor_val(t["id"]) + (.14 if t["flet"] else 0)
                self.assertGreater(np.hypot(dx, dz), r, t["id"])
        for lod in range(3):
            gate = small.MeshBuilder()
            small.add_gate(gate, data, lod)
            small.add_bridge(gate, lod)
            self.assertEqual(coplanar_overlaps(triangles(gate).astype(float)), [], lod)
            small.add_ring(gate, data, lod)
            tris = triangles(gate)
            low, high = tris.min(axis=1), tris.max(axis=1)
            clear_low = np.array([-small.GATE_HALF + .02, .30, -4.85])
            clear_high = np.array([small.GATE_HALF - .02, plan["floor"] - .09, -3.60])
            intrude = np.all(np.minimum(high, clear_high) >= np.maximum(low, clear_low), axis=1)
            self.assertFalse(np.any(intrude), f"LOD{lod}: gate or bridge blocks the passage")


if __name__ == "__main__":
    unittest.main()
