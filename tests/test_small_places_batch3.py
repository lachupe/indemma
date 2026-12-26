from __future__ import annotations

import json
import math
import re
import struct
import tempfile
import types
import unittest
from pathlib import Path

import numpy as np

from bake.inputs import room_materials
from bake.layout_py import overlay_check
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import look, reads, wear
from bake.rooms import room_floors
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks
from tools.house_lab import small_places_batch3 as sp3

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "small_places_b3"
EMISSIVE_PIECES = {"sp3_mill_hook_lantern"}
BATCH3_KEYS = (
    "mume:10018496",
    "mm:9579",
    "mume:8958341",
    "mume:11381800",
    "mume:15496844",
    "mume:953",
    "mume:10793598",
    "mume:1598381",
    "mume:418930",
    "mume:13146912",
)
LAYOUT_HAND_KEYS = (
    "mume:10018496",
    "mm:9579",
    "mume:953",
    "mume:1598381",
    "mume:418930",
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
    by_n: dict[tuple[float, float, float], list[tuple[np.ndarray, float, tuple[np.ndarray, np.ndarray, np.ndarray]]]] = {}
    for a, b, c in tris:
        n = np.cross(b - a, c - a)
        ln = float(np.linalg.norm(n))
        if ln < 1e-8:
            continue
        n = n / ln
        nk = (round(float(n[0]), 2), round(float(n[1]), 2), round(float(n[2]), 2))
        by_n.setdefault(nk, []).append((n, float(np.dot(n, a)), (a, b, c)))
    hits: set[tuple[int, float, float, float]] = set()
    for nk, items in by_n.items():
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


def _item_world_verts(item: dict) -> tuple[np.ndarray, np.ndarray]:
    spec = next(s for s in sp3.SPECS if s[0] == item["pieces"][0])
    mesh = part_mesh.read(ASSETS / spec[1])
    verts = np.vstack([s["vertices"] for s in mesh])
    lo, hi = part_mesh.bounds(mesh)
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


def _item_by_piece(readings: dict, room_key: str, piece_id: str) -> dict:
    return next(item for item in readings["rooms"][room_key]["hand"] if item["pieces"] == [piece_id])


def _aabb_overlaps_rect_xz(verts: np.ndarray, x0: float, x1: float, z0: float, z1: float) -> bool:
    return not (float(verts[:, 0].max()) <= x0 or float(verts[:, 0].min()) >= x1 or float(verts[:, 2].max()) <= z0 or float(verts[:, 2].min()) >= z1)


class SmallPlacesBatch3Test(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("small-places-batch3-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp1, tempfile.TemporaryDirectory() as tmp2:
            rebuilt = sp3.generate(Path(tmp1))
            sp3.generate(Path(tmp2))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in sp3.SPECS:
                self.assertIn(shape, shapes)
                path = ASSETS / filename
                self.assertTrue(path.is_file(), filename)
                self.assertEqual((Path(tmp1) / filename).read_bytes(), (Path(tmp2) / filename).read_bytes(), filename)
                rebuilt_mesh = part_mesh.read(Path(tmp1) / filename)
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
                    self.assertEqual(header["materials"][prims[1]["material"]]["emissiveFactor"], [1.0, 0.72, 0.28], filename)
                mesh = part_mesh.read(path)
                self.assertEqual(len(mesh), len(rebuilt_mesh), filename)
                for surf_a, surf_b in zip(mesh, rebuilt_mesh, strict=True):
                    self.assertTrue(np.array_equal(surf_a["triangles"], surf_b["triangles"]), filename)
                    self.assertEqual(surf_a["vertices"].shape, surf_b["vertices"].shape, filename)
                    self.assertTrue(np.allclose(surf_a["vertices"], surf_b["vertices"], atol=1e-5), filename)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertEqual(part_mesh.open_edges(mesh), 0, filename)
                self.assertAlmostEqual(part_mesh.turned_away(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, places=5, msg=filename)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=filename)
                vols = _component_signed_volumes(mesh)
                self.assertTrue(all(v > 0.0 for v in vols), (filename, vols))
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, filename)
                self.assertEqual(_near_coplanar_overlaps(path, 0.005), [], filename)
                parts = parts_of(builder()) if kind == "single" else [pt for pm, _ in builder()[0] for pt in parts_of(pm)]
                joined, waiting = {0}, [0]
                while waiting:
                    cur = parts[waiting.pop()]
                    for other in set(range(len(parts))) - joined:
                        if pierces(cur, parts[other]) or pierces(parts[other], cur):
                            joined.add(other)
                            waiting.append(other)
                self.assertEqual(len(joined), len(parts), f"{filename} disconnected")
                res_key = f"res://assets/house_parts/small_places_b3/{filename}"
                expected = rivendell_landmarks.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"][:3], expected[:3], piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "small-places-batch3-1226")
                self.assertEqual(piece["item"], item_no)
                self.assertEqual(bool(piece.get("keep_emission")), piece_id in EMISSIVE_PIECES, piece_id)

    def test_wall_kits_floors_and_no_house_model_by_hand(self) -> None:
        self.assertFalse(wall_kits.windowed("finish_gapped_board"))
        self.assertFalse(wall_kits.windowed("finish_stall"))
        layout_hand = _load("data/overlays/layout_hand.json")
        self.assertNotIn("house_model_by_hand", json.dumps(layout_hand))
        whole = room_materials.whole()
        resolved = room_materials.resolve()
        tables = room_floors.game_tables()
        rows = (
            ("9577", "mume:10018496", "finish_gapped_board", "planks"),
            ("9579", "mm:9579", "finish_gapped_board", "earth"),
            ("117345", "mume:8958341", "mannish", "earth"),
            ("117346", "mume:11381800", "mannish", "planks"),
            ("117347", "mume:15496844", "", "earth"),
            ("8558", "mume:953", "finish_gapped_board", "earth"),
            ("119166", "mume:1598381", "finish_stall", "earth"),
            ("119167", "mume:418930", "finish_gapped_board", "earth"),
            ("119168", "mume:13146912", "mannish_ruined", "earth"),
        )
        patches = {}
        hand_rooms = {}
        for rid, key, _exp_kit, _floor in rows:
            mats = whole.get(key, {})
            lh_row = layout_hand["rooms"].get(key, {})
            if lh_row:
                hand_rooms[rid] = lh_row
            wall_kind = look.wall_look(mats)
            state = str(mats.get("state", ""))
            kit = str(lh_row.get("wall_kit", "")) or look.kit_for("mannish", state, "worked", True, wall_kind, str(mats.get("walls", "")))
            patches[rid] = {"wall_kit": kit, "materials": mats}
        world = types.SimpleNamespace(
            patches=patches,
            overlay=types.SimpleNamespace(data={"rooms": hand_rooms}),
            catalogue=types.SimpleNamespace(field=lambda rid, name, fallback="": "INDOORS" if name == "terrain" else ""),
            sky=types.SimpleNamespace(look_sky=lambda rid: "roofed"),
            people=types.SimpleNamespace(kit_culture=lambda rid: "mannish"),
            layout=types.SimpleNamespace(
                house=lambda rid: [rid],
                space_of=lambda rid: "",
                space_rooms=lambda sp: [],
                frame_of=lambda rid: "",
                spaces_round=lambda rid: [],
                space_walls=lambda rid: "",
            ),
            facts=reads.Poured(),
            resolve=lambda rid: patches[rid],
            up_a_tree=lambda rid: False,
        )
        for rid, key, exp_kit, exp_floor in rows:
            if exp_kit:
                got = wear.of(world, rid, patches[rid], "worked")
                self.assertEqual(got["kit"], exp_kit, (rid, key, got))
            floor = room_floors.stated_floor(resolved.get(key), "INDOORS", True)
            self.assertEqual(room_floors.decide(floor, "INDOORS", False, tables), (exp_floor, "floor"), (rid, key, floor))

    def test_hidden_ways_are_untouched_and_undisclosed(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        layout_hand = _load("data/overlays/layout_hand.json")["rooms"]
        self.assertNotIn("mume:15042230", readings)
        self.assertNotIn("mume:15042230", layout_hand)
        for bad in ("largefur", "9579", "trapdoor", "stash", "secret", "hidden"):
            self.assertNotIn(bad, json.dumps(readings["mume:10018496"]).lower())
            self.assertNotIn(bad, json.dumps(layout_hand["mume:10018496"]).lower())
        for bad in ("hidden", "secret"):
            self.assertNotIn(bad, json.dumps(readings["mm:9579"]).lower())
        for bad in ("cellardoor", "119395", "cellar", "secret", "hidden"):
            self.assertNotIn(bad, json.dumps(readings["mume:10793598"]).lower())
        prov = next(p for p in _load("data/asset-provenance.json")["packs"] if p.get("id") == "small-places-batch3-1226")
        prov_text = json.dumps(prov).lower()
        for bad in ("largefur", "cellardoor", "119395", "secret", "hidden"):
            self.assertNotIn(bad, prov_text)

    def test_overlays_fixtures_bounds_openings_alignment_and_clearances(self) -> None:
        readings = _load("data/overlays/readings.json")
        layout_hand = _load("data/overlays/layout_hand.json")
        imported = _load("data/props/imported_pieces.json")["pieces"]
        rules_kinds = _load("data/props/rules.json")["kinds"]
        room_objects = _load("data/items/room_objects.json")["lines"]
        bounds = {
            pid: part_mesh.bounds(part_mesh.read(ASSETS / fn))
            for pid, fn, _shape, _kind, _builder, _what, _item in sp3.SPECS
        }
        for key in LAYOUT_HAND_KEYS:
            self.assertEqual(overlay_check.entry_error("rooms", key, layout_hand["rooms"][key], "layout_hand.json"), "", key)

        openings = {
            "mume:10018496": (3.75, 6.35, -6.35, -3.75),
            "mm:9579": (3.75, 6.35, -6.35, -3.75),
            "mume:8958341": (-5.05, -0.60, -6.35, -3.95),
            "mume:11381800": (-5.05, -0.60, -6.35, -3.95),
            "mume:15496844": (0.59, 5.34, -6.35, -3.95),
            "mume:10793598": (-7.0, -5.4, -7.5, -5.1),
        }
        for key in BATCH3_KEYS:
            entry = readings["rooms"][key]
            self.assertEqual(overlay_check.entry_error("rooms", key, entry, "readings.json"), "", key)
            boxes = []
            for item in entry["hand"]:
                self.assertNotIn("origin", item, (key, item["pieces"]))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
                self.assertEqual(bool(imported[item["pieces"][0]].get("keep_emission")), item["pieces"][0] in EMISSIVE_PIECES)
                verts, _pos = _item_world_verts(item)
                bound = 7.725 if key in ("mume:10018496", "mm:9579", "mume:953", "mume:1598381", "mume:418930") else 7.451
                self.assertGreaterEqual(float(verts[:, 0].min()), -bound, (key, item["pieces"]))
                self.assertLessEqual(float(verts[:, 0].max()), bound, (key, item["pieces"]))
                self.assertGreaterEqual(float(verts[:, 2].min()), -bound, (key, item["pieces"]))
                self.assertLessEqual(float(verts[:, 2].max()), bound, (key, item["pieces"]))
                if key == "mume:15496844":
                    self.assertGreaterEqual(float(verts[:, 0].min()), -5.85, item["pieces"])
                    self.assertLessEqual(float(verts[:, 0].max()), 5.85, item["pieces"])
                    self.assertGreaterEqual(float(verts[:, 2].min()), -5.85, item["pieces"])
                    self.assertLessEqual(float(verts[:, 2].max()), 5.85, item["pieces"])
                if key == "mume:953":
                    self.assertFalse(imported[item["pieces"][0]].get("keep_emission"), "8558 must have no lights")
                if key in openings:
                    self.assertFalse(_aabb_overlaps_rect_xz(verts, *openings[key]), (key, item["pieces"]))
                if key == "mume:8958341":
                    self.assertFalse(_aabb_overlaps_rect_xz(verts, 0.59, 5.34, -6.35, -3.95), item["pieces"])
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))

        quote = "A small oaken table has been set here."
        self.assertIn(quote, room_objects)
        ev = _item_by_piece(readings, "mume:13146912", "sp3_ruined_oak_table")["evidence"]
        first_quoted = re.search(r'"([^"]+)"', ev)
        self.assertIsNotNone(first_quoted)
        self.assertEqual(first_quoted.group(1), quote)

        p_low, _ = _item_world_verts(_item_by_piece(readings, "mume:8958341", "sp3_mill_central_post"))
        p_high, _ = _item_world_verts(_item_by_piece(readings, "mume:11381800", "sp3_mill_upper_post_stones"))
        low_shaft = p_low[(p_low[:, 1] > 1.5) & (p_low[:, 1] < 3.5)]
        high_shaft = p_high[(p_high[:, 1] > 1.5) & (p_high[:, 1] < 3.5)]
        self.assertAlmostEqual(0.5 * float(low_shaft[:, 0].min() + low_shaft[:, 0].max()), 0.0, delta=0.01)
        self.assertAlmostEqual(0.5 * float(low_shaft[:, 2].min() + low_shaft[:, 2].max()), 0.0, delta=0.01)
        self.assertAlmostEqual(0.5 * float(high_shaft[:, 0].min() + high_shaft[:, 0].max()), 0.0, delta=0.01)
        self.assertAlmostEqual(0.5 * float(high_shaft[:, 2].min() + high_shaft[:, 2].max()), 0.0, delta=0.01)

        self.assertNotIn("cobweb", readings["rooms"]["mume:15496844"]["suppress"])
        trap_n, _ = _item_world_verts(_item_by_piece(readings, "mume:10018496", "sp3_trapper_wall_traps"))
        self.assertGreater(float(trap_n[:, 2].max()), -7.52)
        for item in readings["rooms"]["mume:8958341"]["hand"]:
            if item["pieces"] == ["sp3_mill_hook_lantern"]:
                lv, _ = _item_world_verts(item)
                self.assertGreaterEqual(float(lv[:, 0].min()), -7.451)
                self.assertLessEqual(float(lv[:, 0].max()), 7.451)
                self.assertGreaterEqual(float(lv[:, 2].min()), -7.451)
                self.assertLessEqual(float(lv[:, 2].max()), 7.451)

        for key, pts in (
            ("mume:10018496", [((-7.2, 0.0), (0.0, 0.0))]),
            ("mume:8958341", [((7.0, 0.0), (1.0, 0.0))]),
            ("mume:953", [((-7.2, 0.0), (0.0, 0.0))]),
            ("mume:10793598", [((0.0, -7.2), (0.0, 7.2)), ((-7.2, 0.0), (7.2, 0.0))]),
            ("mume:1598381", [((-7.2, 0.0), (0.0, 0.0))]),
            ("mume:418930", [((7.2, 0.0), (0.0, 0.0))]),
            ("mume:13146912", [((0.0, -7.0), (0.0, 0.0))]),
        ):
            boxes = []
            for item in readings["rooms"][key]["hand"]:
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0))
            for p0, p1 in pts:
                steps_n = max(2, int(np.ceil(float(np.hypot(p1[0] - p0[0], p1[1] - p0[1])) / 0.25)) + 1)
                for idx in range(steps_n):
                    t = idx / float(steps_n - 1)
                    px = p0[0] + (p1[0] - p0[0]) * t
                    pz = p0[1] + (p1[1] - p0[1]) * t
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (px, 0.0, pz)), (key, round(px, 2), round(pz, 2)))


if __name__ == "__main__":
    unittest.main()
