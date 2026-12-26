import gzip
import json
import math
import os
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


class RivendellInteriors(unittest.TestCase):
    def test_artwork_is_reproducible_closed_and_catalogued(self):
        names = ("rivendell_crystal_inlay", "rivendell_sword_display", "rivendell_silver_tree", "rivendell_gold_tree",
                 "rivendell_carved_alcoves_west", "rivendell_carved_alcoves_east")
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
        self.assertIn("KHR_materials_unlit", document["materials"][0]["extensions"])

    def test_wall_inlays_and_swords_fit_closed_spans(self):
        authored = data("data/overlays/readings.json")["rooms"]
        self.assertIn("weapon_rack", authored["mume:15158239"]["suppress"])
        world = WORLD / "edges.json.gz"
        if not world.is_file():
            self.skipTest("no baked edges")
        edges = json.loads(gzip.decompress(world.read_bytes()))
        frame = edges["frames"]["space:rivendell-2"]["rooms"]
        for rid, key in (("8031", "mume:15158239"), ("8032", "mume:5354632")):
            closed = {edge["dir_a"] for edge in edges["edges"] if edge.get("a") == rid and edge["kind"] == "closed"}
            closed |= {edge["dir_b"] for edge in edges["edges"] if edge.get("b") == rid and edge["kind"] == "closed"}
            for item in authored[key]["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "")
                self.assertIn(item["side"], closed)
                self.assertEqual(item["anchor"], "wall")
                row, _path = installed(item["pieces"][0])
                scale = item["height"] / row["height"]
                span = 16.0 * frame[rid][2 if item["side"] in ("north", "south") else 3]
                self.assertLess(row["width"] * scale + 1.2, span)
                self.assertLess(item["up"] + item["height"], 4.15)
                self.assertLess(row["depth"] * scale, .25)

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
        centre = np.array([(room[0] + room[2] / 2) * 16, -(room[1] + room[3] / 2) * 16])
        head, records = side_pieces_file.read(str(pieces_path))
        north = [index for index, key in enumerate(head["edges"]) if key.startswith("111187:north|")]
        if not north:
            self.fail("no baked north side")
        bounds = {"kit_door": [], "kit_post": [], "kit_lining": []}
        for index in np.flatnonzero(np.isin(records["edge"], north)):
            record = records[index]
            role = head["roles"][int(record["role"]) & 127]
            if role not in bounds:
                continue
            tile = next(row for row in head["tiles"] if row[2] <= index < row[2] + row[3])
            coords = record["xy"] if "xy" in records.dtype.names else (record["x"], record["y"])
            pos = (np.array(tile[:2]) + np.asarray(coords, dtype=float) / 65535) * float(head["tile"])
            at = np.array([pos[0], -pos[1]]) - centre
            name = head["meshes"][int(record["mesh"])]
            kit = head["kits"]["meshes"][name]
            glb = ROOT / kit["path"].removeprefix("res://")
            lo, hi = part_mesh.bounds(part_mesh.read(glb))
            sx = float(record["w"]) / 100 / kit["width"]
            sz = float(kit.get("flat", kit["depth"]))
            angle = int(record["yaw"]) * math.tau / 65535
            corners = []
            for x in (lo[0], hi[0]):
                for z in (lo[2], hi[2]):
                    local_x = (-x if kit.get("mirror") else x) * sx
                    local_z = z * sz
                    corners.append(at + np.array([math.cos(angle) * local_x + math.sin(angle) * local_z,
                                                     -math.sin(angle) * local_x + math.cos(angle) * local_z]))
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


if __name__ == "__main__":
    unittest.main()
