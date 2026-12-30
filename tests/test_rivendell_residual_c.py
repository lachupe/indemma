from __future__ import annotations

import json
import math
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from bake.side_pieces import side_kits
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _way_corridor_is_free
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks, rivendell_residual_c, textured_props

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "rivendell_residual_c"

PARTS = (
    ("rivendell_mirror_arcade", "mirror-arcade.glb", "panel", "C1"),
    ("rivendell_arcade_window", "arcade-window.glb", "panel", "C1"),
    ("rivendell_victory_painting", "victory-painting.glb", "panel", "C1"),
    ("rivendell_grand_chandelier", "grand-chandelier.glb", "item", "C1"),
    ("rivendell_blue_room_table", "blue-room-table.glb", "block", "C2"),
    ("rivendell_blue_room_chair", "blue-room-chair.glb", "block", "C2"),
    ("rivendell_parchment_flatfile", "parchment-flatfile.glb", "block", "C2"),
    ("rivendell_deeds_map_table", "deeds-map-table.glb", "block", "C2"),
    ("rivendell_green_highback_chair", "green-highback-chair.glb", "block", "C2"),
    ("rivendell_ranger_bed", "ranger-bed.glb", "block", "C3"),
    ("rivendell_ranger_foot_chest", "ranger-foot-chest.glb", "block", "C3"),
)


def _model(fname: str) -> Path:
    return (textured_props.OUT_DIR if Path(fname).stem in textured_props.PARTS else ASSETS) / fname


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


def _rivendell_wall_depths() -> tuple[float, float]:
    scale_plain = float(side_kits.module_depth("house_parts/rivendell/bay-plain"))
    scale_half = float(side_kits.module_depth("house_parts/rivendell/bay-half"))
    assert abs(scale_plain - scale_half) < 1e-6
    trims: list[float] = []
    stones: list[float] = []
    for name in ("bay-plain.glb", "bay-half.glb"):
        mesh = part_mesh.read(ROOT / "assets" / "house_parts" / "rivendell" / name)
        lo, _hi = part_mesh.bounds(mesh)
        trims.append(-float(lo[2]) * scale_plain)
        area_by_z: dict[float, float] = {}
        for surf in mesh:
            corners = surf["vertices"][surf["triangles"]]
            fn = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            norms = np.linalg.norm(fn, axis=1)
            areas = 0.5 * norms
            nz = fn[:, 2] / np.maximum(norms, 1e-9)
            cy = corners[:, :, 1].mean(axis=1)
            mask = (nz < -0.9) & (areas > 1e-4) & (cy > 0.34) & (cy < 3.79)
            cz = corners[mask, :, 2].mean(axis=1)
            for zval, area in zip(cz, areas[mask], strict=True):
                key = round(float(zval), 4)
                area_by_z[key] = area_by_z.get(key, 0.0) + float(area)
        assert area_by_z
        stone_z = max(area_by_z, key=area_by_z.__getitem__)
        stones.append(-stone_z * scale_plain)
    assert abs(stones[0] - stones[1]) < 1e-4
    return stones[0], max(trims)


def _wall_piece_face_depths(path: Path) -> tuple[float, float, float]:
    mesh = part_mesh.read(path)
    lo, _hi = part_mesh.bounds(mesh)
    min_pos_z: float | None = None
    area_by_z: dict[float, float] = {}
    for surf in mesh:
        corners = surf["vertices"][surf["triangles"]]
        fn = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        norms = np.linalg.norm(fn, axis=1)
        areas = 0.5 * norms
        nz = fn[:, 2] / np.maximum(norms, 1e-9)
        mask = (nz > 0.9) & (areas > 1e-5)
        cz = corners[mask, :, 2].mean(axis=1)
        for zval, area in zip(cz, areas[mask], strict=True):
            zf = float(zval)
            if zf > 0.0 and (min_pos_z is None or zf < min_pos_z):
                min_pos_z = zf
            if zf > 0.045:
                key = round(zf, 4)
                area_by_z[key] = area_by_z.get(key, 0.0) + float(area)
    assert min_pos_z is not None
    assert area_by_z
    primary_panel_z = max(area_by_z, key=area_by_z.__getitem__)
    return float(lo[2]), min_pos_z, primary_panel_z


class RivendellResidualCTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(_model(fname))) for key, fname, _shape, _batch in PARTS}

    def _check_indoor_room(self, rid: int, patch: dict) -> None:
        source = (ROOT / "data/map/rooms" / f"{rid // 1000:03d}.txt").read_text()
        room = source.split(f"\nid {rid}\n", 1)[1].split("\nroom ", 1)[0]
        self.assertIn("terrain INDOORS", room.splitlines())
        self.assertNotIn("environment", patch)

    def _world_boxes(
        self,
        room_key: str,
        dims: list[float] | None = None,
        room_scale: float | None = 1.0,
        anchor: str | None = None,
    ) -> list[tuple[str, object, object]]:
        use_dims = [1.0, 1.0] if dims is None else dims
        boxes = []
        for item in self.readings[room_key]["hand"]:
            if anchor is not None and item["anchor"] != anchor:
                continue
            holder_y = (
                4.15 - float(item["drop"]) - float(item["height"])
                if item.get("anchor") == "ceiling"
                else 0.0
            )
            boxes.extend(
                bree_details.room_item_world_aabbs(
                    item,
                    use_dims,
                    self.bounds,
                    self.rules_kinds,
                    self.imported,
                    room_scale=room_scale,
                    holder_y=holder_y,
                )
            )
        return boxes

    def _assert_no_pair_overlap(self, boxes: list[tuple[str, object, object]], label: str) -> None:
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), f"{label}: {boxes[i][0]} overlaps {boxes[j][0]}")

    def test_glbs_are_deterministic_watertight_single_node_without_coplanar_overlaps(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_residual_c.generate(out_dir)
            for _key, fname, _shape, _batch in PARTS:
                if Path(fname).stem in textured_props.PARTS:
                    continue
                path = ASSETS / fname
                self.assertEqual((out_dir / fname).read_bytes(), path.read_bytes(), fname)
                mesh = part_mesh.read(path)
                doc = _header(path)
                expected_prims = 2 if fname == "blue-room-table.glb" else 1
                self.assertEqual(
                    (len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"]), len(doc["meshes"][0]["primitives"])),
                    (1, 1, expected_prims, expected_prims),
                    fname,
                )
                for prim in doc["meshes"][0]["primitives"]:
                    attrs = prim["attributes"]
                    self.assertIn("POSITION", attrs, fname)
                    self.assertIn("NORMAL", attrs, fname)
                    self.assertIn("TEXCOORD_0", attrs, fname)
                    self.assertIn("COLOR_0", attrs, fname)
                    self.assertIn("indices", prim, fname)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
                self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, fname)

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        valid_shapes = _stand_in_shapes()
        for key, fname, shape, _batch in PARTS:
            path = _model(fname)
            res_path = f"res://{path.relative_to(ROOT).as_posix()}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertIn(shape, valid_shapes, key)
            self.assertIn(row["stand_in"], valid_shapes, key)
            self.assertEqual(row["stand_in"], shape, key)
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
            if key == "rivendell_blue_room_table":
                self.assertTrue(row.get("keep_emission") is True, key)
            else:
                self.assertFalse(row.get("keep_emission", False), key)
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/rivendell_residual_c"]
        self.assertEqual(len(matching), 1)

    def test_c1_hall_of_mirrors(self) -> None:
        self.assertEqual(self.layout["mume:4170222"], {"wall_kit": "rivendell_wall"})
        self.assertEqual(overlay_check.patch_error(self.layout["mume:4170222"]), "")
        row = self.readings["mume:4170222"]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertTrue(row["curated"])
        self._check_indoor_room(105082, row)
        self.assertEqual(row["suppress"], ["column", "lamp"])
        self.assertEqual(len(row["hand"]), 38)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        counts = {
            piece: sum(1 for item in row["hand"] if item["pieces"] == [piece])
            for piece in (
                "rivendell_mirror_arcade",
                "rivendell_arcade_window",
                "rivendell_victory_painting",
                "rivendell_grand_chandelier",
            )
        }
        self.assertEqual(
            counts,
            {
                "rivendell_mirror_arcade": 17,
                "rivendell_arcade_window": 17,
                "rivendell_victory_painting": 2,
                "rivendell_grand_chandelier": 2,
            },
        )
        arcade_seq = [
            item["pieces"][0]
            for item in row["hand"]
            if item["pieces"][0] in ("rivendell_mirror_arcade", "rivendell_arcade_window")
        ]
        self.assertEqual(len(arcade_seq), 34)
        for i in range(len(arcade_seq)):
            expected = "rivendell_arcade_window" if i % 2 == 0 else "rivendell_mirror_arcade"
            self.assertEqual(arcade_seq[i], expected, f"bay {i}")

        boxes = self._world_boxes("mume:4170222")
        self._assert_no_pair_overlap(boxes, "105082")
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes, (8.0, 0.0), (0.0, 0.0)))

        stone_depth, trim_depth = _rivendell_wall_depths()
        self.assertAlmostEqual(stone_depth, 0.275, delta=0.002)
        self.assertAlmostEqual(trim_depth, 0.300, delta=0.002)
        face_depths = {
            "rivendell_mirror_arcade": _wall_piece_face_depths(_model("mirror-arcade.glb")),
            "rivendell_arcade_window": _wall_piece_face_depths(_model("arcade-window.glb")),
            "rivendell_victory_painting": _wall_piece_face_depths(ASSETS / "victory-painting.glb"),
        }

        for item in row["hand"]:
            bname, lo, hi = bree_details.room_item_world_aabbs(
                item,
                [1.0, 1.0],
                self.bounds,
                self.rules_kinds,
                self.imported,
                room_scale=1.0,
                holder_y=4.15 - float(item["drop"]) - float(item["height"]) if item["anchor"] == "ceiling" else 0.0,
            )[0]
            if item["anchor"] == "ceiling":
                self.assertGreaterEqual(float(lo[1]), 2.60, bname)
                self.assertLessEqual(float(hi[1]), 4.15, bname)
                continue
            self.assertLess(float(hi[1]), 4.15, bname)
            self.assertEqual(item["off"], 0.31, bname)
            rear_z, min_pos_z, primary_z = face_depths[item["pieces"][0]]
            rear_from_wall = float(item["off"]) + rear_z
            self.assertGreater(rear_from_wall, 0.0, bname)
            self.assertLess(rear_from_wall, stone_depth, bname)
            self.assertAlmostEqual(rear_from_wall, 0.25, delta=0.002, msg=bname)
            self.assertGreater(float(item["off"]) + min_pos_z, trim_depth, bname)
            self.assertGreater(float(item["off"]) + primary_z, trim_depth + 0.05, bname)
            side = item["side"]
            if side == "north":
                rear, front = float(lo[2]), float(hi[2])
                self.assertAlmostEqual(rear, -7.75, delta=0.002, msg=bname)
                self.assertLess(rear, -(8.0 - stone_depth), bname)
                self.assertGreater(front, -(8.0 - trim_depth), bname)
                span = (float(lo[0]), float(hi[0]))
            elif side == "south":
                rear, front = float(hi[2]), float(lo[2])
                self.assertAlmostEqual(rear, 7.75, delta=0.002, msg=bname)
                self.assertGreater(rear, 8.0 - stone_depth, bname)
                self.assertLess(front, 8.0 - trim_depth, bname)
                span = (float(lo[0]), float(hi[0]))
            elif side == "west":
                rear, front = float(lo[0]), float(hi[0])
                self.assertAlmostEqual(rear, -7.75, delta=0.002, msg=bname)
                self.assertLess(rear, -(8.0 - stone_depth), bname)
                self.assertGreater(front, -(8.0 - trim_depth), bname)
                span = (float(lo[2]), float(hi[2]))
            else:
                rear, front = float(hi[0]), float(lo[0])
                self.assertAlmostEqual(rear, 7.75, delta=0.002, msg=bname)
                self.assertGreater(rear, 8.0 - stone_depth, bname)
                self.assertLess(front, 8.0 - trim_depth, bname)
                span = (float(lo[2]), float(hi[2]))
                self.assertFalse(min(span[1], 2.38) > max(span[0], -2.38), f"105082 gate clearance violated: {span}")
            self.assertGreaterEqual(span[0], -7.20, bname)
            self.assertLessEqual(span[1], 7.20, bname)

    def test_c2_blue_room_and_deeds_office(self) -> None:
        self.assertEqual(self.layout["mm:104157"], {"wall_kit": "rivendell_wall"})
        self.assertEqual(overlay_check.patch_error(self.layout["mm:104157"]), "")
        wall_kits = _load("data/props/wall_kits.json")
        kits = wall_kits["kits"]
        wall_kit = kits["rivendell_wall"]
        house_kit = kits["rivendell_house"]
        windows = set(wall_kits["windows"])
        self.assertEqual(wall_kit.get("inside", ""), "")
        self.assertEqual(wall_kit["files"]["wall"], wall_kit["files"]["wall_detail"])
        self.assertFalse(any(part in windows for part in wall_kit["files"].values()))
        self.assertEqual(wall_kit["files"]["gate"], house_kit["files"]["gate"])
        self.assertEqual(wall_kit["own_leaf"], house_kit["own_leaf"])

        table_path = ASSETS / "blue-room-table.glb"
        table_doc = _header(table_path)
        self.assertEqual(table_doc["extensionsUsed"], ["KHR_materials_emissive_strength"])
        mat_opaque, mat_glow = table_doc["materials"]
        self.assertNotIn("emissiveFactor", mat_opaque)
        self.assertNotIn("extensions", mat_opaque)
        emissive = mat_glow["emissiveFactor"]
        self.assertGreater(emissive[2], max(emissive[0], emissive[1]))
        self.assertGreaterEqual(mat_glow["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"], 1.5)
        table_surfaces = part_mesh.read(table_path)
        self.assertEqual(len(table_surfaces), 2)
        opaque_verts, glow_verts = table_surfaces[0]["vertices"], table_surfaces[1]["vertices"]
        self.assertLessEqual(float(opaque_verts[:, 1].max()), 1.031)
        self.assertGreaterEqual(float(glow_verts[:, 1].min()), 0.97)
        self.assertLessEqual(float(np.abs(glow_verts[:, 0]).max()), 0.25)
        self.assertLessEqual(float(np.abs(glow_verts[:, 2]).max()), 0.25)

        flatfile_verts = part_mesh.read(ASSETS / "parchment-flatfile.glb")[0]["vertices"]
        for sy in (0.08, 0.31, 0.54, 0.77):
            for bay_x in (-1.0, 0.0, 1.0):
                for k in range(3):
                    sx = bay_x + (k - 1) * 0.23
                    mask = (
                        (np.abs(flatfile_verts[:, 0] - sx) < 0.06)
                        & (flatfile_verts[:, 1] > sy + 0.035)
                        & (flatfile_verts[:, 1] < sy + 0.16)
                        & (flatfile_verts[:, 2] > 0.13)
                        & (flatfile_verts[:, 2] < 0.19)
                    )
                    band = flatfile_verts[mask]
                    self.assertGreater(len(band), 0, f"missing roll band at {sx},{sy}")
                    self.assertAlmostEqual(float(band[:, 1].min()), sy + 0.036, delta=0.002, msg=f"floating roll at {sx},{sy}")

        blue = self.readings["mm:104157"]
        self.assertEqual(overlay_check.patch_error(blue), "")
        self.assertTrue(blue["curated"])
        self._check_indoor_room(104157, blue)
        self.assertEqual(blue["suppress"], ["table", "lamp"])
        self.assertEqual(len([item for item in blue["hand"] if item["anchor"] == "floor"]), 5)
        for item in blue["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        boxes_blue = self._world_boxes("mm:104157", anchor="floor")
        self._assert_no_pair_overlap(boxes_blue, "104157")
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes_blue, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_blue, (-8.0, 0.0), (0.0, 0.0)))
        _stone_depth, trim_depth = _rivendell_wall_depths()
        clear = 8.0 - trim_depth
        for name, lo, hi in boxes_blue:
            self.assertGreater(float(lo[0]), -clear, name)
            self.assertLess(float(hi[0]), clear, name)
            self.assertGreater(float(lo[2]), -clear, name)
            self.assertLess(float(hi[2]), clear, name)
            self.assertLess(float(hi[1]), 4.15, name)

        deeds = self.readings["mume:2064013"]
        self.assertEqual(overlay_check.patch_error(deeds), "")
        self.assertTrue(deeds["curated"])
        self._check_indoor_room(114396, deeds)
        self.assertEqual(deeds["suppress"], ["shelf", "table"])
        self.assertEqual(len(deeds["hand"]), 6)
        for item in deeds["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        for scale in (1.0, None):
            boxes_deeds = self._world_boxes("mume:2064013", dims=[1.0, 0.5], room_scale=scale)
            self._assert_no_pair_overlap(boxes_deeds, f"114396@{scale}")
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes_deeds, (0.0, 0.0, 0.0)))
            self.assertTrue(_way_corridor_is_free(boxes_deeds, (0.0, -4.0), (0.0, 0.0)))
            for name, lo, hi in boxes_deeds:
                self.assertGreater(float(lo[0]), -7.85, name)
                self.assertLess(float(hi[0]), 7.85, name)
                self.assertGreater(float(lo[2]), -3.85, name)
                self.assertLess(float(hi[2]), 3.85, name)
                if name == "rivendell_parchment_flatfile":
                    self.assertLess(float(hi[1]), 1.15, name)

    def test_c3_rangers_quarters(self) -> None:
        row = self.readings["mume:3008063"]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertTrue(row["curated"])
        self.assertEqual(row["environment"], "interior")
        self.assertEqual(row["suppress"], ["bed", "chest", "bow_rack", "target"])
        self.assertEqual(len(row["hand"]), 8)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        for scale in (1.0, None):
            boxes = self._world_boxes("mume:3008063", dims=[1.0, 0.5], room_scale=scale)
            self._assert_no_pair_overlap(boxes, f"8040@{scale}")
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
            self.assertTrue(_way_corridor_is_free(boxes, (0.0, -4.0), (0.0, 0.0)))
            for name, lo, hi in boxes:
                self.assertGreater(float(lo[0]), -7.85, name)
                self.assertLess(float(hi[0]), 7.85, name)
                self.assertGreater(float(lo[2]), -3.85, name)
                self.assertLess(float(hi[2]), 3.85, name)
                self.assertFalse(float(hi[0]) > -4.5 and float(lo[0]) < 4.5, f"8040 central aisle blocked by {name}")
                if name == "rivendell_ranger_bed":
                    self.assertLess(float(hi[1]), 1.15, name)

        bed_mesh = part_mesh.read(ASSETS / "ranger-bed.glb")
        verts = np.vstack([s["vertices"] for s in bed_mesh])
        head_z = float(verts[verts[:, 1] > 0.75][:, 2].mean())
        foot_z = float(verts[(verts[:, 1] > 0.45) & (verts[:, 1] < 0.55) & (verts[:, 2] < -0.9)][:, 2].mean())
        piece_yaw = float(self.rules_kinds["bed"]["pieces"][0]["yaw"])
        for facing, expect_west in ((90.0, True), (270.0, False)):
            total_yaw = math.radians(180.0 - facing) + piece_yaw
            head_x = math.sin(total_yaw) * head_z
            foot_x = math.sin(total_yaw) * foot_z
            if expect_west:
                self.assertLess(head_x, foot_x)
            else:
                self.assertGreater(head_x, foot_x)


if __name__ == "__main__":
    unittest.main()
