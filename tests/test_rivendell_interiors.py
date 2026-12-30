import gzip
import json
import os
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from bake.shared import game_file
from bake.side_pieces import side_kits, side_pieces_file
from tools.blender import glb_share_picture
from tools.house_lab import part_mesh
from tools.house_lab import rivendell_interiors as art
from tools.house_lab.rivendell_landmarks import model_stand_in_row

ROOT = art.ROOT
WORLD = Path(os.environ.get("INDEMMA_WORLD", ROOT / "data/world"))


def data(path):
    return json.loads((ROOT / path).read_text())


def installed(piece):
    row = data("data/props/imported_pieces.json")["pieces"][piece]
    return row, ROOT / row["path"].removeprefix("res://")


def packed_sides(path, requested):
    head, records = side_pieces_file.read(str(path))
    edge_numbers = {index: set(key.split("|")) & requested for index, key in enumerate(head["edges"])}
    edge_numbers = {index: names for index, names in edge_numbers.items() if names}
    wanted = np.flatnonzero(np.isin(records["edge"], list(edge_numbers)))
    raw = side_pieces_file.unpack(path.read_bytes())
    start = side_pieces_file.split(raw)[1] + int(head["count"]) * side_pieces_file.RECORD.itemsize
    if raw[start:start + 4] != b"KTB1":
        raise unittest.SkipTest("no baked kit transforms")
    tiles = struct.unpack_from("<I", raw, start + 4)[0]
    ends = np.frombuffer(raw, "<u4", tiles, start + 8)
    words = np.frombuffer(raw, "<u4", offset=start + 8 + tiles * 4)
    result = {key: [] for key in requested}
    geometry = {}
    for i, tile in enumerate(head["tiles"]):
        first = np.searchsorted(wanted, tile[2])
        last = np.searchsorted(wanted, tile[2] + tile[3])
        if first == last:
            continue
        selected = set(wanted[first:last].tolist())
        offset = int(ends[i - 1] if i else 0) // 4
        while offset < int(ends[i]) // 4:
            count = int(words[offset])
            rows = words[offset + 1:offset + 1 + count] + tile[2]
            poses = words[offset + 1 + count:offset + 1 + 13 * count].view("<f4").reshape(count, 3, 4)
            for index, pose in zip(rows, poses, strict=True):
                if int(index) not in selected:
                    continue
                record = records[index]
                role = head["roles"][int(record["role"]) & 127]
                if role not in ("kit_lining", "kit_door", "kit_post", "kit_wall"):
                    continue
                name = head["meshes"][int(record["mesh"])]
                kit = head["kits"]["meshes"][name]
                if name not in geometry:
                    side = part_mesh.read(ROOT / kit["path"].removeprefix("res://"))
                    geometry[name] = np.concatenate([surface["vertices"][surface["triangles"]] for surface in side])
                transform = pose[:, :3] @ np.diag([-1.0 if kit.get("mirror") else 1.0, 1.0, float(kit.get("flat", 1.0))])
                origin = pose[:, 3] + np.array([tile[0] * head["tile"], 0., -tile[1] * head["tile"]])
                for key in edge_numbers[int(record["edge"])]:
                    result[key].append((role, transform, origin, geometry[name]))
            offset += 1 + 13 * count
    return result


def plane_depths(triangles, points):
    a, b, c = np.moveaxis(triangles, 1, 0)
    ab = b - a
    ac = c - a
    det = ab[:, 0] * ac[:, 1] - ab[:, 1] * ac[:, 0]
    valid = np.abs(det) > 1e-8
    a, ab, ac, det = a[valid], ab[valid], ac[valid], det[valid]
    dx = points[:, None, 0] - a[None, :, 0]
    dy = points[:, None, 1] - a[None, :, 1]
    u = (dx * ac[:, 1] - dy * ac[:, 0]) / det
    v = (ab[:, 0] * dy - ab[:, 1] * dx) / det
    inside = (u >= -1e-5) & (v >= -1e-5) & (u + v <= 1.00001)
    planes = a[None, :, 2] + u * ab[:, 2] + v * ac[:, 2]
    return np.min(np.where(inside, planes, np.inf), axis=1), np.max(np.where(inside, planes, -np.inf), axis=1)


