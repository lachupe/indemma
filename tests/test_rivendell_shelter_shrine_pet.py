from __future__ import annotations

import json
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.inputs import room_materials
from bake.layout_py import overlay_check
from bake.room_rules.room_facts import look
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _way_corridor_is_free
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks, rivendell_residual_c, rivendell_shelter_shrine_pet

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "rivendell_shelter_shrine_pet"

PARTS = (
    ("rivendell_silk_pavilion_drape", "silk-pavilion-drape.glb", "block", "S1"),
    ("rivendell_refugee_pallet", "refugee-pallet.glb", "block", "S1"),
    ("rivendell_refugee_bundles", "refugee-bundles.glb", "block", "S1"),
    ("rivendell_yavanna_tapestry", "yavanna-tapestry.glb", "block", "S2"),
    ("rivendell_yavanna_offering_table", "yavanna-offering-table.glb", "block", "S2"),
    ("rivendell_yavanna_crystal_lamp", "yavanna-crystal-lamp.glb", "item", "S2"),
    ("rivendell_pet_stand_booth", "pet-stand-booth.glb", "block", "S3"),
    ("rivendell_pet_hitching_trough", "pet-hitching-trough.glb", "block", "S3"),
    ("rivendell_pet_stand_sign", "pet-stand-sign.glb", "post", "S3"),
)

EMISSIVE_PIECES: set[str] = {"rivendell_yavanna_crystal_lamp"}


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _stand_in_shapes() -> set[str]:
    text = (ROOT / "src" / "runtime" / "render" / "stand_ins.gd").read_text(encoding="utf-8")
    match = re.search(r"const SHAPES: Dictionary\[String, String\] = \{(.*?)\n\}", text, re.S)
    assert match is not None
    return set(re.findall(r'"([^"]+)":\s*"[^"]+"', match.group(1)))


def _piece_bounds_and_tables() -> tuple[dict[str, tuple[np.ndarray, np.ndarray]], dict, dict]:
    piece_bounds: dict[str, tuple[np.ndarray, np.ndarray]] = {}
    for piece_id, filename, _shape, _batch in PARTS:
        piece_bounds[piece_id] = part_mesh.bounds(part_mesh.read(ASSETS / filename))
    rules_kinds = _load("data/props/rules.json")["kinds"]
    imported_pieces = _load("data/props/imported_pieces.json")["pieces"]
    return piece_bounds, rules_kinds, imported_pieces


def _room_boxes(
    key: str,
    dims: list[float],
    room_scale: float | None = 1.0,
) -> list[tuple[str, np.ndarray, np.ndarray]]:
    readings = _load("data/overlays/readings.json")["rooms"][key]
    piece_bounds, rules_kinds, imported_pieces = _piece_bounds_and_tables()
    boxes: list[tuple[str, np.ndarray, np.ndarray]] = []
    for item in readings["hand"]:
        boxes.extend(
            bree_details.room_item_world_aabbs(
                item,
                dims,
                piece_bounds,
                rules_kinds,
                imported_pieces,
                room_scale=room_scale,
            )
        )
    return boxes


