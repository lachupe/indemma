from __future__ import annotations

import json
import re
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, ingrove_i3_i4, part_mesh, rivendell_landmarks, rivendell_residual_c

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "ingrove_i3_i4"

PARTS = (
    ("ingrove_watchtower_leaf_blind", "watchtower-leaf-blind.glb", "bush", "I3"),
    ("ingrove_watch_post_bench", "watch-post-bench.glb", "block", "I3"),
    ("ingrove_warrior_mantle", "warrior-mantle.glb", "block", "I3"),
    ("ingrove_crossed_swords_shields", "crossed-swords-shields.glb", "panel", "I3"),
    ("ingrove_warrior_cot", "warrior-cot.glb", "block", "I3"),
    ("ingrove_simple_table", "simple-table.glb", "block", "I3"),
    ("ingrove_simple_chair", "simple-chair.glb", "block", "I3"),
    ("ingrove_curio_shelves_fornost", "curio-shelves-fornost.glb", "panel", "I3"),
    ("ingrove_curio_shelves_relics", "curio-shelves-relics.glb", "panel", "I3"),
    ("ingrove_flask_table", "flask-table.glb", "block", "I4"),
    ("ingrove_door_lantern_cluster", "door-lantern-cluster.glb", "panel", "I4"),
    ("ingrove_flour_shop_counter", "flour-shop-counter.glb", "block", "I4"),
    ("ingrove_wall_blanket_meat_rack", "wall-blanket-meat-rack.glb", "block", "I4"),
    ("ingrove_bread_stove", "bread-stove.glb", "block", "I4"),
    ("ingrove_flour_kitchen_counter", "flour-kitchen-counter.glb", "block", "I4"),
    ("ingrove_family_clothesline", "family-clothesline.glb", "panel", "I4"),
    ("ingrove_huge_brown_stove", "huge-brown-stove.glb", "block", "I4"),
    ("ingrove_cosy_oak_bed", "cosy-oak-bed.glb", "block", "I4"),
    ("ingrove_nursery_clutter_chest", "nursery-clutter-chest.glb", "block", "I4"),
    ("ingrove_baby_blanket_pile", "baby-blanket-pile.glb", "block", "I4"),
    ("ingrove_diaper_clothesline", "diaper-clothesline.glb", "block", "I4"),
)

EMISSIVE_PIECES: set[str] = {"ingrove_door_lantern_cluster", "ingrove_bread_stove"}
FLOOR_PIECES = {
    "ingrove_watchtower_leaf_blind",
    "ingrove_watch_post_bench",
    "ingrove_warrior_mantle",
    "ingrove_warrior_cot",
    "ingrove_simple_table",
    "ingrove_simple_chair",
    "ingrove_flask_table",
    "ingrove_flour_shop_counter",
    "ingrove_wall_blanket_meat_rack",
    "ingrove_bread_stove",
    "ingrove_flour_kitchen_counter",
    "ingrove_huge_brown_stove",
    "ingrove_cosy_oak_bed",
    "ingrove_nursery_clutter_chest",
    "ingrove_baby_blanket_pile",
    "ingrove_diaper_clothesline",
}

PLOT_FILES = {
    "mume:5627725": ("house-plank-kept-beorning-2.1.3.0.1-s1-100x100-0.0.e275x340.w275x340.xn-n_in.held0to1600-e_in.corner1600.up460-s_corner1600.json", "0.0", (0.0, 0.0)),
    "mume:8643013": ("hut-plank-kept-beorning-0.2.1.2.1-s1-100x100-0.0.e275x340.xns-n_in.held0to1600.corner0-w_corner0.json", "0.0", (0.0, 0.0)),
    "mume:10836235": ("house-plank-kept-beorning-2.2.0.1.1-s1-100x100-0.0.n275x340-1.0.e275x340.xs-s_in.held0to1600.corner1600.json", "0.0", (0.0, 0.0)),
    "mume:12347571": ("house-plank-kept-beorning-2.2.0.1.1-s1-100x100-0.0.n275x340-1.0.e275x340.xs-s_in.held0to1600.corner1600.json", "1.0", (16.0, 0.0)),
    "mume:4059881": ("house-plank-kept-beorning-3.1.0.1.0-s1-100x100-0.0.w275x340.xs-n_in.corner1600-e_corner0.json", "0.0", (0.0, 0.0)),
    "mume:6456255": ("house-plank-kept-beorning-0.2.1.1.0-s1-100x100-0.0.e275x340.xns-s_in.held0to800.corner0-w_in.corner1600.json", "0.0", (0.0, 0.0)),
}

