from __future__ import annotations

import json
import struct
import tempfile
import unittest
from pathlib import Path

from bake.layout_py import overlay_check
from bake.shared import grid, surface_rank
from bake.side_pieces import frame_land
from tools.house_lab import part_mesh, rivendell_landmarks, tharbad_details

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "house_parts" / "tharbad_details"

PARTS = (
    ("tharbad_gloomy_window_lower", "gloomy-window-lower.glb", "wall", 1),
    ("tharbad_gloomy_window_upper", "gloomy-window-upper.glb", "wall", 1),
    ("tharbad_alley_west_gate", "alley-west-gate.glb", "wall", 2),
    ("tharbad_chief_arch_pier_west", "chief-arch-pier-west.glb", "post", 3),
    ("tharbad_chief_arch_pier_east", "chief-arch-pier-east.glb", "post", 3),
    ("tharbad_chief_arch_crown", "chief-arch-crown.glb", "arch", 3),
    ("tharbad_chief_bronze_sign", "chief-bronze-sign.glb", "wall", 3),
    ("tharbad_wall_iron_ring", "wall-iron-ring.glb", "wall", 3),
    ("tharbad_worm_eaten_planks", "worm-eaten-planks.glb", "block", 3),
    ("tharbad_mud_tracks", "mud-tracks.glb", "block", 3),
    ("tharbad_wall_marks", "wall-marks.glb", "wall", 3),
    ("tharbad_red_wall_marks", "red-wall-marks.glb", "wall", 3),
    ("tharbad_wall_letters", "wall-letters.glb", "wall", 3),
    ("tharbad_river_planks", "river-planks.glb", "block", 4),
    ("tharbad_lane_front", "lane-front.glb", "wall", 4),
)


def _header(path: Path) -> dict:
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + size])


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


class TharbadDetailsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.readings = _load("data/overlays/readings.json")["rooms"]
        cls.layout = _load("data/overlays/layout_hand.json")["rooms"]
        cls.rules_kinds = _load("data/props/rules.json")["kinds"]
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.provenance = _load("data/asset-provenance.json")["packs"]
        cls.bounds = {key: part_mesh.bounds(part_mesh.read(ASSETS / fname)) for key, fname, _shape, _batch in PARTS}

    def _world_boxes(self, room_key: str, dims: list[float] | None = None) -> list[tuple[str, object, object]]:
        boxes = []
        size = [1.0, 1.0] if dims is None else dims
        for item in self.readings[room_key]["hand"]:
            if item["anchor"] == "wall":
                boxes.extend(tharbad_details.wall_anchor_world_aabbs(item, size, self.bounds, self.rules_kinds, self.imported))
            else:
                boxes.extend(rivendell_landmarks.exact_item_world_aabbs(item, size, self.bounds, self.rules_kinds, self.imported))
        return boxes

    def test_west_pier_meets_the_channel_with_room_for_boats_on_three_sides(self) -> None:
        pier, west, tip, east = [self.layout["mume:" + key] for key in ("13375", "430298", "14200787", "14409953")]

        def bounds(room):
            x, y, _ = room["local"]["at"]
            w, h = room["size"]["cells"]
            return x - w / 2, y - h / 2, x + w / 2, y + h / 2

        left, end, right, bank = bounds(pier)
        self.assertEqual((bounds(west)[2], bounds(east)[0]), (left, right))
        for flank in (west, east):
            self.assertLess(bounds(flank)[1], end)
            self.assertGreaterEqual(bounds(flank)[3], bank)
        self.assertEqual(bounds(tip), (left, bounds(west)[1], right, end))
        self.assertEqual((end - tip["local"]["at"][1]) * grid.CELL_UNITS, 4)
        for room in (tip, east):
            self.assertEqual(room["place"]["spot:player"]["at"], [0, 0])

    def test_shadows_street_aligns_with_the_guild_yard_and_shop(self) -> None:
        centres = []
        for south, north in (("3439159", "512382"), ("5430824", "13191146"), ("11514935", "6493003")):
            road, building = self.layout["mume:" + south], self.layout["mume:" + north]
            x, y, z = road["local"]["at"]
            self.assertEqual(building["local"]["at"], [x, y + 1, z])
            for room in (road, building):
                self.assertEqual(room.get("size", {}).get("cells", [1, 1]), [1, 1])
            centres.append((x, y))
        x, y = centres[0]
        self.assertEqual(centres, [(x + i, y) for i in range(3)])

    def test_11526_boards_only_span_the_river_and_leave_the_west_open(self) -> None:
        key = "mume:1395213"
        patch = self.readings[key]
        self.assertFalse(overlay_check.patch_error(patch))
        self.assertIn("bridge", patch["suppress"])
        self.assertNotIn(key, _load("data/props/bridges.json")["rooms"])
        self.assertTrue(patch["open_over_water"])
        self.assertEqual(patch["boundaries"]["west"], "none")
        street = self.layout[key]
        water = self.layout["mume:16410503"]
        x, y, level = street["local"]["at"]
        wx, wy, below = water["local"]["at"]
        self.assertEqual(level - below, 1)
        self.assertEqual((x - wx) * grid.CELL_UNITS, 3.5)
        centre = (y - wy) * grid.CELL_UNITS
        half = water["size"]["cells"][1] * grid.CELL_UNITS / 2
        self.assertEqual((centre - half, centre + half), (8, 16))
        boxes = self._world_boxes(key, street["size"]["cells"])
        [(lo, hi)] = [(lo, hi) for name, lo, hi in boxes if name == "tharbad_river_planks"]
        self.assertAlmostEqual(lo[2], centre - half - 1.0, places=3)
        self.assertAlmostEqual(hi[2], centre + half + 1.0, places=3)
        self.assertAlmostEqual(hi[0] - lo[0], 1.8, delta=0.005)
        self.assertTrue(-1.3 < lo[0] < 0 < hi[0] < 1.3)
        self.assertTrue(0 < hi[1] < 0.03)
        self.assertLessEqual(lo[1], -grid.LEVEL_HEIGHT - frame_land.BED)
        vertices = part_mesh.read(ASSETS / "river-planks.glb")[0]["vertices"]
        piles = vertices[vertices[:, 1] < 0.01, 2]
        self.assertTrue(-half < piles.min() < -1.5 < 1.5 < piles.max() < half)
        self.assertTrue((abs(piles) > 1.5).all())

    def test_11526_lane_fronts_and_footprints_clear_the_dry_fork(self) -> None:
        key = "mume:1395213"
        dims = self.layout[key]["size"]["cells"]
        self.assertEqual(dims, [9 / 16, 2])
        boxes = self._world_boxes(key, dims)
        fronts = [(lo, hi) for name, lo, hi in boxes if name == "tharbad_lane_front"]
        self.assertEqual(len(fronts), 2)
        self.assertLess(min(lo[0] for lo, _ in fronts), 0)
        self.assertGreater(max(hi[0] for _, hi in fronts), 0)
        for lo, hi in fronts:
            self.assertTrue(-4.5 < lo[0] < hi[0] < 4.5)
            self.assertTrue(hi[0] < -1.9 or lo[0] > 1.9)
            self.assertTrue(-16 < lo[2] < hi[2] < 0)
            self.assertAlmostEqual(lo[1], -grid.LEVEL_HEIGHT, places=3)
        vertices = part_mesh.read(ASSETS / "lane-front.glb")[0]["vertices"]
        central = vertices[abs(vertices[:, 2]) < 4]
        self.assertGreater(central[:, 1].min(), 3.5)
        [(lo, hi)] = [(lo, hi) for name, lo, hi in boxes if name == "tharbad_mud_tracks"]
        landing = self.layout["mume:7119690"]
        river = self.layout["mume:16410503"]
        centre = self.layout[key]["local"]["at"][1]
        north, lip = [(centre - row["local"]["at"][1] - row["size"]["cells"][1] / 2) * grid.CELL_UNITS for row in (landing, river)]
        turn = (north + lip) / 2
        self.assertTrue(0.9 < lo[0] < 1.15 and 4.25 < hi[0] < 4.5)
        self.assertTrue(north < lo[2] < turn < hi[2] < lip - 1)
        self.assertTrue(lo[1] <= 0 < hi[1] < 0.1)
        places = _load("data/overlays/play_zones_hand.json")["play_zones"]
        [place] = [row for row in places if key in row["rooms"]]
        self.assertEqual(place["scale"], 1.0)
        zone = place["rooms"][key]["zone"]["rect"]
        self.assertLess((abs(zone["at"][0]) + zone["size"][0] / 2) * dims[0], 1.9)
        self.assertLess((abs(zone["at"][1]) + zone["size"][1] / 2) * dims[1], 7)

    def test_glbs_are_deterministic_watertight_single_node_with_zero_floor_clear(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            tharbad_details.generate(out_dir)
            for _key, fname, _shape, _batch in PARTS:
                path = ASSETS / fname
                self.assertEqual((out_dir / fname).read_bytes(), path.read_bytes(), fname)
                mesh = part_mesh.read(path)
                doc = _header(path)
                self.assertEqual((len(doc["meshes"]), len(doc["nodes"]), len(doc["materials"])), (1, 1, 1), fname)
                attrs = doc["meshes"][0]["primitives"][0]["attributes"]
                self.assertIn("TEXCOORD_0", attrs, fname)
                self.assertIn("COLOR_0", attrs, fname)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), fname)
                self.assertEqual(rivendell_landmarks.floor_clear_lift_for_mesh(mesh), 0.0, fname)
                lo, _hi = part_mesh.bounds(mesh)
                self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=fname)

    def test_catalogue_stand_ins_and_provenance_match_glbs(self) -> None:
        for key, fname, shape, _batch in PARTS:
            path = ASSETS / fname
            res_path = f"res://assets/house_parts/tharbad_details/{fname}"
            lo, hi = part_mesh.bounds(part_mesh.read(path))
            size = hi - lo
            row = self.imported[key]
            self.assertEqual(row["path"], res_path)
            self.assertFalse(row["centre"])
            self.assertAlmostEqual(row["width"], float(size[0]), delta=0.001)
            self.assertAlmostEqual(row["height"], float(size[1]), delta=0.001)
            self.assertAlmostEqual(row["depth"], float(size[2]), delta=0.001)
            self.assertEqual(self.stand_ins[res_path], rivendell_landmarks.model_stand_in_row(path, shape))
        matching = [p for p in self.provenance if p.get("imported") == "assets/house_parts/tharbad_details"]
        self.assertEqual(len(matching), 1)

    def test_11542_gloomy_windows_sit_under_feat692_roof_with_clear_street(self) -> None:
        key = "mume:2728974"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(self.layout[key]["doorway_kits"], {"south": "tharbad_town"})
        walks = _load("data/house_kit/roof_walks.json")["rooms"]
        roof_key = "mume:159377"
        roof = walks[roof_key]
        self.assertEqual(roof["room"], "11582")
        self.assertEqual(overlay_check.patch_error(self.readings[roof_key]), "")
        for item in row["hand"] + self.readings[roof_key]["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
            own = self.rules_kinds[item["prop"]].get("pieces", [])
            for idx in range(len(item["pieces"])):
                if idx < len(own):
                    self.assertFalse(set(own[idx]) & set(rivendell_landmarks.EXACT_PIECE_KEYS))
        roof_y = self.layout[roof_key]["local"]["at"][2] * grid.LEVEL_HEIGHT
        dims = self.layout[roof_key]["size"]["cells"]
        offset = ((dims[0] - 1) * grid.CELL_UNITS / 2, roof_y, grid.CELL_UNITS)
        lower = self._world_boxes(key)
        upper = [(name, lo + offset, hi + offset) for name, lo, hi in self._world_boxes(roof_key, dims)]
        self.assertEqual([name for name, _, _ in lower], ["tharbad_gloomy_window_lower"] * 2)
        self.assertEqual([name for name, _, _ in upper], ["tharbad_gloomy_window_upper"] * 2)
        boxes = lower + upper
        self.assertEqual(sorted(round(0.5 * (float(b[1][0]) + float(b[2][0])), 2) for b in lower), [-2.0, 2.0])
        self.assertEqual(sorted(round(0.5 * (float(b[1][0]) + float(b[2][0])), 2) for b in upper), [-2.0, 2.0])
        for _name, lo, hi in lower:
            self.assertGreaterEqual(float(lo[1]), 1.2)
            self.assertLessEqual(float(hi[1]), 4.15)
            self.assertLess(float(lo[2]), 8.0)
            self.assertGreater(float(hi[2]), 8.0)
        for _name, lo, hi in upper:
            self.assertGreater(float(lo[1]), roof["body"] * grid.LEVEL_HEIGHT)
            self.assertAlmostEqual(float(hi[1]), roof_y)
            eave = roof_y + surface_rank.offset("cover") + roof["rise"] * (float(lo[2]) - 8.0) / 8.0
            self.assertLess(float(hi[1]), eave)
            self.assertGreater(float(lo[0]), -7.0)
            self.assertLess(float(hi[0]), 7.0)
            self.assertGreater(float(lo[2]), 8.0)
            self.assertLess(float(lo[2]), 9.0)
            self.assertGreater(float(hi[2]), 9.0)
        for x in (-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5):
            for z in (-4.0, -2.0, 0.0, 2.0, 4.0):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))

    def test_11502_west_gate_ties_into_block_a_house_and_clears_alley(self) -> None:
        key = "mume:2264877"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        sides = _load("data/overlays/sides_hand.json")["lines"]
        self.assertIn("11502 west", sides["tharbad-house-fills-block-a"]["sides"])
        plots = _load("data/house_kit/street_plots.json")
        ring = _load("data/house_kit/ring_houses.json")
        plot = plots["mume:3061762"]
        self.assertEqual(plot["side"], "north")
        self.assertEqual(plot["design"], "white_house")
        wing = plots[key]
        self.assertEqual(wing["side"], "west")
        house = ring[wing["design"]]
        dims = self.layout[key]["size"]["cells"]
        edge = -dims[0] * tharbad_details.ROOM_HALF
        depth = wing.get("depth_m", 16)
        stretch_z = 1.0 if wing.get("fill") else 0.85
        stretch_x = stretch_z * depth / 16
        centre_x = edge - depth / 2
        gate_x = edge + row["hand"][0]["off"] * dims[0]
        east_walls = [
            p for p in house["placements"]
            if p["key"].startswith("east/")
            and p["key"].endswith(("/exterior", "/field-left", "/field-right"))
            and float(p["origin"][1]) < 4.15
        ]
        self.assertTrue(east_walls)
        wall_outer_x = max(centre_x + stretch_x * (float(p["origin"][0]) + 0.5 * float(p["size"][2])) for p in east_walls)
        wall_inner_x = min(centre_x + stretch_x * (float(p["origin"][0]) - 0.5 * float(p["size"][2])) for p in east_walls)
        shutters = [p for p in house["placements"] if p["key"] in ("east/6-10/shutter-l", "east/6-10/shutter-r")]
        self.assertEqual(len(shutters), 2)
        raw_shutter_reach = max(abs(float(p["origin"][2])) + 0.5 * float(p["size"][0]) for p in shutters)
        scaled_shutter_reach = raw_shutter_reach * stretch_z
        window_boxes = [p for p in house["placements"] if p["key"].startswith("east/6-10/") and p["shape"] == "box"]
        self.assertTrue(window_boxes)
        window_max_x = max(centre_x + stretch_x * (float(p["origin"][0]) + 0.5 * float(p["size"][2])) for p in window_boxes)
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key, dims)
        self.assertEqual(len(boxes), 1)
        _name, lo, hi = boxes[0]
        self.assertGreater(float(lo[0]), wall_inner_x)
        self.assertLess(float(lo[0]), wall_outer_x)
        self.assertGreater(float(hi[0]), edge)
        lane = _load("data/house_kit/street_widths.json")["11502"]
        self.assertLess(float(hi[0]), -lane["centre"] / 2)
        self.assertAlmostEqual(float(lo[1]), 0.0, places=4)
        self.assertLess(float(hi[1]), 4.15)
        mesh = part_mesh.read(ASSETS / "alley-west-gate.glb")
        pier_xs = []
        leaf_xs = []
        for surface in mesh:
            for tri in surface["triangles"]:
                pts = surface["vertices"][tri]
                if float(pts[:, 2].min()) < -0.50:
                    pier_xs.extend(float(v) for v in pts[:, 0])
                if 0.12 <= float(pts[:, 1].min()) < 3.11 and 0.15 < float(pts[:, 1].max()) <= 3.12 and abs(float(pts[:, 0].mean())) < 1.60:
                    leaf_xs.append(float(pts[:, 2].min()))
        self.assertTrue(pier_xs)
        self.assertGreater(min(abs(x) for x in pier_xs), raw_shutter_reach)
        self.assertGreater(min(abs(x) for x in pier_xs), scaled_shutter_reach)
        self.assertLess(max(abs(x) for x in pier_xs), 3.40)
        self.assertTrue(leaf_xs)
        self.assertGreater(gate_x + min(leaf_xs), window_max_x + 0.50)
        for x in (-lane["centre"] / 2, -2.5, 0.0, 2.5, lane["centre"] / 2):
            for z in (-7.5, -4.0, 0.0, 4.0, 7.5):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))

    def test_11509_master_road_archway_frames_inner_yard_opening(self) -> None:
        key = "mume:3153083"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["suppress"], ["archway", "signpost"])
        inner = _load("data/house_kit/outer_crowns.json")["spaces"]["space:the-inner-yard"]
        opening = inner["opening"]
        half_open = float(opening["width"]) * 0.5
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 4)
        by_name = {name: (lo, hi) for name, lo, hi in boxes}
        self.assertLessEqual(float(by_name["tharbad_chief_arch_pier_west"][1][0]), -half_open)
        self.assertGreaterEqual(float(by_name["tharbad_chief_arch_pier_east"][0][0]), half_open)
        for name in ("tharbad_chief_arch_crown", "tharbad_chief_bronze_sign"):
            lo, _hi = by_name[name]
            self.assertGreater(float(lo[1]), float(opening["height"]))
            self.assertGreater(float(lo[1]), rivendell_landmarks.STAND_HIGH)
        self.assertGreater(float(by_name["tharbad_chief_arch_crown"][1][1]), 3.90)
        sign_lo, sign_hi = by_name["tharbad_chief_bronze_sign"]
        self.assertLess(float(sign_lo[2]), -8.00)
        self.assertGreater(float(sign_hi[2]), -8.00)
        self.assertLess(float(sign_hi[2]), -7.50)
        for x in (-1.05, 0.0, 1.05):
            for z in (-8.0, -5.0, -2.5, 0.0):
                self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, z)), (x, z))
        for x in (-7.5, -4.0, 0.0, 4.0, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (x, 0.0, 0.0)), (x, 0.0))

    def test_11492_under_the_tower_preserves_concealed_ways_and_interior(self) -> None:
        key = "mume:9123190"
        row = self.readings[key]
        self.assertEqual(overlay_check.patch_error(row), "")
        self.assertEqual(row["environment"], "interior")
        self.assertIn("A1: hand entry", row["note"])
        self.assertEqual(row["suppress"], ["lumber"])
        for item in row["hand"]:
            self.assertEqual(overlay_check.exact_hand_error(item), "")
            self.assertEqual(item["prop"], "wall_relief")
        boxes = self._world_boxes(key)
        self.assertEqual(len(boxes), 5)
        rings = [b for b in boxes if b[0] == "tharbad_wall_iron_ring"]
        self.assertEqual(len(rings), 3)
        self.assertEqual(sorted(round(0.5 * (float(b[1][2]) + float(b[2][2])), 2) for b in rings), [-4.0, 0.0, 4.0])
        for _name, lo, hi in rings:
            self.assertLess(float(lo[0]), -7.5)
            self.assertGreater(float(hi[0]), -7.5)
        planks = next(b for b in boxes if b[0] == "tharbad_worm_eaten_planks")
        self.assertGreater(float(planks[1][2]), 5.5)
        tracks = next(b for b in boxes if b[0] == "tharbad_mud_tracks")
        self.assertLess(float(tracks[2][2]), -2.5)
        self.assertLess(float(tracks[2][1]), rivendell_landmarks.STAND_LOW)
        for pt in ((0.0, 0.0, 0.0), (5.05, 0.0, -5.05), (1.70, 0.0, -2.25), (6.5, 0.0, 0.0)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, pt), pt)

    def test_11547_11518_11521_wall_marks_and_corner_letters(self) -> None:
        w_key = "mume:12464393"
        self.assertEqual(overlay_check.patch_error(self.readings[w_key]), "")
        w_boxes = self._world_boxes(w_key)
        self.assertEqual(len(w_boxes), 1)
        _wn, wlo, whi = w_boxes[0]
        self.assertLess(float(wlo[0]), -9.50)
        self.assertGreater(float(whi[0]), -9.50)
        for z in (-7.5, -3.5, 0.0, 3.5, 7.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(w_boxes, (0.0, 0.0, z)), z)

        s_key = "mume:4431368"
        self.assertEqual(overlay_check.patch_error(self.readings[s_key]), "")
        s_dims = self.layout[s_key]["size"]["cells"]
        half_width, half_depth = (tharbad_details.ROOM_HALF * size for size in s_dims)
        s_boxes = self._world_boxes(s_key, s_dims)
        self.assertEqual(len(s_boxes), 1)
        _sn, slo, shi = s_boxes[0]
        self.assertLess(float(slo[0]), half_width)
        self.assertGreater(float(shi[0]), half_width)
        self.assertGreater(float(slo[1]), 1.35)
        self.assertLess(float(shi[1]), 3.00)
        self.assertGreater(float(slo[2]), -half_depth)
        self.assertLess(float(shi[2]), half_depth)
        for z in (0.5 - half_depth, 0.0, half_depth - 0.5):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(s_boxes, (0.0, 0.0, z)), z)

        m_key = "mume:11514935"
        self.assertEqual(overlay_check.patch_error(self.readings[m_key]), "")
        self.assertEqual(self.readings[m_key]["suppress"], ["notice"])
        m_dims = self.layout[m_key]["size"]["cells"]
        half_width, half_depth = (tharbad_details.ROOM_HALF * size for size in m_dims)
        m_boxes = self._world_boxes(m_key, m_dims)
        self.assertEqual(len(m_boxes), 1)
        _mn, mlo, mhi = m_boxes[0]
        self.assertGreater(float(mlo[0]), -half_width + 0.56)
        self.assertLess(float(mhi[0]), -half_width * 0.5)
        self.assertLess(float(mlo[2]), -half_depth)
        self.assertGreater(float(mhi[2]), -half_depth)
        for pt in ((0.5 - half_width, 0.0, 0.0), (0.0, 0.0, 0.0), (half_width - 0.5, 0.0, 0.0), (0.0, 0.0, half_depth - 0.5)):
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(m_boxes, pt), pt)


if __name__ == "__main__":
    unittest.main()
