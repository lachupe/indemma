# reads: world
import gzip
import json
import unittest

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab import havens_halls as halls
from tools.house_lab import havens_small as small
from tools.house_lab import rivendell_landmarks

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


def overlaps(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


def glb_colours(document, binary):
    view = document["bufferViews"][2]
    return np.frombuffer(binary, "<f4", count=document["accessors"][2]["count"] * 4,
                         offset=view["byteOffset"]).reshape(-1, 4)[:, :3]


def glb_triangles(path):
    doc, binary = glb_share_picture.read(path.read_bytes())
    held = [np.frombuffer(binary, "<f4", count=doc["accessors"][i]["count"] * 3, offset=doc["bufferViews"][i]["byteOffset"]).reshape(-1, 3).astype(np.float64) for i in (0, 1)]
    order = np.frombuffer(binary, "<u4", count=doc["accessors"][3]["count"], offset=doc["bufferViews"][3]["byteOffset"])
    return held[0][order].reshape(-1, 3, 3), held[1][order].reshape(-1, 3, 3)


def first_seen(corners, start, way):
    one, other = corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]
    across = np.cross(way, other)
    size = (one * across).sum(1)
    size = np.where(np.abs(size) > 1e-12, size, np.inf)
    away = start - corners[:, 0]
    u = (away * across).sum(1) / size
    turned = np.cross(away, one)
    v = turned @ way / size
    far = (other * turned).sum(1) / size
    far = np.where((u >= 0) & (v >= 0) & (u + v <= 1) & (far > 1e-9) & np.isfinite(size), far, np.inf)
    nearest = int(np.argmin(far))
    return nearest if np.isfinite(far[nearest]) else -1


def wearing(mesh, tone, lean=0.12):
    colours = np.asarray(mesh.cols)[:, :3]
    share = colours / np.maximum(colours.sum(1, keepdims=True), 1e-9)
    points = np.asarray(mesh.verts)[np.all(np.abs(share - tone / tone.sum()) < 1e-6, axis=1) & np.all(np.abs(colours / tone - 1.0) < lean, axis=1)]
    return points * np.array([-1.0, 1.0, -1.0])


class HavensMiniatureHalls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not (WORLD / "frame_land.bin").is_file():
            raise unittest.SkipTest("no baked frame land")
        cls.towns = {half: small.load_havens_data(WORLD, half) for half in small.HALVES}
        cls.kit = json.loads((small.ROOT / "data/house_kit/elven_roofs.json").read_text())
        cls.edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))

    def drawn(self, town, hall, lod=0):
        mesh = small.MeshBuilder()
        place = halls.HallPlace(hall, town["buildings"], town)
        halls.add_hall(mesh, place, lod)
        return mesh, place

    def test_every_kit_roof_of_the_town_stands_with_its_own_facets_ridge_and_gables(self):
        rows = self.edges["frames"]["space:the-grey-havens"]["rooms"]
        for half, town in self.towns.items():
            spec = small.HALVES[half]
            standing = {hall["id"] for hall in town["buildings"]}
            wanted = {room for room in self.kit["roofs"] if room in rows and rows[room][4] == 0
                      and spec["x_min"] <= rows[room][0] + rows[room][2] / 2 <= spec["x_max"] and spec["y_min"] <= rows[room][1] + rows[room][3] / 2 <= spec["y_max"]}
            self.assertLessEqual(wanted, standing)
            for hall in town["buildings"]:
                if not hall["roof"]["slopes"]:
                    continue
                plan = self.kit["roofs"][hall["id"]]
                plans = [plan["placements"], plan.get("joined", {}).get("placements", [])]
                strips = sum(len(held) for held in hall["roof"]["slopes"].values())
                self.assertIn(strips, [sum(p["part"] == "roof_plane" for p in held) for held in plans], hall["id"])
                mesh, place = self.drawn(town, hall)
                points = np.asarray(mesh.verts) * np.array([-1.0, 1.0, -1.0])
                for side, held in hall["roof"]["slopes"].items():
                    self.assertGreaterEqual(len(held), 4, "a kit roof is curved in several facets")
                    for strip in held:
                        for u, y in zip(strip["u"], strip["y"], strict=True):
                            for v in strip["v"]:
                                self.assertLess(np.abs(points - place.on(side, u, v, y)).sum(1).min(), 1e-6, (hall["id"], side, u))
                for end in hall["roof"]["gables"]:
                    if hall["beside"].get(end):
                        continue
                    lights = [light for light in hall["roof"]["lights"] if light["side"] == end]
                    for light in lights:
                        spot = place.on(end, light["out"], light["along"], light["head"])
                        self.assertLess(np.abs(wearing(mesh, halls.TRIM) - spot).sum(1).min(), 0.06, (hall["id"], end))

    def test_doors_stand_where_the_town_shows_a_way_and_no_hidden_way_is_given_away(self):
        for town in self.towns.values():
            for hall in town["buildings"]:
                mesh, place = self.drawn(town, hall)
                leaves = wearing(mesh, halls.LEAF)
                shown = set()
                for storey in hall["storeys"]:
                    for door in storey["doors"]:
                        across = place.bays(door["side"], hall["storeys"].index(storey))
                        if any(low <= door["at"] * place.wide(door["side"]) <= high for low, high in across):
                            shown.add(door["side"])
                for side in halls.SIDES:
                    ox, oz = halls.SIDES[side]
                    line = place.on(side, place.half[side], 0.0, 0.0)
                    beyond = (leaves[:, 0] - line[0]) * ox + (leaves[:, 2] - line[2]) * oz > 0.0 if len(leaves) else np.zeros(0)
                    self.assertEqual(bool(np.any(beyond)), side in shown, (hall["id"], side))
                rooms = {storey["room"] for storey in hall["storeys"]}
                for edge in self.edges["edges"]:
                    if edge.get("discovery", {}).get("secret") and rooms & {edge.get("a"), edge.get("b")}:
                        own, other = ("a", "b") if edge["a"] in rooms else ("b", "a")
                        self.assertFalse([door for storey in hall["storeys"] for door in storey["doors"] if storey["room"] == edge[own] and door["to"] == edge[other]], edge["key"])

    def test_the_lighthouse_is_the_tallest_and_everything_stays_on_the_socket(self):
        for half, town in self.towns.items():
            for lod in range(3):
                mesh = small.build_lod(town, lod)
                points = np.asarray(mesh.verts)
                self.assertLessEqual(np.abs(points[:, [0, 2]]).max(), small.BED_HALF + 1e-6)
                self.assertGreaterEqual(points[:, 1].min(), -1e-6)
                _, _, _, base, height = small.lighthouse_geometry(town)
                self.assertAlmostEqual(points[:, 1].max(), base + height, places=5, msg=(half, lod))

    def test_a_rebuild_gives_the_same_mesh(self):
        for half in small.HALVES:
            again = small.load_havens_data(WORLD, half)
            for lod in range(3):
                one, other = small.build_lod(self.towns[half], lod), small.build_lod(again, lod)
                self.assertEqual((one.verts, one.norms, one.cols, one.indices), (other.verts, other.norms, other.cols, other.indices))

    def test_the_levels_keep_one_outline_and_one_tone(self):
        for half, town in self.towns.items():
            near, middle = (small.build_lod(town, lod) for lod in (0, 1))
            for hall in town["buildings"]:
                whole, _ = self.drawn(town, hall)
                less, _ = self.drawn(town, hall, 1)
                for axis in range(3):
                    a, b = np.asarray(whole.verts)[:, axis], np.asarray(less.verts)[:, axis]
                    self.assertLess(max(abs(a.max() - b.max()), abs(a.min() - b.min())), 0.1, (half, hall["id"], axis))
            self.assertLess(middle.tri_count(), near.tri_count())


