import json
import math
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.coarse_plan import plan_world
from bake.inputs import hand_layers
from bake.shared import grid, mapxml
from bake.side_pieces import frame_land, side_frames, side_pieces, side_variants
from bake.side_plan import side_hand
from bake.sockets import socket_bed
from tests import way_windows  # noqa: F401
from tests.test_havens_quays import _component_signed_volumes, _read_single_mesh
from tools.house_lab import part_mesh
from tools.house_lab import tharbad_river_bank as bank

ROOT = Path(__file__).resolve().parents[1]
IDS = {"mume:16410503": "11592", "mume:3212914": "11593", "mume:7099477": "11594"}
SOUTH_PATH = 6.64


class TharbadRiverBank(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = [row for row in hand_layers.gems() if row["id"].startswith("gem.tharbad-river-")]
        cls.pieces = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"]
        cls.rooms = mapxml.read_map(ROOT / "data/map")
        cls.placed = socket_bed.floor_rows(cls.rows, IDS, socket_bed.gem_pieces(), cls.rooms)

    def test_models_are_closed_reproducible_and_catalogued(self):
        with tempfile.TemporaryDirectory() as folder:
            bank.write_all(folder)
            for path in sorted(bank.FOLDER.glob("*.glb")):
                self.assertEqual(path.read_bytes(), (Path(folder) / path.name).read_bytes())
                mesh = _read_single_mesh(path)
                self.assertEqual(part_mesh.turned_away(mesh), 0)
                self.assertEqual(part_mesh.open_edges(mesh), 0)
                self.assertGreater(min(_component_signed_volumes(mesh)), 0)
                points = mesh[0]["vertices"]
                lo, hi = points.min(axis=0), points.max(axis=0)
                piece = self.pieces["tharbad_river_" + path.stem.replace("-", "_")]
                self.assertFalse(piece["centre"])
                self.assertEqual(piece.get("base", 0), 0)
                self.assertEqual(piece.get("drawn", 0), 0)
                self.assertAlmostEqual(hi[0] - lo[0], piece["width"], delta=0.01)
                self.assertAlmostEqual(hi[2] - lo[2], piece["depth"], delta=0.01)
                self.assertAlmostEqual(hi[1] - lo[1], piece["height"], delta=0.01)
                self.assertLessEqual(lo[1], -frame_land.BED)
                self.assertLess(hi[1], grid.LEVEL_HEIGHT - 0.15)

    def test_abutment_has_one_exposed_coping_surface(self):
        part = _read_single_mesh(bank.FOLDER / "bridge-abutment.glb")[0]
        faces = part["vertices"][part["triangles"]]
        top = faces[np.isclose(faces[:, :, 1], bank.BANK_TOP).all(axis=1)]
        cross = np.cross(top[:, 1] - top[:, 0], top[:, 2] - top[:, 0])
        self.assertAlmostEqual(float(np.abs(cross[:, 1]).sum()) / 2, 5.0 * (0.8 + 0.73 + 0.065), places=5)

    def test_metal_pipes_project_over_the_river_and_reach_the_water_sheet(self):
        for name, count in (("wide-front", 2), ("narrow-front", 1)):
            path = bank.FOLDER / (name + ".glb")
            raw = path.read_bytes()
            length = struct.unpack_from("<I", raw, 12)[0]
            doc, binary = json.loads(raw[20:20 + length]), raw[28 + length:]
            primitive = doc["meshes"][0]["primitives"][0]
            accessor = doc["accessors"][primitive["attributes"]["COLOR_0"]]
            view = doc["bufferViews"][accessor["bufferView"]]
            colour = np.frombuffer(binary, "<f4", count=accessor["count"] * 4,
                                   offset=view["byteOffset"]).reshape(-1, 4)[:, :3]
            xyz = -_read_single_mesh(path)[0]["vertices"]
            xyz[:, 1] *= -1
            iron = xyz[np.all(np.isclose(colour, bank.srgb_hex(bank.IRON), atol=1e-5), axis=1)]
            sewage = xyz[np.all(np.isclose(colour, bank.srgb_hex(bank.SEWAGE), atol=1e-5), axis=1)]
            self.assertEqual(1 + np.count_nonzero(np.diff(np.unique(iron[:, 0])) > 0.3), count)
            self.assertLess(float(iron[:, 2].min()), -1.2)
            self.assertLess(float(sewage[:, 2].min()), -1.48)
            self.assertGreater(float(sewage[:, 1].min()), 0.04)
            self.assertLess(float(sewage[:, 1].min()), 0.1)

    def test_actual_floor_socket_rows_fit_and_keep_all_ways_clear(self):
        self.assertEqual(len(self.rows), 8)
        self.assertEqual({next(iter(row["rooms"])) for row in self.placed}, set(IDS.values()))
        self.assertTrue(all(row["drawn"] and row["laid"] and not row["fails"] for row in self.placed), self.placed)
        bounds = {}
        for row in self.placed:
            rid = next(iter(row["rooms"]))
            piece = self.pieces[row["piece"]]
            vertices = _read_single_mesh(ROOT / piece["path"].removeprefix("res://"))[0]["vertices"]
            angle = math.pi + math.radians(row["turn"])
            c, s = math.cos(angle), math.sin(angle)
            x, z = vertices[:, 0], vertices[:, 2]
            east = c * x + s * z + row["at"][0]
            north = s * x - c * z + row["at"][1]
            box = (east.min(), east.max(), north.min(), north.max())
            self.assertLessEqual(max(abs(v) for v in box), grid.CELL_UNITS / 2 + 1e-5)
            self.assertTrue(box[2] >= 5 or box[3] <= -5, box)
            bounds.setdefault(rid, []).append(box)
        for room_bounds in bounds.values():
            for i, a in enumerate(room_bounds):
                for b in room_bounds[i+1:]:
                    self.assertTrue(a[1] <= b[0] or b[1] <= a[0] or a[3] <= b[2] or b[3] <= a[2], (a, b))
        bank_94 = sorted((b for b in bounds["11594"] if b[3] < 0), key=lambda b: b[0])
        self.assertAlmostEqual(bank_94[1][0] - bank_94[0][1], SOUTH_PATH, places=5)
        self.assertGreater(SOUTH_PATH, self.pieces["mapedit_models_shelter_leaning_logs_woodsman"]["width"])
        bank_92 = sorted(bounds["11592"], key=lambda b: b[0])
        self.assertAlmostEqual(bank_92[1][0] - bank_92[0][1], 5.9, places=5)
        self.assertGreater(5.9, 2 * 2.65 + 0.11)
        self.assertIn("south", self.rooms["11594"]["hidden"])
        self.assertIn("north", self.rooms["11595"]["hidden"])
        self.assertIn("north", [direction for direction, _, _ in self.rooms["11593"]["exits"]])

    def test_real_hand_line_suppresses_closed_bank_courses_only(self):
        rooms = {rid: [x - 0.5, y - 0.5, 1, 1, -1, 0, 1, "----", "open", self.rooms[rid]["terrain"],
                       "river" if rid in IDS.values() else "", ""]
                 for rid, x, y in (("11592", 216, -192), ("11593", 215, -192), ("11594", 214, -192),
                                   ("11576", 215, -191), ("11577", 214, -191))}
        faces = [("11592", "south", "", ""), ("11593", "south", "", ""),
                 ("11577", "south", "11594", "north"), ("11576", "south", "11593", "north")]
        edges = []
        for a, da, b, db in faces:
            key = f"{a}:{da}|{b + ':' + db if b else ''}"
            opened = a == "11576"
            edges.append(dict(a=a, b=b, dir_a=da, dir_b=db, key=key, kind="open" if opened else "closed",
                              closure_a={"kind": "none"}, closure_b={"kind": "none"}, exit_a=opened, exit_b=opened,
                              passage="water" if opened else "", way_kind="open" if opened else ""))
        overlays = str(ROOT / "data/overlays")
        facts = {rid: dict(self.rooms[rid], text=self.rooms[rid]["desc"], region="Tharbad") for rid in rooms}
        world = plan_world.make_world(facts)
        world["hand_sides"] = side_hand.hand_sides(overlays)
        world["places"] = side_variants.places_of({}, {}, overlays)
        held = {side for side, line in world["places"]["housed"].items() if line == "tharbad-greyflood-bank-frontages"}
        self.assertEqual(held, {("11592", "south"), ("11593", "south"), ("11594", "north"), ("11577", "south")})
        for rid, direction in held:
            self.assertNotIn(direction, [d for d, _, _ in self.rooms[rid]["exits"]])
        world["places"]["housed"] = {key: "tharbad-greyflood-bank-frontages" for key in held}
        frame = "space:test-greyflood"
        table = {"frames": {frame: {"kind": "portal", "rooms": rooms}}, "edges": edges}
        land = frame_land.make(rooms)
        result, = side_frames.lay_frames(world, table, lands={frame: land})
        result = result["result"]
        for edge in edges[:-1]:
            key = edge["key"]
            self.assertEqual(result["held"].get(key), side_pieces.HOUSE_HELD)
            self.assertFalse(result["pieces"].get(key))
        self.assertNotEqual(result["held"].get(edges[-1]["key"]), side_pieces.HOUSE_HELD)
        self.assertFalse(result["pieces"].get(edges[-1]["key"]))


if __name__ == "__main__":
    unittest.main()
