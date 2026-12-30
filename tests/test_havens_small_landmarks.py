# reads: world
import gzip
import json
import unittest
import zlib
from unittest import mock

import numpy as np
from PIL import Image

from bake.shared import world_io
from tools import gem_fit
from tools.blender import glb_share_picture
from tools.house_lab import havens_halls as halls
from tools.house_lab import havens_small as small
from tools.house_lab import rivendell_landmarks, small_ruts

WORLD = small.ROOT / "data/world"
OUT = small.ROOT / "assets/house_parts/small_towns"


CELL = small.CELL
PAINTED_RUT = 0.42
GATE_ROOMS = {"forlond": ("146", (50, -75), "S"), "harlond": ("1122", (62, -76), "W")}
FACING = {"N": (0.0, 1.0), "S": (0.0, -1.0), "E": (1.0, 0.0), "W": (-1.0, 0.0)}


def ground_part(doc):
    return next(part for part in doc["meshes"][0]["primitives"] if doc["materials"][part["material"]]["name"] == small.small_ground.MATERIAL)


def accessor(doc, binary, number):
    held = doc["accessors"][number]
    view = doc["bufferViews"][held["bufferView"]]
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[held["type"]]
    kind = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[held["componentType"]]
    start = view.get("byteOffset", 0) + held.get("byteOffset", 0)
    return np.frombuffer(binary, kind, held["count"] * wide, start).reshape(held["count"], wide)


def gem_row(half):
    layer = json.loads((small.ROOT / "data/overlays/gems_hand.json").read_text())
    return next(row for held in layer.values() if isinstance(held, list) for row in held if row["id"] == f"gem.grey-havens-{half}")


def bed_centre(row):
    offset = row.get("offset", (0.0, 0.0))
    return np.array([sum(cell[k] for cell in row["cells"]) / len(row["cells"]) + offset[k] / CELL for k in (0, 1)])


def world_places(half, points):
    return bed_centre(gem_row(half)) + np.asarray(points)[:, [0, 2]] * np.array([-1.0, 1.0]) / CELL


def painted_way(spot):
    paint = json.loads((WORLD / "world.json").read_text())["surface"]["paint"]
    ways = paint["ways"]
    points = np.frombuffer(zlib.decompress((WORLD / ways["file"]).read_bytes()), np.uint8).reshape(ways["height"], ways["width"], 4).astype(float)
    west, north = paint["cells"][0], paint["cells"][3]
    i = (spot[0] - west + 0.5) * ways["per_cell"] - 0.5
    j = (north + 0.5 - spot[1]) * ways["per_cell"] - 0.5
    a, b = int(i), int(j)
    corners = points[b:b + 2, a:a + 2]
    mixed = sum(corners[dj, di] * (1 - abs(j - b - dj)) * (1 - abs(i - a - di)) for dj in (0, 1) for di in (0, 1))
    return float(np.hypot(*((mixed[:2] - 128.0) / 16.0))), float(mixed[2] / 32.0)


def mapped_rooms():
    if not gem_fit.world_ready():
        raise unittest.SkipTest("no baked world")
    return gem_fit.load_rooms()[0]


def rooms_under(rooms, low, high):
    return sorted({i for i, room in rooms.items()
                   if np.any((np.minimum(high[:, 0], room["rect"][0] + room["rect"][2]) - np.maximum(low[:, 0], room["rect"][0]) > 1e-6)
                             & (np.minimum(high[:, 1], room["rect"][1] + room["rect"][3]) - np.maximum(low[:, 1], room["rect"][1]) > 1e-6))})


def overlaps(a, b):
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


def glb_colours(document, binary):
    view = document["bufferViews"][2]
    return np.frombuffer(binary, "<f4", count=document["accessors"][2]["count"] * 4,
                         offset=view["byteOffset"]).reshape(-1, 4)[:, :3]


def glb_triangles(path):
    _, spots, ways, _, faces = small.small_ground.read_glb(path.read_bytes())
    return spots[faces].astype(np.float64), ways[faces].astype(np.float64)