OUT = {"north": (0.0, -1.0), "south": (0.0, 1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}


def _near_coplanar_overlaps(path: Path, min_gap: float = 0.005) -> list[tuple[int, float, float, float]]:
    tris = _mesh_triangles(path)
    by_normal: dict[tuple[float, float, float], list[tuple[np.ndarray, float, tuple[np.ndarray, np.ndarray, np.ndarray]]]] = {}
    for a, b, c in tris:
        n = np.cross(b - a, c - a)
        ln = float(np.linalg.norm(n))
        if ln < 1e-8:
            continue
        n = n / ln
        nk = (round(float(n[0]), 2), round(float(n[1]), 2), round(float(n[2]), 2))
        by_normal.setdefault(nk, []).append((n, float(np.dot(n, a)), (a, b, c)))
    hits: set[tuple[int, float, float, float]] = set()
    for nk, items in by_normal.items():
        if len(items) < 2:
            continue
        axis = int(np.argmax(np.abs(nk)))
        a1, a2 = [k for k in (0, 1, 2) if k != axis]
        items.sort(key=lambda row: row[1])
        for i in range(len(items)):
            ni, di, ti = items[i]
            lo1 = (min(float(p[a1]) for p in ti), min(float(p[a2]) for p in ti))
            hi1 = (max(float(p[a1]) for p in ti), max(float(p[a2]) for p in ti))
            for j in range(i + 1, len(items)):
                nj, dj, tj = items[j]
                gap = abs(dj - di)
                if gap > min_gap:
                    break
                if float(np.dot(ni, nj)) < 0.999:
                    continue
                lo2 = (min(float(p[a1]) for p in tj), min(float(p[a2]) for p in tj))
                hi2 = (max(float(p[a1]) for p in tj), max(float(p[a2]) for p in tj))
                if hi1[0] <= lo2[0] + 1e-4 or hi2[0] <= lo1[0] + 1e-4 or hi1[1] <= lo2[1] + 1e-4 or hi2[1] <= lo1[1] + 1e-4:
                    continue
                if _triangles_overlap_2d(ti, tj, axis):
                    hits.add((axis, round(di, 4), round(dj, 4), round(gap * 1000.0, 2)))
    return sorted(hits)


def _measured_wall_inward_faces(design: dict, ox: float, oz: float) -> dict[str, float]:
    faces: dict[str, float] = {}
    for side in ("north", "south", "east", "west"):
        vals: list[float] = []
        for row in design.get("miniature_ground", []):
            rkey = str(row.get("key", ""))
            part = str(row.get("part", ""))
            if not (rkey.startswith(side + "/") or rkey.startswith(side + "-")):
                continue
            if part not in ("vale_log", "wall"):
                continue
            rx, ry, rz = row["origin"]
            if not (0.5 <= float(ry) <= 3.2):
                continue
            _sx, _sy, sz = row["size"]
            if side in ("north", "south"):
                if abs(float(rx) - ox) > 7.5:
                    continue
                lo = float(rz) - float(sz) * 0.5 - oz
                hi = float(rz) + float(sz) * 0.5 - oz
                vals.append(hi - (-8.0) if side == "north" else 8.0 - lo)
            else:
                if abs(float(rz) - oz) > 7.5:
                    continue
                lo = float(rx) - float(sz) * 0.5 - ox
                hi = float(rx) + float(sz) * 0.5 - ox
                vals.append(hi - (-8.0) if side == "west" else 8.0 - lo)
        if vals:
            faces[side] = max(vals)
    return faces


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


def _piece_tables() -> tuple[dict[str, tuple[np.ndarray, np.ndarray]], dict, dict]:
    piece_bounds = {pid: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for pid, fname, _s, _b in PARTS}
    rules_kinds = _load("data/props/rules.json")["kinds"]
    imported = _load("data/props/imported_pieces.json")["pieces"]
    return piece_bounds, rules_kinds, imported


def _room_boxes(key: str, floor_y: float = 0.0, wall_top: float = 4.15) -> list[tuple[str, np.ndarray, np.ndarray]]:
    entry = _load("data/overlays/readings.json")["rooms"][key]
    piece_bounds, rules_kinds, imported = _piece_tables()
    boxes: list[tuple[str, np.ndarray, np.ndarray]] = []
    for item in entry["hand"]:
        holder_y = wall_top - float(item["drop"]) - float(item["height"]) if item.get("anchor") == "ceiling" else floor_y
        boxes.extend(
            bree_details.room_item_world_aabbs(
                item,
                [1.0, 1.0],
                piece_bounds,
                rules_kinds,
                imported,
                holder_y=holder_y,
                room_scale=1.0,
            )
        )
    return boxes


def _sample_route_free(
    boxes: list[tuple[str, np.ndarray, np.ndarray]],
    p0: tuple[float, float],
    p1: tuple[float, float],
    floor_y: float,
    step: float = 0.2,
) -> tuple[bool, tuple[float, float] | None]:
    dx = p1[0] - p0[0]
    dz = p1[1] - p0[1]
    dist = float(np.hypot(dx, dz))
    count = max(2, int(np.ceil(dist / step)) + 1)
    for idx in range(count):
        t = idx / float(count - 1)
        px = p0[0] + dx * t
        pz = p0[1] + dz * t
        if not rivendell_landmarks.stand_clear_is_free(boxes, (px, floor_y, pz)):
            return False, (round(px, 2), round(pz, 2))
    return True, None


class IngroveI3I4Test(unittest.TestCase):
    def _assert_plot_walls_and_windows(self, key: str, readings_rooms: dict | None = None) -> None:
        fname, _rkey, (ox, oz) = PLOT_FILES[key]
        design = _load(f"data/house_kit/plots/{fname}")
        entry = (readings_rooms if readings_rooms is not None else _load("data/overlays/readings.json")["rooms"])[key]
        stands = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        piece_bounds, rules_kinds, _imp = _piece_tables()
        inward_faces = _measured_wall_inward_faces(design, ox, oz)
        for item in entry["hand"]:
            if item.get("anchor") == "wall":
                side = item["side"]
                inward_face = inward_faces[side]
                row = imported[item["pieces"][0]]
                bounds = stands[row["path"]]
                if inward_face >= 0.0:
                    back = float(item["off"]) + float(bounds[1][2])
                    front = back + float(bounds[2][2])
                    self.assertLessEqual(back, inward_face + 0.02, (key, item["pieces"][0], side, back, inward_face))
                    self.assertGreater(front, inward_face + 0.08, (key, item["pieces"][0], side, front, inward_face))
                else:
                    self.assertLessEqual(float(item["off"]), 0.02, (key, item["pieces"][0], side, item["off"], inward_face))
                half_w = float(row["width"]) * (float(item["height"]) / float(row["height"])) * 0.5
                along = (float(item["along"]) - 0.5) * 16.0
                for glass in design.get("miniature_ground", []):
                    if glass.get("part") != "blind_glass":
                        continue
                    gkey = str(glass.get("key", ""))
                    if not gkey.startswith(side + "/") and not gkey.startswith(side + "-"):
                        continue
                    gx, gy, gz = glass["origin"]
                    gw, gh, _gd = glass["size"]
                    if abs(gx - ox) > 9.0 or abs(gz - oz) > 9.0:
                        continue
                    pos = (gx - ox) if side in ("north", "south") else (gz - oz)
                    overlaps_along = abs(pos - along) < (half_w + gw * 0.5)
                    overlaps_y = (float(item["up"]) < gy + gh * 0.5) and (float(item["up"]) + float(item["height"]) > gy - gh * 0.5)
                    self.assertFalse(overlaps_along and overlaps_y, (key, item["pieces"][0], gkey))
            elif item.get("anchor") == "floor":
                boxes = bree_details.room_item_world_aabbs(
                    item,
                    [1.0, 1.0],
                    piece_bounds,
                    rules_kinds,
                    imported,
                    holder_y=0.0,
                    room_scale=1.0,
                )
                for name, lo, hi in boxes:
                    for side, inward_face in inward_faces.items():
                        if side == "north":
                            sink = (-8.0 + inward_face) - float(lo[2])
                        elif side == "south":
                            sink = float(hi[2]) - (8.0 - inward_face)
                        elif side == "west":
                            sink = (-8.0 + inward_face) - float(lo[0])
                        else:
                            sink = float(hi[0]) - (8.0 - inward_face)
                        self.assertLessEqual(sink, 0.08, (key, name, side, round(sink, 4), round(inward_face, 4)))

    def test_glbs_deterministic_watertight_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("ingrove-i3-i4-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        spec_map = {s[0]: s for s in ingrove_i3_i4.SPECS}
        with tempfile.TemporaryDirectory() as tmp:
            rebuilt = ingrove_i3_i4.generate(Path(tmp))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, _batch in PARTS:
                self.assertIn(shape, shapes)
                path = ASSETS / filename
                self.assertTrue(path.is_file(), filename)
                self.assertEqual(path.read_bytes(), (Path(tmp) / filename).read_bytes(), filename)
                header = _header(path)
                self.assertEqual(len(header["nodes"]), 1)
                for bad_key in ("matrix", "translation", "rotation", "scale"):
                    self.assertNotIn(bad_key, header["nodes"][0])
                for prim in header["meshes"][0]["primitives"]:
                    for attr in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0"):
                        self.assertIn(attr, prim["attributes"], (filename, attr))
                    self.assertIn("indices", prim, filename)
                mesh = part_mesh.read(path)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertEqual(part_mesh.open_edges(mesh), 0, filename)
                self.assertAlmostEqual(part_mesh.turned_away(mesh), 0.0, places=5, msg=filename)
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, filename)
                self.assertEqual(_near_coplanar_overlaps(path, 0.005), [], filename)
                if piece_id in FLOOR_PIECES:
                    self.assertAlmostEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, places=5, msg=filename)
                    self.assertAlmostEqual(float(lo[1]), 0.0, places=5, msg=filename)
                kind = spec_map[piece_id][4]
                if kind == "single":
                    parts = parts_of(spec_map[piece_id][5]())
                else:
                    plist, _exts = spec_map[piece_id][5]()
                    parts = []
                    for pm, _mat in plist:
                        parts.extend(parts_of(pm))
                joined, waiting = {0}, [0]
                while waiting:
                    cur = parts[waiting.pop()]
                    for other in set(range(len(parts))) - joined:
                        if pierces(cur, parts[other]) or pierces(parts[other], cur):
                            joined.add(other)
                            waiting.append(other)
                self.assertEqual(len(joined), len(parts), f"{filename} has disconnected parts")
                res_key = f"res://assets/house_parts/ingrove_i3_i4/{filename}"
                expected = rivendell_residual_c.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"], expected, piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "ingrove-i3-i4-1226")
                if piece_id in EMISSIVE_PIECES:
                    self.assertTrue(piece.get("keep_emission"), piece_id)
                else:
                    self.assertNotIn("keep_emission", piece, piece_id)

    def test_room_9550_watchtower(self) -> None:
        entry = _load("data/overlays/readings.json")["rooms"]["mume:6612013"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertEqual(entry["materials"]["roof"], "timber")
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        boxes = _room_boxes("mume:6612013", floor_y=0.13)
        for name, lo, hi in boxes:
            self.assertAlmostEqual(float(lo[1]), 0.13, places=4, msg=name)
            for cx in (float(lo[0]), float(hi[0])):
                for cz in (float(lo[2]), float(hi[2])):
                    self.assertLessEqual(abs(cx), 7.73, name)
                    self.assertLessEqual(abs(cz), 7.73, name)
                    self.assertLessEqual(abs(cx) + abs(cz), 12.70, name)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (boxes[i][0], boxes[j][0]))
        ok1, bad1 = _sample_route_free(boxes, (-7.05, -6.6), (-3.76, -4.04), 0.13)
        self.assertTrue(ok1, bad1)
        ok2, bad2 = _sample_route_free(boxes, (-3.76, -4.04), (0.0, 0.0), 0.13)
        self.assertTrue(ok2, bad2)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.13, 0.0)))

    def test_room_9564_warrior_home(self) -> None:
        entry = _load("data/overlays/readings.json")["rooms"]["mume:5627725"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertNotIn("notice", entry["suppress"])
        self.assertIn("banner_small", entry["suppress"])
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        self._assert_plot_walls_and_windows("mume:5627725")
        boxes = _room_boxes("mume:5627725", floor_y=0.0)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (boxes[i][0], boxes[j][0]))
        for side in ("east", "west"):
            sx, sz = OUT[side]
            ok, bad = _sample_route_free(boxes, (sx * 8.6, sz * 8.6), (0.0, 0.0), 0.0)
            self.assertTrue(ok, (side, bad))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))

    def test_room_9555_travellers_hut(self) -> None:
        entry = _load("data/overlays/readings.json")["rooms"]["mume:8643013"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertNotIn("notice", entry["suppress"])
        self.assertIn("banner_small", entry["suppress"])
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
        self._assert_plot_walls_and_windows("mume:8643013")
        boxes = _room_boxes("mume:8643013", floor_y=0.0)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (boxes[i][0], boxes[j][0]))
        ok, bad = _sample_route_free(boxes, (8.6, 0.0), (0.0, 0.0), 0.0)
        self.assertTrue(ok, bad)
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))

    def test_i4_emissive_separation(self) -> None:
        expected = {
            "door-lantern-cluster.glb": ([1.0, 0.84, 0.52], 1.6),
            "bread-stove.glb": ([1.0, 0.44, 0.12], 2.0),
        }
        for fname, (efactor, estrength) in expected.items():
            header = _header(ASSETS / fname)
            self.assertIn("KHR_materials_emissive_strength", header.get("extensionsUsed", []), fname)
            prims = header["meshes"][0]["primitives"]
            self.assertEqual(len(prims), 2, fname)
            mat0 = header["materials"][prims[0]["material"]]
            mat1 = header["materials"][prims[1]["material"]]
            self.assertNotIn("emissiveFactor", mat0, fname)
            self.assertEqual(mat1["emissiveFactor"], efactor, fname)
            self.assertEqual(mat1["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"], estrength, fname)

    def _assert_room_routes(self, key: str, exits: tuple[str, ...]) -> list[tuple[str, np.ndarray, np.ndarray]]:
        entry = _load("data/overlays/readings.json")["rooms"][key]
        self.assertEqual(overlay_check.patch_error(entry), "", key)
        for item in entry["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "", (key, item["pieces"]))
        self._assert_plot_walls_and_windows(key)
        boxes = _room_boxes(key, floor_y=0.0)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))
        for side in exits:
            sx, sz = OUT[side]
            ok, bad = _sample_route_free(boxes, (sx * 8.6, sz * 8.6), (0.0, 0.0), 0.0)
            self.assertTrue(ok, (key, side, bad))
        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), key)
        return boxes

    def test_room_9553_rotund_home(self) -> None:
        self._assert_room_routes("mume:10836235", ("north", "east"))

    def test_room_9554_rotund_kitchen(self) -> None:
        boxes = self._assert_room_routes("mume:12347571", ("east", "west"))
        for name, _lo, hi in boxes:
            if name == "ingrove_flour_kitchen_counter":
                self.assertLess(float(hi[1]), 1.17, name)

    def test_room_9557_simple_abode(self) -> None:
        boxes = self._assert_room_routes("mume:4059881", ("west",))
        line = next(b for b in boxes if b[0] == "ingrove_family_clothesline")
        self.assertGreater(float(line[1][1]), 1.50)

    def test_room_9567_cosy_home(self) -> None:
        boxes = self._assert_room_routes("mume:6456255", ("east",))
        pile = next(b for b in boxes if b[0] == "ingrove_baby_blanket_pile")
        self.assertLess(float(pile[2][1]), 0.25)


if __name__ == "__main__":
    unittest.main()
