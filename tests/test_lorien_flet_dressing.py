from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import lorien_city, lorien_parts, part_mesh  # noqa: E402


class LorienFletDressingTest(unittest.TestCase):
    def test_flet_chime_post_drape_and_screen_glbs_are_grounded_with_valid_bounds(self):
        folder = ROOT / "assets/house_parts/lorien"
        for name in ("flet-chime", "flet-chime-post", "flet-drape"):
            self.assertIn(name, lorien_parts.PARTS)
            self.assertTrue((folder / f"{name}.glb").is_file(), name)

        low_c, high_c = part_mesh.bounds(part_mesh.read(folder / "flet-chime.glb"))
        self.assertLess(low_c[1], -0.8)
        self.assertAlmostEqual(high_c[1], 0.0, places=2)

        low_p, high_p = part_mesh.bounds(part_mesh.read(folder / "flet-chime-post.glb"))
        self.assertAlmostEqual(low_p[1], 0.0, places=2)
        self.assertGreaterEqual(high_p[1], 2.85)
        self.assertGreaterEqual(high_p[2], 0.34)
        self.assertGreater(2.85 + low_c[1], 1.1)

        low_d, high_d = part_mesh.bounds(part_mesh.read(folder / "flet-drape.glb"))
        self.assertGreater(high_d[0] - low_d[0], 1.6)
        self.assertAlmostEqual(low_d[1], -2.75, places=2)
        self.assertGreaterEqual(high_d[1], 0.0)

        low_s, high_s = part_mesh.bounds(part_mesh.read(folder / "screen-open.glb"))
        self.assertGreater(high_s[0] - low_s[0], 4.8)
        self.assertGreater(high_s[1] - low_s[1], 2.5)

    def test_mallorn_frames_carries_chimes_drapes_and_dividers_without_altering_rails(self):
        table = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))
        flets = table["flets"]
        self.assertEqual(lorien_city.CHIMES, {"22015": "west"})
        self.assertEqual(lorien_city.DRAPES, {"22017": True})
        blocks = re.split(r"\n(?=room )", (ROOT / "data/map/rooms/022.txt").read_text(encoding="utf-8"))
        said = {re.search(r"^id (\d+)$", block, re.M)[1] for block in blocks if re.search(r"^\|.*\bdivided? ?(into|the)?\b", block, re.M) and re.search(r"^\|.*(screens|families)", block, re.M)}
        self.assertEqual(set(lorien_city.DIVIDERS), said & set(flets))

        self.assertEqual(flets["22015"]["chimes"], "west")
        self.assertEqual(flets["22015"]["rail"], "low")
        self.assertTrue(flets["22017"]["drapes"])
        self.assertEqual(flets["22017"]["rail"], "")
        self.assertTrue(flets["22035"]["dividers"])
        self.assertEqual(flets["22035"]["rail"], "low")

        for rid, row in flets.items():
            if rid != "22015":
                self.assertNotIn("chimes", row, rid)
            if rid != "22017":
                self.assertNotIn("drapes", row, rid)
            self.assertEqual("dividers" in row, rid in lorien_city.DIVIDERS, rid)

    def test_flets_grown_from_the_great_tree_keep_their_screens(self):
        flets = json.loads((ROOT / "data/house_kit/mallorn_frames.json").read_text(encoding="utf-8"))["flets"]
        blocks = (ROOT / "data/map/rooms/022.txt").read_text(encoding="utf-8").split("\nroom ")
        walls = {}
        for block in blocks:
            rid = re.search(r"^id (\d+)$", block, re.M)
            if rid and rid[1] in flets:
                text = block.partition("\ndescription\n")[2].partition("\n|\n")[0].replace("\n|", " ")
                if "tree is used to create the walls" in text:
                    walls[rid[1]] = text
        self.assertTrue(walls)
        self.assertEqual(set(walls), {rid for rid, row in flets.items() if row.get("living_wall")})
        for rid, text in walls.items():
            row = flets[rid]
            self.assertEqual(row["rail"], "screen")
            self.assertIn(row["living_wall"], text)
            self.assertEqual(lorien_city.LIVING_WALL[rid], row["living_wall"])
            self.assertIn(row["said"], text)
            self.assertEqual(len(row["trunk"]), 2)

    def test_22035_divider_positions_clear_centre_and_ne_ladder(self):
        half_w = 2.65 * 0.75
        for cx, cz, rot_90 in ((-3.8, -1.8, False), (2.6, 2.8, True)):
            hx, hz = (0.12, half_w) if rot_90 else (half_w, 0.12)
            self.assertGreater(cx - hx, -7.5)
            self.assertLess(cx + hx, 7.5)
            self.assertGreater(cz - hz, -7.5)
            self.assertLess(cz + hz, 7.5)
            dx = max(0.0, abs(cx) - hx)
            dz = max(0.0, abs(cz) - hz)
            self.assertGreater((dx * dx + dz * dz) ** 0.5, 1.5, (cx, cz))
            overlaps_ladder = not (cx + hx < 6.4 or cx - hx > 8.0 or cz + hz < -7.9 or cz - hz > -6.1)
            self.assertFalse(overlaps_ladder, (cx, cz))

    def test_the_trunk_trees_leaves_stay_out_of_the_great_library_and_the_hall_of_celeborn(self):
        rooms = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        library = [furnished(item["at"], HELD[item["pieces"][0]]) for item in rooms["mume:9839529"]["hand"]]
        library += [((0.0, 0.0, -2.2), (8.0, 3.2, 2.2))]
        library += [((-8.0, 0.0, side - 0.1), (8.0, 3.1, side + 0.1)) for side in (-7.73, 7.73)]
        library += [((side - 0.1, 0.0, -8.0), (side + 0.1, 3.1, 8.0)) for side in (-7.73, 7.73)]
        hall = [((-7.75, 0.0, -6.95), (7.75, 9.4, 6.95)), ((-2.2, 0.0, 0.0), (2.2, 3.2, 8.0))]
        floor = lorien_parts.HIGH + 4.6
        kept_clear = [(np.add(at, low), np.add(at, high)) for at, boxes in (((-24.0, floor, 8.0), library), ((-8.0, floor, -8.0), hall)) for low, high in boxes]

        trees = city_trees()
        self.assertEqual(trees, lorien_city.tree_rows())
        self.assertEqual([i for i, row in enumerate(trees) if "clear" in row], [0])
        for name in ("mallorn-crown", "mallorn-sprays"):
            points, triangles = leaves(name)
            posed = stood(points, trees[0])
            kept = kept_leaves(posed, triangles, trees[0]["clear"])
            self.assertTrue(cutting(posed, triangles, kept_clear).any(), name)
            self.assertFalse(cutting(posed, triangles[kept], kept_clear).any(), name)

            dropped = triangles[~kept]
            below = [((-15.75, lorien_parts.HIGH, 0.25), (-0.25, lorien_parts.HIGH + 3.2, 15.75))]
            self.assertFalse(cutting(posed, dropped, below).any(), "the storey below keeps its leaves: " + name)
            for x, z in ((-24.0, 8.0), (-8.0, -8.0)):
                dome = [((x - 8.0, floor + 10.0, z - 8.0), (x + 8.0, floor + 30.0, z + 8.0))]
                self.assertGreater(cutting(posed, triangles[kept], dome).sum(), 0.9 * cutting(posed, triangles, dome).sum(), "the leaves overhead stay: " + name)
            for other in trees[1:]:
                self.assertFalse(cutting(stood(points, other), triangles, kept_clear).any(), "a separate tree never reached either room: " + name)