def placed_wall_points(item, room, points, rise, height):
    width, depth = room[2] * 16, room[3] * 16
    centre = np.array([(room[0] + room[2] / 2) * 16, room[5], -(room[1] + room[3] / 2) * 16])
    side = item["side"]
    normal = np.asarray(INTO_ROOM[side])
    across = np.cross([0., 1., 0.], normal)
    wall_span, wall_deep = (width, depth) if side in ("north", "south") else (depth, width)
    sign = -1.0 if side in ("south", "west") else 1.0
    pos = centre + normal * (-wall_deep / 2 + item["off"] * wall_deep / 16) + across * (sign * (item["along"] - .5) * wall_span)
    pos[1] += item["up"]
    scale = item["height"] / height * room[6]
    oriented = points.copy()
    oriented[:, 1] -= rise
    return oriented @ np.array([across, [0., 1., 0.], normal]) * scale + pos


def canonical_mesh(blob):
    """Treat platform rounding around zero in positions and normals as zero, preserving all other bytes."""
    doc, buffer = glb_share_picture.read(blob)
    result = bytearray(blob)
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            for attribute in ("POSITION", "NORMAL"):
                accessor = doc["accessors"][primitive["attributes"][attribute]]
                view = doc["bufferViews"][accessor["bufferView"]]
                start = len(blob) - len(buffer) + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
                vectors = np.ndarray((accessor["count"], 3), dtype="<f4", buffer=result, offset=start,
                                     strides=(view.get("byteStride", 12), 4))
                vectors[np.abs(vectors) < 1e-12] = 0.
    return result


INTO_ROOM = {"north": [0., 0., 1.], "south": [0., 0., -1.], "east": [-1., 0., 0.], "west": [1., 0., 0.]}


def wall_axes(side):
    normal = np.asarray(INTO_ROOM[side])
    return np.array([np.cross([0., 1., 0.], normal), [0., 1., 0.], normal]).T


def into_room(side, points):
    return (points @ wall_axes(side))[:, 2]


def wall_face_depths(side, parts, points):
    axes = wall_axes(side)
    depth = np.full(len(points), -np.inf)
    for role, transform, origin, triangles in parts:
        if role in ("kit_wall", "kit_lining"):
            placed = ((triangles @ transform.T + origin).reshape(-1, 3) @ axes).reshape(-1, 3, 3)
            depth = np.maximum(depth, plane_depths(placed, points @ axes)[1])
    return depth


def stone_face_depth(piece):
    triangles = np.concatenate([surface["vertices"][surface["triangles"]] for surface in part_mesh.read(ROOT / (piece + ".glb"))])
    lo, hi = triangles.reshape(-1, 3).min(axis=0), triangles.reshape(-1, 3).max(axis=0)
    xs, ys = np.meshgrid(np.linspace(lo[0], hi[0], 82)[1:-1], np.linspace(lo[1], hi[1], 122)[1:-1])
    low, _high = plane_depths(triangles, np.stack([xs.ravel(), ys.ravel(), np.zeros(xs.size)], axis=1))
    return float(np.median(-low[np.isfinite(low)]))


