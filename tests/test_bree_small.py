from __future__ import annotations

import contextlib
import hashlib
import io
import json
import struct
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path
from unittest.mock import patch

import numpy as np

from bake.inputs import hand_layers
from bake.sockets import gem_layout, socket_fit
from tools.house_lab import bree_small as small

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/house_parts/small_towns"


class BreeSmallTests(unittest.TestCase):
    def test_six_target_faces_clear_the_east_stockade(self):
        data = {"cx": 0, "cz": 0, "scale": 1.0, "by_id": {"117616": {"x0": -8, "x1": 8, "z0": -8, "z1": 8}}}
        mesh = small.MeshBuilder()
        with patch.object(small, "lod_ground_height", return_value=1.0):
            small.add_landmarks(mesh, data, 0)
        red = np.all(np.isclose(np.array(mesh.cols)[:, :3], small.srgb_hex("b82b24")), axis=1)
        points = np.array(mesh.verts)[red]
        self.assertTrue(np.all(np.array(mesh.norms)[red, 0] > 0.99))
        self.assertLess(-min(np.array(mesh.verts)[:, 0]), 6.95)
        for z in (-4.375, -2.625, -0.875, 0.875, 2.625, 4.375):
            self.assertTrue(np.any(np.isclose(points[:, 2], z)))

    def test_game_reads_the_models_and_the_dike_leaves_the_north_open(self):
        gem = small.load_bree_gem()
        self.assertEqual("", hand_layers.gem_fault(gem))
        self.assertFalse(gem.get("settlement"))
        piece = gem_layout.pieces()[gem["piece"]]
        self.assertEqual(gem["size"], piece["gem"]["size"])
        self.assertEqual(["entrance_timber_gatehouse"], [part["piece"] for part in gem["parts"]])
        self.assertEqual({"west", "south", "east"}, set(gem["ditch"]["side"]))
        self.assertLessEqual(gem["ditch"]["depth"], 3.6 * 0.025 * 1.4 + 0.01)
        self.assertTrue(any(side == "north" and low <= -gem["size"][0] / 2 and high >= gem["size"][0] / 2 for side, low, high in gem["enclosure"]["open"]))
        half = [span / 2 for span in gem["size"]]
        row = dict(gem, half=half)
        x = half[0] - socket_fit.BED_HOLD_MARGIN - 0.1
        y = half[1] - socket_fit.BED_HOLD_MARGIN - 0.1
        ex = np.array([-x, x, 0.0, -x, x, 0.0])
        ey = np.array([4.0, 4.0, -y, 0.0, 0.0, y])
        np.testing.assert_array_equal(socket_fit.ditch_part(row, ex, ey), [True, True, True, False, False, False])

    def test_terrain_at_the_top_of_the_town_joins_the_hill(self):
        data = {}
        with patch.object(small, "town_ground", return_value=0.25), patch.object(small, "hill_height", side_effect=lambda _, x, z: max(0.0, (-z - 3.0) * 0.4)):
            y = [small.ground_height(data, 0.0, z) for z in np.linspace(-3.0, -small.NORTH_JOIN, 30)]
            self.assertTrue(all(b >= a for a, b in pairwise(y)))
            self.assertAlmostEqual(y[-1], small.hill_height(data, 0.0, -small.NORTH_JOIN))
            self.assertAlmostEqual(small.ground_height(data, 0.0, -small.NORTH_JOIN - 0.001), y[-1], places=2)
            self.assertAlmostEqual(small.ground_height(data, 0.0, -small.NORTH_JOIN + 0.001), y[-1], places=2)
        at = small.hill_place(1.0, -2.3)
        near = small.hill_place(1.0, -2.301)
        self.assertLess(abs(near[1] - at[1]), 0.01)

    def test_ground_meets_the_drawn_land_on_every_open_edge_and_holds_every_house(self):
        world = ROOT / "data/world"
        if not (world / "world.json").exists():
            self.skipTest("no baked world beside the checkout")
        data = small.load_bree_data(world, 1.5)
        cell_x, cell_y = data["gem"]["cells"][0]

        def drawn(bx, bz):
            return max(0.0, small.land_samples.sample_drawn(data["wh"]["h"], data["wh"]["cuts"], data["wh"]["box"], cell_x + bx / small.CELL, cell_y - bz / small.CELL) - data["bed_level"])

        north, south = -small.NORTH_JOIN, small.BED_HALF
        span = np.linspace(-small.BED_HALF, small.BED_HALF, 41)
        depth = np.linspace(north, south, 41)
        edges = [(x, north) for x in span] + [(small.BED_HALF, z) for z in depth] + [(-small.BED_HALF, z) for z in depth]
        for x, z in edges:
            self.assertAlmostEqual(drawn(x, z), small.ground_height(data, x, z), delta=0.03, msg=f"ground edge at {x:.2f},{z:.2f}")
        for anchor, crown in data["crowns"].items():
            house = small.crown_summary(data, anchor, crown)
            self.assertGreaterEqual(house["x0"], -small.BED_HALF, anchor)
            self.assertLessEqual(house["x1"], small.BED_HALF, anchor)
            self.assertGreaterEqual(house["z0"], north, anchor)
            self.assertLessEqual(house["z1"], south, anchor)

    def test_world_check_is_explicit_and_rejects_a_mismatched_fingerprint(self):
        with patch.object(small, "world_fingerprint") as world, patch.object(small, "load_bree_data") as load:
            self.assertEqual(0, small.main(["--check"]))
            world.assert_not_called()
            load.assert_not_called()
            world.return_value = "0" * 64
            errors = io.StringIO()
            with contextlib.redirect_stderr(errors):
                self.assertEqual(1, small.main(["--check", "--world", "unused-world"]))
            world.assert_called_once_with(ROOT / "unused-world")
            load.assert_not_called()
            self.assertIn("!= supplied world", errors.getvalue())

    def test_world_fingerprint_reads_the_actual_baked_inputs(self):
        with tempfile.TemporaryDirectory() as temp:
            world = Path(temp)
            fields = {"box": {"west": 0, "north": 0}, "ground": {"file": "ground.bin", "width": 1, "height": 1, "texels_per_room": 1},
                      "height_fine": {"file": "height.bin", "width": 1, "height": 1, "points_per_cell": 1, "codec": "zstd"}}
            (world / "world.json").write_text(json.dumps(fields))
            inputs = ("edges.json.gz", "frame_land.bin", "ground.bin", "height.bin")
            for name in inputs:
                (world / name).write_bytes(b"first")
            before = small.world_fingerprint(world)
            for name in inputs:
                (world / name).write_bytes(b"changed")
                self.assertNotEqual(before, small.world_fingerprint(world), name)
                (world / name).write_bytes(b"first")
                self.assertEqual(before, small.world_fingerprint(world))

    def test_prebuilt_models_are_current_single_draws_with_valid_normals_and_lods(self):
        self.assertEqual(0, small.check_existing(ASSETS, "bree", 1.5))
        catalogue = gem_layout.pieces()[small.load_bree_gem()["piece"]]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text())["models"]
        previous = float("inf")
        for path, limit in zip([catalogue["path"], *catalogue["lod"]], [small.LOD0_LIMIT, small.LOD1_LIMIT, small.LOD2_LIMIT], strict=True):
            raw = (ROOT / path.removeprefix("res://")).read_bytes()
            length = struct.unpack_from("<I", raw, 12)[0]
            doc = json.loads(raw[20:20 + length])
            blob = raw[28 + length:]
            self.assertEqual(1, len(doc["meshes"]))
            self.assertEqual(1, len(doc["meshes"][0]["primitives"]))
            accessors = doc["accessors"]
            positions, normals = [np.frombuffer(blob, "<f4", count=accessors[i]["count"] * 3, offset=doc["bufferViews"][i]["byteOffset"]).reshape(-1, 3) for i in (0, 1)]
            indices = np.frombuffer(blob, "<u4", count=accessors[3]["count"], offset=doc["bufferViews"][3]["byteOffset"]).reshape(-1, 3)
            self.assertLessEqual(len(indices), limit)
            self.assertLess(len(indices), previous)
            previous = len(indices)
            self.assertTrue(np.all(np.isfinite(positions)))
            self.assertAlmostEqual(0.0, float(positions[:, 1].min()))
            self.assertGreater(float(positions[:, 2].max()), small.BED_HALF)
            cross = np.cross(positions[indices[:, 1]] - positions[indices[:, 0]], positions[indices[:, 2]] - positions[indices[:, 0]])
            self.assertTrue(np.all(np.sum(cross * normals[indices].sum(axis=1), axis=1) > 0.0))
            self.assertEqual(hashlib.sha256(raw).hexdigest()[:16], stand_ins[path][3])


if __name__ == "__main__":
    unittest.main()
