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
from tests import havens_models
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, harlond_h2, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "harlond_h2"

EMISSIVE_PIECES: set[str] = {"harlond_sanctuary_radiance_font"}
WALL_PANELS = {
    "harlond_sanctuary_calm_sea_panel",
    "harlond_sanctuary_maelstrom_panel",
    "harlond_cirdan_tapestry",
}
HARLOND_KEYS = (
    "mume:5915028",
    "mm:1690",
    "mm:1691",
    "mume:5422399",
    "mume:6457160",
    "mume:707209",
)
BAD_PROP_KINDS = {"bed", "bench", "clothesline", "trough", "spring"}
INTO_ROOM = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
OUTWARD = {"north": (0.0, -1.0), "east": (1.0, 0.0), "south": (0.0, 1.0), "west": (-1.0, 0.0)}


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


def _norm_words(text: str) -> str:
    return " ".join(re.findall(r"[a-z0-9]+", text.lower()))


def _component_signed_volumes(mesh: list[dict]) -> list[float]:
    vols: list[float] = []
    for surf in mesh:
        verts = surf["vertices"]
        tris = surf["triangles"]
        keys = [tuple(np.round(v, 5)) for v in verts]
        by_key: dict[tuple, list[int]] = {}
        for ti, tri in enumerate(tris):
            for vi in tri:
                by_key.setdefault(keys[vi], []).append(ti)
        seen = [False] * len(tris)
        for start in range(len(tris)):
            if seen[start]:
                continue
            stack = [start]
            seen[start] = True
            vol = 0.0
            while stack:
                ti = stack.pop()
                a, b, c = verts[tris[ti]]
                vol += float(np.dot(a, np.cross(b, c))) / 6.0
                for vi in tris[ti]:
                    for nxt in by_key[keys[vi]]:
                        if not seen[nxt]:
                            seen[nxt] = True
                            stack.append(nxt)
            vols.append(vol)
    return vols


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


def _piece_tables() -> tuple[dict[str, tuple[np.ndarray, np.ndarray]], dict, dict]:
    bounds = {spec[0]: part_mesh.bounds(part_mesh.read(ASSETS / spec[1])) for spec in harlond_h2.SPECS}
    rules_kinds = _load("data/props/rules.json")["kinds"]
    imported = _load("data/props/imported_pieces.json")["pieces"]
    bounds = havens_models.installed_bounds(bounds, imported)
    for item in _load("data/overlays/readings.json")["rooms"]["mume:5422399"]["hand"]:
        for name in item["pieces"]:
            if name not in bounds:
                points = havens_models.vertices(imported[name])
                bounds[name] = (points.min(axis=0), points.max(axis=0))
    return bounds, rules_kinds, imported


def _room_boxes(key: str) -> list[tuple[str, np.ndarray, np.ndarray]]:
    entry = _load("data/overlays/readings.json")["rooms"][key]
    bounds, rules_kinds, imported = _piece_tables()
    boxes: list[tuple[str, np.ndarray, np.ndarray]] = []
    for item in entry["hand"]:
        boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0))
    return boxes


def _sample_route_free(
    boxes: list[tuple[str, np.ndarray, np.ndarray]],
    p0: tuple[float, float],
    p1: tuple[float, float],
    step: float = 0.2,
) -> tuple[bool, tuple[float, float] | None]:
    dx = p1[0] - p0[0]
    dz = p1[1] - p0[1]
    count = max(2, int(np.ceil(float(np.hypot(dx, dz)) / step)) + 1)
    for idx in range(count):
        t = idx / float(count - 1)
        px = p0[0] + dx * t
        pz = p0[1] + dz * t
        if not rivendell_landmarks.stand_clear_is_free(boxes, (px, 0.0, pz)):
            return False, (round(px, 2), round(pz, 2))
    return True, None


def _item_world_verts(item: dict) -> tuple[np.ndarray, np.ndarray]:
    name = item["pieces"][0]
    row = _load("data/props/imported_pieces.json")["pieces"][name]
    spec = next((s for s in harlond_h2.SPECS if s[0] == name), None)
    if spec is not None:
        mesh = part_mesh.read(ASSETS / spec[1])
        verts = np.vstack([s["vertices"] for s in mesh])
        lo, hi = part_mesh.bounds(mesh)
    if spec is None or row["kit"] == "havens-details":
        verts = havens_models.vertices(row)
        lo, hi = verts.min(axis=0), verts.max(axis=0)
    scale = float(item["height"]) / float(hi[1] - lo[1])
    shift_y = float(lo[1])
    if item["anchor"] == "wall":
        side = str(item["side"])
        ox, oz = OUTWARD[side]
        run = -8.0 + float(item["along"]) * 16.0
        line_x, line_z = (run, oz * 8.0) if side in ("north", "south") else (ox * 8.0, run)
        pos = np.array([line_x - ox * float(item["off"]), float(item["up"]), line_z - oz * float(item["off"])], dtype=np.float64)
        yaw = math.radians(180.0 - (INTO_ROOM[side] + float(item.get("facing", 0.0))))
    else:
        pos = np.array([float(item["at"][0]), 0.0, -float(item["at"][1])], dtype=np.float64)
        yaw = math.radians(180.0 - float(item.get("facing", 0.0)))
    c, s = math.cos(yaw), math.sin(yaw)
    sx = verts[:, 0] * scale
    sy = (verts[:, 1] - shift_y) * scale
    sz = verts[:, 2] * scale
    world = np.column_stack([pos[0] + c * sx + s * sz, pos[1] + sy, pos[2] - s * sx + c * sz])
    return world, pos


