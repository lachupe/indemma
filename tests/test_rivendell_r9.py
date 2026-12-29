from __future__ import annotations

import json
import math
import re
import struct
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path

import numpy as np

from bake.layout_py import overlay_check
from tools.house_lab import part_mesh, rivendell_r9

ROOT = Path(__file__).resolve().parents[1]


def _room_keys(wanted: set[str]) -> dict[str, str]:
    found: dict[str, str] = {}
    for path in sorted((ROOT / "data/map/rooms").glob("*.txt")):
        text = path.read_text(encoding="utf-8")
        for rid in list(wanted - found.keys()):
            m = re.search(rf"^room (mume:\d+)\nid {rid}$", text, re.MULTILINE)
            if m:
                found[rid] = m.group(1)
        if len(found) == len(wanted):
            break
    return found


def _read_single_mesh(path: Path) -> list[dict]:
    raw = path.read_bytes()
    jlen = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + jlen])
    blob = raw[28 + jlen:]
    prim = doc["meshes"][0]["primitives"][0]

    def triples(acc_i: int, dt: str) -> np.ndarray:
        view = doc["bufferViews"][doc["accessors"][acc_i]["bufferView"]]
        return np.frombuffer(blob, dt, count=view["byteLength"] // 4, offset=view["byteOffset"]).reshape(-1, 3)

    return [{"vertices": triples(prim["attributes"]["POSITION"], "<f4"),
             "normals": triples(prim["attributes"]["NORMAL"], "<f4"),
             "triangles": triples(prim["indices"], "<u4")}]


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


def _hull_signed_volume(row: dict) -> float:
    pts = np.asarray(row["points"], dtype=float)
    vol = 0.0
    for face in row["faces"]:
        a = pts[face[0]]
        for i in range(1, len(face) - 1):
            b, c = pts[face[i]], pts[face[i + 1]]
            vol += float(np.dot(a, np.cross(b, c))) / 6.0
    return vol


def _point_in_poly_xz(x: float, z: float, poly: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]
        x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z) and x < (x2 - x1) * (z - z1) / (z2 - z1) + x1:
            inside = not inside
    return inside


def _hull_top_poly_xz(row: dict) -> list[tuple[float, float]]:
    pts = np.asarray(row["points"], dtype=float) + np.asarray(row["origin"], dtype=float)
    n = len(pts) // 2
    return [(float(pts[i, 0]), float(pts[i, 2])) for i in range(n)]