class RivendellInteriors(unittest.TestCase):
    def test_artwork_is_reproducible_closed_and_catalogued(self):
        names = ("rivendell_crystal_inlay", "rivendell_sword_display", "rivendell_silver_tree", "rivendell_gold_tree",
                 "rivendell_carved_alcoves_west", "rivendell_carved_alcoves_east", "rivendell_crystal_inlay_single",
                 "rivendell_last_pavilion_ivy", "rivendell_last_pavilion_rail_ivy", "rivendell_white_balcony_bench", "rivendell_river_post")
        stand_ins = data("data/render/model_stand_ins.json")["models"]
        with tempfile.TemporaryDirectory() as folder:
            art.generate(Path(folder))
            for name in names:
                row, path = installed(name)
                self.assertEqual(canonical_mesh(path.read_bytes()), canonical_mesh((Path(folder) / path.name).read_bytes()), name)
                mesh = part_mesh.read(path)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                lo, hi = part_mesh.bounds(mesh)
                np.testing.assert_allclose(hi - lo, [row["width"], row["height"], row["depth"]], atol=.0002)
                self.assertEqual(stand_ins[row["path"]], model_stand_in_row(path, row["stand_in"]))
        document, _binary = glb_share_picture.read(installed(names[0])[1].read_bytes())
        self.assertEqual(len(document["materials"]), 4)
        self.assertTrue(all(max(mat["emissiveFactor"]) > .1 for mat in document["materials"]))
        for piece in ("rivendell_crystal_inlay", "rivendell_crystal_inlay_plain", "rivendell_crystal_inlay_single"):
            self.assertTrue(installed(piece)[0]["keep_emission"])

    def test_wall_inlays_and_swords_mount_in_actual_lining_without_covering_windows(self):
        authored = data("data/overlays/readings.json")["rooms"]
        self.assertIn("weapon_rack", authored["mume:15158239"]["suppress"])
        world = WORLD / "edges.json.gz"
        pieces = WORLD / "side_pieces.bin"
        if not world.is_file() or not pieces.is_file():
            self.skipTest("no baked side geometry")
        edges = json.loads(gzip.decompress(world.read_bytes()))
        frame = edges["frames"]["space:rivendell-2"]["rooms"]
        rooms = (("8031", "mume:15158239"), ("8032", "mume:5354632"))
        requested = {rid + ":" + item["side"] for rid, key in rooms for item in authored[key]["hand"]}
        sides = packed_sides(pieces, requested | {"8032:north"})
        crystal_lining = {}
        for side in ("north", "east", "south", "west"):
            crystal_lining[side] = np.concatenate([(triangles @ transform.T + origin).reshape(-1, 3)
                                                   for role, transform, origin, triangles in sides["8032:" + side] if role == "kit_lining"])
        for rid, key in rooms:
            closed = {edge["dir_a"] for edge in edges["edges"] if edge.get("a") == rid and edge["kind"] == "closed"}
            closed |= {edge["dir_b"] for edge in edges["edges"] if edge.get("b") == rid and edge["kind"] == "closed"}
            for item in authored[key]["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "")
                self.assertIn(item["side"], closed)
                self.assertEqual(item["anchor"], "wall")
                row, path = installed(item["pieces"][0])
                mesh = part_mesh.read(path)
                lo, hi = part_mesh.bounds(mesh)
                vertices = np.unique(np.concatenate([surface["vertices"] for surface in mesh]), axis=0)
                backs = vertices[np.isclose(vertices[:, 2], lo[2], atol=1e-5)]
                front = backs.copy()
                front[:, 2] = hi[2]
                rear_points = placed_wall_points(item, frame[rid], backs, lo[1], row["height"])
                front_points = placed_wall_points(item, frame[rid], front, lo[1], row["height"])
                mounted = np.zeros(len(backs), dtype=bool)
                for role, transform, origin, triangles in sides[rid + ":" + item["side"]]:
                    if role != "kit_lining":
                        continue
                    inv = np.linalg.inv(transform)
                    rear = (rear_points - origin) @ inv.T
                    face = (front_points - origin) @ inv.T
                    low, high = plane_depths(triangles, rear)
                    mounted |= (rear[:, 2] >= low) & (rear[:, 2] <= high) & (face[:, 2] < low)
                self.assertTrue(mounted.all(), (rid, item["side"], item["along"], int(mounted.sum()), len(mounted)))
                if rid == "8032":
                    points = placed_wall_points(item, frame[rid], vertices, lo[1], row["height"])
                    if item["side"] in ("east", "west"):
                        self.assertLess(points[:, 2].max(), crystal_lining["south"][:, 2].min())
                        self.assertGreater(points[:, 2].min(), crystal_lining["north"][:, 2].max())
                    else:
                        self.assertLess(points[:, 0].max(), crystal_lining["east"][:, 0].min())
                        self.assertGreater(points[:, 0].min(), crystal_lining["west"][:, 0].max())
                    for side in ("north", "east", "south", "west"):
                        for role, transform, origin, triangles in sides["8032:" + side]:
                            if role != "kit_post":
                                continue
                            local = (points - origin) @ np.linalg.inv(transform).T
                            low, high = plane_depths(triangles, local)
                            self.assertFalse(((local[:, 2] >= low) & (local[:, 2] <= high)).any(), (item["side"], item["along"], side))
                self.assertLess(item["up"] + item["height"], 4.15)
        self.assertEqual(sum(item["pieces"] == ["rivendell_crystal_inlay"] for item in authored["mume:5354632"]["hand"]), 3)

    def test_two_trees_keep_the_actual_down_stairs_clear(self):
        authored = data("data/overlays/readings.json")["rooms"]
        trees = authored["mume:5571298"]["hand"]
        self.assertEqual(len(trees), 2)
        ways = WORLD / "ways.json.gz"
        if not ways.is_file():
            self.skipTest("no baked ways")
        stair = json.loads(gzip.decompress(ways.read_bytes()))["ends"]["17950"]["down"]
        x, north = stair["at"]
        dx0, dz0, dx1, dz1 = stair["opening_off"]
        hole = (x + dx0, -north + dz0, x + dx1, -north + dz1)
        bounds = []
        for item in trees:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["anchor"], "floor")
            row, path = installed(item["pieces"][0])
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            scale = item["height"] / row["height"]
            self.assertAlmostEqual(lo[1], 0.0)
            self.assertLess(item["height"], 4.15)
            tx, tn = item["at"]
            box = (tx + lo[0] * scale, -tn + lo[2] * scale, tx + hi[0] * scale, -tn + hi[2] * scale)
            self.assertTrue(box[2] < hole[0] - .4 or box[0] > hole[2] + .4 or box[3] < hole[1] - .4 or box[1] > hole[3] + .4)
            self.assertTrue(all(abs(v) < 7.4 for v in box))
            bounds.append(box)
        self.assertGreater(bounds[1][0] - bounds[0][2], 2.0)


    def test_entrance_carving_meets_the_wall_and_leaves_the_arch_and_stairs_clear(self):
        faces = {"105225:south": "mume:14834", "105227:north": "mume:11839563"}
        authored = data("data/overlays/readings.json")["rooms"]
        for key in faces.values():
            for item in authored[key]["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "")
        if not all((WORLD / name).is_file() for name in ("edges.json.gz", "side_pieces.bin", "ways.json.gz")):
            self.skipTest("no baked doorway and stair geometry")
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        ends = json.loads(gzip.decompress((WORLD / "ways.json.gz").read_bytes()))["ends"]
        parts = packed_sides(WORLD / "side_pieces.bin", set(faces))
        aperture = edges["sides"]["rows"]["|".join(faces)]["opening"]["width"] / 2
        for face, key in faces.items():
            rid, side = face.split(":")
            room = edges["frames"]["space:rivendell-2"]["rooms"][rid]
            centre = np.array([(room[0] + room[2] / 2) * 16, -(room[1] + room[3] / 2) * 16])
            stair = ends[rid]["up"]
            x, north = np.array(stair["at"]) * room[2:4]
            x0, n0, x1, n1 = np.array(stair["opening_off"]) * room[6]
            excluded = [(centre + [x + x0, -north - n1], centre + [x + x1, -north - n0])]
            gate, = [origin for role, _, origin, _ in parts[face] if role == "kit_door"]
            for role, rotation, origin, triangles in parts[face]:
                if role == "kit_post":
                    post = (triangles @ rotation.T + origin).reshape(-1, 3)[:, [0, 2]]
                    excluded.append((post.min(axis=0), post.max(axis=0)))
            for item in authored[key]["hand"]:
                self.assertEqual(item["side"], side)
                row, path = installed(item["pieces"][0])
                doc, _ = glb_share_picture.read(path.read_bytes())
                bounds = [doc["accessors"][p["attributes"]["POSITION"]] for p in doc["meshes"][0]["primitives"]]
                corners = np.array([a[k] for a in bounds for k in ("min", "max")])
                points = placed_wall_points(item, room, corners, corners[:, 1].min(), row["height"])
                low, high = points.min(axis=0), points.max(axis=0)
                self.assertTrue(high[0] < gate[0] - aperture or low[0] > gate[0] + aperture)
                for start, finish in excluded:
                    self.assertTrue((high[[0, 2]] < start).any() or (low[[0, 2]] > finish).any())
                excluded.append((low[[0, 2]], high[[0, 2]]))
                middle = (low + high) / 2
                mounted = False
                for role, rotation, origin, triangles in parts[face]:
                    if role not in ("kit_door", "kit_wall", "kit_lining"):
                        continue
                    a, b = plane_depths((triangles @ rotation.T + origin), middle[None, :])
                    if low[2] < (a[0] if side == "south" else b[0]) < high[2]:
                        mounted = True
                self.assertTrue(mounted, (face, item))

    def test_cliff_alcoves_fit_actual_north_lining_without_occupying_gate_or_posts(self):
        authored = data("data/overlays/readings.json")["rooms"]["mume:11934536"]
        self.assertEqual(set(authored["suppress"]), {"statue", "fence_run"})
        self.assertEqual(data("data/overlays/layout_hand.json")["rooms"]["mume:11934536"]["side_kinds"]["south"]["make"], "rivendell_dark_rail")
        edges_path = WORLD / "edges.json.gz"
        pieces_path = WORLD / "side_pieces.bin"
        if not edges_path.is_file() or not pieces_path.is_file():
            self.skipTest("no baked side geometry")
        edges = json.loads(gzip.decompress(edges_path.read_bytes()))
        room = edges["frames"]["space:rivendell-2"]["rooms"]["111187"]
        width, depth = room[2] * 16, room[3] * 16
        centre = np.array([(room[0] + room[2] / 2) * 16, room[5], -(room[1] + room[3] / 2) * 16])
        bounds = {"kit_door": [], "kit_post": [], "kit_lining": []}
        north_parts = packed_sides(pieces_path, {"111187:north"})["111187:north"]
        for role, transform, origin, triangles in north_parts:
            if role not in bounds:
                continue
            corners = (triangles @ transform.T + origin - centre).reshape(-1, 3)[:, [0, 2]]
            bounds[role].append((np.min(corners, axis=0), np.max(corners, axis=0)))
        self.assertTrue(bounds["kit_door"])
        self.assertEqual(len(bounds["kit_lining"]), 2)
        self.assertTrue(bounds["kit_post"])
        for item in authored["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["side"], "north")
            row, path = installed(item["pieces"][0])
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            scale = item["height"] / row["height"] * room[6]
            x = (item["along"] - .5) * width
            z = -depth / 2 + item["off"] * depth / 16
            left, right = x + lo[0] * scale, x + hi[0] * scale
            back, front = z + lo[2] * scale, z + hi[2] * scale
            self.assertLess(item["up"] + item["height"], 4.15)
            for near, far in bounds["kit_door"] + bounds["kit_post"]:
                self.assertTrue(right < near[0] or left > far[0])
            lining = [(near, far) for near, far in bounds["kit_lining"] if left > near[0] and right < far[0]]
            self.assertEqual(len(lining), 1)
            self.assertLess(back, lining[0][1][1])
            self.assertGreater(front, lining[0][1][1])
            self.assertLess(front, -depth / 2 + .40)
            fixtures = part_mesh.read(path)
            vertices = np.unique(np.concatenate([surface["vertices"] for surface in fixtures]), axis=0)
            backs = vertices[np.isclose(vertices[:, 2], -.075, atol=1e-5)]
            backed = placed_wall_points(item, room, backs, lo[1], row["height"])
            mounted = np.zeros(len(backs), dtype=bool)
            for role, transform, origin, triangles in north_parts:
                if role != "kit_lining":
                    continue
                rear = (backed - origin) @ np.linalg.inv(transform).T
                low, high = plane_depths(triangles, rear)
                mounted |= (rear[:, 2] >= low) & (rear[:, 2] <= high)
            self.assertTrue(len(backs) > 0 and mounted.all())


    def test_pavilion_cap_and_balcony_lid_have_existing_ownership(self):
        layout = WORLD / "layout.var"
        rooms_path = WORLD / "rooms.json.gz"
        if not layout.is_file() or not rooms_path.is_file():
            self.skipTest("no baked building clusters")
        table = game_file.read_file(str(layout))["tables"]["fields"]
        index = table["index"]["layout/buildings"]
        cluster_rows = next(iter(game_file.decode(table["bytes"][table["starts"][index]:table["starts"][index + 1]]).values()))["clusters"]
        plans = data("data/house_kit/elven_roofs.json")["roofs"]
        self.assertNotIn("104156", plans)
        self.assertNotIn("111190", plans)
        pavilion = cluster_rows["104156"]
        self.assertTrue(all(pavilion["capped"]))
        balcony = cluster_rows["111190"]
        self.assertEqual(balcony["roof"]["culture_around"], "elven")
        self.assertFalse(balcony["capped"][balcony["rooms"].index("111190")])
        room = json.loads(gzip.decompress(rooms_path.read_bytes()))["rooms"]["111190"]
        names = data("data/vocab/room_words.json")["map_roof.PAVILION_NAMES"]
        self.assertIsNotNone(re.search(names, room["text"].split(" . ")[0]))

    def test_pavilion_ivy_mounts_on_existing_white_structure_and_clears_ways(self):
        authored = data("data/overlays/readings.json")["rooms"]["mume:2953510"]
        self.assertEqual(authored["suppress"], ["vine"])
        world = WORLD / "edges.json.gz"
        pieces = WORLD / "side_pieces.bin"
        ways = WORLD / "ways.json.gz"
        side_ways = WORLD / "side_ways.json.gz"
        if not all(path.is_file() for path in (world, pieces, ways, side_ways)):
            self.skipTest("no baked side and way geometry")
        edges = json.loads(gzip.decompress(world.read_bytes()))
        frame = edges["frames"]["space:rivendell-2"]["rooms"]
        room = frame["104156"]
        above = frame["18141"]
        self.assertGreater(above[4], room[4])
        self.assertTrue(above[0] <= room[0] and above[0] + above[2] >= room[0] + room[2])
        self.assertTrue(above[1] <= room[1] and above[1] + above[3] >= room[1] + room[3])
        centre = np.array([(room[0] + room[2] / 2) * 16, room[5], -(room[1] + room[3] / 2) * 16])
        parts = packed_sides(pieces, {"104156:" + side for side in ("north", "east", "west", "south")})
        stair = json.loads(gzip.decompress(ways.read_bytes()))["ends"]["104156"]["down"]
        x, north = np.array(stair["at"]) * room[2:4]
        dx0, dn0, dx1, dn1 = np.array(stair["opening_off"]) * room[6]
        hole = (x + dx0, -north - dn1, x + dx1, -north - dn0)
        corridors = [row for row in json.loads(gzip.decompress(side_ways.read_bytes()))["ways"] if "104156" in row[0]]
        for item in authored["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            row, path = installed(item["pieces"][0])
            mesh = part_mesh.read(path)
            lo, hi = part_mesh.bounds(mesh)
            vertices = np.unique(np.concatenate([surface["vertices"] for surface in mesh]), axis=0)
            rail = "rail_ivy" in item["pieces"][0]
            backs = vertices[(vertices[:, 1] > .7) & (vertices[:, 2] < -.04)] if rail else vertices[vertices[:, 2] < -.06]
            rear_points = placed_wall_points(item, room, backs, lo[1], row["height"])
            front = backs.copy()
            front[:, 2] = hi[2]
            front_points = placed_wall_points(item, room, front, lo[1], row["height"])
            side_parts = parts["104156:" + item["side"]]
            if rail:
                mounted = np.zeros(len(backs), dtype=bool)
                for role, transform, origin, triangles in side_parts:
                    if role != "kit_wall":
                        continue
                    inverse = np.linalg.inv(transform)
                    rear = (rear_points - origin) @ inverse.T
                    face = (front_points - origin) @ inverse.T
                    low, high = plane_depths(triangles, rear)
                    mounted |= (rear[:, 2] >= low) & (rear[:, 2] <= high) & ((face[:, 2] < low) | (face[:, 2] > high))
            else:
                wall = wall_face_depths(item["side"], side_parts, rear_points)
                mounted = (into_room(item["side"], rear_points) <= wall) & (into_room(item["side"], front_points) > wall)
            self.assertTrue(len(backs) > 0 and mounted.all(), (item["side"], item["along"], int(mounted.sum()), len(mounted)))
            points = placed_wall_points(item, room, vertices, lo[1], row["height"])
            local = points - centre
            self.assertTrue(local[:, 0].max() < hole[0] or local[:, 0].min() > hole[2] or local[:, 2].max() < hole[1] or local[:, 2].min() > hole[3])
            for way in corridors:
                delta = points[:, [0, 2]] - np.array([way[4], -way[5]])
                along = np.array([way[6], -way[7]])
                across = np.array([-along[1], along[0]])
                self.assertFalse(((np.abs(delta @ along) <= way[9]) & (np.abs(delta @ across) <= way[8])).any(), (item["side"], way[0]))
            for side in parts.values():
                for role, transform, origin, triangles in side:
                    if role != "kit_post":
                        continue
                    coords = (points - origin) @ np.linalg.inv(transform).T
                    low, high = plane_depths(triangles, coords)
                    self.assertFalse(((coords[:, 2] >= low) & (coords[:, 2] <= high)).any())

    def test_carved_posts_meet_the_low_rail_without_crossing_a_walk(self):
        requests = data("data/overlays/readings.json")["rooms"]
        from bake.shared import map_seed, paths
        world = WORLD / "edges.json.gz"
        if not world.is_file():
            self.skipTest("no baked rail geometry")
        keys = {room.key: str(room.id) for room in map_seed.read_cached(paths.seed_dir()).rooms}
        edges = json.loads(gzip.decompress(world.read_bytes()))
        rooms = edges["frames"]["space:rivendell-2"]["rooms"]
        rails = {(e["a"], e["dir_a"]) for e in edges["edges"] if (e.get("kit_a") or {}).get("crest") == "rivendell_rail"}
        posts = [(key, item) for key, room in requests.items() for item in room.get("hand", [])
                 if "rivendell_river_post" in item.get("pieces", [])]
        self.assertTrue(posts)
        for key, post in posts:
            self.assertEqual(overlay_check.exact_hand_error(post), "")
            x, north = post["at"]
            side = "south" if -north > abs(x) else "east"
            self.assertIn((keys[key], side), rails)
            width, depth = rooms[keys[key]][2:4]
            gap = (8 + north) * depth if side == "south" else (8 - x) * width
            self.assertTrue(0 < gap < .25)
            self.assertAlmostEqual(post["height"] * min(1., (width * depth) ** .5), 1.45, delta=.01)

    def test_pavilion_ivy_is_backed_by_either_face_a_bake_may_lay(self):
        hand = data("data/overlays/readings.json")["rooms"]["mume:2953510"]["hand"]
        width, depth = data("data/overlays/layout_hand.json")["rooms"]["mume:2953510"]["size"]["cells"]
        room = [0., 0., width, depth, 0, 0., 1.]
        files = data("data/props/wall_kits.json")["kits"]["rivendell_panel"]["files"]
        standing = min(stone_face_depth("assets/" + files[piece].removeprefix("../")) for piece in ("wall", "wall_half"))
        standing *= side_kits.FACE_DEPTH
        ivy = [item for item in hand if item["pieces"] == ["rivendell_last_pavilion_ivy"]]
        self.assertTrue(ivy)
        for item in ivy:
            row, path = installed(item["pieces"][0])
            mesh = part_mesh.read(path)
            lo, hi = part_mesh.bounds(mesh)
            vertices = np.unique(np.concatenate([surface["vertices"] for surface in mesh]), axis=0)
            points = placed_wall_points(item, room, vertices, lo[1], row["height"])
            deep = depth if item["side"] in ("north", "south") else width
            side_line = np.array([width * 8, 0., -depth * 8]) - np.asarray(INTO_ROOM[item["side"]]) * deep * 8
            off_line = into_room(item["side"], points - side_line)
            backs = off_line[vertices[:, 2] < -.06]
            self.assertLess(backs.max(), standing, (item["side"], item["along"]))
            self.assertGreater(off_line.max(), side_kits.LINING_DEPTH, (item["side"], item["along"]))

    def test_balcony_retains_rail_and_lid_and_seats_bench_away_from_stair(self):
        room_reading = data("data/overlays/readings.json")["rooms"]["mume:16182123"]
        self.assertEqual(set(room_reading["suppress"]), {"bench", "fence_run"})
        side = data("data/overlays/layout_hand.json")["rooms"]["mume:16182123"]["side_kinds"]["south"]
        self.assertEqual(side["make"], "rivendell_rail")
        world = WORLD / "edges.json.gz"
        ways = WORLD / "ways.json.gz"
        side_ways = WORLD / "side_ways.json.gz"
        if not all(path.is_file() for path in (world, ways, side_ways)):
            self.skipTest("no baked side and way geometry")
        edges = json.loads(gzip.decompress(world.read_bytes()))
        room = edges["frames"]["space:rivendell-2"]["rooms"]["111190"]
        stair = json.loads(gzip.decompress(ways.read_bytes()))["ends"]["111190"]["down"]
        x, north = np.array(stair["at"]) * room[2:4]
        dx0, dn0, dx1, dn1 = np.array(stair["opening_off"]) * room[6]
        hole = (x + dx0, -north - dn1, x + dx1, -north - dn0)
        item = room_reading["hand"][0]
        self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertEqual(item["anchor"], "floor")
        row, path = installed(item["pieces"][0])
        lo, hi = part_mesh.bounds(part_mesh.read(path))
        x, north = np.array(item["at"]) * room[2:4]
        box = (x + lo[0], -north + lo[2], x + hi[0], -north + hi[2])
        self.assertAlmostEqual(lo[1], 0.0)
        self.assertLess(box[2], hole[0] - .4)
        self.assertLess(box[3], 16 * room[3] / 2 - .7)
        self.assertGreater(box[0], -16 * room[2] / 2 + .4)
        centre = np.array([(room[0] + room[2] / 2) * 16, -(room[1] + room[3] / 2) * 16])
        corners = np.array([[a, b] for a in (box[0], box[2]) for b in (box[1], box[3])]) + centre
        for way in json.loads(gzip.decompress(side_ways.read_bytes()))["ways"]:
            if "111190" not in way[0]:
                continue
            delta = corners - np.array([way[4], -way[5]])
            along = np.array([way[6], -way[7]])
            across = np.array([-along[1], along[0]])
            self.assertTrue((np.abs(delta @ along) > way[9]).all() or (np.abs(delta @ across) > way[8]).all())


if __name__ == "__main__":
    unittest.main()