def glb_shades(path):
    _, _, _, tones, faces = small.small_ground.read_glb(path.read_bytes())
    return tones[faces[:, 0], :3]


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
        cls.rooms = mapped_rooms()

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
                plan = self.kit["roofs"].get(hall["id"], {})
                joined = plan.get("joined", {})
                if hall["beside"] and hall["beside"] == joined.get("beside"):
                    plan = {**plan, **joined}
                placements = plan.get("placements", [])
                decks = {row["key"].removeprefix("deck/") for row in placements if row["part"] == "gable_deck"}
                galleries = {side for side, gable in hall["roof"]["gables"].items()
                             if any(row["part"] == "gable_deck" for row in gable.get("gallery", []))}
                self.assertEqual(galleries, decks, hall["id"])
                strips = sum(len(held) for held in hall["roof"]["slopes"].values())
                self.assertEqual(strips, sum(p["part"] == "roof_plane" for p in placements), hall["id"])
                if not strips:
                    continue
                mesh, place = self.drawn(town, hall)
                points = np.asarray(mesh.verts) * np.array([-1.0, 1.0, -1.0])
                ridge = hall["roof"]["ridge"]
                self.assertGreater(ridge["crest"], ridge["y"])
                for end in ridge["v"]:
                    x, z = (end, 0.0) if ridge["axis"] == 0 else (0.0, end)
                    spot = place.at(x, ridge["crest"], z)
                    self.assertLess(np.abs(points - spot).sum(1).min(), 1e-6, hall["id"])
                for side, held in hall["roof"]["slopes"].items():
                    self.assertGreaterEqual(len(held), 4, "a kit roof is curved in several facets")
                    for strip in held:
                        for u, y in zip(strip["u"], strip["y"], strict=True):
                            for v in strip["v"]:
                                self.assertLess(np.abs(points - place.on(side, u, v, y)).sum(1).min(), 1e-6, (hall["id"], side, u))
                for end in hall["roof"]["gables"]:
                    if hall["beside"].get(end):
                        continue
                    gable = hall["roof"]["gables"][end]
                    for row in gable.get("gallery", []):
                        if row["part"] == "gable_deck":
                            self.assertLess(gable["out"], place.half[end])
                        depth, along = halls.out_and_along(end, row["origin"])
                        w, h, d = (length / 2 for length in row["size"])
                        spot = place.on(end, depth + d, along + w, row["origin"][1] + h)
                        self.assertLess(np.abs(points - spot).sum(1).min(), 1e-6, row["key"])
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

    def test_the_lighthouse_is_the_tallest_and_the_town_keeps_to_its_free_ground(self):
        for half, town in self.towns.items():
            for lod in range(3):
                mesh = small.build_lod(town, lod)
                points, town_only = np.asarray(mesh.verts), small.MeshBuilder()
                for name, draw in small.lod_parts(town, lod):
                    if name != "approach":
                        draw(town_only)
                world = world_places(half, np.asarray(town_only.verts)).reshape(-1, 3, 2)
                self.assertEqual(rooms_under(self.rooms, world.min(1), world.max(1)), [], (half, lod, "the town stands on a mapped room"))
                self.assertGreaterEqual(points[:, 1].min(), town["spec"]["sea_bed"] - 1e-6)
                _, _, _, base, height = small.lighthouse_geometry(town)
                self.assertAlmostEqual(points[:, 1].max(), base + height, places=5, msg=(half, lod))

    def test_the_cart_track_runs_from_the_real_one_to_the_gate(self):
        town = self.towns["forlond"]
        land, _, line = town["approach"]
        self.assertIsNone(self.towns["harlond"]["approach"])
        self.assertLess(abs(line[-1][1]) - town["spec"]["front"], 0.15)
        for lod in (0, 1):
            track = small.MeshBuilder()
            small.add_approach(track, town, lod)
            points = np.asarray(track.verts) * np.array([-1.0, 1.0, -1.0])
            above = points[:, 1] - np.array([land(float(x), float(z)) for x, _, z in points])
            self.assertGreaterEqual(above.min(), -small.small_ways.SUNK - 1e-6)
            self.assertLessEqual(above.max(), small.small_ways.LIFT + 1e-6)
            world = world_places("forlond", np.asarray(track.verts)).reshape(-1, 3, 2)
            self.assertEqual(rooms_under(self.rooms, world.min(1), world.max(1)), ["146"], "the track lies in the room before the gate only")

    def test_the_cart_track_takes_over_the_real_ones_ruts_where_it_starts(self):
        town = self.towns["forlond"]
        land, _, line = town["approach"]
        spots = small.small_ways.curved(line, 0.5)
        start, wide = spots[0][:2], spots[0][2]
        way = spots[1][:2] - start
        side = np.array([-way[1], way[0]]) / np.linalg.norm(way)
        for turn in (-1.0, 1.0):
            x, z = start + side * turn * small_ruts.GAUGE * wide
            off, half = painted_way(bed_centre(gem_row("forlond")) + np.array([x, -z]) / CELL)
            self.assertAlmostEqual(off / half, PAINTED_RUT, delta=0.1, msg=turn)
        track = small.MeshBuilder()
        small.add_approach(track, town, 0)
        points = np.asarray(track.verts) * np.array([-1.0, 1.0, -1.0])
        for turn in (-1.0, 1.0):
            x, z = start + side * turn * small_ruts.GAUGE * wide
            near = points[np.hypot(points[:, 0] - x, points[:, 2] - z) < 1e-4]
            self.assertTrue(len(near), turn)
            self.assertAlmostEqual(near[0, 1] - land(float(x), float(z)), small.small_ways.LIFT, places=5, msg=turn)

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
                    self.assertLess(max(abs(a.max() - b.max()), abs(a.min() - b.min())), 0.12 * town["spec"]["unit"], (half, hall["id"], axis))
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
                low, high = corners.reshape(-1, 3).min(0), corners.reshape(-1, 3).max(0)
                for _ in range(900):
                    round_way, down = dice.uniform(0.0, 2.0 * np.pi), np.radians(dice.uniform(8.0, 75.0))
                    way = -np.array([np.cos(round_way) * np.cos(down), np.sin(down), np.sin(round_way) * np.cos(down)])
                    target = np.array([dice.uniform(low[0], high[0]), dice.uniform(0.3, 1.5), dice.uniform(low[2], high[2])])
                    hit = first_seen(corners, target - way * 60.0, way)
                    if hit >= 0:
                        seen += 1
                        backs += turned[hit] @ way > 1e-6
                self.assertGreater(seen, 250)
                self.assertLessEqual(backs, seen * 0.01, (half, suffix, "a wall or roof shows its back"))
                seen = backs = 0
                for _ in range(900):
                    round_way, down = dice.uniform(0.0, 2.0 * np.pi), np.radians(dice.uniform(0.0, 20.0))
                    way = -np.array([np.cos(round_way) * np.cos(down), np.sin(down), np.sin(round_way) * np.cos(down)])
                    target = np.array([dice.uniform(low[0], high[0]), dice.uniform(small.HALVES[half]["sea_bed"] * 0.6, 0.3), dice.uniform(low[2], high[2])])
                    hit = first_seen(corners, target - way * 60.0, way)
                    if hit >= 0:
                        seen += 1
                        backs += turned[hit] @ way > 1e-6
                self.assertGreater(seen, 250)
                self.assertLessEqual(backs, seen * 0.01, (half, suffix, "a wall foot or quay wall is open"))


