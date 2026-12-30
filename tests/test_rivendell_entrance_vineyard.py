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

from bake.inputs.hillside_spec import Hillside
from bake.layout_py import overlay_check
from bake.ways import hill_lane
from tools.house_lab import part_mesh, rivendell_entrance_vineyard, rivendell_landmarks

ROOT = Path(__file__).resolve().parents[1]
LANDMARKS = ROOT / "assets" / "house_parts" / "rivendell_landmarks"
RAIL_GLB = LANDMARKS / "vineyard-railing.glb"
CELL_UNITS = 16.0

ENT_PARTS = (
    ("rivendell_entrance_archway_pier_west", "entrance-archway-pier-west.glb", "post"),
    ("rivendell_entrance_archway_pier_east", "entrance-archway-pier-east.glb", "post"),
    ("rivendell_entrance_archway_span", "entrance-archway-span.glb", "arch"),
)
ENT_KEYS = [row[0] for row in ENT_PARTS]
ALL_PARTS = (("rivendell_vineyard_railing", "vineyard-railing.glb", "fence"), *ENT_PARTS)


def _room_text(file_rel: str, room_key: str) -> str:
    text = (ROOT / file_rel).read_text(encoding="utf-8")
    for block in text.split("\nroom "):
        first = block.splitlines()[0].strip() if block.splitlines() else ""
        if first == room_key or first == f"room {room_key}":
            lines = [line[1:] for line in block.splitlines() if line.startswith("|")]
            return " ".join(part.strip() for part in lines if part.strip())
    raise AssertionError(f"missing {room_key} in {file_rel}")


def _world_points(pts: np.ndarray, lo_y: float, hi_y: float, item: dict, dims: list[float]) -> np.ndarray:
    room_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1])))
    rendered_scale = (float(item["height"]) / float(hi_y - lo_y)) * room_scale
    yaw = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(yaw), math.sin(yaw)
    tx = float(item["at"][0]) * float(dims[0])
    tn = float(item["at"][1]) * float(dims[1])
    rx = (c * pts[:, 0] + s * pts[:, 2]) * rendered_scale
    rz = (-s * pts[:, 0] + c * pts[:, 2]) * rendered_scale
    return np.column_stack((tx + rx, (pts[:, 1] - lo_y) * rendered_scale, tn - rz))


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _line_height(world_north: float, room_centre_cell_y: float, pts: list[list[float]]) -> float:
    cell_y = room_centre_cell_y + world_north / CELL_UNITS
    if cell_y <= float(pts[0][0]):
        return float(pts[0][1])
    for i in range(len(pts) - 1):
        y0, h0 = float(pts[i][0]), float(pts[i][1])
        y1, h1 = float(pts[i + 1][0]), float(pts[i + 1][1])
        if cell_y <= y1:
            t = (cell_y - y0) / max(y1 - y0, 1e-9)
            return h0 + (h1 - h0) * t
    return float(pts[-1][1])


def _piece_bounds() -> dict[str, tuple[np.ndarray, np.ndarray]]:
    return {key: part_mesh.bounds(part_mesh.read(LANDMARKS / fname)) for key, fname, _shape in ALL_PARTS}


