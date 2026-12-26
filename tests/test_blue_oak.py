import gzip
import json
import math
import os
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py.overlay_check import exact_hand_error
from bake.play_zones import hand_records
from tools.blender import glb_share_picture
from tools.house_lab import blue_oak, bree_details, part_mesh
from tools.house_lab.rivendell_landmarks import model_stand_in_row, stand_clear_is_free

ROOT = blue_oak.ROOT
WORLD = Path(os.environ.get("INDEMMA_WORLD", ROOT / "data/world"))


def data(path):
    return json.loads((ROOT / path).read_text())


def panels():
    return [item for item in data("data/overlays/readings.json")["rooms"]["mm:104157"]["hand"] if item["anchor"] == "wall"]


def installed(piece):
    row = data("data/props/imported_pieces.json")["pieces"][piece]
    return row, ROOT / row["path"].removeprefix("res://")


def placement(item, points):
    side = item["side"]
    normal = {"north": (0., -1.), "south": (0., 1.), "west": (-1., 0.), "east": (1., 0.)}[side]
    run = (item["along"] - .5) * 16
    centre = np.asarray(normal) * (8.0 - item["off"])
    centre[0 if side in ("north", "south") else 1] = run
    into = {"north": 180., "east": 270., "south": 0., "west": 90.}[side]
    yaw = math.radians(180.0 - into - item["facing"])
    turn = np.array([[math.cos(yaw), math.sin(yaw)], [-math.sin(yaw), math.cos(yaw)]])
    return points @ turn.T + centre


