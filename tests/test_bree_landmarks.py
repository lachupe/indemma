from __future__ import annotations

import hashlib
import json
import math
import re
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from bake.shared.grid import CELL_UNITS
from tools.house_lab import bree_landmarks, part_mesh

ROOT = Path(__file__).resolve().parents[1]
VALID_STAND_IN_SHAPES = {
    "broadleaf", "conifer", "bush", "tuft", "rock", "log", "mound", "wall", "fence",
    "door_leaf", "arch", "house", "tower", "tent", "ship", "deck", "post", "panel", "item", "block",
}


def _room_keys(wanted: set[str]) -> dict[str, str]:
    found: dict[str, str] = {}
    for path in sorted((ROOT / "data/map/rooms").glob("*.txt")):
        text = path.read_text(encoding="utf-8")
        for rid in list(wanted - found.keys()):
            m = re.search(rf"^room (mume:\d+|mm:\d+)\nid {rid}$", text, re.MULTILINE)
            if m:
                found[rid] = m.group(1)
        if len(found) == len(wanted):
            break
    return found


def _component_signed_volumes(mesh: list[dict]) -> list[float]:
    verts = mesh[0]["vertices"]
    tris = mesh[0]["triangles"]
    keys = [tuple(np.round(v, 5)) for v in verts]
    by_key: dict[tuple, list[int]] = {}
    for ti, tri in enumerate(tris):
        for vi in tri:
            by_key.setdefault(keys[vi], []).append(ti)
    seen = [False] * len(tris)
    vols = []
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


def _unsupported_and_coplanar(mesh: list[dict]) -> tuple[int, int]:
    verts = mesh[0]["vertices"]
    tris = mesh[0]["triangles"]
    keys = [tuple(np.round(v, 5)) for v in verts]
    by_key: dict[tuple, list[int]] = {}
    for ti, tri in enumerate(tris):
        for vi in tri:
            by_key.setdefault(keys[vi], []).append(ti)
    seen = [False] * len(tris)
    comps = []
    for start in range(len(tris)):
        if seen[start]:
            continue
        stack = [start]
        seen[start] = True
        c_tris = []
        while stack:
            ti = stack.pop()
            c_tris.append(ti)
            for vi in tris[ti]:
                for nxt in by_key[keys[vi]]:
                    if not seen[nxt]:
                        seen[nxt] = True
                        stack.append(nxt)
        pts = verts[tris[c_tris]].reshape(-1, 3)
        comps.append((c_tris, pts.min(axis=0), pts.max(axis=0)))

    n = len(comps)
    grounded = [c[1][1] <= 0.005 for c in comps]
    adj: list[list[int]] = [[] for _ in range(n)]
    for i in range(n):
        for j in range(i + 1, n):
            if np.all(comps[i][1] <= comps[j][2] + 0.002) and np.all(comps[j][1] <= comps[i][2] + 0.002):
                adj[i].append(j)
                adj[j].append(i)
    vis = list(grounded)
    queue = [i for i, ok in enumerate(grounded) if ok]
    while queue:
        u = queue.pop()
        for v in adj[u]:
            if not vis[v]:
                vis[v] = True
                queue.append(v)
    unsupported = sum(1 for ok in vis if not ok)

    comp_faces = []
    for c_tris, _, _ in comps:
        faces = []
        for ti in c_tris:
            a, b, c = verts[tris[ti]]
            nrm = np.cross(b - a, c - a)
            ln = float(np.linalg.norm(nrm))
            if ln < 1e-8:
                continue
            nrm = nrm / ln
            d = float(np.dot(nrm, a))
            pts = np.array([a, b, c])
            faces.append((nrm, d, pts.min(axis=0), pts.max(axis=0)))
        comp_faces.append(faces)

    coplanar = 0
    for i in range(n):
        for j in range(i + 1, n):
            if not (np.all(comps[i][1] <= comps[j][2] + 0.005) and np.all(comps[j][1] <= comps[i][2] + 0.005)):
                continue
            hit = False
            for n1, d1, lo1, hi1 in comp_faces[i]:
                if hit:
                    break
                for n2, d2, lo2, hi2 in comp_faces[j]:
                    if float(np.dot(n1, n2)) > 0.999 and abs(d1 - d2) < 0.004:
                        ov = np.minimum(hi1, hi2) - np.maximum(lo1, lo2)
                        axes = [k for k in range(3) if abs(n1[k]) < 0.9]
                        if all(ov[k] > 0.004 for k in axes):
                            coplanar += 1
                            hit = True
                            break
    return unsupported, coplanar


