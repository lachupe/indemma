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
from tests import havens_models
from tools.house_lab import havens_landmarks, part_mesh

ROOT = Path(__file__).resolve().parents[1]
VALID_STAND_IN_SHAPES = {
    "broadleaf", "conifer", "bush", "tuft", "rock", "log", "mound", "wall", "fence",
    "door_leaf", "arch", "house", "tower", "tent", "ship", "deck", "post", "panel", "item", "block",
}
H1_PARTS = {"observatory-planter-tree", "observatory-telescope", "observatory-lab-drape"}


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


class HarlondLandmarksTest(unittest.TestCase):
    def test_all_havens_landmark_glbs_closed_uv_grounded_and_stand_ins(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        self.assertIn("assets/house_parts/havens_landmarks", {e.get("imported") for e in prov.get("packs", [])})

        with tempfile.TemporaryDirectory() as folder_a, tempfile.TemporaryDirectory() as folder_b:
            havens_landmarks.write_all(Path(folder_a))
            havens_landmarks.write_all(Path(folder_b))
            for name in havens_landmarks.PARTS:
                self.assertFalse(name.startswith("gate"), name)
                path = havens_landmarks.FOLDER / f"{name}.glb"
                self.assertTrue(path.is_file(), path)
                raw = path.read_bytes()
                rebuilt_a = (Path(folder_a) / f"{name}.glb").read_bytes()
                rebuilt_b = (Path(folder_b) / f"{name}.glb").read_bytes()
                self.assertEqual(rebuilt_a, rebuilt_b, name)
                havens_models.assert_glb_matches(self, raw, rebuilt_a, f"havens_landmarks/{name}.glb")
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
                piece_id = "havens_" + name.replace("-", "_")
                row = catalogue[piece_id]
                extent = np.ptp(havens_models.vertices(row), axis=0) if row["kit"] == "havens-details" else high - low
                np.testing.assert_allclose(extent, [row["width"], row["height"], row["depth"]], atol=0.005, err_msg=name)
                res_key = f"res://assets/house_parts/havens_landmarks/{name}.glb"
                self.assertIn(res_key, stand_ins, res_key)
                si = stand_ins[res_key]
                self.assertEqual(si[0], row["stand_in"], name)
                if name not in H1_PARTS:
                    self.assertIn(row["stand_in"], VALID_STAND_IN_SHAPES, name)
                np.testing.assert_allclose(si[1], low, atol=0.001, err_msg=name)
                np.testing.assert_allclose(si[2], high - low, atol=0.001, err_msg=name)
                self.assertEqual(si[3], hashlib.sha256(raw).hexdigest()[:16], name)

    def test_havens_furnishings_fit_their_rooms_and_face_inward(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        expected = {name for name, row in catalogue.items() if row.get("kit") == "havens-furnishings"}
        placed = set()
        for key, room in readings.items():
            for item in room.get("hand", []):
                if not isinstance(item, dict) or not item.get("pieces"):
                    continue
                name = item["pieces"][0]
                if name not in expected:
                    continue
                placed.add(name)
                with self.subTest(room=key, piece=name):
                    piece = catalogue[name]
                    self.assertEqual(overlay_check.exact_hand_error(item), "")
                    (rule,) = rules[item["prop"]]["pieces"]
                    self.assertEqual((rule.get("dx", 0), rule.get("dz", 0)), (0, 0))
                    yaw = math.radians(180 - item["facing"]) + rule.get("yaw", 0)
                    scale = item["height"] / piece["height"]
                    c, s = abs(math.cos(yaw)), abs(math.sin(yaw))
                    width = scale * (piece["width"] * c + piece["depth"] * s)
                    depth = scale * (piece["depth"] * c + piece["width"] * s)
                    if item["anchor"] == "wall":
                        along = (item["along"] - 0.5) * CELL_UNITS
                        self.assertLessEqual(abs(along) + width / 2, CELL_UNITS / 2)
                        self.assertGreaterEqual(item["off"], depth / 2)
                        self.assertEqual(item["facing"], 0)
                    else:
                        x, y = item["at"]
                        if name in {"havens_pipe_gallery", "havens_velvet_settle"}:
                            y /= 2
                        self.assertLessEqual(abs(x) + width / 2, 3.5 if name == "havens_redwood_rest" else CELL_UNITS / 2)
                        self.assertLessEqual(abs(y) + depth / 2, 4 if name in {"havens_pipe_gallery", "havens_velvet_settle"} else CELL_UNITS / 2)
                        if name == "havens_redwood_rest":
                            self.assertGreater(x - width / 2, 1.5)
                        else:
                            self.assertGreater(y * math.cos(yaw) - x * math.sin(yaw), 0)
        self.assertEqual(placed, expected)

    def test_h1_observatory_1704_and_wall_1710(self):
        keys = _room_keys({"1704", "1710"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        e1710 = readings[keys["1710"]]
        self.assertEqual(overlay_check.patch_error(e1710), "")
        self.assertIn("barricade", e1710.get("suppress", []))

        e1704 = readings[keys["1704"]]
        self.assertEqual(overlay_check.patch_error(e1704), "")
        hand = e1704.get("hand", [])
        self.assertEqual(len(hand), 3)
        for item in hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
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
            overlaps_stair = not (x + w_rot * 0.5 < 3.94 or x - w_rot * 0.5 > 6.34 or y + d_rot * 0.5 < -0.09 or y - d_rot * 0.5 > 4.36)
            self.assertFalse(overlaps_stair, item)
            overlaps_arrival = abs(x - 1.65) < w_rot * 0.5 + 0.5 and abs(y - (-0.11)) < d_rot * 0.5 + 0.5
            self.assertFalse(overlaps_arrival, item)

    def test_h2_plaza_and_street_icons(self):
        keys = _room_keys({"1669", "108329", "1658", "1665"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "1669": ("well", ["havens_osse_well"]),
            "108329": ("statue", ["havens_old_statue_plaque"]),
            "1658": ("sign_trade", ["havens_swordfish_sign"]),
            "1665": ("clothesline", ["havens_drying_nets", "havens_drying_nets"]),
        }
        for rid, (sup, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            self.assertIn(sup, entry.get("suppress", []), rid)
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
                self.assertIn(row["stand_in"], VALID_STAND_IN_SHAPES, item)
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "108329":
                    self.assertGreater(math.hypot(x - 5.8, y - 6.46), 3.0, item)
                if rid == "1665":
                    self.assertGreater(abs(y) - d_rot * 0.5, 1.8, item)

    def test_h3_shipyard_boat_and_interiors(self):
        keys = _room_keys({"1667", "1725", "1656", "1701", "1689"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "1667": ("boat", ["havens_ship_ribcage"]),
            "1725": (None, ["havens_fishing_boat_masts"]),
            "1656": (None, ["havens_sailmaker_bench", "havens_sailmaker_bench"]),
            "1701": (None, ["havens_swordfish_trophies", "havens_swordfish_trophies"]),
            "1689": (None, [
                "havens_hunters_guild_post",
                "havens_hunters_guild_post",
                "havens_hunters_guild_post",
                "havens_hunters_guild_post",
                "havens_hunters_guild_ceiling",
            ]),
        }
        for rid, (sup, pieces) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            if sup is not None:
                self.assertIn(sup, entry.get("suppress", []), rid)
            if rid == "1725":
                self.assertEqual(entry.get("waterfront", {}).get("kind"), "vessel")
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
                self.assertIn(row["stand_in"], VALID_STAND_IN_SHAPES, item)
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                if item["anchor"] == "wall":
                    if rid == "1701":
                        self.assertEqual(item["side"], "north")
                        self.assertGreaterEqual(item["up"], 0.6)
                        self.assertGreater(item["off"], row["depth"] / 2)
                        self.assertGreater(abs(item["along"] - 0.5) * CELL_UNITS, row["width"] / 2)
                    else:
                        self.assertGreaterEqual(float(item["up"]), 3.5, item)
                    continue
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid in {"1725", "1667", "1701"}:
                    self.assertGreater(y - d_rot * 0.5, 1.0, item)
                if rid == "1701":
                    self.assertGreater(math.cos(yaw), 0.0, item)
                    self.assertLess(y * 0.5 + d_rot * 0.5, CELL_UNITS * 0.25, item)
                if rid == "1689":
                    self.assertGreater(math.hypot(x, y), 4.0, item)


if __name__ == "__main__":
    unittest.main()
