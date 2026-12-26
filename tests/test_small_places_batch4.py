from __future__ import annotations

import gzip
import json
import math
import struct
import tempfile
import types
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import reads, wear
from bake.shared import mapxml
from bake.shared.keys import room_key
from bake.tools import wall_furniture_census
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks
from tools.house_lab import small_places_batch4 as sp4

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "small_places_b4"
EMISSIVE_PIECES = {
    "sp4_meeting_wall_lantern": [1.0, 0.70, 0.25],
    "sp4_forsaken_huge_lantern": [1.0, 0.68, 0.22],
    "sp4_shire_stone_fireplace": [1.0, 0.50, 0.12],
}
BAD_PROP_KINDS = {"bed", "bench", "clothesline", "trough", "spring"}
STANDARD_EDGE = 3.93
INTO_ROOM = {"north": 180.0, "east": 270.0, "south": 0.0, "west": 90.0}
OUTWARD = {"north": (0.0, -1.0), "east": (1.0, 0.0), "south": (0.0, 1.0), "west": (-1.0, 0.0)}


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _rooms_drawn() -> dict[str, tuple[float, float, float]]:
    with gzip.open(ROOT / "data" / "world" / "edges.json.gz", "rt", encoding="utf-8") as handle:
        by_id = wall_furniture_census.rooms_drawn(json.load(handle))
    out: dict[str, tuple[float, float, float]] = {}
    for room in mapxml.rooms_of(mapxml.default_map()):
        rid = str(room.id)
        if rid in by_id:
            out[room_key(rid, room.server)] = by_id[rid]
    return out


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


def _item_local_verts(item: dict, ratio_x: float, ratio_z: float, scale_y: float) -> np.ndarray:
    spec = next(s for s in sp4.SPECS if s[0] == item["pieces"][0])
    mesh = part_mesh.read(ASSETS / spec[1])
    verts = np.vstack([s["vertices"] for s in mesh])
    lo, hi = part_mesh.bounds(mesh)
    mesh_scale = float(item["height"]) / float(hi[1] - lo[1])
    shift_y = float(lo[1])
    if item["anchor"] == "wall":
        side = str(item["side"])
        ox, oz = OUTWARD[side]
        run = -8.0 + float(item["along"]) * 16.0
        line_x, line_z = (run, oz * 8.0) if side in ("north", "south") else (ox * 8.0, run)
        pos = np.array([line_x - ox * float(item["off"]), float(item["up"]) * scale_y, line_z - oz * float(item["off"])], dtype=np.float64)
        yaw = math.radians(180.0 - (INTO_ROOM[side] + float(item.get("facing", 0.0))))
    elif item["anchor"] == "ceiling":
        ceiling_y = STANDARD_EDGE * scale_y
        pos = np.array([float(item["at"][0]), ceiling_y - (float(item["drop"]) + float(item["height"])) * scale_y, -float(item["at"][1])], dtype=np.float64)
        yaw = math.radians(180.0 - float(item.get("facing", 0.0)))
    else:
        pos = np.array([float(item["at"][0]), 0.0, -float(item["at"][1])], dtype=np.float64)
        yaw = math.radians(180.0 - float(item.get("facing", 0.0)))
    c, s = math.cos(yaw), math.sin(yaw)
    sx = verts[:, 0] * mesh_scale * ratio_x
    sy = (verts[:, 1] - shift_y) * mesh_scale * scale_y
    sz = verts[:, 2] * mesh_scale * ratio_z
    return np.column_stack([pos[0] + c * sx + s * sz, pos[1] + sy, pos[2] - s * sx + c * sz])


