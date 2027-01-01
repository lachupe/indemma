from __future__ import annotations

import json
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tests import havens_models
from tools.house_lab import bree_details, forlond_details, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "forlond_details"

PARTS = (
    ("forlond_white_ship_mainmast", "white-ship-mainmast.glb", "post", "N1"),
    ("forlond_white_ship_mizzen", "white-ship-mizzen.glb", "post", "N1"),
    ("forlond_white_ship_helm", "white-ship-helm.glb", "item", "N1"),
    ("forlond_white_ship_foremast", "white-ship-foremast.glb", "post", "N1"),
    ("forlond_white_ship_prow", "white-ship-prow.glb", "post", "N1"),
    ("forlond_crystal_tree_column", "crystal-tree-column.glb", "post", "N2"),
    ("forlond_crystal_bench", "crystal-bench.glb", "block", "N2"),
    ("forlond_osse_uinen_sculpture", "osse-uinen-sculpture.glb", "post", "N3"),
    ("forlond_sea_wave_fresco", "sea-wave-fresco.glb", "panel", "N3"),
    ("forlond_glass_map_case", "glass-map-case.glb", "block", "N3"),
    ("forlond_fishnet_ceiling_swag", "fishnet-ceiling-swag.glb", "item", "N3"),
    ("forlond_meeting_bench", "meeting-bench.glb", "block", "N3"),
    ("forlond_ship_repair_hull", "ship-repair-hull.glb", "ship", "N3"),
    ("forlond_ship_ribcage_hull", "ship-ribcage-hull.glb", "ship", "N3"),
    ("forlond_hanging_sails_rack", "hanging-sails-rack.glb", "post", "N3"),
)


def _stand_in_shapes() -> set[str]:
    text = (ROOT / "src" / "runtime" / "render" / "stand_ins.gd").read_text(encoding="utf-8")
    match = re.search(r"const SHAPES: Dictionary\[String, String\] = \{(.*?)\n\}", text, re.S)
    assert match is not None
    return set(re.findall(r'"([^"]+)":\s*"[^"]+"', match.group(1)))


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _mesh_triangles(path: Path) -> list[tuple[np.ndarray, np.ndarray, np.ndarray]]:
    mesh = part_mesh.read(path)
    out: list[tuple[np.ndarray, np.ndarray, np.ndarray]] = []
    for s in mesh:
        verts = s["vertices"]
        for tri in s["triangles"]:
            out.append((verts[tri[0]], verts[tri[1]], verts[tri[2]]))
    return out


def _triangles_overlap_2d(
    t1: tuple[np.ndarray, np.ndarray, np.ndarray],
    t2: tuple[np.ndarray, np.ndarray, np.ndarray],
    axis: int,
) -> bool:
    axes = [0, 1, 2]
    axes.remove(axis)
    p1 = np.array([[float(p[axes[0]]), float(p[axes[1]])] for p in t1], dtype=np.float64)
    p2 = np.array([[float(p[axes[0]]), float(p[axes[1]])] for p in t2], dtype=np.float64)
    for tri in (p1, p2):
        for i in range(3):
            edge = tri[(i + 1) % 3] - tri[i]
            normal = np.array([-edge[1], edge[0]], dtype=np.float64)
            length = float(np.linalg.norm(normal))
            if length < 1e-9:
                return False
            normal /= length
            d1 = p1 @ normal
            d2 = p2 @ normal
            if float(d1.max()) <= float(d2.min()) + 1e-5 or float(d2.max()) <= float(d1.min()) + 1e-5:
                return False
    return True


def _coplanar_overlaps(tris: list[tuple[np.ndarray, np.ndarray, np.ndarray]]) -> dict[tuple[float, float, float, float], int]:
    buckets: dict[tuple[float, float, float, float], list[tuple[np.ndarray, np.ndarray, np.ndarray]]] = {}
    for a, b, c in tris:
        n = np.cross(b - a, c - a)
        ln = float(np.linalg.norm(n))
        if ln < 1e-8:
            continue
        n = n / ln
        d = float(np.dot(n, a))
        key = (round(float(n[0]), 3), round(float(n[1]), 3), round(float(n[2]), 3), round(d, 4))
        buckets.setdefault(key, []).append((a, b, c))
    hits: dict[tuple[float, float, float, float], int] = {}
    for key, items in buckets.items():
        if len(items) < 2:
            continue
        axis = int(np.argmax(np.abs(key[:3])))
        count = 0
        for i in range(len(items)):
            for j in range(i + 1, len(items)):
                if _triangles_overlap_2d(items[i], items[j], axis):
                    count += 1
        if count:
            hits[key] = count
    return hits