class RivendellR9Test(unittest.TestCase):
    def test_reflected_brace_and_shutters_face_outward(self):
        for name, count in (("rivendell_look/strut", 7), ("homestead/home-window", 22)):
            with self.subTest(name=name):
                mesh = part_mesh.read(ROOT / "assets/house_parts" / (name + ".glb"))
                volumes = [v for surface in mesh for v in _component_signed_volumes([surface])]
                self.assertEqual(len(volumes), count)
                self.assertGreater(min(volumes), 0)

    def test_cliff_has_a_closed_stone_mass_over_the_entire_ledge(self):
        plan = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text())["roofs"]["111187"]
        self.assertFalse(plan.get("clear_ceiling"))
        rock, = plan["placements"]
        self.assertEqual((rock["role"], rock["material"], rock["shape"]), ("cutaway", "rock", "hull"))
        self.assertGreater(_hull_signed_volume(rock), 0.0)
        edges = [(a, b) for f in rock["faces"] for a, b in zip(f, f[1:] + f[:1], strict=True)]
        self.assertEqual(len(edges), len(set(edges)))
        self.assertEqual(set(edges), {(b, a) for a, b in edges})
        points = np.asarray(rock["points"]) + rock["origin"]
        self.assertAlmostEqual(points[:, 1].min(), plan["wall_top"])
        x, z = (8.0 * span for span in plan["size"])
        for dx in (-x, x):
            for dz in (-z, z):
                self.assertTrue(np.any(np.all(np.isclose(points, (dx, plan["wall_top"], dz)), axis=1)))

    def test_dome_glass_faces_point_away_from_the_interior(self):
        panes = [row for row in rivendell_r9.observatory_roof()["placements"] if row["material"] == "clear_glass"]
        self.assertTrue(panes)
        for pane in panes:
            points = np.asarray(pane["points"])
            centre = points.mean(axis=0)
            for face in pane["faces"]:
                a, b, c = points[face[:3]]
                self.assertGreater(np.dot(np.cross(b - a, c - a), a - centre), 0.0, pane["key"])

    def test_8058_observatory_glass_dome_and_clear_ceiling(self):
        roofs = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]
        self.assertTrue(roofs["1704"]["clear_ceiling"])
        self.assertIn("glass_pane", {p["part"] for p in roofs["1704"]["placements"]})
        mats = set(json.loads((ROOT / "data/house_kit/materials.json").read_text(encoding="utf-8"))["materials"])
        plan = roofs["8058"]
        self.assertEqual(plan, rivendell_r9.observatory_roof())
        self.assertEqual(plan["frame"], "space:rivendell-2")
        self.assertEqual(plan["size"], [2.0, 2.0])
        self.assertTrue(plan["clear_ceiling"])
        self.assertAlmostEqual(plan["wall_top"], 4.15)

        glass_rows = [p for p in plan["placements"] if p["material"] == "clear_glass"]
        frame_rows = [p for p in plan["placements"] if p["part"] == "glass_frame"]
        self.assertEqual(len(frame_rows), 72)
        self.assertEqual([p["key"] for p in frame_rows if "detail" in p], [])
        self.assertGreaterEqual(len(glass_rows), 48)
        for p in plan["placements"]:
            self.assertIn(p["material"], mats, p["key"])
            self.assertGreaterEqual(p["origin"][1], 4.15, p["key"])
            if p["shape"] == "hull":
                self.assertGreater(_hull_signed_volume(p), 0.0, p["key"])

        infill_polys = [_hull_top_poly_xz(p) for p in plan["placements"] if p["key"].startswith("infill/")]
        self.assertEqual(len(infill_polys), 12)
        drum_polys = []
        for p in plan["placements"]:
            if p["key"].startswith("drum/"):
                pts = np.asarray(p["points"], dtype=float) + np.asarray(p["origin"], dtype=float)
                drum_polys.append([(float(pts[0, 0]), float(pts[0, 2])), (float(pts[1, 0]), float(pts[1, 2])),
                                   (float(pts[5, 0]), float(pts[5, 2])), (float(pts[4, 0]), float(pts[4, 2]))])
        solid_polys = infill_polys + drum_polys
        step = 0.5
        for ix in range(-31, 32):
            for iz in range(-31, 32):
                x, z = ix * step, iz * step
                if math.hypot(x, z) < 14.35:
                    continue
                covered = any(_point_in_poly_xz(x, z, poly) for poly in solid_polys)
                self.assertTrue(covered, f"8058 square-to-drum gap at ({x}, {z})")

    def test_8015_modest_temple_open_starlight_oculus(self):
        roofs = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]
        self.assertTrue(roofs["1704"]["clear_ceiling"])
        self.assertIn("glass_pane", {p["part"] for p in roofs["1704"]["placements"]})
        mats = set(json.loads((ROOT / "data/house_kit/materials.json").read_text(encoding="utf-8"))["materials"])
        plan = roofs["8015"]
        self.assertEqual(plan, rivendell_r9.temple_oculus_roof())
        self.assertEqual(plan["frame"], "space:rivendell-2")
        self.assertEqual(plan["size"], [1.0, 1.0])
        self.assertTrue(plan["clear_ceiling"])
        self.assertAlmostEqual(plan["wall_top"], 4.15)

        self.assertFalse(any(p["material"] == "clear_glass" for p in plan["placements"]))
        for p in plan["placements"]:
            self.assertIn(p["material"], mats, p["key"])
            if p["shape"] == "hull":
                self.assertGreater(_hull_signed_volume(p), 0.0, p["key"])
                pts = np.asarray(p["points"], dtype=float) + np.asarray(p["origin"], dtype=float)
                self.assertFalse(np.any((np.abs(pts[:, 0]) < 3.3) & (np.abs(pts[:, 2]) < 3.3)), p["key"])
                self.assertLessEqual(float(np.max(pts[:, 2])), 8.0 + 1e-4, p["key"])
            else:
                ox, _, oz = p["origin"]
                sx, _, sz = p["size"]
                self.assertLessEqual(oz + sz * 0.5, 8.0 + 1e-4, p["key"])
                overlaps_oculus = (ox - sx * 0.5 < 3.3 and ox + sx * 0.5 > -3.3 and
                                   oz - sz * 0.5 < 3.3 and oz + sz * 0.5 > -3.3)
                self.assertFalse(overlaps_oculus, p["key"])

    def test_114373_courtyard_colonnade_glb_provenance_and_clearance(self):
        catalogue = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        rules = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        with tempfile.TemporaryDirectory() as folder:
            rivendell_r9.write_all(Path(folder), roofs_path=None)
            self.assertEqual(rivendell_r9.PILLAR_MODEL.read_bytes(), (Path(folder) / rivendell_r9.PILLAR_MODEL.name).read_bytes())

        mesh = _read_single_mesh(rivendell_r9.PILLAR_MODEL)
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        vols = _component_signed_volumes(mesh)
        self.assertGreater(len(vols), 0)
        self.assertTrue(all(v > 0.0 for v in vols), vols)
        low, high = part_mesh.bounds(mesh)
        self.assertAlmostEqual(low[1], 0.0, places=3)
        row = catalogue["rivendell_colonnade_pillar"]
        np.testing.assert_allclose(high - low, [row["width"], row["height"], row["depth"]], atol=0.001)

        prov = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))
        imported_paths = {entry.get("imported") for entry in prov.get("packs", [])}
        self.assertIn("assets/house_parts/rivendell_landmarks/colonnade-pillar.glb", imported_paths)

        keys = _room_keys({"114373"})
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        hand = readings[keys["114373"]].get("hand", [])
        self.assertEqual(len(hand), 6)
        ys_by_side: dict[float, list[float]] = {}
        for item in hand:
            self.assertEqual(overlay_check.exact_hand_error(item), "", item)
            first = rules[item["prop"]]["pieces"][0]
            self.assertEqual(len(rules[item["prop"]]["pieces"]), 1, item)
            dx, dz = float(first.get("dx", 0.0)), float(first.get("dz", 0.0))
            yaw = math.radians(float(item.get("facing", 0.0)))
            x = item["at"][0] + dx * math.cos(yaw) + dz * math.sin(yaw)
            y = item["at"][1] - dx * math.sin(yaw) + dz * math.cos(yaw)
            self.assertLessEqual(abs(x) + row["width"] / 2, 4.0, item)
            self.assertGreaterEqual(abs(x) - row["width"] / 2, 3.0, item)
            self.assertAlmostEqual(item["height"], row["height"])
            ys_by_side.setdefault(round(x, 2), []).append(y)
        self.assertEqual(len(ys_by_side), 2)
        for ys in ys_by_side.values():
            ys.sort()
            for a, b in pairwise(ys):
                self.assertGreater(b - a - row["depth"], 5.0)

    def test_single_cell_subcell_roofs_not_double_shifted_and_multi_cell_centred(self):
        src = (ROOT / "src/runtime/houses/house_kit_roofs.gd").read_text(encoding="utf-8")
        self.assertIn("roof.cells.size() > 1 and roof.covered_cells.size() == roof.cells.size()", src)
        self.assertIn("boxed.get_center() - Vector2(float(anchor.x), float(anchor.y))", src)
        roofs = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))["roofs"]

        def world_centre(cells, drawn_pos, drawn_size, tall=1.0):
            bx0 = min(c[0] - 0.5 for c in cells)
            by0 = min(c[1] - 0.5 for c in cells)
            bx1 = max(c[0] + 0.5 for c in cells)
            by1 = max(c[1] + 0.5 for c in cells)
            bw, bh = bx1 - bx0, by1 - by0
            ax, ay = cells[0]
            sx, sy = drawn_size[0] / bw, drawn_size[1] / bh
            moved_x = drawn_pos[0] + (ax - bx0) * sx - ax
            moved_y = drawn_pos[1] + (ay - by0) * sy - ay
            lid_x = (ax + moved_x) * 16.0
            lid_z = -(ay + moved_y) * 16.0
            if len(cells) > 1:
                dx = (bx0 + bw * 0.5) - ax
                dy = (by0 + bh * 0.5) - ay
                shift_x = dx * sx / tall * 16.0
                shift_z = -dy * sy / tall * 16.0
                meas_x, meas_z = tall * bw / drawn_size[0], tall * bh / drawn_size[1]
            else:
                shift_x, shift_z = 0.0, 0.0
                meas_x, meas_z = tall / drawn_size[0], tall / drawn_size[1]
            return lid_x + shift_x * meas_x * sx, lid_z + shift_z * meas_z * sy

        for rid in ("1621", "1633", "1638", "1692", "1693", "1701", "1702", "1776", "1777", "18862", "104483", "111187"):
            self.assertIn(rid, roofs, rid)
            sx, sy = roofs[rid]["size"]
            wx, wz = world_centre([(10, -5)], (10.0 - sx * 0.5 + 0.25, -5.0 - sy * 0.5 - 0.25), (sx, sy))
            self.assertAlmostEqual(wx, (10.0 + 0.25) * 16.0, places=5, msg=rid)
            self.assertAlmostEqual(wz, -(-5.0 - 0.25) * 16.0, places=5, msg=rid)

        cells_8058 = [(390, -28), (391, -28), (390, -27), (391, -27)]
        wx, wz = world_centre(cells_8058, (389.5, -28.5), (2.0, 2.0))
        self.assertAlmostEqual(wx, 390.5 * 16.0, places=5)
        self.assertAlmostEqual(wz, 27.5 * 16.0, places=5)

        wx2, wz2 = world_centre([(0, 0), (1, 0)], (-0.25, -0.5), (1.5, 1.0))
        self.assertAlmostEqual(wx2, 0.5 * 16.0, places=5)
        self.assertAlmostEqual(wz2, 0.0, places=5)


if __name__ == "__main__":
    unittest.main()
