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

from bake.layout_py import overlay_check
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import reads, wear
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
BATCH4_KEYS = (
    "mume:2154865",
    "mume:12564833",
    "mume:9761161",
    "mume:9949632",
    "mume:11188162",
    "mume:9506489",
    "mume:8255297",
    "mume:12446398",
    "mume:12739953",
)
LAYOUT_HAND_KEYS = ("mume:2154865", "mume:12564833")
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
    spec = next(s for s in sp4.SPECS if s[0] == item["pieces"][0])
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
    elif item["anchor"] == "ceiling":
        pos = np.array([float(item["at"][0]), 4.6 - float(item["drop"]) - float(item["height"]), -float(item["at"][1])], dtype=np.float64)
        yaw = math.radians(180.0 - float(item.get("facing", 0.0)))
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


class SmallPlacesBatch4Test(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("small-places-batch4-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp:
            rebuilt = sp4.generate(Path(tmp))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in sp4.SPECS:
                self.assertIn(shape, shapes)
                path = ASSETS / filename
                self.assertTrue(path.is_file(), filename)
                self.assertEqual(path.read_bytes(), (Path(tmp) / filename).read_bytes(), filename)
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
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"], expected, piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "small-places-batch4-1226")
                self.assertEqual(piece["item"], item_no)
                self.assertEqual(bool(piece.get("keep_emission")), piece_id in EMISSIVE_PIECES, piece_id)

    def test_wall_kits_preserved_rows_and_undisclosed_ways(self) -> None:
        self.assertFalse(wall_kits.windowed("finish_old_brick"))
        layout_hand = _load("data/overlays/layout_hand.json")
        self.assertNotIn("house_model_by_hand", json.dumps(layout_hand))
        hand_rooms = layout_hand["rooms"]
        for key in LAYOUT_HAND_KEYS:
            self.assertEqual(overlay_check.entry_error("rooms", key, hand_rooms[key], "layout_hand.json"), "", key)
            self.assertEqual(hand_rooms[key]["wall_kit"], "finish_old_brick", key)
        self.assertEqual(hand_rooms["mume:9506489"]["size"]["cells"], [2.0, 2.0])
        self.assertEqual(hand_rooms["mume:8255297"]["size"]["cells"], [2.0, 2.0])

        patches = {
            "96168": {"wall_kit": hand_rooms["mume:2154865"]["wall_kit"], "materials": {}},
            "96169": {"wall_kit": hand_rooms["mume:12564833"]["wall_kit"], "materials": {}},
        }
        world = types.SimpleNamespace(
            patches=patches,
            overlay=types.SimpleNamespace(data={"rooms": {"96168": hand_rooms["mume:2154865"], "96169": hand_rooms["mume:12564833"]}}),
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
        for rid in ("96168", "96169"):
            self.assertEqual(wear.of(world, rid, patches[rid], "worked")["kit"], "finish_old_brick", rid)

        readings = _load("data/overlays/readings.json")["rooms"]
        self.assertEqual(readings["mume:12739953"]["environment"], "interior")
        forsaken_text = json.dumps(readings["mume:11188162"]).lower()
        prov = next(p for p in _load("data/asset-provenance.json")["packs"] if p.get("id") == "small-places-batch4-1226")
        prov_text = json.dumps(prov).lower()
        for bad in ("down", "stair", "cellar", "secret", "hidden"):
            self.assertNotIn(bad, forsaken_text, bad)
            self.assertNotIn(bad, prov_text, bad)

    def test_overlays_bounds_overlaps_stairs_quotes_and_walkways(self) -> None:
        readings = _load("data/overlays/readings.json")
        imported = _load("data/props/imported_pieces.json")["pieces"]
        rules_kinds = _load("data/props/rules.json")["kinds"]
        room_objects = _load("data/items/room_objects.json")["lines"]
        bounds = {
            pid: part_mesh.bounds(part_mesh.read(ASSETS / fn))
            for pid, fn, _shape, _kind, _builder, _what, _item in sp4.SPECS
        }
        stairs = {
            "mume:2154865": (3.75, 6.55, -5.55, -0.35),
            "mume:12564833": (3.75, 6.55, -5.55, -0.35),
            "mume:11188162": (-4.35, 0.30, -2.70, -0.05),
        }
        for key in BATCH4_KEYS:
            entry = readings["rooms"][key]
            self.assertEqual(overlay_check.entry_error("rooms", key, entry, "readings.json"), "", key)
            boxes = []
            for item in entry["hand"]:
                pid = item["pieces"][0]
                self.assertNotIn("origin", item, (key, pid))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
                self.assertEqual(bool(imported[pid].get("keep_emission")), pid in EMISSIVE_PIECES)
                lo_p, hi_p = bounds[pid]
                self.assertLess(abs(float(item["height"]) - float(hi_p[1] - lo_p[1])), 1e-3, (key, pid))
                verts, _pos = _item_world_verts(item)
                self.assertGreaterEqual(float(verts[:, 0].min()), -7.451, (key, pid))
                self.assertLessEqual(float(verts[:, 0].max()), 7.451, (key, pid))
                self.assertGreaterEqual(float(verts[:, 2].min()), -7.451, (key, pid))
                self.assertLessEqual(float(verts[:, 2].max()), 7.451, (key, pid))
                if item["anchor"] == "ceiling":
                    self.assertGreaterEqual(float(verts[:, 1].min()), 3.0, (key, pid))
                if key in stairs:
                    self.assertFalse(_aabb_overlaps_rect_xz(verts, *stairs[key]), (key, pid))
                hy = 4.6 - float(item["drop"]) - float(item["height"]) if item["anchor"] == "ceiling" else 0.0
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0, holder_y=hy))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))

        for key in ("mume:9506489", "mume:8255297"):
            for dims in ([0.5, 0.5], [2.0, 2.0]):
                boxes = []
                for item in readings["rooms"][key]["hand"]:
                    boxes.extend(bree_details.room_item_world_aabbs(item, dims, bounds, rules_kinds, imported))
                for i in range(len(boxes)):
                    for j in range(i + 1, len(boxes)):
                        self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, dims, boxes[i][0], boxes[j][0]))

        for key, piece_id, quote in (
            ("mume:9949632", "sp4_closet_wooden_chest", "A simple wooden chest is here."),
            ("mume:9506489", "sp4_shire_stone_fireplace", "A large stone fireplace with a roaring fire warms the room."),
            ("mume:9506489", "sp4_green_dragon_clock", "A huge clock is standing here."),
            ("mume:8255297", "sp4_shire_stone_fireplace", "A large stone fireplace with a roaring fire warms the room."),
        ):
            self.assertIn(quote, room_objects)
            ev = _item_by_piece(readings, key, piece_id)["evidence"]
            first_quoted = re.search(r'"([^"]+)"', ev)
            self.assertIsNotNone(first_quoted, (key, piece_id))
            self.assertEqual(first_quoted.group(1), quote)

        win_v, _ = _item_world_verts(_item_by_piece(readings, "mume:9949632", "sp4_closet_nailed_window"))
        maps_v, _ = _item_world_verts(_item_by_piece(readings, "mume:9949632", "sp4_closet_rohan_maps"))
        self.assertLess(float(maps_v[:, 1].max()), float(win_v[:, 1].min()))

        gd_fire_v, _ = _item_world_verts(_item_by_piece(readings, "mume:9506489", "sp4_shire_stone_fireplace"))
        gd_bar_v, _ = _item_world_verts(_item_by_piece(readings, "mume:9506489", "sp4_green_dragon_bar"))
        self.assertLess(float(gd_fire_v[:, 0].mean()), 0.0)
        self.assertGreater(float(gd_fire_v[:, 2].mean()), 0.0)
        self.assertLess(float(gd_bar_v[:, 2].mean()), -5.0)

        slits = [it for it in readings["rooms"]["mume:12564833"]["hand"] if it["pieces"] == ["sp4_watchtower_arrow_slit"]]
        self.assertEqual({it["side"] for it in slits}, {"north", "west", "south"})
        f_tables = [it for it in readings["rooms"]["mume:11188162"]["hand"] if it["pieces"] == ["sp4_forsaken_long_table"]]
        f_trophies = [it for it in readings["rooms"]["mume:11188162"]["hand"] if it["pieces"] == ["sp4_forsaken_hunting_trophy"]]
        self.assertEqual(len(f_tables), 3)
        self.assertEqual(len(f_trophies), 3)
        self.assertEqual(len([it for it in readings["rooms"]["mume:11188162"]["hand"] if it["pieces"] == ["sp4_forsaken_huge_lantern"]]), 1)
        gp_tables = [it for it in readings["rooms"]["mume:12739953"]["hand"] if it["pieces"] == ["sp4_shire_tavern_table"]]
        self.assertEqual(len(gp_tables), 3)

        walkways = (
            ("mume:2154865", [((0.0, 7.2), (0.0, 0.0)), ((0.0, 0.0), (7.2, 0.0)), ((1.68, -0.21), (0.0, 0.0))]),
            ("mume:12564833", [((2.71, -2.79), (0.0, 0.0))]),
            ("mume:9761161", [((-7.2, 0.0), (0.0, 0.0)), ((0.0, 0.0), (0.0, -7.2))]),
            ("mume:9949632", [((0.0, 7.2), (0.0, 0.0))]),
            ("mume:11188162", [((0.0, -7.2), (1.8, -1.5)), ((1.8, -1.5), (1.8, 1.5)), ((0.46, 0.19), (1.8, 1.5))]),
            ("mume:9506489", [((7.2, 0.0), (0.0, 0.0))]),
            ("mume:8255297", [((7.2, 0.0), (0.0, 0.0)), ((0.0, 7.2), (0.0, 0.0))]),
            ("mume:12446398", [((0.0, 7.2), (0.0, 0.0))]),
            ("mume:12739953", [((0.0, 7.2), (0.0, 0.0))]),
        )
        for key, pts in walkways:
            boxes = []
            for item in readings["rooms"][key]["hand"]:
                hy = 4.6 - float(item["drop"]) - float(item["height"]) if item["anchor"] == "ceiling" else 0.0
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0, holder_y=hy))
            for p0, p1 in pts:
                steps_n = max(2, int(np.ceil(float(np.hypot(p1[0] - p0[0], p1[1] - p0[1])) / 0.25)) + 1)
                for idx in range(steps_n):
                    t = idx / float(steps_n - 1)
                    px = p0[0] + (p1[0] - p0[0]) * t
                    pz = p0[1] + (p1[1] - p0[1]) * t
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (px, 0.0, pz)), (key, round(px, 2), round(pz, 2)))


if __name__ == "__main__":
    unittest.main()