def _way_corridor_is_free(
    boxes: list[tuple[str, object, object]],
    p0: tuple[float, float],
    p1: tuple[float, float],
    half_width: float = 1.0,
    samples: int = 41,
) -> bool:
    for i in range(samples):
        t = i / (samples - 1) if samples > 1 else 0.0
        px = p0[0] + (p1[0] - p0[0]) * t
        pz = p0[1] + (p1[1] - p0[1]) * t
        for _name, lo, hi in boxes:
            if (
                float(hi[0]) > px - half_width
                and float(lo[0]) < px + half_width
                and float(hi[1]) > rivendell_landmarks.STAND_LOW
                and float(lo[1]) < rivendell_landmarks.STAND_HIGH
                and float(hi[2]) > pz - half_width
                and float(lo[2]) < pz + half_width
            ):
                return False
    return True


def _boxes_overlap_3d(a: tuple[str, object, object], b: tuple[str, object, object]) -> bool:
    _na, alo, ahi = a
    _nb, blo, bhi = b
    return all(float(ahi[i]) > float(blo[i]) + 1e-4 and float(bhi[i]) > float(alo[i]) + 1e-4 for i in range(3))


class ForlondDetailsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for key, fname, _shape, _batch in PARTS}
        board = havens_models.vertices(cls.imported["made_notice_board"])
        cls.bounds["made_notice_board"] = (board.min(axis=0), board.max(axis=0))
        havens_models.installed_bounds(cls.bounds, cls.imported)

    def _world_boxes(self, room_key: str) -> list[tuple[str, object, object]]:
        boxes = []
        for item in self.readings[room_key]["hand"]:
            holder_y = (
                4.15 - float(item["drop"]) - float(item["height"])
                if item.get("anchor") == "ceiling"
                else 0.0
            )
            boxes.extend(
                bree_details.room_item_world_aabbs(
                    item,
                    [1.0, 1.0],
                    self.bounds,
                    self.rules_kinds,
                    self.imported,
                    holder_y=holder_y,
                )
            )
        return boxes

    def _assert_no_pair_overlap(self, boxes: list[tuple[str, object, object]], label: str) -> None:
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), f"{label}: {boxes[i][0]} overlaps {boxes[j][0]}")

    def test_glbs_are_deterministic_watertight_single_node_without_coplanar_overlaps(self) -> None:
        with tempfile.TemporaryDirectory() as tmp_a, tempfile.TemporaryDirectory() as tmp_b:
            out_a = Path(tmp_a)
            out_b = Path(tmp_b)
            forlond_details.generate(out_a)
            forlond_details.generate(out_b)
            for _key, fname, _shape, _batch in PARTS:
                path = ASSETS / fname
                rebuilt_a = (out_a / fname).read_bytes()
                rebuilt_b = (out_b / fname).read_bytes()
                self.assertEqual(rebuilt_a, rebuilt_b, fname)
                havens_models.assert_glb_matches(self, path.read_bytes(), rebuilt_a, f"forlond_details/{fname}")
                mesh = part_mesh.read(path)
                doc = _header(path)
                self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
                attrs = doc["meshes"][0]["primitives"][0]["attributes"]
                self.assertIn("TEXCOORD_0", attrs, fname)
                self.assertIn("COLOR_0", attrs, fname)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
                self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, fname)

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        valid_shapes = _stand_in_shapes()
        for key, fname, shape, _batch in PARTS:
            path = ASSETS / fname
            res_path = f"res://assets/house_parts/forlond_details/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertIn(shape, valid_shapes, key)
            self.assertIn(row["stand_in"], valid_shapes, key)
            self.assertEqual(row["stand_in"], shape, key)
            if row["kit"] == "havens-details":
                res_path = "res://assets/props/meshy-havens-details/" + key.replace("_", "-") + ".glb"
                path = ROOT / res_path.removeprefix("res://")
                size = self.bounds[key][1] - self.bounds[key][0]
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/forlond_details"]
        self.assertEqual(len(matching), 1)

    def test_n1_white_ship_decks_clear_ways_and_stairwell(self) -> None:
        row_mid = self.readings["mume:6007578"]
        row_aft = self.readings["mume:1331448"]
        row_fore = self.readings["mume:12373955"]
        for row in (row_mid, row_aft, row_fore):
            self.assertEqual(overlay_check.patch_error(row), "")
            self.assertEqual(row["waterfront"]["kind"], "vessel")
            for item in row["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertEqual(row_mid["suppress"], ["banner"])
        self.assertEqual(row_fore["suppress"], ["statue"])

        boxes_mid = self._world_boxes("mume:6007578")
        boxes_aft = self._world_boxes("mume:1331448")
        boxes_fore = self._world_boxes("mume:12373955")
        self._assert_no_pair_overlap(boxes_mid, "1708")
        self._assert_no_pair_overlap(boxes_aft, "1840")
        self._assert_no_pair_overlap(boxes_fore, "1841")

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes_mid, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_mid, (0.0, -8.0), (0.0, 8.0)))
        self.assertTrue(_way_corridor_is_free(boxes_mid, (8.0, 0.0), (0.0, 0.0)))

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes_aft, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_aft, (0.0, 8.0), (0.0, 0.0)))
        for name, lo, hi in boxes_aft:
            self.assertFalse(float(hi[0]) > 2.5 and float(lo[2]) < -2.5, f"1840 stairwell blocked by {name}")

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes_fore, (0.0, 0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_fore, (0.0, -8.0), (0.0, 0.0)))

        by_name = {name: (lo, hi) for name, lo, hi in boxes_mid + boxes_aft + boxes_fore}
        self.assertGreater(float(by_name["forlond_white_ship_mainmast"][1][1]), float(by_name["forlond_white_ship_foremast"][1][1]))
        self.assertGreater(float(by_name["forlond_white_ship_foremast"][1][1]), float(by_name["forlond_white_ship_mizzen"][1][1]))
        self.assertLess(float(by_name["forlond_white_ship_mainmast"][1][0]), -1.2)
        self.assertLess(float(by_name["forlond_white_ship_mizzen"][1][0]), -1.2)
        self.assertLess(float(by_name["forlond_white_ship_foremast"][1][0]), -1.4)
        self.assertGreater(float(by_name["forlond_white_ship_prow"][0][2]), 2.0)

    def test_l1_lorien_stray_prop_suppressions(self) -> None:
        expected = {
            "mume:4910039": ["timber_outlook"],
            "mume:11674173": ["timber_outlook"],
            "mume:3859292": ["timber_outlook"],
            "mume:4805400": ["timber_outlook"],
            "mume:8925006": ["timber_outlook"],
            "mume:10098525": ["timber_outlook"],
            "mume:8717608": ["timber_outlook"],
            "mume:6694844": ["timber_outlook"],
            "mume:5160164": ["timber_outlook"],
            "mume:12486651": ["timber_outlook"],
            "mume:2466404": ["timber_outlook"],
            "mume:5503287": ["fence_run"],
            "mume:5252282": ["fence_run"],
            "mume:11038634": ["fence_run"],
            "mume:1757624": ["archway"],
            "mume:2303576": ["shield", "stall", "barrel"],
        }
        for key, wanted in expected.items():
            row = self.readings[key]
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertTrue(row["curated"], key)
            self.assertLessEqual(set(wanted), set(row["suppress"]), key)
        dye = self.readings["mume:2303576"]["hand"]
        self.assertEqual([item["pieces"] for item in dye], [["lorien_dye_buckets"]] * 2)

    def test_n2_crystal_chamber_and_forlond_suppressions(self) -> None:
        self.assertEqual(self.layout["mm:17836"]["wall_kit"], "havens_lantern")
        self.assertEqual(overlay_check.patch_error(self.layout["mm:17836"]), "")
        crystal = self.readings["mm:17836"]
        self.assertEqual(overlay_check.patch_error(crystal), "")
        self.assertEqual(crystal["suppress"], ["column", "bench"])
        for item in crystal["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        boxes = self._world_boxes("mm:17836")
        self.assertEqual(len(boxes), 6)
        self._assert_no_pair_overlap(boxes, "17836")
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for name, lo, hi in boxes:
            self.assertLess(float(hi[1]), 4.15, name)
            self.assertFalse(float(hi[0]) > 2.5 and float(lo[2]) < -2.5, f"17836 stairwell blocked by {name}")
        for key, wanted in (
            ("mume:3845053", ["timber_outlook"]),
            ("mume:8992574", ["landing"]),
            ("mume:7750956", ["landing"]),
            ("mume:11433316", ["bench"]),
        ):
            row = self.readings[key]
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertEqual(row["suppress"], wanted, key)

    def test_n3_forlond_signature_landmarks(self) -> None:
        expected_suppress = {
            "mume:598433": ["statue", "wall_painting"],
            "mume:10803936": ["bench", "notice"],
            "mume:3651667": ["boat"],
            "mume:1028142": ["boat"],
        }
        rooms = (
            "mume:598433",
            "mume:11396600",
            "mume:6921107",
            "mume:10803936",
            "mume:3651667",
            "mume:1028142",
            "mume:4634633",
        )
        all_boxes: dict[str, list[tuple[str, object, object]]] = {}
        for key in rooms:
            row = self.readings[key]
            self.assertEqual(overlay_check.patch_error(row), "", key)
            self.assertTrue(row["curated"], key)
            if key in expected_suppress:
                self.assertEqual(row["suppress"], expected_suppress[key], key)
            for item in row["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "", key)
            boxes = self._world_boxes(key)
            self._assert_no_pair_overlap(boxes, key)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), key)
            all_boxes[key] = boxes

        boxes_temple = all_boxes["mume:598433"]
        self.assertTrue(_way_corridor_is_free(boxes_temple, (-8.0, 0.0), (0.0, 0.0)))
        for name, lo, hi in boxes_temple:
            self.assertLess(float(hi[1]), 4.15, name)
            self.assertFalse(float(hi[0]) > 2.5 and float(lo[2]) < -2.5, f"1773 stairwell blocked by {name}")
        fresco_items = [item for item in self.readings["mume:598433"]["hand"] if item["pieces"] == ["forlond_sea_wave_fresco"]]
        self.assertEqual(len(fresco_items), 3)
        fresco_boxes = {
            item["side"]: bree_details.room_item_world_aabbs(
                item,
                [1.0, 1.0],
                self.bounds,
                self.rules_kinds,
                self.imported,
            )[0]
            for item in fresco_items
        }
        self.assertGreater(float(fresco_boxes["south"][2][2]), 7.52)
        self.assertGreater(float(fresco_boxes["east"][2][0]), 7.52)
        self.assertLess(float(fresco_boxes["north"][1][2]), -7.52)

        boxes_map = all_boxes["mume:11396600"]
        self.assertEqual(len(boxes_map), 3)
        for name, lo, hi in boxes_map:
            self.assertLess(float(hi[1]), 4.15, name)
            self.assertFalse(float(hi[0]) > 2.5 and float(lo[2]) < -2.5, f"1749 stairwell blocked by {name}")
            self.assertLess(abs(float(lo[0])), 7.0, name)
            self.assertLess(abs(float(hi[0])), 7.0, name)
            self.assertLess(abs(float(lo[2])), 7.0, name)
            self.assertLess(abs(float(hi[2])), 7.0, name)
        case_verts = np.vstack([s["vertices"] for s in part_mesh.read(ASSETS / "glass-map-case.glb")])
        obscuring = case_verts[(case_verts[:, 1] > 0.89) & (np.abs(case_verts[:, 0]) < 0.88) & (np.abs(case_verts[:, 2]) < 0.44)]
        self.assertEqual(len(obscuring), 0, "glass-map-case top aperture obscured")

        boxes_inn = all_boxes["mume:6921107"]
        self.assertEqual(len(boxes_inn), 2)
        self.assertTrue(_way_corridor_is_free(boxes_inn, (0.0, 8.0), (0.0, 0.0)))
        for name, lo, hi in boxes_inn:
            self.assertGreaterEqual(float(lo[1]), 2.60, name)
            self.assertLessEqual(float(hi[1]), 4.15, name)
            self.assertFalse(float(hi[0]) > 2.5 and float(lo[2]) < -2.5, f"119497 stairwell blocked by {name}")

        boxes_meet = all_boxes["mume:10803936"]
        self.assertEqual(sum(name == "forlond_meeting_bench" for name, _, _ in boxes_meet), 5)
        (board,) = [(lo, hi) for name, lo, hi in boxes_meet if name == "made_notice_board"]
        self.assertGreaterEqual(float(board[0][0]), -6.7 + 0.1)
        self.assertLess(float(board[1][0]), -5.0)
        self.assertTrue(_way_corridor_is_free(boxes_meet, (0.0, 8.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_meet, (8.0, 0.0), (0.0, 0.0)))

        boxes_repair = all_boxes["mume:3651667"]
        self.assertTrue(_way_corridor_is_free(boxes_repair, (0.0, -8.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_repair, (-8.0, 0.0), (0.0, 0.0)))

        boxes_new = all_boxes["mume:1028142"]
        self.assertTrue(_way_corridor_is_free(boxes_new, (0.0, -8.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_new, (8.0, 0.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_new, (-8.0, 0.0), (0.0, 0.0)))

        boxes_supply = all_boxes["mume:4634633"]
        self.assertTrue(_way_corridor_is_free(boxes_supply, (0.0, 8.0), (0.0, 0.0)))
        self.assertTrue(_way_corridor_is_free(boxes_supply, (8.0, 0.0), (0.0, 0.0)))

    def test_near_zero_normalization_rejects_out_of_scope_mutations(self) -> None:
        def mutate_attr(raw: bytes, channel: str, value: float) -> bytes:
            json_len = struct.unpack_from("<I", raw, 12)[0]
            doc = json.loads(raw[20 : 20 + json_len])
            bin_start = 28 + json_len
            primitive = doc["meshes"][0]["primitives"][0]
            accessor = doc["accessors"][primitive["attributes"][channel]]
            view = doc["bufferViews"][accessor["bufferView"]]
            offset = bin_start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            out = bytearray(raw)
            struct.pack_into("<f", out, offset, value)
            return bytes(out)

        def mutate_header(raw: bytes) -> bytes:
            json_len = struct.unpack_from("<I", raw, 12)[0]
            header = raw[20 : 20 + json_len]
            marker = b'"glTF"' if b'"glTF"' in header else b'"2.0"'
            pos = header.index(marker) + 1
            out = bytearray(raw)
            out[20 + pos] = ord("X")
            return bytes(out)

        helm_rel = "forlond_details/white-ship-helm.glb"
        helm = (ASSETS / "white-ship-helm.glb").read_bytes()
        rib_rel = "forlond_details/ship-ribcage-hull.glb"
        rib = (ASSETS / "ship-ribcage-hull.glb").read_bytes()
        table_rel = "harlond_h2/seagull-sailor-table.glb"
        table = (ROOT / "assets" / "house_parts" / table_rel).read_bytes()
        mast_rel = "forlond_details/white-ship-mainmast.glb"
        mast = (ASSETS / "white-ship-mainmast.glb").read_bytes()

        havens_models.assert_glb_matches(self, mutate_attr(helm, "NORMAL", 0.0), mutate_attr(helm, "NORMAL", 6e-15), helm_rel)
        havens_models.assert_glb_matches(self, mutate_attr(rib, "POSITION", 0.0), mutate_attr(rib, "POSITION", 2.5e-18), rib_rel)

        cases = (
            (helm_rel, mutate_attr(helm, "NORMAL", 0.0), mutate_attr(helm, "NORMAL", 1.2e-14)),
            (rib_rel, mutate_attr(rib, "POSITION", 0.0), mutate_attr(rib, "POSITION", 6e-18)),
            (helm_rel, mutate_attr(helm, "POSITION", 0.0), mutate_attr(helm, "POSITION", 7.5e-19)),
            (table_rel, mutate_attr(table, "NORMAL", 0.0), mutate_attr(table, "NORMAL", 1.5e-15)),
            (mast_rel, mutate_attr(mast, "NORMAL", 0.0), mutate_attr(mast, "NORMAL", 1e-20)),
            (helm_rel, mutate_attr(helm, "TEXCOORD_0", 0.0), mutate_attr(helm, "TEXCOORD_0", 1e-20)),
            (helm_rel, helm, mutate_header(helm)),
        )
        for rel_path, shipped, mutated in cases:
            with self.subTest(rel_path=rel_path), self.assertRaises(AssertionError):
                havens_models.assert_glb_matches(self, shipped, mutated, rel_path)


if __name__ == "__main__":
    unittest.main()