class HavensMiniatureSurfaces(unittest.TestCase):
    def test_installed_models_face_outward_and_hold_no_flat_triangle(self):
        for half in small.HALVES:
            for suffix in ("", "_LOD1", "_LOD2"):
                corners, normals = glb_triangles(OUT / f"havens_{half}{suffix}.glb")
                turned = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
                size = np.linalg.norm(turned, axis=1)
                self.assertGreater(size.min(), 1e-6, (half, suffix))
                turned /= size[:, None]
                self.assertGreater((turned[:, None, :] * normals).sum(2).min(), 0.0, (half, suffix))
                dice = np.random.default_rng(7)
                seen = backs = 0
                for _ in range(500):
                    round_way, down = dice.uniform(0.0, 2.0 * np.pi), np.radians(dice.uniform(8.0, 75.0))
                    way = -np.array([np.cos(round_way) * np.cos(down), np.sin(down), np.sin(round_way) * np.cos(down)])
                    target = np.array([dice.uniform(-4.6, 4.6), dice.uniform(0.0, 0.9), dice.uniform(-4.6, 4.6)])
                    hit = first_seen(corners, target - way * 20.0, way)
                    if hit >= 0:
                        seen += 1
                        backs += turned[hit] @ way > 1e-6
                self.assertGreater(seen, 250)
                self.assertLessEqual(backs, seen * 0.01, (half, suffix, "a wall or roof shows its back"))