HELD = {"forlond_lore_bookcase": (1.59, 2.26, 0.43), "lorien_reading_table": (1.9, 0.95, 0.9), "m3_elven_chair": (0.8, 1.2, 0.8)}


def furnished(at, size):
    wide, high, deep = size
    return (at[0] - wide / 2, 0.0, at[1] - deep / 2), (at[0] + wide / 2, high, at[1] + deep / 2)


def kept_leaves(points, triangles, boxes):
    """Which triangles of a leaf mesh stay: a clump of joined triangles goes whole when any of them reaches into a box."""
    _, joined = np.unique(np.round(points, 3), axis=0, return_inverse=True)
    joined = joined.reshape(-1)
    parent = list(range(int(joined.max()) + 1))

    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in joined[triangles]:
        parent[root(b)] = root(a)
        parent[root(c)] = root(a)
    clump = np.array([root(a) for a in joined[triangles][:, 0]])
    low, high = points[triangles].min(axis=1), points[triangles].max(axis=1)
    inside = np.zeros(len(triangles), bool)
    for box in boxes:
        inside |= np.all((high >= box[:3]) & (low <= box[3:]), axis=1)
    return ~np.isin(clump, clump[inside])


def city_trees():
    return json.loads((ROOT / "data/house_kit/lorien_city.json").read_text(encoding="utf-8"))["trees"]


def leaves(name):
    surface = part_mesh.read(ROOT / "assets/house_parts/lorien" / f"{name}.glb")[0]
    return np.asarray(surface["vertices"], float), np.asarray(surface["triangles"]).reshape(-1, 3)


def stood(points, row):
    cos, sin = np.cos(row["turn"]), np.sin(row["turn"])
    turned = points @ (np.array(((cos, 0.0, sin), (0.0, 1.0, 0.0), (-sin, 0.0, cos))) * row["size"]).T
    return turned + (row["at"][0], -0.1, row["at"][1])


def cutting(points, triangles, boxes):
    low, high = points[triangles].min(axis=1), points[triangles].max(axis=1)
    found = np.zeros(len(triangles), bool)
    for least, most in boxes:
        found |= np.all((high >= least) & (low <= most), axis=1)
    return found


if __name__ == "__main__":
    unittest.main()
