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
from tools.house_lab import fornost_round2, part_mesh, textured_props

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


class FornostRound2Test(unittest.TestCase):
    def test_all_fornost_round2_glbs_closed_uv_grounded_and_stand_ins(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        self.assertIn("assets/house_parts/fornost_round2", {e.get("imported") for e in prov.get("packs", [])})

        with tempfile.TemporaryDirectory() as folder:
            fornost_round2.write_all(Path(folder))
            for name in fornost_round2.PARTS:
                self.assertFalse(name.startswith("gate"), name)
                path = fornost_round2.FOLDER / f"{name}.glb"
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
                piece_id = "fornost_" + name.replace("-", "_")
                row = catalogue[piece_id]
                self.assertIn(row["stand_in"], VALID_STAND_IN_SHAPES, name)
                np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.005, err_msg=name)
                res_key = f"res://assets/house_parts/fornost_round2/{name}.glb"
                self.assertIn(res_key, stand_ins, res_key)
                si = stand_ins[res_key]
                self.assertEqual(si[0], row["stand_in"], name)
                np.testing.assert_allclose(si[1], low, atol=0.001, err_msg=name)
                np.testing.assert_allclose(si[2], high - low, atol=0.001, err_msg=name)
                self.assertEqual(si[3], hashlib.sha256(raw).hexdigest()[:16], name)

    def test_passage_masonry_frames_the_grille_and_the_plaque_faces_inward(self):
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        for entry in readings.values():
            hand = entry.get("hand", [])
            flanks = [row for row in hand if row.get("pieces") == ["fornost_passage_flank"]]
            if not flanks:
                continue
            self.assertEqual(len(flanks), 2)
            grille = next(row for row in hand if row.get("pieces") == ["fornost_overhead_machicolations"])
            width = catalogue[grille["pieces"][0]]["width"]
            middle = grille["at"][0]
            for row in flanks:
                x = row["at"][0] - middle
                inward = -math.cos(math.radians(row["facing"]))
                self.assertLess(x * inward, 0)
                self.assertGreater(abs(x) - catalogue[row["pieces"][0]]["width"] / 2, width / 2)
            plaque = next(row for row in hand if row.get("pieces") == ["fornost_wall_bronze_plaque"])
            self.assertGreater((plaque["at"][0] - middle) * math.cos(math.radians(plaque["facing"])), 0)

    def test_f6_street_and_square_icons(self):
        keys = _room_keys({"3874", "3877", "119803", "3930"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "3874": (set(), ["fornost_jesters_stage", "fornost_jesters_canopy"]),
            "3877": (set(), ["fornost_old_gateway_pier", "fornost_old_gateway_pier", "fornost_old_gateway_lintel"]),
            "119803": ({"sign_trade"}, ["fornost_crown_inn_sign"]),
            "3930": (set(), ["fornost_fighting_pit"]),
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
                    self.assertGreaterEqual(float(item["up"]), 3.0, item)
                    if rid == "3877":
                        self.assertEqual(item["side"], "west")
                        yaw = math.radians(90.0 - item["facing"])
                        reach = (abs(row["depth"] * math.cos(yaw)) + abs(row["width"] * math.sin(yaw))) / 2
                        for pier in hand[:2]:
                            self.assertAlmostEqual(pier["at"][0], item["off"] - CELL_UNITS / 2)
                            self.assertLess(abs(pier["at"][1]), reach)
                            self.assertLessEqual(item["up"], pier["height"])
                    continue
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                self.assertLessEqual(abs(x) + w_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "3877":
                    self.assertGreater(abs(y) - d_rot * 0.5, 2.5, item)
                if rid == "3930":
                    self.assertGreater(-x - w_rot * 0.5, 1.0, item)
                    self.assertGreater(y - d_rot * 0.5, 1.0, item)

    def test_f7_civic_interiors_and_pool(self):
        keys = _room_keys({"3892", "3884", "3883", "3915", "3855"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        expected = {
            "3892": ({"statue"}, ["fornost_valar_temple_statue"] * 4),
            "3884": (set(), ["fornost_council_table"]),
            "3883": (set(), ["fornost_post_counter"]),
            "3915": (set(), ["fornost_thermal_pool_rim"]),
            "3855": (set(), ["fornost_passage_flank", "fornost_passage_flank", "fornost_wall_bronze_plaque", "fornost_overhead_machicolations"]),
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
                if item["anchor"] == "ceiling":
                    self.assertEqual(float(item["drop"]), 0.0, item)
                    self.assertEqual(item["at"], [0.0, 0.0], item)
                    continue
                if item["anchor"] == "wall":
                    self.assertGreaterEqual(float(item["up"]), 3.5, item)
                    continue
                yaw = math.radians(float(item.get("facing", 0.0)))
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                x, y = item["at"]
                half_x = 4.0 if rid == "3884" else CELL_UNITS * 0.5
                self.assertLessEqual(abs(x) + w_rot * 0.5, half_x - 0.1, item)
                self.assertLessEqual(abs(y) + d_rot * 0.5, CELL_UNITS * 0.5 - 0.1, item)
                if rid == "3892":
                    self.assertGreater(math.hypot(x, y), 4.0, item)
                if rid == "3915":
                    self.assertLess(item["height"], 0.25, item)

    def test_f8_bare_civic_and_library_spaces(self):
        from tools.house_lab import rivendell_landmarks

        keys = _room_keys({"116181", "3916", "95679", "17890"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        piece_bounds = {}
        folders = dict.fromkeys(("briefing-lectern", "writing-desk", "alchemist-bench"), fornost_round2.FOLDER)
        folders["library-bookcase"] = textured_props.OUT_DIR
        for name, folder in folders.items():
            mesh = part_mesh.read(folder / f"{name}.glb")
            verts = mesh[0]["vertices"]
            piece_bounds[f"fornost_{name.replace('-', '_')}"] = (verts.min(axis=0), verts.max(axis=0))

        expected = {
            "116181": (set(), ["fornost_briefing_lectern", "fornost_briefing_lectern"], [1.0, 0.5], ("north", "east", "south", "west")),
            "3916": ({"workbench"}, ["fornost_writing_desk", "fornost_writing_desk"], [0.5, 0.5], ("east", "south")),
            "95679": ({"workbench"}, ["fornost_alchemist_bench"], [0.5, 0.5], ("north",)),
            "17890": ({"shelf"}, ["fornost_library_bookcase"] * 4, [0.5, 1.0], ("west",)),
        }
        for rid, (sups, pieces, dims, exits) in expected.items():
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            for s in sups:
                self.assertIn(s, entry.get("suppress", []), rid)
            hand = entry.get("hand", [])
            self.assertEqual([item["pieces"][0] for item in hand], pieces, rid)
            boxes = []
            half_x, half_y = 8.0 * dims[0], 8.0 * dims[1]
            for item in hand:
                self.assertEqual(overlay_check.exact_hand_error(item), "", item)
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, item)
                first = kind_pieces[0]
                self.assertEqual((float(first.get("dx", 0.0)), float(first.get("dz", 0.0))), (0.0, 0.0), item)
                row = catalogue[item["pieces"][0]]
                self.assertAlmostEqual(item["height"], row["height"], places=3)
                item_boxes = rivendell_landmarks.exact_item_world_aabbs(item, dims, piece_bounds, rules, catalogue)
                for _n, bmin, bmax in item_boxes:
                    self.assertGreaterEqual(float(bmin[0]), -half_x + 0.05, (rid, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[0]), half_x - 0.05, (rid, item, bmin, bmax))
                    self.assertGreaterEqual(float(bmin[2]), -half_y + 0.05, (rid, item, bmin, bmax))
                    self.assertLessEqual(float(bmax[2]), half_y - 0.05, (rid, item, bmin, bmax))
                boxes.extend(item_boxes)
                piece = item["pieces"][0]
                if piece in ("fornost_library_bookcase", "fornost_writing_desk", "fornost_alchemist_bench"):
                    glb_name = piece.removeprefix("fornost_").replace("_", "-") + ".glb"
                    folder = textured_props.OUT_DIR if piece == "fornost_library_bookcase" else fornost_round2.FOLDER
                    mesh = part_mesh.read(folder / glb_name)[0]
                    v, t = mesh["vertices"], mesh["triangles"]
                    tri = v[t]
                    cross = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
                    nrm = cross / np.maximum(np.linalg.norm(cross, axis=1), 1e-12)[:, None]
                    back_z = float(v[:, 2].max())
                    back_mask = (nrm[:, 2] > 0.95) & (np.abs(tri[:, :, 2].mean(axis=1) - back_z) < 0.06)
                    if back_mask.any():
                        yaw = math.radians(180.0 - float(item["facing"]))
                        c, s = math.cos(yaw), math.sin(yaw)
                        bx, bz = s * back_z, c * back_z
                        ax, ay = item["at"]
                        if piece == "fornost_library_bookcase":
                            if ax > 5.0:
                                self.assertGreater(bx, 0.1, item)
                            elif ay > 5.0:
                                self.assertLess(bz, -0.1, item)
                            elif ay < -5.0:
                                self.assertGreater(bz, 0.1, item)
                        elif piece == "fornost_writing_desk":
                            self.assertLess(bz, -0.1, item)
                        elif piece == "fornost_alchemist_bench":
                            self.assertGreater(bz, 0.1, item)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)), (rid, boxes))
            for ex in exits:
                limit = half_x if ex in ("east", "west") else half_y
                for frac in (0.15, 0.35, 0.55, 0.75, 0.90):
                    d = limit * frac
                    pt = {"east": (d, 0.0, 0.0), "west": (-d, 0.0, 0.0), "north": (0.0, 0.0, -d), "south": (0.0, 0.0, d)}[ex]
                    self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), (rid, ex, pt))


if __name__ == "__main__":
    unittest.main()
