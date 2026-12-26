import gzip
import itertools
import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.blender import glb_share_picture
from tools.house_lab import ingrove_interiors as art
from tools.house_lab import part_mesh
from tools.house_lab.rivendell_landmarks import model_stand_in_row

ROOT = art.ROOT
WORLD = ROOT / "data/world"


def readings():
    return json.loads((ROOT / "data/overlays/readings.json").read_text())["rooms"]


def installed(piece):
    catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
    path = ROOT / catalogue[piece]["path"].removeprefix("res://")
    return catalogue[piece], path


class IngroveInteriors(unittest.TestCase):
    def check_mount(self, edges, rid, item, stretch):
        plot = next(p for p in edges["plots"] if rid in p["rooms"])
        design = json.loads((ROOT / "data/house_kit/plots" / (plot["design"] + ".json")).read_text())
        key = design["rooms"][plot["rooms"].index(rid)]
        plane = design["frames"][key][item["side"]]["out"]
        row, _ = installed(item["pieces"][0])
        bounds = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"][row["path"]]
        back = item["off"] * stretch + bounds[1][2]
        self.assertLessEqual(back, plane)
        self.assertGreater(back + bounds[2][2], plane)
        return design

    def test_smithy_models_are_closed_catalogued_and_reproducible(self):
        names = ("vale_bronze_sword_bear", "vale_smith_wall_hooks", "vale_stable_saddle_row", "vale_stable_bucket_row", "vale_stable_door_sign")
        stands = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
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
                self.assertEqual(stands[row["path"]], model_stand_in_row(path, row["stand_in"]))
        _, statue = installed("vale_bronze_sword_bear")
        document, _ = glb_share_picture.read(statue.read_bytes())
        self.assertGreater(document["materials"][0]["pbrMetallicRoughness"]["metallicFactor"], .5)

    def test_central_sword_bear_and_wall_hooks_clear_the_smithy_ways(self):
        entry = readings()["mume:13072133"]
        self.assertTrue({"statue", "weapon_rack"} <= set(entry["suppress"]))
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        bear, hooks = entry["hand"]
        self.assertEqual(bear["at"], [0.0, 0.0])
        self.assertAlmostEqual(bear["height"], 10 * .3048, delta=.01)
        self.assertEqual(hooks["anchor"], "wall")
        self.assertEqual(hooks["side"], "west")
        if not (WORLD / "edges.json.gz").is_file():
            self.skipTest("no baked edges")
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        room = edges["frames"]["space:homestead-road"]["rooms"]["9552"]
        width, depth = room[2] * 16, room[3] * 16
        self.assertEqual(room[6], 1.0)
        design = self.check_mount(edges, "9552", hooks, room[2])
        rack, _ = installed(hooks["pieces"][0])
        centre = (hooks["along"] - 0.5) * depth
        for glass in design["miniature_ground"]:
            if glass["part"] == "blind_glass" and glass["key"].startswith(hooks["side"] + "/"):
                self.assertGreater(abs(glass["origin"][2] - centre), (rack["width"] + glass["size"][0]) / 2)
        for item in (bear, hooks):
            piece, _ = installed(item["pieces"][0])
            scale = item["height"] / piece["height"]
            self.assertLess(piece["width"] * scale + 2.0, width)
            self.assertLess(piece["depth"] * scale + 2.0, depth)
        openings = {e["dir_a"] if e.get("a") == "9552" else e["dir_b"] for e in edges["edges"]
                    if (e.get("a") == "9552" or e.get("b") == "9552") and e.get("doorway")}
        self.assertNotIn(hooks["side"], openings)
        self.assertTrue({"south", "east"} <= openings)
        box, _ = installed("vale_bronze_sword_bear")
        self.assertGreater(width / 2 - box["width"] / 2, 1.5)
        self.assertGreater(depth / 2 - box["depth"] / 2, 1.5)

    def test_stable_saddles_buckets_and_sign_keep_west_door_and_ceiling_clear(self):
        entry = readings()["mume:11889969"]
        self.assertIn("signpost", entry["suppress"])
        self.assertNotIn("hay", entry["suppress"])
        self.assertNotIn("trough", entry["suppress"])
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        saddles = [item for item in entry["hand"] if item["pieces"] == ["vale_stable_saddle_row"]]
        buckets = [item for item in entry["hand"] if item["pieces"] == ["vale_stable_bucket_row"]]
        sign = next(item for item in entry["hand"] if item["pieces"] == ["vale_stable_door_sign"])
        self.assertGreaterEqual(len(saddles), 2)
        self.assertTrue(all(item["anchor"] == "wall" and item["side"] == "south" for item in saddles))
        self.assertGreaterEqual(len(buckets), 2)
        self.assertTrue(all(item["anchor"] == "ceiling" and item["drop"] == 0.0 for item in buckets))
        if not (WORLD / "edges.json.gz").is_file():
            self.skipTest("no baked edges")
        edges = json.loads(gzip.decompress((WORLD / "edges.json.gz").read_bytes()))
        room = edges["frames"]["space:homestead-road"]["rooms"]["9560"]
        self.check_mount(edges, "9560", sign, room[2])
        width = room[2] * 16
        plan = next(p for p in edges["plots"] if "9560" in p["rooms"])
        ceiling = json.loads((ROOT / "data/house_kit/plots" / (plan["design"] + ".json")).read_text())["wall_top"]
        stable_way = next(e for e in edges["edges"] if {e.get("a"), e.get("b")} == {"9560", "9559"})
        self.assertIn("west", (stable_way["dir_a"], stable_way["dir_b"]))
        opening = stable_way["doorway"]["opening"]
        self.assertEqual(sign["side"], "west")
        self.assertGreater(sign["up"], opening["height"])
        self.assertLess(sign["up"] + sign["height"], ceiling)
        spans = []
        for item in saddles:
            row, _ = installed(item["pieces"][0])
            half_width = row["width"] * item["height"] / row["height"] / 2
            x = (item["along"] - .5) * width
            spans.append((x - half_width, x + half_width))
            self.assertLess(abs(x) + half_width, width / 2 - .3)
            self.assertLess(item["up"] + item["height"], ceiling)
        spans.sort()
        self.assertTrue(all(a[1] < b[0] for a, b in itertools.pairwise(spans)))
        for item in buckets:
            row, _ = installed(item["pieces"][0])
            half_width = row["width"] * item["height"] / row["height"] / 2
            self.assertLess(abs(item["at"][0]) + half_width, width / 2 - .3)
            self.assertGreater(ceiling - item["drop"] - item["height"], 2.5)

    def test_mirrored_hall_and_faines_cave_suppress_unrelated_rent_props(self):
        authored = readings()
        hall, cave = authored["mume:14394911"], authored["mume:2697699"]
        self.assertEqual(set(hall["suppress"]), {"ale_barrels", "counter", "table", "chair"})
        self.assertEqual(set(cave["suppress"]), {"table", "chair", "ale_barrels", "hearth"})
        self.assertEqual(len([item for item in hall["hand"] if "vale_guest_door" in item["pieces"][0]]), 6)
        self.assertEqual(len([item for item in hall["hand"] if item["pieces"] == ["vale_hall_mirror"]]), 4)
        self.assertFalse({"hay", "bones"} & set(cave["suppress"]))


if __name__ == "__main__":
    unittest.main()