class RivendellEntranceVineyardTest(unittest.TestCase):
    def test_regeneration_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            rivendell_entrance_vineyard.generate(out_dir)
            for _key, fname, _shape in ALL_PARTS:
                made, held = part_mesh.read(out_dir / fname), part_mesh.read(LANDMARKS / fname)
                self.assertEqual(len(made), len(held), fname)
                for one, other in zip(made, held, strict=True):
                    np.testing.assert_array_equal(one["triangles"], other["triangles"], fname)
                    for field in ("vertices", "normals", "coords"):
                        np.testing.assert_allclose(one[field], other[field], atol=1e-6, err_msg=fname)

    def test_meshes_are_closed_single_node_with_zero_floor_clear_and_high_span(self) -> None:
        for _key, fname, _shape in ALL_PARTS:
            path = LANDMARKS / fname
            mesh = part_mesh.read(path)
            doc = _header(path)
            self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
            self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)

        for fname in ("vineyard-railing.glb", "entrance-archway-pier-west.glb", "entrance-archway-pier-east.glb"):
            lo, _hi = part_mesh.bounds(part_mesh.read(LANDMARKS / fname))
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

        s_lo, s_hi = part_mesh.bounds(part_mesh.read(LANDMARKS / "entrance-archway-span.glb"))
        self.assertGreater(float(s_lo[1]), rivendell_landmarks.STAND_HIGH)
        self.assertAlmostEqual(float(s_hi[1]), 4.15, places=3)
        self.assertLessEqual(float(s_hi[1]), 4.48)
        self.assertGreaterEqual(rivendell_entrance_vineyard.ENT_SOFFIT_APEX_Y, 3.30)

    def test_paint_and_silver_face_both_approaches(self) -> None:
        for _key, fname, shape in ENT_PARTS:
            surface, = part_mesh.read(LANDMARKS / fname)
            triangles = surface["triangles"]
            corners = surface["vertices"][triangles]
            a, b, c = corners.transpose(1, 0, 2)
            projected = np.cross(b - a, c - a)[:, 2] / 2
            red, green, blue = surface["tones"][triangles[:, 0], :3].T
            for sign in (-1, 1):
                with self.subTest(piece=fname, approach=sign):
                    area = sign * projected
                    relief = (area > 0) & ((sign * corners[:, :, 2]).min(axis=1) > 0.32)
                    jade = (green > 0.55) & (red < green * 0.5) & (blue < green)
                    gold = (red > 0.75) & (green > 0.5) & (blue < 0.3)
                    self.assertGreater(area[relief & jade].sum(), 0.025)
                    self.assertGreater(area[relief & gold].sum(), 0.05)
                    if shape == "arch":
                        silver = (blue > green) & (green > red) & (red > 0.75)
                        plaque = (sign * corners[:, :, 2]).min(axis=1) > 0.42
                        self.assertGreater(area[relief & plaque & silver].sum(), 0.5)

    def test_catalogue_stand_ins_and_provenance_match(self) -> None:
        pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        stand_ins = json.loads((ROOT / "data/render/model_stand_ins.json").read_text(encoding="utf-8"))["models"]
        for key, fname, shape in ALL_PARTS:
            path = LANDMARKS / fname
            res_path = f"res://assets/house_parts/rivendell_landmarks/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = pieces[key]
            self.assertEqual(row["path"], res_path)
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        self.assertNotIn("rivendell_entrance_archway", pieces)
        self.assertFalse((LANDMARKS / "entrance-archway.glb").exists())
        packs = json.loads((ROOT / "data/asset-provenance.json").read_text(encoding="utf-8"))["packs"]
        self.assertEqual(len([p for p in packs if p.get("imported") == "assets/house_parts/rivendell_landmarks"]), 1)

    def test_101335_sloped_railing_posts_seat_and_stand_clear(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout_doc = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        entry = readings["mume:11512999"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        items = [line for line in entry["hand"] if "rivendell_vineyard_railing" in line.get("pieces", [])]
        self.assertTrue(items)
        room_text = _room_text("data/map/rooms/101.txt", "mume:11512999")
        dims = layout_doc["rooms"]["mume:11512999"]["size"]["cells"]
        cy = float(layout_doc["rooms"]["mume:11512999"]["local"]["at"][1])
        hillside_lines = layout_doc["spaces"]["space:rivendell-2"]["hillside"]["lines"]
        ramp_pts = next(line["points"] for line in hillside_lines if abs(float(line["x"]) - 397.5) < 0.01)

        mesh = part_mesh.read(RAIL_GLB)
        lo, hi = part_mesh.bounds(mesh)
        pts = np.concatenate([s["vertices"] for s in mesh])
        pbounds = _piece_bounds()
        all_boxes = []
        spans = []
        for item in items:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported), [1.0])
            quote = re.search(r'the words: "(.+)"$', item["evidence"])
            self.assertIsNotNone(quote)
            self.assertIn(quote.group(1), room_text)
            holder_north = float(item["at"][1]) * float(dims[1])
            holder_y = _line_height(holder_north, cy, ramp_pts)
            wpts = _world_points(pts, float(lo[1]), float(hi[1]), item, dims)
            self.assertGreaterEqual(float(wpts[:, 0].min()), -8.0)
            self.assertLessEqual(float(wpts[:, 0].max()), -6.5)
            spans.append((float(wpts[:, 2].min()), float(wpts[:, 2].max())))
            for z0 in (0.0, 1.54, 3.08, 4.62, 6.16):
                post_pts = pts[(pts[:, 2] >= z0 - 0.001) & (pts[:, 2] <= z0 + 0.241)]
                post_base = post_pts[post_pts[:, 1] <= float(post_pts[:, 1].min()) + 0.01]
                wb = _world_points(post_base, float(lo[1]), float(hi[1]), item, dims)
                for row in wb:
                    ground_y = _line_height(float(row[2]), cy, ramp_pts)
                    gap = holder_y + float(row[1]) - ground_y
                    self.assertLessEqual(gap, 0.001, (item["at"], z0, row.tolist(), gap))
                    self.assertGreaterEqual(gap, -0.08, (item["at"], z0, row.tolist(), gap))
            all_boxes.extend(rivendell_landmarks.exact_item_world_aabbs(item, dims, pbounds, rules_kinds, imported, holder_y=holder_y))

        spans.sort()
        self.assertAlmostEqual(spans[0][0], -47.2, delta=0.001)
        self.assertAlmostEqual(spans[-1][1], 36.0, delta=0.001)
        for idx in range(len(spans) - 1):
            self.assertLessEqual(abs(spans[idx + 1][0] - spans[idx][1]), 0.01, (idx, spans[idx], spans[idx + 1]))
        self.assertGreaterEqual(spans[-1][1] - spans[0][0], 83.0)

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (0.0, _line_height(0.0, cy, ramp_pts), 0.0)))
        for north in np.linspace(-44.0, 44.0, 23):
            gy = _line_height(float(north), cy, ramp_pts)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (0.0, gy, -float(north))), north)
        for north in (40.5, 44.0, 47.0):
            gy = _line_height(north, cy, ramp_pts)
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(all_boxes, (-6.8, gy, -north)), north)
        for _name, bmin, bmax in all_boxes:
            mid_x = 0.5 * float(bmin[0] + bmax[0])
            mid_z = 0.5 * float(bmin[2] + bmax[2])
            self.assertFalse(
                rivendell_landmarks.stand_clear_is_free(all_boxes, (mid_x, _line_height(-mid_z, cy, ramp_pts), mid_z)),
                (mid_x, mid_z),
            )

    def test_a_bench_at_a_bend_sits_level_and_looks_down_the_valley_clear_of_the_walk_and_the_railing(self) -> None:
        entry = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]["mume:11512999"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))
        climb = layout["rooms"]["mume:11512999"]
        hill = Hillside(layout["spaces"]["space:rivendell-2"]["hillside"])
        spec = json.loads((ROOT / "tools/place_by_hand/rivendell_vineyard_route.json").read_text(encoding="utf-8"))
        course = next(row for row in spec["rooms"] if row["room"] == "map:8020")["fields"]["path_course"]["up"]
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        elven = rules_kinds["bench"]["appearances"]["elven"]["of"]["made_bench_plank"]
        model = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"][elven["piece"]]
        half = np.array([elven["width"], model["depth"] * elven["width"] / model["width"]]) / 2
        middle, dims = np.array(climb["local"]["at"][:2]), np.array(climb["size"]["cells"])
        walked = np.array(hill_lane._eased(hill_lane.knots_of(course))) * (1, -1) - middle * CELL_UNITS
        lane = np.concatenate([np.linspace(a, b, 20) for a, b in pairwise(walked)])
        room_text = _room_text("data/map/rooms/101.txt", "mume:11512999")
        mesh = part_mesh.read(RAIL_GLB)
        lo, hi = part_mesh.bounds(mesh)
        points = np.concatenate([surface["vertices"] for surface in mesh])
        rail = max(_world_points(points, float(lo[1]), float(hi[1]), line, dims)[:, 0].max()
                   for line in entry["hand"] if "rivendell_vineyard_railing" in line.get("pieces", []))
        benches = [line for line in entry["hand"] if line["prop"].split(":")[0] == "bench"]
        self.assertGreater(len(benches), 1)
        self.assertIn("bench", entry["suppress"])
        for bench in benches:
            with self.subTest(at=bench["at"]):
                self.assertIn(re.search(r'the words: "(.+)"$', bench["evidence"]).group(1), room_text)
                stands = np.array(bench["at"]) * dims
                bearing = math.radians(bench["facing"])
                front = np.array([math.sin(bearing), math.cos(bearing)])
                along = np.array([front[1], -front[0]])
                box = [stands + along * half[0] * i + front * half[1] * j for i in (-1, 0, 1) for j in (-1, 1)]
                self.assertTrue(all((np.abs(corner) < dims * CELL_UNITS / 2).all() and corner[0] > rail + 0.1 for corner in box))
                away = min(np.linalg.norm(lane - corner, axis=1).min() for corner in box)
                self.assertGreater(away, course["width"] / 2)
                self.assertLess(away, course["width"])
                ground = [float(hill.height(*(middle + at / CELL_UNITS)))
                          for at in (stands, stands - along * half[0], stands + along * half[0], stands + front * half[0])]
                self.assertLess(ground[3], ground[0])
                seat = min(ground[:3]) + model["height"] * elven["width"] / model["width"]
                self.assertTrue(all(0.4 <= seat - end <= 0.5 for end in ground[1:3]), ground)

    def test_8037_painted_archway_stand_clear_and_corridor(self) -> None:
        readings = json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        rules_kinds = json.loads((ROOT / "data/props/rules.json").read_text(encoding="utf-8"))["kinds"]
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        r8037 = layout["mume:10942769"]
        r8050 = layout["mume:12052673"]
        at37 = r8037["local"]["at"]
        at50 = r8050["local"]["at"]
        self.assertEqual(float(at50[2]) - float(at37[2]), 1.0)
        sz50 = r8050["size"]["cells"]
        self.assertLessEqual(abs(float(at37[0]) - float(at50[0])), 0.5 * float(sz50[0]))
        self.assertLessEqual(abs(float(at37[1]) - float(at50[1])), 0.5 * float(sz50[1]))
        entry = readings["mume:10942769"]
        self.assertEqual(overlay_check.patch_error(entry), "")
        self.assertEqual(len(entry["hand"]), 1)
        item = entry["hand"][0]
        self.assertEqual(overlay_check.exact_hand_error(item), "")
        self.assertEqual(item["prop"], "wall_relief")
        self.assertEqual(item["pieces"], ENT_KEYS)
        self.assertEqual(item["height"], 4.15)
        self.assertEqual(rivendell_landmarks.exact_item_piece_scales(item, rules_kinds, imported), [1.0] * len(ENT_KEYS))
        quote = re.search(r'the words: "(.+)"$', item["evidence"])
        self.assertIsNotNone(quote)
        self.assertIn(quote.group(1), _room_text("data/map/rooms/008.txt", "mume:10942769"))

        boxes = rivendell_landmarks.exact_item_world_aabbs(item, [1.0, 1.0], _piece_bounds(), rules_kinds, imported)
        self.assertEqual(len(boxes), len(ENT_PARTS))
        for _name, wmin, wmax in boxes:
            self.assertGreaterEqual(float(wmin[0]), -8.0)
            self.assertLessEqual(float(wmax[0]), 8.0)
            self.assertGreaterEqual(float(-wmax[2]), -8.0)
            self.assertLessEqual(float(-wmin[2]), 8.0)
            self.assertLessEqual(float(wmax[1]), 4.48)
            self.assertTrue(float(wmax[0]) < -2.20 or float(wmin[0]) > 2.20)

        self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (0.0, 0.0, 0.0)))
        for east in np.linspace(-7.5, 7.5, 31):
            for north in (-1.95, -1.0, 0.0, 1.0, 1.95):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (float(east), 0.0, -north)), (east, north))
        self.assertFalse(rivendell_landmarks.stand_clear_is_free(boxes, (-5.6, 0.0, -2.85)))
        self.assertFalse(rivendell_landmarks.stand_clear_is_free(boxes, (-5.6, 0.0, 2.85)))


if __name__ == "__main__":
    unittest.main()
