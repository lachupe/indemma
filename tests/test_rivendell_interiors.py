import gzip
import json
import os
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from bake.side_pieces import side_pieces_file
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
                if role not in ("kit_lining", "kit_door", "kit_post"):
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
    normal = {"north": [0., 0., 1.], "south": [0., 0., -1.], "east": [-1., 0., 0.], "west": [1., 0., 0.]}[side]
    normal = np.asarray(normal)
    across = np.cross([0., 1., 0.], normal)
    wall_span, wall_deep = (width, depth) if side in ("north", "south") else (depth, width)
    sign = -1.0 if side in ("south", "west") else 1.0
    pos = centre + normal * (-wall_deep / 2 + item["off"] * wall_deep / 16) + across * (sign * (item["along"] - .5) * wall_span)
    pos[1] += item["up"]
    scale = item["height"] / height * room[6]
    oriented = points.copy()
    oriented[:, 1] -= rise
    return oriented @ np.array([across, [0., 1., 0.], normal]) * scale + pos


class RivendellInteriors(unittest.TestCase):
    def test_artwork_is_reproducible_closed_and_catalogued(self):
        names = ("rivendell_crystal_inlay", "rivendell_sword_display", "rivendell_silver_tree", "rivendell_gold_tree",
                 "rivendell_carved_alcoves_west", "rivendell_carved_alcoves_east", "rivendell_crystal_inlay_single")
        stand_ins = data("data/render/model_stand_ins.json")["models"]
        with tempfile.TemporaryDirectory() as folder:
            art.generate(Path(folder))
            for name in names:
                row, path = installed(name)
                self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes())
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


if __name__ == "__main__":
    unittest.main()