class HarlondH2Test(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("harlond-h2-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp_a, tempfile.TemporaryDirectory() as tmp_b:
            rebuilt = harlond_h2.generate(Path(tmp_a))
            harlond_h2.generate(Path(tmp_b))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in harlond_h2.SPECS:
                self.assertIn(shape, shapes)
                path = ASSETS / filename
                self.assertTrue(path.is_file(), filename)
                rebuilt_path = Path(tmp_a) / filename
                rebuilt_a = rebuilt_path.read_bytes()
                rebuilt_b = (Path(tmp_b) / filename).read_bytes()
                self.assertEqual(rebuilt_a, rebuilt_b, filename)
                havens_models.assert_glb_matches(self, path.read_bytes(), rebuilt_a, f"harlond_h2/{filename}")
                header = _header(path)
                self.assertEqual(len(header["nodes"]), 1)
                for bad_key in ("matrix", "translation", "rotation", "scale"):
                    self.assertNotIn(bad_key, header["nodes"][0])
                prims = header["meshes"][0]["primitives"]
                self.assertEqual(len(prims), 2 if piece_id in EMISSIVE_PIECES else 1, filename)
                for prim in prims:
                    for attr in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0"):
                        self.assertIn(attr, prim["attributes"], (filename, attr))
                    self.assertIn("indices", prim, filename)
                if piece_id in EMISSIVE_PIECES:
                    self.assertIn("KHR_materials_emissive_strength", header.get("extensionsUsed", []), filename)
                    self.assertNotIn("emissiveFactor", header["materials"][prims[0]["material"]], filename)
                    self.assertEqual(header["materials"][prims[1]["material"]]["emissiveFactor"], [0.32, 0.72, 1.0], filename)
                mesh = part_mesh.read(path)
                lo, hi = part_mesh.bounds(mesh)
                self.assertEqual(part_mesh.open_edges(mesh), 0, filename)
                self.assertAlmostEqual(part_mesh.turned_away(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=5, msg=filename)
                vols = _component_signed_volumes(mesh)
                self.assertTrue(all(v > 0.0 for v in vols), (filename, vols))
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, filename)
                self.assertEqual(_near_coplanar_overlaps(path, 0.005), [], filename)
                if kind == "single":
                    parts = parts_of(builder())
                else:
                    plist, _exts = builder()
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
                self.assertEqual(len(joined), len(parts), f"{filename} disconnected")
                res_key = f"res://assets/house_parts/harlond_h2/{filename}"
                expected = rivendell_landmarks.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                rebuilt_row = rebuilt_map[piece_id]["stand_in_row"]
                self.assertEqual(rebuilt_row, rivendell_landmarks.model_stand_in_row(rebuilt_path, shape), piece_id)
                self.assertEqual(rebuilt_row[:3], expected[:3], piece_id)
                piece = imported[piece_id]
                if piece["kit"] == "havens-details":
                    res_key = "res://assets/props/meshy-havens-details/" + piece_id.replace("_", "-") + ".glb"
                    vertices = havens_models.vertices(piece)
                    lo, hi = vertices.min(axis=0), vertices.max(axis=0)
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                if piece["kit"] != "havens-details":
                    self.assertEqual(piece["kit"], "harlond-h2-1226")
                    self.assertEqual(piece["item"], item_no)
                self.assertAlmostEqual(piece["width"], round(float(hi[0] - lo[0]), 4), places=4)
                self.assertAlmostEqual(piece["depth"], round(float(hi[2] - lo[2]), 4), places=4)
                self.assertAlmostEqual(piece["height"], round(float(hi[1] - lo[1]), 4), places=4)
                if piece_id in EMISSIVE_PIECES:
                    self.assertTrue(piece.get("keep_emission"), piece_id)
                else:
                    self.assertNotIn("keep_emission", piece, piece_id)

    def test_overlays_owners_and_fixture_ties(self) -> None:
        rooms = _load("data/overlays/readings.json")["rooms"]
        self.assertNotIn("mume:12681340", rooms)
        rules_kinds = _load("data/props/rules.json")["kinds"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        self.assertEqual(rules_kinds["fountain"]["pieces"][0]["piece"], "ks2_fountain_grey_stone_town")
        self.assertIn("ks2_fountain_grey_stone_town", imported)
        for key in HARLOND_KEYS:
            entry = rooms[key]
            self.assertEqual(overlay_check.patch_error(entry), "", key)
            self.assertTrue(entry.get("curated"), key)
            self.assertNotIn("materials", entry, key)
            for item in entry["hand"]:
                self.assertEqual(overlay_check.exact_hand_error(item), "", (key, item["pieces"]))
                self.assertNotIn("origin", item, (key, item["pieces"]))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
        for key in ("mm:1691", "mume:5422399", "mume:6457160"):
            self.assertEqual(rooms[key]["environment"], "interior", key)
        self.assertIn("ale_barrels", rooms["mume:6457160"]["suppress"])
        self.assertNotIn("notice", rooms["mume:5915028"]["suppress"])
        self.assertNotIn("notice", rooms["mume:5422399"]["suppress"])
        self.assertNotIn("notice", rooms["mume:6457160"]["suppress"])
        self.assertNotIn("hearth", rooms["mm:1691"]["suppress"])
        for kept in ("tree", "bush", "flowers", "fence_run"):
            self.assertNotIn(kept, rooms["mm:1690"]["suppress"])
        self.assertNotIn("suppress", rooms["mume:707209"])
        expected_ties = (
            ("mm:1690", "harlond_cirdan_spring_bath", "A clear spring generally used for relaxation is here."),
            ("mm:1691", "harlond_cirdan_oak_bed", "A sturdy bed made from solid oak lies here, covered in warm blankets."),
            ("mume:5422399", "harlond_seagull_tall_clock", "A huge clock is standing here."),
            ("mume:5422399", "harlond_seagull_white_bench", "A white-painted bench is here."),
            ("mume:6457160", "harlond_seagull_chess_table", "A fine marble chessboard with ivory and ebony pieces is set here."),
        )
        for key, piece_id, line in expected_ties:
            item = next(h for h in rooms[key]["hand"] if h["pieces"][0] == piece_id)
            ev = item["evidence"]
            quote = ev.split('"')[1]
            self.assertGreaterEqual(len(quote), 12, (key, piece_id, quote))
            self.assertIn(_norm_words(quote), _norm_words(line), (key, piece_id, quote))

    def test_directional_facings_and_wall_seating_from_glb_vertices(self) -> None:
        rooms = _load("data/overlays/readings.json")["rooms"]
        def find_item(key: str, pid: str) -> dict:
            return next(h for h in rooms[key]["hand"] if h["pieces"][0] == pid)

        v_bath, p_bath = _item_world_verts(find_item("mm:1690", "harlond_cirdan_spring_bath"))
        spout = v_bath[v_bath[:, 1] > 0.55]
        self.assertGreater(float(spout[:, 0].mean()), float(p_bath[0]) + 0.5)

        v_bed, p_bed = _item_world_verts(find_item("mm:1691", "harlond_cirdan_oak_bed"))
        head = v_bed[v_bed[:, 1] > 0.95]
        self.assertGreater(float(head[:, 2].mean()), float(p_bed[2]) + 0.5)

        counter = next(h for h in rooms["mume:5422399"]["hand"] if h["prop"] == "counter")
        v_bar, p_bar = _item_world_verts(counter)
        along, out = v_bar[:, 2] - p_bar[2], v_bar[:, 0] - p_bar[0]
        self.assertGreater(float(out[np.abs(along) < 1.5].min()), 0.3, "the panelled run stands east of the bartender")
        self.assertLess(float(out[np.abs(along) > 1.8].min()), -0.9, "the returns reach back west from the run")

        v_clock, p_clock = _item_world_verts(find_item("mume:5422399", "harlond_seagull_tall_clock"))
        dial = v_clock[(v_clock[:, 1] > 2.10) & (v_clock[:, 1] < 2.50) & (np.abs(v_clock[:, 0] - p_clock[0]) < 0.17)]
        self.assertGreater(len(dial), 0)
        self.assertGreater(float(dial[:, 2].mean()), float(p_clock[2]))

        v_bench, p_bench = _item_world_verts(find_item("mume:5422399", "harlond_seagull_white_bench"))
        backrest = v_bench[v_bench[:, 1] > 0.72]
        self.assertGreater(float(backrest[:, 2].mean()), float(p_bench[2]) + 0.18)

        v_desk, p_desk = _item_world_verts(find_item("mume:6457160", "harlond_seagull_reception_desk"))
        key_rack = v_desk[v_desk[:, 1] > 1.30]
        self.assertLess(float(key_rack[:, 0].mean()), float(p_desk[0]) - 0.10)

        v_lug, p_lug = _item_world_verts(find_item("mume:6457160", "harlond_seagull_luggage_rack"))
        back_panel = v_lug[(v_lug[:, 2] > p_lug[2] + 0.25) & (v_lug[:, 1] > 0.80)]
        self.assertGreater(len(back_panel), 0)

        v_dais, p_dais = _item_world_verts(find_item("mume:707209", "harlond_starlight_bard_dais"))
        curb = v_dais[v_dais[:, 1] > 0.30]
        self.assertLess(float(curb[:, 0].mean()), float(p_dais[0]) - 0.35)

        for key in ("mume:5915028", "mm:1691"):
            for item in rooms[key]["hand"]:
                if item["pieces"][0] not in WALL_PANELS:
                    continue
                verts, _pos = _item_world_verts(item)
                side = item["side"]
                self.assertLess(float(verts[:, 1].max()), 4.15, (key, side))
                normal = np.array(OUTWARD[side])
                depths = verts[:, [0, 2]] @ normal
                self.assertAlmostEqual(float(depths.max()), 8.0 - 0.30 - 0.02, delta=0.002)
                self.assertLess(float(depths.min()), float(depths.max()))

    def test_room_routes_stairwells_and_bounds(self) -> None:
        rooms = _load("data/overlays/readings.json")["rooms"]
        checks = {
            "mume:5915028": [((0.0, 0.0), (2.72, -2.49)), ((2.72, -2.49), (5.30, -4.85))],
            "mm:1690": [((-8.0, 0.0), (0.0, 0.0))],
            "mm:1691": [((0.0, -8.0), (0.0, 0.0)), ((8.0, 0.0), (0.0, 0.0))],
            "mume:5422399": [((8.0, 0.0), (0.0, 0.0)), ((0.0, 0.0), (0.21, -1.68)), ((0.21, -1.68), (0.64, -5.15))],
            "mume:6457160": [((0.0, 0.0), (2.79, -2.71)), ((2.79, -2.71), (5.30, -5.15))],
            "mume:707209": [((0.0, -8.0), (0.0, 8.0)), ((0.0, 0.0), (8.0, 0.0))],
        }
        indoor_keys = {"mume:5915028", "mm:1691", "mume:5422399", "mume:6457160"}
        way_rects = {
            "mume:5915028": ("17877 down", 1.30, -6.35, 5.05, -3.35),
            "mume:5422399": ("1672 up", 0.89, -6.05, 5.05, -4.25),
            "mume:6457160": ("1675 down", 0.59, -6.35, 5.04, -3.95),
        }
        for key, routes in checks.items():
            boxes = _room_boxes(key)
            for name, lo, hi in boxes:
                if key in indoor_keys:
                    self.assertLess(float(hi[1]), 4.15, (key, name))
                if name not in WALL_PANELS:
                    self.assertGreaterEqual(float(lo[0]), -7.35, (key, name))
                    self.assertLessEqual(float(hi[0]), 7.35, (key, name))
                    self.assertGreaterEqual(float(lo[2]), -7.35, (key, name))
                    self.assertLessEqual(float(hi[2]), 7.35, (key, name))
                    self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=(key, name))
                if key in way_rects:
                    label, wx0, wz0, wx1, wz1 = way_rects[key]
                    wbox = (label, np.array([wx0, 0.0, wz0]), np.array([wx1, 3.0, wz1]))
                    self.assertFalse(_boxes_overlap_3d((name, lo, hi), wbox), (key, name, label))
                if key == "mm:1691" and name not in WALL_PANELS:
                    hearth = ("1691 hearth", np.array([-8.0, 0.0, -2.0]), np.array([-5.2, 3.0, 2.0]))
                    self.assertFalse(_boxes_overlap_3d((name, lo, hi), hearth), (key, name))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), key)
            for p0, p1 in routes:
                ok, bad = _sample_route_free(boxes, p0, p1)
                self.assertTrue(ok, (key, p0, p1, bad))
        self.assertEqual(len(rooms["mume:5915028"]["hand"]), 5)
        self.assertEqual(len(rooms["mm:1690"]["hand"]), 3)
        self.assertEqual(len(rooms["mm:1691"]["hand"]), 4)
        self.assertEqual(len(rooms["mume:5422399"]["hand"]), 5)
        self.assertEqual(len(rooms["mume:6457160"]["hand"]), 3)
        self.assertEqual(len(rooms["mume:707209"]["hand"]), 3)


if __name__ == "__main__":
    unittest.main()