class ForlondTrackIsTwoRuts(unittest.TestCase):
    def test_nothing_lies_between_the_ruts(self):
        line = small.APPROACHES["forlond"][1]
        spine = np.array([p[:2] for p in small.small_ways.curved(line, 0.05)])
        for suffix in ("", "_LOD1"):
            doc, binary = glb_share_picture.read((OUT / f"havens_forlond{suffix}.glb").read_bytes())
            part = ground_part(doc)
            places = accessor(doc, binary, part["attributes"]["POSITION"]).astype(float) * [-1.0, 1.0, -1.0]
            corners = places[accessor(doc, binary, part["indices"]).ravel()].reshape(-1, 3, 3)[:, :, [0, 2]]
            sides = []
            for triangle in corners:
                signed = []
                for spot in [*triangle, triangle.mean(axis=0)]:
                    away = np.linalg.norm(spine - spot, axis=1)
                    near = min(max(int(np.argmin(away)), 1), len(spine) - 2)
                    way = spine[near + 1] - spine[near - 1]
                    signed.append(float(np.sign((spot - spine[near]) @ [-way[1], way[0]]) * away.min()))
                self.assertGreater(min(abs(value) for value in signed), 0.5 * small_ruts.INNER * line[0][2], suffix)
                self.assertEqual(len({value > 0 for value in signed}), 1, suffix)
                sides.append(signed[0] > 0)
            self.assertEqual(set(sides), {False, True})

    def test_the_ruts_carry_the_earth_picture_with_ragged_edges(self):
        for suffix in ("", "_LOD1"):
            path = OUT / f"havens_forlond{suffix}.glb"
            doc, binary = glb_share_picture.read(path.read_bytes())
            part = ground_part(doc)
            material = doc["materials"][part["material"]]
            self.assertEqual(material["alphaMode"], "MASK")
            picture = material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
            held = path.parent / doc["images"][doc["textures"][picture]["source"]]["uri"]
            self.assertTrue(held.is_file())
            places = accessor(doc, binary, part["attributes"]["TEXCOORD_0"])
            self.assertEqual(len(places), doc["accessors"][part["attributes"]["POSITION"]]["count"])
            with Image.open(held) as image:
                alpha = np.asarray(image.convert("RGBA"))[:, :, 3] >= 255 * material["alphaCutoff"]
            columns = np.split(alpha, small_ruts.COLUMNS, axis=1)
            for column in columns:
                self.assertFalse(column[:, 0].any() or column[:, -1].any())
            widths = columns[0].sum(axis=1)
            self.assertGreater(widths.min(), 0)
            self.assertGreater(widths.std(), 0.05 * widths.mean())
            for lead in columns[1:]:
                self.assertFalse(lead[0].any(), "the first rows leave the road's own ruts showing")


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
                parts = doc["meshes"][0]["primitives"]
                named = [doc["materials"][part["material"]]["name"] for part in parts]
                track = [small.small_ground.MATERIAL] if half == "forlond" and lod < 2 else []
                self.assertEqual(named, ["HavensSmall", *track], "the game leaves the town ground's own colour alone")
                count = sum(doc["accessors"][part["indices"]]["count"] for part in parts) // 3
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
            heights[half] = height / data["spec"]["unit"]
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

    def test_harbour_vessels_sit_clear_of_lighthouses_buildings_and_quays_on_free_water(self):
        rooms = mapped_rooms()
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
                corners = bed_centre(gem_row(half)) + np.array([[box[0], -box[3]], [box[2], -box[1]]]) / CELL
                self.assertEqual(rooms_under(rooms, corners[:1], corners[1:]), [], (half, v["name"]))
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
                qy29, grow = data["spec"]["quay_top"], data["grow"]
                r29 = specs["quay"][1]
                for lod, offsets in ((0, (-0.22, -0.11, 0.0, 0.11, 0.22)), (1, (-0.20, 0.0, 0.20))):
                    mesh = small.build_lod(data, lod)
                    verts = np.asarray(mesh.verts, dtype=np.float64)
                    bed_x = -verts[:, 0]
                    bed_y = verts[:, 1]
                    bed_z = -verts[:, 2]
                    for dx in offsets:
                        rx = r29["cx"] + dx * grow
                        for sz in (-1.0, 1.0):
                            hit = np.any(
                                (np.abs(bed_x - rx) <= 0.02 * grow)
                                & (bed_y >= qy29 + 0.039 * grow)
                                & (bed_y <= qy29 + 0.076 * grow)
                                & (sz * (bed_z - r29["cz"]) >= 0.035 * grow)
                                & (sz * (bed_z - r29["cz"]) <= 0.105 * grow)
                            )
                            self.assertTrue(hit, f"1729 LOD{lod} missing crosspiece dx={dx} sz={sz}")


