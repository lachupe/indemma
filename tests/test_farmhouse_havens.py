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

from bake.inputs import folk
from bake.layout_py import overlay_check
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import reads, wear
from bake.rooms import room_floors
from tests.test_forlond_details import _boxes_overlap_3d, _coplanar_overlaps, _mesh_triangles, _triangles_overlap_2d
from tests.test_lorien_rooms import parts_of, pierces
from tools.house_lab import bree_details, farmhouse_havens, part_mesh, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "farmhouse_havens"
EMISSIVE_PIECES = {"farmhouse_entry_cupboard"}
FARMHOUSE_KEYS = (
    "mume:1891063",
    "mume:3069718",
    "mume:6230369",
    "mm:1386",
    "mume:8880623",
    "mume:12812909",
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
    spec = next(s for s in farmhouse_havens.SPECS if s[0] == item["pieces"][0])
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


class FarmhouseHavensTest(unittest.TestCase):
    def test_glbs_deterministic_watertight_positive_volume_joined_and_registered(self) -> None:
        shapes = _stand_in_shapes()
        provenance = {p.get("id") for p in _load("data/asset-provenance.json")["packs"]}
        self.assertIn("farmhouse-havens-1226", provenance)
        stand_ins = _load("data/render/model_stand_ins.json")["models"]
        imported = _load("data/props/imported_pieces.json")["pieces"]
        with tempfile.TemporaryDirectory() as tmp:
            rebuilt = farmhouse_havens.generate(Path(tmp))
            rebuilt_map = {r["piece_id"]: r for r in rebuilt}
            for piece_id, filename, shape, kind, builder, _what, item_no in farmhouse_havens.SPECS:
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
                    self.assertEqual(header["materials"][prims[1]["material"]]["emissiveFactor"], [1.0, 0.68, 0.24], filename)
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
                res_key = f"res://assets/house_parts/farmhouse_havens/{filename}"
                expected = rivendell_landmarks.model_stand_in_row(path, shape)
                self.assertEqual(stand_ins.get(res_key), expected, res_key)
                self.assertEqual(rebuilt_map[piece_id]["stand_in_row"], expected, piece_id)
                piece = imported[piece_id]
                self.assertEqual(piece["path"], res_key)
                self.assertEqual(piece["stand_in"], shape)
                self.assertEqual(piece["kit"], "farmhouse-havens-1226")
                self.assertEqual(piece["item"], item_no)
                self.assertEqual(bool(piece.get("keep_emission")), piece_id in EMISSIVE_PIECES, piece_id)

    def test_people_wall_kits_and_earth_floor_rules(self) -> None:
        hand = _load("data/overlays/layout_hand.json")["rooms"]
        for key in ("mume:1891063", "mume:12812909", "mume:6230369", "mm:1386"):
            self.assertEqual(overlay_check.entry_error("rooms", key, hand[key], "layout_hand.json"), "", key)
        self.assertEqual(hand["mume:1891063"]["culture"], "mannish")
        synthetic_mm = {
            1361: {
                "name": "Living Room",
                "area": "Lhun Valley",
                "terrain": "INDOORS",
                "description": "A cosy room inside a farmhouse.",
                "exs": {},
                "at": [0, 0],
                "server": 1891063,
            },
        }
        people_doc = folk.build_people(synthetic_mm)
        self.assertEqual(people_doc["people"]["mume:1891063"], "mannish")
        self.assertEqual(people_doc["by"]["mume:1891063"], "hand")

        self.assertEqual(wall_kits.placed_kits(["space:entranceway-inside-a-farmhouse"]), {"mannish": "bree_board"})
        self.assertFalse(wall_kits.windowed("bree_board_blind"))
        self.assertTrue(wall_kits.windowed("bree_board"))
        patches = {
            rid: {
                "wall_kit": hand.get(key, {}).get("wall_kit", "mannish"),
                "materials": {},
            }
            for rid, key in (("1361", "mume:1891063"), ("108320", "mume:3069718"), ("1385", "mume:6230369"), ("1386", "mm:1386"), ("1387", "mume:8880623"), ("1388", "mume:12812909"))
        }
        world = types.SimpleNamespace(
            patches=patches,
            overlay=types.SimpleNamespace(data={"rooms": {rid: hand[key] for rid, key in (("1385", "mume:6230369"), ("1386", "mm:1386"), ("1388", "mume:12812909"))}}),
            catalogue=types.SimpleNamespace(field=lambda rid, name, fallback="": "INDOORS" if name == "terrain" else ""),
            sky=types.SimpleNamespace(look_sky=lambda rid: "roofed"),
            people=types.SimpleNamespace(kit_culture=lambda rid: "mannish"),
            layout=types.SimpleNamespace(
                house=lambda rid: [rid],
                space_of=lambda rid: "space:entranceway-inside-a-farmhouse",
                space_rooms=lambda sp: list(patches),
                frame_of=lambda rid: "space:entranceway-inside-a-farmhouse",
                spaces_round=lambda rid: ["space:entranceway-inside-a-farmhouse"],
                space_walls=lambda rid: "",
            ),
            facts=reads.Poured(),
            resolve=lambda rid: patches[rid],
            up_a_tree=lambda rid: False,
        )
        for rid in ("1361", "108320", "1387"):
            got = wear.of(world, rid, patches[rid], "worked")
            self.assertEqual(got["kit"], "bree_board", rid)
        for rid in ("1385", "1386", "1388"):
            got = wear.of(world, rid, patches[rid], "worked")
            self.assertEqual(got["kit"], "bree_board_blind", rid)

        rm = _load("data/overlays/readings_materials.json")["rooms"]
        self.assertEqual(rm["mume:12812909"]["materials"]["floor"], "earth")
        laid, why = room_floors.decide("earth", "INDOORS", False, room_floors.game_tables())
        self.assertEqual((laid, why), ("earth", "floor"))

    def test_overlays_fixtures_alignment_facing_and_clearances(self) -> None:
        readings = _load("data/overlays/readings.json")
        layout_hand = _load("data/overlays/layout_hand.json")
        imported = _load("data/props/imported_pieces.json")["pieces"]
        rules_kinds = _load("data/props/rules.json")["kinds"]
        room_objects = _load("data/items/room_objects.json")["lines"]
        bounds = {
            pid: part_mesh.bounds(part_mesh.read(ASSETS / fn))
            for pid, fn, _shape, _kind, _builder, _what, _item in farmhouse_havens.SPECS
        }
        for key in ("mume:1891063", "mume:12812909", "mume:6230369", "mm:1386"):
            self.assertEqual(overlay_check.entry_error("rooms", key, layout_hand["rooms"][key], "layout_hand.json"), "", key)
        self.assertNotIn("hidden", readings["rooms"]["mume:6230369"]["note"].lower())

        for key in FARMHOUSE_KEYS:
            entry = readings["rooms"][key]
            self.assertEqual(overlay_check.entry_error("rooms", key, entry, "readings.json"), "", key)
            boxes = []
            for item in entry["hand"]:
                self.assertNotIn("origin", item, (key, item["pieces"]))
                self.assertNotIn(item["prop"], BAD_PROP_KINDS, (key, item["prop"]))
                self.assertEqual(bool(imported[item["pieces"][0]].get("keep_emission")), item["pieces"][0] in EMISSIVE_PIECES)
                if key == "mume:12812909":
                    self.assertFalse(imported[item["pieces"][0]].get("keep_emission"), "1388 must have no light sources")
                verts, _pos = _item_world_verts(item)
                self.assertGreaterEqual(float(verts[:, 0].min()), -7.451, (key, item["pieces"]))
                self.assertLessEqual(float(verts[:, 0].max()), 7.451, (key, item["pieces"]))
                self.assertGreaterEqual(float(verts[:, 2].min()), -7.451, (key, item["pieces"]))
                max_z = 8.05 if item["pieces"] == ["farmhouse_stove_hull"] else 7.451
                self.assertLessEqual(float(verts[:, 2].max()), max_z, (key, item["pieces"]))
                boxes.extend(bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, rules_kinds, imported, room_scale=1.0))
            for i in range(len(boxes)):
                for j in range(i + 1, len(boxes)):
                    self.assertFalse(_boxes_overlap_3d(boxes[i], boxes[j]), (key, boxes[i][0], boxes[j][0]))

        for key, piece_id, quote in (
            ("mume:1891063", "farmhouse_dining_set", "A small oaken table has been set here."),
            ("mume:3069718", "farmhouse_kitchen_stove", "A stove stands against one wall here."),
            ("mume:8880623", "farmhouse_master_bed", "A sturdy bed made from solid oak lies here, covered in warm blankets."),
        ):
            self.assertIn(quote, room_objects)
            ev = _item_by_piece(readings, key, piece_id)["evidence"]
            first_quoted = re.search(r'"([^"]+)"', ev)
            self.assertIsNotNone(first_quoted, (key, piece_id))
            self.assertEqual(first_quoted.group(1), quote)

        hull_item = _item_by_piece(readings, "mume:1891063", "farmhouse_stove_hull")
        stove_item = _item_by_piece(readings, "mume:3069718", "farmhouse_kitchen_stove")
        hull_v, hull_p = _item_world_verts(hull_item)
        stove_v, stove_p = _item_world_verts(stove_item)
        self.assertLess(abs(float(hull_p[0]) - float(stove_p[0])), 0.01)
        self.assertLess(float(hull_v[:, 2].mean()), float(hull_p[2]))
        self.assertGreater(float(stove_v[:, 2].mean()), float(stove_p[2]))
        self.assertGreater(float(hull_v[:, 2].max()), 7.95)
        self.assertGreaterEqual(float(stove_v[:, 2].min()), -7.451)
        self.assertLessEqual(float(stove_v[:, 2].min()), -7.43)

        chair_v, chair_p = _item_world_verts(_item_by_piece(readings, "mume:1891063", "farmhouse_rocking_chair"))
        to_hull = np.array([hull_p[0] - chair_p[0], hull_p[2] - chair_p[2]])
        back_to_front = np.array([chair_v[chair_v[:, 1] > 0.6, 0].mean() - chair_p[0], chair_v[chair_v[:, 1] > 0.6, 2].mean() - chair_p[2]])
        self.assertLess(float(np.dot(to_hull, back_to_front)), 0.0)

        shelf_v, shelf_p = _item_world_verts(_item_by_piece(readings, "mume:1891063", "farmhouse_keepsake_shelves"))
        self.assertLess(float(shelf_v[:, 0].mean()), float(shelf_p[0]))
        work_v, work_p = _item_world_verts(_item_by_piece(readings, "mume:3069718", "farmhouse_hewn_worktop"))
        self.assertLess(float(work_v[:, 0].mean()), float(work_p[0]))
        self.assertLessEqual(float(work_v[:, 0].max()), 7.451)
        cup_v, cup_p = _item_world_verts(_item_by_piece(readings, "mume:6230369", "farmhouse_entry_cupboard"))
        self.assertGreater(float(cup_v[:, 2].mean()), float(cup_p[2]))
        coat_v, coat_p = _item_world_verts(_item_by_piece(readings, "mume:6230369", "farmhouse_coat_hooks"))
        self.assertLess(float(coat_v[:, 2].mean()), float(coat_p[2]))
        self.assertLessEqual(float(coat_v[:, 2].max()), 7.451)
        hall_rug = _item_by_piece(readings, "mume:6230369", "farmhouse_hall_rug")
        self.assertEqual(hall_rug["height"], 0.048)
        steps_v, _steps_p = _item_world_verts(_item_by_piece(readings, "mm:1386", "farmhouse_carved_steps"))
        self.assertLessEqual(float(steps_v[:, 1].max()), 0.24)
        self.assertGreater(float(steps_v[steps_v[:, 1] > 0.14, 0].mean()), float(steps_v[steps_v[:, 1] <= 0.14, 0].mean()))
        bed_v, _bed_p = _item_world_verts(_item_by_piece(readings, "mume:8880623", "farmhouse_master_bed"))
        self.assertLessEqual(float(bed_v[:, 2].min()), -7.40)
        hide_rug = _item_by_piece(readings, "mume:8880623", "farmhouse_animal_hide_rug")
        self.assertEqual(hide_rug["height"], 0.044)
        chest_v, chest_p = _item_world_verts(_item_by_piece(readings, "mume:8880623", "farmhouse_window_chest"))
        self.assertGreater(float(chest_v[:, 0].mean()), float(chest_p[0]))
        self.assertGreaterEqual(float(chest_v[:, 0].min()), -7.451)
        horn_v, horn_p = _item_world_verts(_item_by_piece(readings, "mume:8880623", "farmhouse_flower_cowhorn"))
        self.assertGreaterEqual(float(horn_v[:, 1].min()), 2.75)
        self.assertLess(float(horn_v[:, 0].mean()), float(horn_p[0]))
        self.assertLessEqual(float(horn_v[:, 0].max()), 7.451)
        straw_v, straw_p = _item_world_verts(_item_by_piece(readings, "mume:12812909", "farmhouse_straw_bed"))
        self.assertGreater(float(straw_p[2]), 5.5)
        self.assertGreaterEqual(float(straw_v[:, 2].max()), 7.40)
        self.assertLessEqual(float(straw_v[:, 1].max()), 0.50)

        for key, pts in (
            ("mume:1891063", [((0.0, 7.2), (0.0, 2.0)), ((-7.2, 0.0), (-2.0, 0.0))]),
            ("mume:3069718", [((0.0, -7.2), (0.0, 7.2)), ((0.0, 0.0), (7.2, 0.0))]),
            ("mume:6230369", [((0.0, -7.2), (0.0, 7.2)), ((-7.2, 0.0), (7.2, 0.0))]),
            ("mm:1386", [((7.2, 0.0), (0.0, 0.0))]),
            ("mume:8880623", [((7.2, 0.0), (2.5, 0.0))]),
            ("mume:12812909", [((0.0, -7.2), (0.0, 0.0))]),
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