class RivendellShelterShrinePetTest(unittest.TestCase):
    def test_glbs_deterministic_watertight_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = _load("data/asset-provenance.json")["packs"]
        pack_ids = {p.get("id") for p in provenance}
        self.assertIn("rivendell-shelter-shrine-pet-1226", pack_ids)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp:
            rebuilt = rivendell_shelter_shrine_pet.generate(Path(tmp))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, _batch in PARTS:
                self.assertIn(shape, shapes)
                path = ASSETS / filename
                self.assertTrue(path.is_file(), filename)
                self.assertEqual(path.read_bytes(), (Path(tmp) / filename).read_bytes(), filename)
                header = _header(path)
                self.assertEqual(len(header["nodes"]), 1)
                self.assertNotIn("matrix", header["nodes"][0])
                self.assertNotIn("translation", header["nodes"][0])
                self.assertNotIn("rotation", header["nodes"][0])
                self.assertNotIn("scale", header["nodes"][0])
                for prim in header["meshes"][0]["primitives"]:
                    attrs = prim["attributes"]
                    for key in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0"):
                        self.assertIn(key, attrs, (filename, key))
                    self.assertIn("indices", prim, filename)
                mesh = part_mesh.read(path)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertEqual(part_mesh.open_edges(mesh), 0, filename)
                self.assertAlmostEqual(part_mesh.turned_away(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=5, msg=filename)
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, filename)
                res_key = f"res://assets/house_parts/rivendell_shelter_shrine_pet/{filename}"
                expected_row = rivendell_residual_c.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected_row, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"], expected_row, piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "rivendell-shelter-shrine-pet-1226")
                if piece_id in EMISSIVE_PIECES:
                    self.assertTrue(piece.get("keep_emission"), piece_id)
                else:
                    self.assertNotIn("keep_emission", piece, piece_id)

    def test_room_18155_silk_pavilion(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        entry = readings["mume:15122684"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        mats = room_materials.whole()["mume:15122684"]
        self.assertEqual(mats["walls"], "hide")
        self.assertEqual(mats["floor"], "rushes")
        self.assertEqual(mats["culture"], "elven")
        self.assertEqual(mats["state"], "neglected")
        self.assertEqual(look.wall_look(mats), "canvas")
        self.assertEqual(look.masonry_of(mats, "elven"), "worked")
        self.assertEqual(look.kit_for("elven", "neglected", "worked", True, "canvas", "hide"), "")
        self.assertEqual(entry["suppress"], ["tent", "bedroll", "crate"])
        boxes = _room_boxes("mume:15122684", [1.0, 1.0], room_scale=1.0)
        for name, lo, hi in boxes:
            self.assertGreaterEqual(float(lo[0]), -7.64, name)
            self.assertLessEqual(float(hi[0]), 7.64, name)
            self.assertGreaterEqual(float(lo[2]), -7.64, name)
            self.assertLessEqual(float(hi[2]), 7.64, name)
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=name)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(
                    _boxes_overlap_3d(boxes[i], boxes[j]),
                    (boxes[i][0], boxes[j][0]),
                )
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (8.0, 0.0), (0.0, 0.0), half_width=1.5))

    def test_yavanna_crystal_lamp_emissive_separation(self) -> None:
        header = _header(ASSETS / "yavanna-crystal-lamp.glb")
        self.assertIn("KHR_materials_emissive_strength", header.get("extensionsUsed", []))
        prims = header["meshes"][0]["primitives"]
        self.assertEqual(len(prims), 2)
        mat0 = header["materials"][prims[0]["material"]]
        mat1 = header["materials"][prims[1]["material"]]
        self.assertNotIn("emissiveFactor", mat0)
        self.assertEqual(mat1["emissiveFactor"], [1.0, 0.9, 0.62])
        self.assertEqual(mat1["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"], 2.0)

    def test_room_113486_yavanna_shrine(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        entry = readings["mume:9490157"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        mats = room_materials.whole()["mume:9490157"]
        self.assertEqual(mats["walls"], "timber")
        self.assertEqual(mats["culture"], "elven")
        self.assertEqual(mats["tone"], "warm")
        self.assertEqual(look.wall_look(mats), "logs")
        self.assertEqual(look.masonry_of(mats, "elven"), "worked")
        self.assertEqual(look.kit_for("elven", "", "worked", True, "logs", "timber"), "")
        self.assertEqual(entry["suppress"], ["wall_painting", "table", "lamp"])
        boxes = _room_boxes("mume:9490157", [1.0, 1.0], room_scale=1.0)
        for name, lo, hi in boxes:
            self.assertGreaterEqual(float(lo[0]), -7.65, name)
            self.assertLessEqual(float(hi[0]), 7.65, name)
            self.assertGreaterEqual(float(lo[2]), -7.65, name)
            self.assertLessEqual(float(hi[2]), 7.65, name)
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=name)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(
                    _boxes_overlap_3d(boxes[i], boxes[j]),
                    (boxes[i][0], boxes[j][0]),
                )
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (-8.0, 0.0), (0.0, 0.0), half_width=1.5))

    def test_room_8043_pet_stand(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        entry = readings["mume:14364494"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertNotIn("materials", entry)
        self.assertEqual(entry["suppress"], ["signpost", "cage", "hay"])
        layout = _load("data/overlays/layout_hand.json")["rooms"]["mume:14364494"]
        self.assertEqual(layout["size"]["cells"], [0.25, 1.0])
        self.assertNotIn("wall_kit", layout)
        low_wall_path = ROOT / "assets" / "wallkits" / "low_walls" / "low-wall-elven.glb"
        if low_wall_path.is_file():
            lw_lo, lw_hi = part_mesh.bounds(part_mesh.read(low_wall_path))
            wall_depth = max(abs(float(lw_lo[2])), abs(float(lw_hi[2])))
        else:
            wall_depth = 0.25
        west_limit = -2.0 + wall_depth
        z_limit = 8.0 - wall_depth
        for scale_mode in (1.0, None):
            boxes = _room_boxes("mume:14364494", [0.25, 1.0], room_scale=scale_mode)
            for name, lo, hi in boxes:
                self.assertGreaterEqual(float(lo[0]), west_limit, (scale_mode, name))
                self.assertLessEqual(float(hi[0]), -0.50, (scale_mode, name))
                self.assertGreaterEqual(float(lo[2]), -z_limit, (scale_mode, name))
                self.assertLessEqual(float(hi[2]), z_limit, (scale_mode, name))
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=(scale_mode, name))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(
                        _boxes_overlap_3d(boxes[i], boxes[j]),
                        (scale_mode, boxes[i][0], boxes[j][0]),
                    )
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), scale_mode)
            self.assertTrue(_way_corridor_is_free(boxes, (2.0, 0.0), (0.0, 0.0), half_width=0.5), scale_mode)


if __name__ == "__main__":
    unittest.main()
