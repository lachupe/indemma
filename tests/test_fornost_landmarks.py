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
from tools.house_lab import fornost_landmarks, part_mesh

ROOT = Path(__file__).resolve().parents[1]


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


class FornostLandmarksTest(unittest.TestCase):
    def test_all_fornost_landmark_glbs_are_closed_outward_grounded_and_catalogued(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        self.assertIn("assets/house_parts/fornost_landmarks", {e.get("imported") for e in prov.get("packs", [])})

        crest_shapes = set()
        with tempfile.TemporaryDirectory() as folder:
            fornost_landmarks.write_all(Path(folder))
            for name in fornost_landmarks.PARTS:
                self.assertFalse(name.startswith("gate"), name)
                path = fornost_landmarks.FOLDER / f"{name}.glb"
                self.assertTrue(path.is_file(), path)
                raw = path.read_bytes()
                self.assertEqual(raw, (Path(folder) / f"{name}.glb").read_bytes(), name)
                mesh = part_mesh.read(path)
                self.assertEqual(part_mesh.turned_away(mesh), 0, name)
                self.assertEqual(part_mesh.open_edges(mesh), 0, name)
                vols = _component_signed_volumes(mesh)
                self.assertGreater(len(vols), 0, name)
                self.assertTrue(all(v > 0.0 for v in vols), (name, vols))
                low, high = part_mesh.bounds(mesh)
                self.assertAlmostEqual(low[1], 0.0, places=3, msg=name)
                piece_id = "fornost_" + name.replace("-", "_")
                row = catalogue[piece_id]
                np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.005, err_msg=name)
                res_key = f"res://assets/house_parts/fornost_landmarks/{name}.glb"
                self.assertIn(res_key, stand_ins, res_key)
                si = stand_ins[res_key]
                self.assertEqual(si[0], row["stand_in"], name)
                np.testing.assert_allclose(si[1], low, atol=0.001, err_msg=name)
                np.testing.assert_allclose(si[2], high - low, atol=0.001, err_msg=name)
                self.assertEqual(si[3], hashlib.sha256(raw).hexdigest()[:16], name)
                if name.startswith("arnor-crest-") or name in ("ulmo-floor-mosaic", "murder-grate"):
                    ys = sorted({round(float(y), 4) for y in mesh[0]["vertices"][:, 1] if y > 0.001})
                    self.assertGreaterEqual(ys[0], 0.022, (name, ys))
                if name.startswith("arnor-crest-"):
                    verts = np.round(mesh[0]["vertices"], 3)
                    crest_shapes.add(tuple(sorted({(float(v[0]), float(v[1]), float(v[2])) for v in verts})))
        self.assertEqual(len(crest_shapes), 7)

    def test_f1_to_f5_readings_transforms_clearances_and_parapets(self):
        rids = {"3895", "3917", "3916", "3894", "3914", "17857", "17856", "17860", "17859",
                "104201", "104206", "104207", "104228", "108501", "108502", "108503", "102579", "102588"}
        keys = _room_keys(rids)
        self.assertEqual(set(keys), rids)
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        lh = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]

        def check_hand(rid: str):
            entry = readings[keys[rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", rid)
            cells = lh.get(keys[rid], {}).get("size", {}).get("cells", [1.0, 1.0])
            half_x, half_y = cells[0] * CELL_UNITS * 0.5, cells[1] * CELL_UNITS * 0.5
            out = []
            for item in entry.get("hand", []):
                self.assertEqual(overlay_check.exact_hand_error(item), "", (rid, item))
                kind_pieces = rules[item["prop"]]["pieces"]
                self.assertEqual(len(kind_pieces), 1, (rid, item))
                first = kind_pieces[0]
                dx, dz = float(first.get("dx", 0.0)), float(first.get("dz", 0.0))
                self.assertEqual((dx, dz), (0.0, 0.0), (rid, item))
                yaw = math.radians(float(item.get("facing", 0.0)))
                x = item["at"][0] * cells[0] + dx * math.cos(yaw) + dz * math.sin(yaw)
                y = item["at"][1] * cells[1] - dx * math.sin(yaw) + dz * math.cos(yaw)
                made = catalogue[item["pieces"][0]]
                if item["prop"] != "column":
                    self.assertAlmostEqual(item["height"], made["height"], places=3, msg=(rid, item))
                scale = item["height"] / made["height"]
                row = {name: made[name] * scale for name in ("width", "depth", "height")}
                w_rot = abs(row["width"] * math.cos(yaw)) + abs(row["depth"] * math.sin(yaw))
                d_rot = abs(row["width"] * math.sin(yaw)) + abs(row["depth"] * math.cos(yaw))
                self.assertLessEqual(abs(x) + w_rot * 0.5, half_x + 0.05, (rid, item))
                self.assertLessEqual(abs(y) + d_rot * 0.5, half_y + 0.05, (rid, item))
                out.append((item, x, y, row))
            return out

        items_3895 = check_hand("3895")
        self.assertEqual(len(items_3895), 5)
        street, library = lh[keys["3895"]], lh[keys["3917"]]
        door_x = (library["local"]["at"][0] - street["local"]["at"][0]) * CELL_UNITS
        half_width = street["size"]["cells"][0] * CELL_UNITS / 2
        half_depth = street["size"]["cells"][1] * CELL_UNITS / 2
        for item, x, y, row in items_3895:
            if item["prop"] == "column":
                gap = abs(half_depth * x + door_x * y) - (half_depth * row["width"] + abs(door_x) * row["depth"]) / 2
                self.assertGreaterEqual(gap / math.hypot(half_depth, door_x), 1.0, item)
                inner = abs(x - door_x) - row["width"] * 0.5
                self.assertGreater(inner, 2.1, item)
                self.assertGreaterEqual(half_width - abs(x) - row["width"] * 0.5, 0.42, item)
            else:
                self.assertAlmostEqual(x, door_x, places=3)
                self.assertEqual(item["facing"], 180.0)
                self.assertLess(row["height"], 0.25)

        self.assertEqual(len(check_hand("3894")), 1)
        self.assertIn("statue", readings[keys["3894"]].get("suppress", []))

        items_3914 = check_hand("3914")
        self.assertEqual(len(items_3914), 1)
        self.assertLess(items_3914[0][3]["height"], 0.25)

        items_17857 = check_hand("17857")
        self.assertEqual(len(items_17857), 2)
        items_17859 = check_hand("17859")
        self.assertEqual(len(items_17859), 1)
        self.assertEqual(items_17859[0][0]["anchor"], "ceiling")
        self.assertEqual(items_17859[0][0]["drop"], 0.0)

        for tower_rid in ("17856", "17860"):
            entry = readings[keys[tower_rid]]
            self.assertEqual(overlay_check.patch_error(entry), "", tower_rid)
            self.assertEqual(set(entry.get("side_kinds", {})), {"west", "north", "east", "south"})

        for lane_rid in ("104201", "104206", "104207", "104228", "108501", "108502", "108503"):
            items = check_hand(lane_rid)
            self.assertEqual(len(items), 1, lane_rid)
            self.assertLess(items[0][3]["height"], 0.25, lane_rid)

        items_102579 = check_hand("102579")
        self.assertEqual(len(items_102579), 2)
        for _, x, y, row in items_102579:
            self.assertGreaterEqual(abs(x) - row["width"] * 0.5, 1.95)
            self.assertLessEqual(y + row["depth"] * 0.5, -1.0)

        items_102588 = check_hand("102588")
        self.assertEqual(len(items_102588), 1)
        self.assertLess(items_102588[0][1], -2.0)


if __name__ == "__main__":
    unittest.main()