class HavensMiniatureLandmarks(unittest.TestCase):
    def test_installed_lods_keep_lighthouse_and_glazed_roof_colours_within_budget(self):
        roofs = json.loads((small.ROOT / "data/house_kit/elven_roofs.json").read_text())["roofs"]
        stand_ins = json.loads((small.ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        assets = {}
        for half, space in small.LIGHTHOUSE_SPACES.items():
            previous = float("inf")
            for lod, suffix in enumerate(("", "_LOD1", "_LOD2")):
                path = OUT / f"havens_{half}{suffix}.glb"
                doc, binary = glb_share_picture.read(path.read_bytes())
                extras = doc["asset"]["extras"]
                self.assertEqual(extras["lighthouse"], space)
                self.assertEqual(extras["vessels"], small.harbour_vessels_meta(half))
                self.assertEqual(len(doc["meshes"][0]["primitives"]), 1)
                count = doc["accessors"][3]["count"] // 3
                self.assertLess(count, previous, path.name)
                previous = count
                self.assertLessEqual(count, (small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT)[lod])
                colours = glb_colours(doc, binary)
                self.assertTrue(np.any(np.all(np.isclose(colours, small.havens_beacons.CRYSTAL), axis=1)), path.name)
                if lod < 2:
                    wanted_colours = (
                        (small.WHITE_SHIP, small.SAIL_WHITE, small.SHIP_GOLD)
                        if half == "harlond"
                        else (small.SAIL_CREAM, small.BOAT_WOOD, small.WHITE_SHIP, small.SHIP_PATCH)
                    )
                    for col in wanted_colours:
                        self.assertTrue(np.any(np.all(np.isclose(colours, col), axis=1)), (path.name, col))
                res_path = f"res://assets/house_parts/small_towns/{path.name}"
                self.assertEqual(stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, "block"), path.name)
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

    def test_harbour_vessels_sit_clear_of_lighthouses_buildings_and_stay_inside_bed(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        for half in small.LIGHTHOUSE_SPACES:
            data = small.load_havens_data(WORLD, half)
            lcx, lcz, lrad, _, _ = small.lighthouse_geometry(data)
            tower = (lcx - lrad, lcz - lrad, lcx + lrad, lcz + lrad)
            specs = small.harbour_vessel_specs(half)
            quays_by_id = {}
            for q in data["quays"]:
                qx0, qz0 = small.town_to_bed(data, q["x0"], q["z0"])
                qx1, qz1 = small.town_to_bed(data, q["x1"], q["z1"])
                quays_by_id[q["id"]] = (qx0, qz0, qx1, qz1)
            for v in specs["water"]:
                hx = v["half_beam"] if v["axis"] == "z" else v["half_len"]
                hz = v["half_len"] if v["axis"] == "z" else v["half_beam"]
                box = (v["cx"] - hx, v["cz"] - hz, v["cx"] + hx, v["cz"] + hz)
                self.assertGreaterEqual(box[0], -small.BED_HALF, (half, v["name"]))
                self.assertLessEqual(box[2], small.BED_HALF, (half, v["name"]))
                self.assertGreaterEqual(box[1], -small.BED_HALF, (half, v["name"]))
                self.assertLessEqual(box[3], small.BED_HALF, (half, v["name"]))
                self.assertFalse(overlaps(tower, box), (half, v["name"]))
                for x in np.linspace(box[0], box[2], 5):
                    for z in np.linspace(box[1], box[3], 5):
                        tx, tz = small.bed_to_town(data, float(x), float(z))
                        self.assertEqual(small.sample_frame_land(data["fl"], tx, tz)[2], 2, (half, v["name"], x, z))
                for b in data["buildings"]:
                    x0, z0, x1, z1, *_ = small.hall_parts(b, data)
                    self.assertFalse(overlaps(box, (x0 - .05, z0 - .05, x1 + .05, z1 + .05)), (half, v["name"], b["id"]))
                for qid, qbox in quays_by_id.items():
                    self.assertFalse(overlaps(box, qbox), (half, v["name"], qid))
            for v in specs["quay"]:
                hx = v["half_beam"] if v["axis"] == "z" else v["half_len"]
                hz = v["half_len"] if v["axis"] == "z" else v["half_beam"]
                box = (v["cx"] - hx, v["cz"] - hz, v["cx"] + hx, v["cz"] + hz)
                qbox = quays_by_id[v["quay_id"]]
                self.assertTrue(
                    qbox[0] < box[0] < box[2] < qbox[2] and qbox[1] < box[1] < box[3] < qbox[3],
                    (half, v["name"], box, qbox),
                )
            if half == "forlond":
                qy29 = small._quay_top(data, "1729")
                r29 = specs["quay"][1]
                for lod, offsets in ((0, (-0.22, -0.11, 0.0, 0.11, 0.22)), (1, (-0.20, 0.0, 0.20))):
                    mesh = small.build_lod(data, lod)
                    verts = np.asarray(mesh.verts, dtype=np.float64)
                    bed_x = -verts[:, 0]
                    bed_y = verts[:, 1]
                    bed_z = -verts[:, 2]
                    for dx in offsets:
                        rx = r29["cx"] + dx
                        for sz in (-1.0, 1.0):
                            hit = np.any(
                                (np.abs(bed_x - rx) <= 0.02)
                                & (bed_y >= qy29 + 0.039)
                                & (bed_y <= qy29 + 0.076)
                                & (sz * (bed_z - r29["cz"]) >= 0.035)
                                & (sz * (bed_z - r29["cz"]) <= 0.105)
                            )
                            self.assertTrue(hit, f"1729 LOD{lod} missing crosspiece dx={dx} sz={sz}")


if __name__ == "__main__":
    unittest.main()
