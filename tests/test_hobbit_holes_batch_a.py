import hashlib
import json
import math
import os
import struct
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.layout_py import overlay_check as oc

WALL_FACE = 7.5
HOBBIT_MAX_HEIGHT = 1.45


def _load_glb(path: Path):
    data = path.read_bytes()
    jlen = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + jlen])
    blob = data[28 + jlen:]
    pos_all, norm_all, idx_all = [], [], []
    offset = 0
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            p_acc = doc["accessors"][prim["attributes"]["POSITION"]]
            n_acc = doc["accessors"][prim["attributes"]["NORMAL"]]
            i_acc = doc["accessors"][prim["indices"]]
            pv = doc["bufferViews"][p_acc["bufferView"]]
            nv = doc["bufferViews"][n_acc["bufferView"]]
            iv = doc["bufferViews"][i_acc["bufferView"]]
            pos = np.frombuffer(blob, dtype="<f4", count=p_acc["count"] * 3, offset=pv.get("byteOffset", 0) + p_acc.get("byteOffset", 0)).reshape(-1, 3)
            norm = np.frombuffer(blob, dtype="<f4", count=n_acc["count"] * 3, offset=nv.get("byteOffset", 0) + n_acc.get("byteOffset", 0)).reshape(-1, 3)
            idtype = "<u4" if i_acc["componentType"] == 5125 else "<u2"
            idx = np.frombuffer(blob, dtype=idtype, count=i_acc["count"], offset=iv.get("byteOffset", 0) + i_acc.get("byteOffset", 0)).reshape(-1, 3).astype(np.int64) + offset
            pos_all.append(pos)
            norm_all.append(norm)
            idx_all.append(idx)
            offset += len(pos)
    return np.vstack(pos_all), np.vstack(norm_all), np.vstack(idx_all), hashlib.sha256(data).hexdigest()[:16]


def _back_panel_areas(pos: np.ndarray, idx: np.ndarray, facing_deg: float):
    rad = math.radians(facing_deg)
    c, s = math.cos(rad), math.sin(rad)
    rot = np.array([[c, 0.0, s], [0.0, 1.0, 0.0], [-s, 0.0, c]], dtype=np.float64)
    p = pos.astype(np.float64) @ rot.T
    v0, v1, v2 = p[idx[:, 0]], p[idx[:, 1]], p[idx[:, 2]]
    cr = np.cross(v1 - v0, v2 - v0)
    areas = 0.5 * np.linalg.norm(cr, axis=1)
    good = areas > 1e-9
    n = np.zeros_like(cr)
    n[good] = cr[good] / (2.0 * areas[good, None])
    out = {}
    for name, axis, sign in (("east", 0, 1.0), ("west", 0, -1.0), ("south", 2, 1.0), ("north", 2, -1.0)):
        out[name] = float(areas[good & (n[:, axis] * sign > 0.7)].sum())
    return out


class TestHobbitHolesBatchA(unittest.TestCase):
    def test_hobbit_interior_glbs_are_clean_and_hobbit_scaled(self):
        folder = ROOT / "assets" / "house_parts" / "hobbit_holes"
        glbs = sorted(folder.glob("*.glb"))
        self.assertTrue(glbs)
        stand_ins = json.loads((ROOT / "data" / "render" / "model_stand_ins.json").read_text())["models"]
        for path in glbs:
            pos, norm, idx, digest = _load_glb(path)
            self.assertTrue(np.isfinite(pos).all(), path.name)
            self.assertTrue(np.isfinite(norm).all(), path.name)
            v0, v1, v2 = pos[idx[:, 0]], pos[idx[:, 1]], pos[idx[:, 2]]
            cr = np.cross(v1 - v0, v2 - v0)
            tri_area = 0.5 * np.linalg.norm(cr, axis=1)
            self.assertTrue((tri_area > 1e-9).all(), path.name)
            mn, mx = pos.min(axis=0), pos.max(axis=0)
            self.assertAlmostEqual(float(mn[1]), 0.0, delta=0.01, msg=path.name)
            self.assertLessEqual(float(mx[1]), HOBBIT_MAX_HEIGHT, path.name)
            key = "res://" + str(path.relative_to(ROOT))
            self.assertIn(key, stand_ins, key)
            entry = stand_ins[key]
            self.assertEqual(entry[3], digest, key)
            for i in range(3):
                self.assertAlmostEqual(entry[1][i], float(mn[i]), delta=0.002, msg=key)
                self.assertAlmostEqual(entry[2][i], float(mx[i] - mn[i]), delta=0.002, msg=key)

    def test_hobbit_house_plans_are_valid_and_registered(self):
        plans = sorted((ROOT / "data" / "house_kit" / "hobbit").glob("*.json"))
        self.assertTrue(plans)
        doors = json.loads((ROOT / "data" / "model_doors.json").read_text())["models"]
        for path in plans:
            key = "res://" + str(path.relative_to(ROOT))
            self.assertTrue(oc.valid_house_model(key), key)
            self.assertIn(key, doors, key)

    def test_wall_flush_hobbit_placements_face_into_room_and_pass_overlay_check(self):
        pieces = json.loads((ROOT / "data" / "props" / "imported_pieces.json").read_text())["pieces"]
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text())["rooms"]
        checked = 0
        for rkey, row in readings.items():
            hands = row.get("hand") or []
            hobbit_hands = [h for h in hands if any("hobbit_holes/" in str(pieces.get(p, "")) for p in (h.get("pieces") or ()))]
            if not hobbit_hands:
                continue
            self.assertEqual(oc.patch_error(row), "", rkey)
            for h in hobbit_hands:
                pid = h["pieces"][0]
                rel = pieces[pid][6:]
                pos, _, idx, _ = _load_glb(ROOT / rel)
                ax, ay = float(h["at"][0]), float(h["at"][1])
                facing = float(h.get("facing", 0.0))
                mn, mx = pos.min(axis=0), pos.max(axis=0)
                if abs(ax) > 4.0 or abs(ay) > 4.0:
                    if abs(ay) >= abs(ax):
                        wall_side = "north" if ay > 0 else "south"
                        opp_side = "south" if ay > 0 else "north"
                        edge = abs(ay) + abs(float(mn[2]))
                    else:
                        wall_side = "east" if ax > 0 else "west"
                        opp_side = "west" if ax > 0 else "east"
                        edge = abs(ax) + abs(float(mn[2]))
                    self.assertLessEqual(edge, WALL_FACE + 0.05, (rkey, pid))
                    areas = _back_panel_areas(pos, idx, facing)
                    flipped = _back_panel_areas(pos, idx, (facing + 180.0) % 360.0)
                    self.assertGreater(areas[wall_side], 0.5, (rkey, pid, wall_side))
                    self.assertGreater(flipped[opp_side], 0.5, (rkey, pid, opp_side))
                    checked += 1
        self.assertGreater(checked, 0)


if __name__ == "__main__":
    unittest.main()