class BreeLandmarksTest(unittest.TestCase):
    def test_all_bree_landmark_glbs_closed_uv_grounded_and_stand_ins(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        self.assertIn("assets/house_parts/bree_landmarks", {e.get("imported") for e in prov.get("packs", [])})

        with tempfile.TemporaryDirectory() as folder:
            bree_landmarks.write_all(Path(folder))
            for name in bree_landmarks.PARTS:
                self.assertFalse(name.startswith("gate"), name)
                path = bree_landmarks.FOLDER / f"{name}.glb"
                self.assertTrue(path.is_file(), path)
                raw = path.read_bytes()
                self.assertEqual(raw, (Path(folder) / f"{name}.glb").read_bytes(), name)
                mesh = part_mesh.read(path)
                self.assertEqual(part_mesh.turned_away(mesh), 0, name)
                self.assertEqual(part_mesh.open_edges(mesh), 0, name)
                vols = _component_signed_volumes(mesh)
                self.assertGreater(len(vols), 0, name)
                self.assertTrue(all(v > 0.0 for v in vols), (name, vols))
                unsupported, coplanar = _unsupported_and_coplanar(mesh)
                self.assertEqual(unsupported, 0, (name, "unsupported"))
                self.assertEqual(coplanar, 0, (name, "coplanar"))
                low, high = part_mesh.bounds(mesh)
                self.assertAlmostEqual(low[1], 0.0, places=3, msg=name)
                piece_id = "bree_" + name.replace("-", "_")
                row = catalogue[piece_id]
                self.assertIn(row["stand_in"], VALID_STAND_IN_SHAPES, name)
                np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.005, err_msg=name)
                res_key = f"res://assets/house_parts/bree_landmarks/{name}.glb"
                self.assertIn(res_key, stand_ins, res_key)
                si = stand_ins[res_key]
                self.assertEqual(si[0], row["stand_in"], name)
                np.testing.assert_allclose(si[1], low, atol=0.001, err_msg=name)
                np.testing.assert_allclose(si[2], high - low, atol=0.001, err_msg=name)
                self.assertEqual(si[3], hashlib.sha256(raw).hexdigest()[:16], name)

    def test_b5_outdoor_yards_and_plazas(self):
        keys = _room_keys({"117616", "117639", "117651"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "117616": ({"target", "log"}, ["bree_archery_targets_row", "bree_archery_distance_logs"]),
            "117639": ({"fountain", "stone_blocks"}, ["bree_highbluff_dais"]),
            "117651": (set(), ["bree_scrap_metal_mound", "bree_scrap_metal_mound"]),
        }
        for rid, (sups, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "117651":
                    self.assertLess(y + d_rot * 0.5, -2.5, item)

    def test_b6_taverns_and_craft_shops(self):
        keys = _room_keys({"117720", "117718", "117652", "117654"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "117720": ({"table"}, ["bree_dual_height_tables", "bree_dual_height_tables"]),
            "117718": ({"counter", "barrel", "table"}, [
                "bree_taphouse_bar",
                "bree_taphouse_round_table",
                "bree_taphouse_round_table",
                "bree_taphouse_round_table",
                "bree_taphouse_round_table",
            ]),
            "117652": ({"anvil", "hearth"}, ["bree_long_anvil", "bree_long_anvil", "bree_twin_furnaces"]),
            "117654": ({"lumber"}, ["bree_fletcher_shaft_rack"]),
        }
        for rid, (sups, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "117652":
                    self.assertGreater(abs(y) - d_rot * 0.5, 2.5, item)

    def test_b7_civic_and_named_houses(self):
        keys = _room_keys({"117645", "117649", "117705"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "117645": ({"wall_painting"}, ["bree_guard_maps_board"]),
            "117649": (set(), ["bree_ferny_grimy_table"]),
            "117705": (set(), ["bree_white_timber_wall_cross", "bree_white_timber_wall_cross", "bree_white_timber_ceiling"]),
        }
        for rid, (sups, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                if item["anchor"] == "wall":
                    self.assertGreaterEqual(float(item["up"]), 3.5, item)
                    continue
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "117705":
                    self.assertGreater(abs(x), 7.0, item)

    def test_b8_balcony_plants_and_market_sign(self):
        keys = _room_keys({"117695", "117614"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "117695": ({"flowers"}, ["bree_balcony_hanging_pot", "bree_balcony_hanging_pot"]),
            "117614": ({"signpost"}, ["bree_market_fence_sign"]),
        }
        for rid, (sups, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                self.assertNotIn(item["prop"], entry.get("suppress", []), item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "117695":
                    self.assertEqual(item["anchor"], "ceiling")
                    self.assertEqual(float(item["drop"]), 0.0)
                    self.assertLess(x, -6.5)
                    self.assertGreater(abs(y), 2.5)
                if rid == "117614":
                    self.assertEqual(item["anchor"], "floor")
                    self.assertGreater(x, 7.0)

    def test_b9_training_loft_and_guard_base(self):
        from tools.house_lab import rivendell_landmarks

        keys = _room_keys({"117688", "117644"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        piece_bounds = {}
        for name in ("pickpocket-mannequins", "guard-fortification"):
            mesh = part_mesh.read(bree_landmarks.FOLDER / f"{name}.glb")
            verts = mesh[0]["vertices"]
            piece_bounds[f"bree_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))

        expected = {
            "117688": (set(), ["bree_pickpocket_mannequins", "bree_pickpocket_mannequins"], []),
            "117644": ({"crate"}, ["bree_guard_fortification"], ["west"]),
        }
        for rid, (sups, pieces, exits) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            boxes = []
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                if rid == "117644":
                    verts = part_mesh.read(bree_landmarks.FOLDER / "guard-fortification.glb")[0]["vertices"]
                    yaw = math.radians(180.0 - float(item["facing"]))
                    c, s = math.cos(yaw), math.sin(yaw)
                    wz = -s * verts[:, 0] + c * verts[:, 2]
                    plates_z = float(wz[verts[:, 1] > 1.2].mean())
                    sacks_z = float(wz[verts[:, 1] <= 1.0].mean())
                    self.assertGreater(plates_z, sacks_z, "iron plates must lie south (wall side) of dirt sacks")
                item_boxes = rivendell_landmarks.exact_item_world_aabbs(item, [1.0, 1.0], piece_bounds, rules, catalogue)
                for _n, bmin, bmax in item_boxes:
                    self.assertGreaterEqual(float(bmin[0]), -7.9, item)
                    self.assertLessEqual(float(bmax[0]), 7.9, item)
                    self.assertGreaterEqual(float(bmin[2]), -7.9, item)
                    self.assertLessEqual(float(bmax[2]), 7.9, item)
                boxes.extend(item_boxes)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), rid)
            for ex in exits:
                for step in (1.5, 3.5, 5.5, 7.0):
                    pt = (-step, 0.0, 0.0) if ex == "west" else (step, 0.0, 0.0)
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), (rid, ex, pt))


if __name__ == "__main__":
    unittest.main()
