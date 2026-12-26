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
from bake.room_rules.room_facts import look, reads, wear
from bake.rooms import room_floors
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks, tree_village

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "tree_village"
EMISSIVE_PIECES = {"tv_tree_brick_oven"}
TREE_VILLAGE_KEYS = (
    "mume:6072474",
    "mume:15448019",
    "mume:2167287",
    "mume:7908869",
    "mume:7800488",
)
INDOOR_RIDS = (
    ("11311", "mume:6072474"),
    ("11315", "mume:2167287"),
    ("11317", "mume:7908869"),
    ("11318", "mume:7800488"),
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
    spec = next(s for s in tree_village.SPECS if s[0] == item["pieces"][0])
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


class TreeVillageTest(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("tree-village-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp1, tempfile.TemporaryDirectory() as tmp2:
            rebuilt = tree_village.generate(Path(tmp1))
            tree_village.generate(Path(tmp2))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in tree_village.SPECS:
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
                    self.assertEqual(header["materials"][prims[1]["material"]]["emissiveFactor"], [1.0, 0.42, 0.1], filename)
                mesh = part_mesh.read(path)
                self.assertEqual(len(mesh), len(rebuilt_mesh), filename)
                for surf_a, surf_b in zip(mesh, rebuilt_mesh, strict=True):
                    self.assertTrue(np.array_equal(surf_a["triangles"], surf_b["triangles"]), filename)
                    self.assertEqual(surf_a["vertices"].shape, surf_b["vertices"].shape, filename)
                    self.assertTrue(np.allclose(surf_a["vertices"], surf_b["vertices"], atol=1e-5), filename)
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
                res_key = f"res://assets/house_parts/tree_village/{filename}"
                expected = rivendell_landmarks.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"][:3], expected[:3], piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "tree-village-1226")
                self.assertEqual(piece["item"], item_no)
                self.assertEqual(bool(piece.get("keep_emission")), piece_id in EMISSIVE_PIECES, piece_id)

    def test_tree_village_walls_are_timber_not_mannish_and_floors_are_planks(self) -> None:
        whole = room_materials.whole()
        resolved = room_materials.resolve()
        tables = room_floors.game_tables()
        patches = {}
        for rid, key in INDOOR_RIDS:
            mats = whole.get(key, {})
            wall_kind = look.wall_look(mats)
            kit = look.kit_for("mannish", "", "worked", True, wall_kind, str(mats.get("walls", "")))
            patches[rid] = {"up_a_tree": True, "wall_kit": kit, "materials": mats}
        world = types.SimpleNamespace(
            patches=patches,
            overlay=types.SimpleNamespace(data={"rooms": {}}),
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
            up_a_tree=lambda rid: True,
        )
        for rid, key in INDOOR_RIDS:
            got = wear.of(world, rid, patches[rid], "worked")
            self.assertEqual((got["kit"], got["look"]), ("", "timber"), (rid, key, got))
            floor = room_floors.stated_floor(resolved.get(key), "INDOORS", True)
            self.assertEqual(room_floors.decide(floor, "INDOORS", False, tables), ("planks", "floor"), (rid, key, floor))
        floor_11314 = room_floors.stated_floor(resolved.get("mume:15448019"), "FOREST", True)
        self.assertEqual(room_floors.decide(floor_11314, "FOREST", False, tables), ("planks", "floor"))

        hand = _load("data/overlays/layout_hand.json")["rooms"]
        conservatory = hand["mume:7047216"]
        self.assertEqual(overlay_check.entry_error("rooms", "mume:7047216", conservatory, "layout_hand.json"), "")
        self.assertEqual(conservatory["wall_kit"], "rivendell_house")
        self.assertEqual(conservatory["roof_state"], "unknown")
        con_patch = {"up_a_tree": True, "wall_kit": conservatory["wall_kit"], "materials": {}}
        con_world = types.SimpleNamespace(
            patches={"116487": con_patch},
            overlay=types.SimpleNamespace(data={"rooms": {"116487": conservatory}}),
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
            resolve=lambda rid: con_patch,
            up_a_tree=lambda rid: True,
        )
        got_con = wear.of(con_world, "116487", con_patch, "worked")
        self.assertEqual((got_con["kit"], got_con["look"]), ("rivendell_house", ""))

        readings = _load("data/overlays/readings.json")["rooms"]
        self.assertEqual(readings["mume:7800488"]["materials"]["how"]["walls"], "implied")
        self.assertEqual(whole["mume:7800488"]["walls"], "living_wood")
        self.assertEqual(look.wall_look(whole["mume:7800488"]), "timber")

    def test_secret_way_down_is_undisclosed_in_our_rows(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        layout_hand = _load("data/overlays/layout_hand.json")["rooms"]
        self.assertNotIn("mume:16273488", readings)
        self.assertNotIn("mume:16273488", layout_hand)
        for key in TREE_VILLAGE_KEYS:
            dumped = json.dumps(readings[key]).lower()
            self.assertNotIn("11304", dumped, key)
            self.assertNotIn("secret", dumped, key)
        prov = next(p for p in _load("data/asset-provenance.json")["packs"] if p.get("id") == "tree-village-1226")
        prov_text = json.dumps(prov).lower()
        self.assertNotIn("11304", prov_text)
        self.assertNotIn("secret", prov_text)

    def test_overlays_world_bounds_facing_and_clearances(self) -> None:
        readings = _load("data/overlays/readings.json")
        imported = _load("data/props/imported_pieces.json")["pieces"]
        rules_kinds = _load("data/props/rules.json")["kinds"]
        bounds = {
            pid: part_mesh.bounds(part_mesh.read(ASSETS / fn))
            for pid, fn, _shape, _kind, _builder, _what, _item in tree_village.SPECS
        }
        for key in TREE_VILLAGE_KEYS:
            entry = readings["rooms"][key]
            self.assertEqual(overlay_check.entry_error("rooms", key, entry, "readings.json"), "", key)
            boxes = []
            for item in entry["hand"]:
                self.assertNotIn("origin", item, (key, item["pieces"]))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
                self.assertEqual(bool(imported[item["pieces"][0]].get("keep_emission")), item["pieces"][0] in EMISSIVE_PIECES)
                verts, _pos = _item_world_verts(item)
                self.assertGreaterEqual(float(verts[:, 0].min()), -8.00, (key, item["pieces"]))
                self.assertLessEqual(float(verts[:, 0].max()), 8.00, (key, item["pieces"]))
                self.assertGreaterEqual(float(verts[:, 2].min()), -8.00, (key, item["pieces"]))
                self.assertLessEqual(float(verts[:, 2].max()), 8.00, (key, item["pieces"]))
                if key == "mume:15448019":
                    self.assertLessEqual(float(np.abs(verts[:, 0]).max()), 7.0, item["pieces"])
                    self.assertLessEqual(float(np.abs(verts[:, 2]).max()), 7.0, item["pieces"])
                    self.assertLessEqual(float((np.abs(verts[:, 0]) + np.abs(verts[:, 2])).max()), 11.5, item["pieces"])
                    self.assertGreaterEqual(float(np.hypot(verts[:, 0], verts[:, 2]).min()), 2.8, item["pieces"])
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))

        win_v, _win_p = _item_world_verts(_item_by_piece(readings, "mume:2167287", "tv_leafy_window"))
        self.assertGreater(float(win_v[:, 2].max()), -7.15)
        furs = [item for item in readings["rooms"]["mume:2167287"]["hand"] if item["pieces"] == ["tv_wall_furs"]]
        fur_east_v, _ = _item_world_verts(next(i for i in furs if i["side"] == "east"))
        fur_south_v, _ = _item_world_verts(next(i for i in furs if i["side"] == "south"))
        self.assertLess(float(fur_east_v[:, 0].min()), 7.25)
        self.assertLess(float(fur_south_v[:, 2].min()), 7.25)

        bear_v, bear_p = _item_world_verts(_item_by_piece(readings, "mume:2167287", "tv_bearskin_rug"))
        self.assertLess(float(bear_v[:, 0].min()), -5.5)
        self.assertLess(float(bear_v[bear_v[:, 1] > 0.10, 0].mean()), float(bear_p[0]))

        oven_v, oven_p = _item_world_verts(_item_by_piece(readings, "mume:7800488", "tv_tree_brick_oven"))
        ember_mask = (oven_v[:, 1] >= 1.10) & (oven_v[:, 1] <= 1.35) & (np.abs(oven_v[:, 0] - oven_p[0]) < 0.40)
        self.assertTrue(ember_mask.any())
        self.assertGreater(float(oven_v[ember_mask, 2].mean()), float(oven_p[2]))

        counter_v, counter_p = _item_world_verts(_item_by_piece(readings, "mume:6072474", "tv_store_counter"))
        board_mask = (counter_v[:, 1] > 1.05) & (counter_v[:, 0] > counter_p[0] + 0.2)
        self.assertTrue(board_mask.any())
        self.assertGreater(float(counter_v[board_mask, 2].mean()), float(counter_p[2]))

        bw_v, _bw_p = _item_world_verts(_item_by_piece(readings, "mume:7908869", "tv_backwall_branches"))
        self.assertLess(float(bw_v[:, 2].min()), -7.40)
        self.assertGreater(float(bw_v[:, 2].max()), -6.85)

        for key, pts in (
            ("mume:6072474", [((0.0, 7.2), (0.0, 1.0))]),
            ("mume:2167287", [((-7.2, 0.0), (-1.0, 0.0))]),
            ("mume:7908869", [((0.0, 7.2), (0.0, 0.0))]),
            ("mume:7800488", [((0.0, 7.2), (0.0, 0.0))]),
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