class BlueOak(unittest.TestCase):
    def test_artwork_is_deterministic_textured_closed_and_catalogued(self):
        keys = sorted({item["pieces"][0] for item in panels()})
        self.assertEqual(len(keys), 3)
        stand_ins = data("data/render/model_stand_ins.json")["models"]
        with tempfile.TemporaryDirectory() as folder:
            blue_oak.generate(Path(folder))
            for key in keys:
                row, path = installed(key)
                self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes())
                mesh = part_mesh.read(path)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                lo, hi = part_mesh.bounds(mesh)
                np.testing.assert_allclose(hi - lo, [row["width"], row["height"], row["depth"]], atol=.0002)
                self.assertEqual(stand_ins[row["path"]], model_stand_in_row(path, row["stand_in"]))
                doc, binary = glb_share_picture.read(path.read_bytes())
                surface = doc["materials"][0]["pbrMetallicRoughness"]
                self.assertLess(surface["roughnessFactor"], .5)
                self.assertIn("baseColorTexture", surface)
                self.assertEqual(doc["images"][0]["mimeType"], "image/png")
                self.assertIn(b"PNG", binary)
                self.assertTrue(row["wall_fade"])

    def test_curved_lining_closes_circle_with_only_the_west_door_gap(self):
        pieces = panels()
        self.assertEqual(len(pieces), 32)
        faces = []
        boxes = []
        for item in pieces:
            self.assertEqual(exact_hand_error(item), "")
            row, path = installed(item["pieces"][0])
            mesh = part_mesh.read(path)
            points = np.concatenate([surface["vertices"] for surface in mesh])
            lo, hi = part_mesh.bounds(mesh)
            self.assertAlmostEqual(lo[1], 0.)
            self.assertAlmostEqual(hi[1], 4.15, places=4)
            flat = placement(item, points[:, [0, 2]])
            self.assertLess(np.abs(flat).max(), 8.0)
            boxes.append((path.name, np.array([flat[:, 0].min(), 0., flat[:, 1].min()]),
                          np.array([flat[:, 0].max(), 4.15, flat[:, 1].max()])))
            for surface in mesh:
                for tri in surface["vertices"][surface["triangles"]]:
                    cuts = []
                    for a, b in zip(tri, np.roll(tri, -1, axis=0), strict=True):
                        if (a[1] < 2.0 < b[1]) or (b[1] < 2.0 < a[1]):
                            fraction = (2.0 - a[1]) / (b[1] - a[1])
                            cuts.append((a + (b - a) * fraction)[[0, 2]])
                    if len(cuts) == 2:
                        faces.append(placement(item, np.asarray(cuts)))
        segments = np.asarray(faces)
        for degree in range(360):
            angle = math.radians(degree)
            ray = np.array([math.cos(angle), math.sin(angle)])
            cross = segments[:, 1] - segments[:, 0]
            det = ray[1] * cross[:, 0] - ray[0] * cross[:, 1]
            valid = np.abs(det) > 1e-8
            a, d, denom = segments[valid, 0], cross[valid], det[valid]
            distance = (a[:, 1] * d[:, 0] - a[:, 0] * d[:, 1]) / denom
            span = (ray[0] * a[:, 1] - ray[1] * a[:, 0]) / denom
            hit = distance[(distance > 0) & (span >= -1e-5) & (span <= 1.00001)]
            if abs(degree - 180) <= 6:
                self.assertEqual(len(hit), 0, degree)
            elif abs(degree - 180) >= 12:
                self.assertGreater(len(hit), 0, degree)
                self.assertAlmostEqual(float(hit.min()), blue_oak.RADIUS, delta=.06, msg=str(degree))
        for x in np.linspace(-7.95, 0., 81):
            self.assertTrue(stand_clear_is_free(boxes, (x, 0., 0.)), x)

    def test_zone_and_existing_furniture_stay_inside_and_west_approach_is_clear(self):
        zone = hand_records(data("data/overlays/play_zones_hand.json")["play_zones"])["mm:104157"]
        self.assertEqual(zone["scale"], 1.0)
        self.assertEqual(zone["stand"], [0.0, 0.0])
        self.assertEqual(zone["dressing"], "scaled")
        self.assertLess(np.linalg.norm(zone["zone"], axis=1).max() + .3, blue_oak.RADIUS)
        all_items = data("data/overlays/readings.json")["rooms"]["mm:104157"]["hand"]
        rows = data("data/props/imported_pieces.json")["pieces"]
        bounds = {piece: part_mesh.bounds(part_mesh.read(installed(piece)[1])) for item in all_items for piece in item["pieces"]}
        rules = data("data/props/rules.json")["kinds"]
        lining = []
        furniture = []
        for item in all_items:
            boxes = bree_details.room_item_world_aabbs(item, [1., 1.], bounds, rules, rows, room_scale=1.0, holder_y=0.)
            (furniture if item["anchor"] == "floor" else lining).extend(boxes)
        self.assertEqual(len(furniture), 5)
        for name, lo, hi in furniture:
            for x in (lo[0], hi[0]):
                for z in (lo[2], hi[2]):
                    self.assertLess(math.hypot(x, z) + .3, 6.6, name)
            for wall_name, wall_lo, wall_hi in lining:
                self.assertFalse(np.all(np.minimum(hi, wall_hi) > np.maximum(lo, wall_lo)), (name, wall_name))
        for x in np.linspace(-7.95, 0., 81):
            self.assertTrue(stand_clear_is_free(furniture + lining, (x, 0., 0.)), x)
        path = WORLD / "edges.json.gz"
        if not path.is_file():
            self.skipTest("no baked geometry")
        edges = json.loads(gzip.decompress(path.read_bytes()))
        room = edges["frames"]["space:a-blue-room"]["rooms"]["104157"]
        self.assertEqual(room[2:4], [1.0, 1.0])
        way = next(edge for edge in edges["edges"] if {edge.get("a"), edge.get("b")} == {"104156", "104157"})
        self.assertEqual(way["dir_a"] if way.get("a") == "104157" else way["dir_b"], "west")
        self.assertLess(way["doorway"]["opening"]["width"], 2.08)


if __name__ == "__main__":
    unittest.main()