class SmallPlacesBatch4Test(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("small-places-batch4-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp1, tempfile.TemporaryDirectory() as tmp2:
            rebuilt = sp4.generate(Path(tmp1))
            sp4.generate(Path(tmp2))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in sp4.SPECS:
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
                    self.assertEqual(header["materials"][prims[1]["material"]]["emissiveFactor"], EMISSIVE_PIECES[piece_id], filename)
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
                res_key = f"res://assets/house_parts/small_places_b4/{filename}"
                expected = rivendell_landmarks.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"][:3], expected[:3], piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "small-places-batch4-1226")
                self.assertEqual(piece["item"], item_no)
                self.assertEqual(bool(piece.get("keep_emission")), piece_id in EMISSIVE_PIECES, piece_id)

    def test_finish_old_brick_rows_valid(self) -> None:
        self.assertFalse(wall_kits.windowed("finish_old_brick"))
        hand_rooms = _load("data/overlays/layout_hand.json")["rooms"]
        brick_keys = [k for k, v in hand_rooms.items() if v.get("wall_kit") == "finish_old_brick"]
        for key in brick_keys:
            self.assertEqual(overlay_check.entry_error("rooms", key, hand_rooms[key], "layout_hand.json"), "", key)
            rid = key.split(":", 1)[1]
            patch = {"wall_kit": hand_rooms[key]["wall_kit"], "materials": {}}
            world = types.SimpleNamespace(
                patches={rid: patch},
                overlay=types.SimpleNamespace(data={"rooms": {rid: hand_rooms[key]}}),
                catalogue=types.SimpleNamespace(field=lambda _rid, name, fallback="": "INDOORS" if name == "terrain" else ""),
                sky=types.SimpleNamespace(look_sky=lambda _rid: "roofed"),
                people=types.SimpleNamespace(kit_culture=lambda _rid: "mannish"),
                layout=types.SimpleNamespace(
                    house=lambda _rid: [_rid],
                    space_of=lambda _rid: "",
                    space_rooms=lambda _sp: [],
                    frame_of=lambda _rid: "",
                    spaces_round=lambda _rid: [],
                    space_walls=lambda _rid: "",
                ),
                facts=reads.Poured(),
                resolve=lambda _rid, p=patch: p,
                up_a_tree=lambda _rid: False,
            )
            self.assertEqual(wear.of(world, rid, patch, "worked")["kit"], "finish_old_brick", key)

    def test_placement_rules_for_rooms_using_pack(self) -> None:
        readings = _load("data/overlays/readings.json")["rooms"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        rules_kinds = _load("data/props/rules.json")["kinds"]
        pack_ids = {spec[0] for spec in sp4.SPECS}
        bounds = {
            pid: part_mesh.bounds(part_mesh.read(ASSETS / fn))
            for pid, fn, _shape, _kind, _builder, _what, _item in sp4.SPECS
        }
        drawn_map = _rooms_drawn()
        used_rooms = [
            (key, entry)
            for key, entry in readings.items()
            if any(pid in pack_ids for item in entry.get("hand", ()) for pid in item.get("pieces", ()))
        ]
        self.assertTrue(used_rooms)
        for key, entry in used_rooms:
            self.assertEqual(overlay_check.entry_error("rooms", key, entry, "readings.json"), "", key)
            drawn = drawn_map.get(key) or (1.0, 1.0, 1.0)
            scale_y = max(0.01, min(1.0, drawn[2]))
            ratio_x = scale_y / drawn[0]
            ratio_z = scale_y / drawn[1]
            limit = min(wall_furniture_census.faces_of(drawn)) + 0.005
            boxes = []
            for item in entry["hand"]:
                pieces = item["pieces"]
                if not all(pid in pack_ids for pid in pieces):
                    continue
                pid = pieces[0]
                self.assertNotIn("origin", item, (key, pid))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
                self.assertEqual(bool(imported[pid].get("keep_emission")), pid in EMISSIVE_PIECES)
                lo_p, hi_p = bounds[pid]
                self.assertLess(abs(float(item["height"]) - float(hi_p[1] - lo_p[1])), 1e-3, (key, pid))
                verts = _item_local_verts(item, ratio_x, ratio_z, scale_y)
                self.assertGreaterEqual(float(verts[:, 0].min()), -limit, (key, pid))
                self.assertLessEqual(float(verts[:, 0].max()), limit, (key, pid))
                self.assertGreaterEqual(float(verts[:, 2].min()), -limit, (key, pid))
                self.assertLessEqual(float(verts[:, 2].max()), limit, (key, pid))
                ceiling_y = STANDARD_EDGE * scale_y
                if item["anchor"] == "ceiling":
                    if float(item["drop"]) + float(item["height"]) <= STANDARD_EDGE:
                        self.assertGreaterEqual(float(verts[:, 1].min()), -0.001, (key, pid))
                        self.assertLessEqual(float(verts[:, 1].max()), ceiling_y + 0.001, (key, pid))
                elif item["anchor"] == "wall":
                    if float(item["up"]) + float(item["height"]) <= STANDARD_EDGE:
                        self.assertGreaterEqual(float(verts[:, 1].min()), -0.001, (key, pid))
                        self.assertLessEqual(float(verts[:, 1].max()), ceiling_y + 0.001, (key, pid))
                else:
                    self.assertLessEqual(float(verts[:, 1].max()), ceiling_y + 0.001, (key, pid))
                hy = ceiling_y - (float(item["drop"]) + float(item["height"])) * scale_y if item["anchor"] == "ceiling" else 0.0
                boxes.extend(
                    bree_details.room_item_world_aabbs(
                        item,
                        [drawn[0], drawn[1]],
                        bounds,
                        rules_kinds,
                        imported,
                        room_scale=scale_y,
                        holder_y=hy,
                    )
                )
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))


if __name__ == "__main__":
    unittest.main()