class HavensMiniatureSites(unittest.TestCase):
    def test_the_bed_the_piece_and_the_row_agree(self):
        pieces = json.loads((small.ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
        for half, spec in small.HALVES.items():
            row, piece = gem_row(half), pieces[f"havens_{half}_small"]
            self.assertEqual(row["size"], list(spec["bed"]))
            self.assertEqual(piece["gem"]["size"], list(spec["bed"]))
            corners, _ = glb_triangles(OUT / f"havens_{half}.glb")
            size = np.ptp(corners.reshape(-1, 3), axis=0)
            for name, value in zip(("width", "height", "depth"), size, strict=True):
                self.assertAlmostEqual(piece.get("whole", piece)[name], value, places=2, msg=(half, name))

    def test_the_check_fails_when_the_land_under_a_road_has_moved(self):
        for half, (gem, _line) in small.APPROACHES.items():
            with mock.patch.object(small.small_ground, "land_moved", return_value="the land moved") as moved:
                self.assertEqual(1, small.check_existing(OUT, half, WORLD))
            world, asked, marks = moved.call_args.args
            self.assertEqual((WORLD, gem), (world, asked))
            self.assertTrue(marks, half)

    def test_the_gate_faces_its_room_and_stands_at_the_shared_side(self):
        for half, (room, cell, way_in) in GATE_ROOMS.items():
            row, spec = gem_row(half), small.HALVES[half]
            entry, = row["exits"]
            self.assertEqual(entry["key"].split()[0], room)
            side = {"S": "N", "W": "E"}[way_in]
            self.assertEqual(entry["side"], side)
            out = np.array(FACING[side])
            line = float(np.dot(np.array(cell) - out / 2, out))
            along = np.array([out[1], out[0]])
            for suffix in ("", "_LOD1", "_LOD2"):
                corners, normals = glb_triangles(OUT / f"havens_{half}{suffix}.glb")
                shades = glb_shades(OUT / f"havens_{half}{suffix}.glb")
                facing = normals[:, 0][:, [0, 2]] * np.array([-1.0, 1.0]) @ out

                def plates(tone, seen, corners=corners, shades=shades):
                    return corners[np.all(np.isclose(shades, tone, atol=1e-5), axis=1) & seen].reshape(-1, 3)

                leaf = plates(spec["gate"]["outer"], facing > 0.99)
                within = plates(spec["gate"]["leaf"], facing < -0.99)
                lines = plates(spec["gate"]["line"], facing > 0.99)
                self.assertGreater(len(leaf), 0, (half, suffix))
                self.assertGreater(len(within), 0, (half, suffix, "the inner face is wood"))
                self.assertGreater(len(lines), 0, (half, suffix, "silver on the outer face"))
                self.assertLess((world_places(half, within) @ out).max(), (world_places(half, leaf) @ out).max(), (half, suffix))
                self.assertLess((world_places(half, leaf) @ out).max(), (world_places(half, lines) @ out).max(), (half, suffix))
                if half == "forlond":
                    front = leaf.min(0), leaf.max(0)
                    inward = np.array([out[0], 0.0, -out[1]])
                    for across in np.linspace(front[0][0] + 0.3, front[1][0] - 0.3, 12):
                        for y in np.linspace(0.3, front[1][1] * 0.5, 6):
                            hit = first_seen(corners, np.array([across, y, front[1][2]]) - inward * 5.0, inward)
                            self.assertTrue(any(np.allclose(shades[hit], spec["gate"][part], atol=1e-5) for part in ("outer", "band", "line", "post")),
                                            (suffix, across, y, shades[hit], "146 sees a huge, iron gate"))
                    self.assertLess(np.ptp(spec["gate"]["outer"]), 0.05)
                    self.assertLess(spec["gate"]["outer"].max(), 0.3)
                places = world_places(half, leaf)
                gap = (line - places @ out) * CELL
                self.assertTrue(np.all((gap >= 0.0) & (gap <= 1.5)), (half, suffix, gap.min(), gap.max()))
                aside = (places - np.array(cell)) @ along * CELL
                self.assertLess(np.abs(aside).max(), CELL / 2, (half, suffix))
                middle = (world_places(half, leaf) - bed_centre(row)) @ along * CELL
                self.assertAlmostEqual((middle.min() + middle.max()) / 2, entry["at"], places=2, msg=(half, suffix))

    def test_no_ground_plate_and_no_painted_water_come_with_the_town(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        for half in small.HALVES:
            town = small.load_havens_data(WORLD, half)
            top = town["spec"]["quay_top"]
            held = [row["rect"] for row in town["paved"]]
            streets = [small.rect_to_bed(town, row["rect"]) for row in town["grounds"] if not row["housed"] and not row["wet"]]
            gardens = []
            if town["spec"]["gardens"]:
                west, south, east, north = (v * CELL for v in town["spec"]["gardens"])
                gardens = [small.rect_to_bed(town, (west, -north, east, -south))]
            gx, gz = town["spec"]["gate_bed"]
            opening = town["spec"]["gate"]["half"] + town["spec"]["gate"]["tower"]

            def enclosed(x, z, held=held):
                return all(any(b < z < d and (a > x if way > 0 else c < x) for a, b, c, d in held) for way in (-1, 1)) and all(
                    any(a < x < c and (b > z if way > 0 else d < z) for a, b, c, d in held) for way in (-1, 1))

            for lod in (0, 1):
                for name, draw in small.lod_parts(town, lod):
                    mesh = small.MeshBuilder()
                    draw(mesh)
                    if not mesh.verts:
                        continue
                    points = (np.asarray(mesh.verts) * np.array([-1.0, 1.0, -1.0])).reshape(-1, 3, 3)
                    shades = np.asarray(mesh.cols)[:, :3].reshape(-1, 3, 3)[:, 0]
                    turned = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
                    size = np.linalg.norm(turned, axis=1)
                    flat = (turned[:, 1] / size > 0.9) & (points[:, :, 1].max(1) <= top + 0.02)
                    blue = flat & (shades[:, 2] > shades[:, 0] + 0.05)
                    basins = len([room for room in small.FOUNTAINS if room in town["rooms"]]) * (0.3 * town["spec"]["unit"]) ** 2
                    self.assertLessEqual(size[blue].sum() / 2, basins + 1e-6, (half, lod, name, "water painted beyond a fountain's basin"))
                    if name not in ("paving", "streets", "green", "quays"):
                        continue
                    for x, _, z in points[flat].mean(1):
                        on_quay = any(a - 0.4 < x < c + 0.4 and b - 0.4 < z < d + 0.4 for a, b, c, d in held)
                        on_street = any(a <= x <= c and b <= z <= d for a, b, c, d in streets)
                        in_garden = any(a < x < c and b < z < d for a, b, c, d in gardens) or (gardens and enclosed(x, z))
                        across = abs((z - gz) if town["gate_side"] == "east" else (x - gx))
                        self.assertTrue(on_quay or on_street or in_garden or across < opening, (half, lod, name, x, z))

    def test_every_foot_reaches_the_land_or_the_sea_floor(self):
        if not (WORLD / "frame_land.bin").is_file():
            self.skipTest("no baked frame land")
        rooms = mapped_rooms()
        meta = json.loads((WORLD / "world.json").read_text())
        fine, box = world_io.read_fine_grid(WORLD, meta).astype(np.float64), meta["box"]
        per = fine.shape[1] // meta["surface"]["mask"]["width"]
        open_feet = []
        for half, (room, _, _) in GATE_ROOMS.items():
            town, row = small.load_havens_data(WORLD, half), gem_row(half)
            half_bed = np.array(row["size"]) / 2
            for lod in range(3):
                whole, footed = small.build_lod(town, lod), small.MeshBuilder()
                for name, draw in small.lod_parts(town, lod):
                    if name not in ("vessels", "lamps", "green"):
                        draw(footed)
                corners, points = (np.asarray(mesh.verts).reshape(-1, 3, 3) for mesh in (whole, footed))
                turned = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
                turned /= np.linalg.norm(turned, axis=1)[:, None]
                low = points[:, :, 1].min(1)
                standing = (np.abs(turned[:, 1]) < 0.3) & (low <= small.STREET_TOP) & ((np.abs(points[:, :, [0, 2]]) - half_bed).max(2).max(1) > -0.2)
                looked = 0
                for corner, facing, foot in zip(points[standing], turned[standing], low[standing], strict=True):
                    ends = corner[corner[:, 1] <= foot + 1e-6]
                    for spot in (ends * 0.98 + ends.mean(0) * 0.02 if len(ends) > 1 else ends):
                        if np.all(np.abs(spot[[0, 2]]) < half_bed):
                            continue
                        place = world_places(half, spot[None])[0]
                        u, v = (place[0] - box["west"] + 0.5) * per - 0.5, (box["north"] + 0.5 - place[1]) * per - 0.5
                        i, j = int(np.floor(u)), int(np.floor(v))
                        a, b = u - i, v - j
                        land = (fine[j, i] * (1 - a) + fine[j, i + 1] * a) * (1 - b) + (fine[j + 1, i] * (1 - a) + fine[j + 1, i + 1] * a) * b - rooms[room]["f"]
                        looked += 1
                        if foot <= land + 0.01:
                            continue
                        way = -np.array([facing[0], 0.0, facing[2]]) / np.hypot(facing[0], facing[2])
                        start = np.array([spot[0], land + 0.01, spot[2]]) - way * 1.5
                        hit = first_seen(corners, start, way)
                        far = np.inf if hit < 0 else (corners[hit][0] - start) @ np.cross(corners[hit][1] - corners[hit][0], corners[hit][2] - corners[hit][0]) / (
                            way @ np.cross(corners[hit][1] - corners[hit][0], corners[hit][2] - corners[hit][0]))
                        if far >= 1.5 + 0.2:
                            open_feet.append((round(float(foot - land), 2), half, lod, *place.round(2).tolist()))
                self.assertGreater(looked, 20, (half, lod))
        self.assertEqual(len(open_feet), 0, f"feet with air below, widest first (gap, town, level, cell x, cell y): {sorted(open_feet, reverse=True)[:12]}")

    def test_the_harbour_reaches_down_into_the_sea(self):
        for half, spec in small.HALVES.items():
            self.assertLess(spec["sea_bed"], spec["sea"] - 1.0)
            self.assertLess(spec["sea"], spec["quay_top"])
            corners, _ = glb_triangles(OUT / f"havens_{half}.glb")
            self.assertAlmostEqual(corners[:, :, 1].min(), spec["sea_bed"], places=4)
            rows = gem_row(half)["size"]
            beyond = np.abs(corners.reshape(-1, 3)[:, [0, 2]]) - np.array(rows) / 2
            self.assertGreater(beyond.max(), 2.0, (half, "quays stand past the bed over the sea"))

    def test_harlond_restores_vineyard_home_planted_beds_within_budget(self):
        data = small.load_havens_data(WORLD, "harlond")
        for rid in small.PLANTED:
            self.assertIn(rid, data["rooms"], rid)
        for rid in ("119419", "1695"):
            self.assertEqual(small.ground_at(data, rid), data["spec"]["quay_top"], rid)
        mesh = small.MeshBuilder()
        small.add_green(mesh, data, 0)
        verts = np.asarray(mesh.verts, dtype=np.float64)
        cols = np.asarray(mesh.cols, dtype=np.float64)[:, :3]
        flowers = (np.max(np.abs(cols - small.FLOWERS), axis=1) < 1e-4) & (verts[:, 1] > data["spec"]["quay_top"])
        self.assertTrue(np.any(flowers))
        for lod, limit in ((0, small.LOD0_LIMIT), (1, small.LOD1_LIMIT), (2, small.LOD2_LIMIT)):
            self.assertLessEqual(small.build_lod(data, lod).tri_count(), limit, lod)


if __name__ == "__main__":
    unittest.main()
