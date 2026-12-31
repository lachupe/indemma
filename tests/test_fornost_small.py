from __future__ import annotations

import hashlib
import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.side_pieces import city_ring
from bake.sockets import curtain_walls, gem_layout, socket_bed, socket_fit
from tools.house_lab import fornost_small as f
from tools.house_lab import small_ground, small_ways

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "data/world"
GEMS_HAND = "data/overlays/gems_hand.json"
STAND_INS = ROOT / "data/render/model_stand_ins.json"
FOOT_LIFT, HANGING_SHARE = 0.3, 0.1
SPANNING = ("deck", "door_leaf")
KNOWN_HANGING = {("gem.minhiriath-castle", "urgent_town_wall_corner_tower", (-11.035, -3.535))}


def gem_row(ident: str) -> dict:
    return next(g for g in f.load(ROOT / GEMS_HAND)["gems"] if g["id"] == ident)


def stands_at(row: dict) -> tuple[float, float]:
    offset = row.get("offset", (0.0, 0.0))
    return tuple(sum(cell[axis] for cell in row["cells"]) / len(row["cells"]) * small_ground.CELL + offset[axis] for axis in (0, 1))


def baked_as_told(row: dict, baked: dict) -> bool:
    if not isinstance(row["cells"][0], list):
        return True
    placed = all(math.isclose(a, b * small_ground.CELL, abs_tol=0.01) for a, b in zip(stands_at(row), baked["centre"], strict=True))
    return placed and (not isinstance(row.get("size"), list) or list(row["size"]) == list(baked["size"]))


def waits_for_bake(row: dict, baked: dict) -> bool:
    baked_from = f.load(WORLD / "manifest.json")["inputs"].get(GEMS_HAND)
    older = baked_from != hashlib.sha256((ROOT / GEMS_HAND).read_bytes()).hexdigest()
    return older and not baked_as_told(row, baked)


def stood_parts(row: dict, baked: dict, pieces: dict) -> list[dict]:
    gem = (pieces.get(row.get("piece")) or {}).get("gem")
    listed = list(row.get("parts") or (gem_layout.KITS.get(row.get("kit")) or {}).get("parts") or ()) + curtain_walls.parts(row, gem, pieces)
    parts, _ = gem_layout.expand(listed, row.get("drop"), row.get("add"))
    hints = row.get("hints") or {key: row.get(key) for key in ("keep_clear", "lane_width", "drop", "add")}
    return baked.get("parts", []) if gem_layout.wanted(parts, hints) else parts


def foot_over_land(part: dict, baked: dict, record: dict, box: list, land, points: int = 41) -> np.ndarray:
    (low_x, low_y, low_z), (width, _, depth) = box[1], box[2]
    if record.get("centre"):
        low_x, low_z = -width / 2.0, -depth / 2.0
    share = (np.arange(points) + 0.5) / points
    u, w = np.meshgrid(share, share)
    scale, grown = part.get("scale", 1.0), baked.get("scale", 1.0)
    x, z = (low_x + u * width) * scale, (low_z + w * depth) * scale
    own = math.radians(part.get("turn", 0.0))
    across = x * math.cos(own) + z * math.sin(own) - part["at"][0]
    along = -x * math.sin(own) + z * math.cos(own) + part["at"][1]
    turn = math.radians(180.0 + baked.get("turn", 0.0))
    east = (across * math.cos(turn) + along * math.sin(turn)) * grown
    south = (-across * math.sin(turn) + along * math.cos(turn)) * grown
    foot = baked["level"] + (part.get("rise", 0.0) + (min(0.0, low_y) - record.get("sink", 0.0)) * scale) * grown
    centre_x, centre_y = baked["centre"]
    under = [land(centre_x + e / small_ground.CELL, centre_y - s / small_ground.CELL) for e, s in zip(east.ravel(), south.ravel(), strict=True)]
    return foot - np.array(under)


def geometry(path: Path) -> tuple[dict, np.ndarray, np.ndarray, np.ndarray]:
    doc, verts, normals, _, indices = small_ground.read_glb(path.read_bytes())
    return doc, verts, normals, indices


class FornostSmallTests(unittest.TestCase):
    def test_planned_designs_require_the_same_plots_and_anchors(self):
        rooms = {"10": [], "11": [], "12": []}
        old = [{"rooms": ["10", "11"], "design": "old"}, {"rooms": ["99"], "design": "other"}]
        new = [{"rooms": ["10", "11"], "design": "measured"}]
        self.assertEqual(f.with_planned_designs(old, new, rooms), new)
        self.assertEqual(old[0]["design"], "old")
        for changed in ([], new + new, [{"rooms": ["11", "10"], "design": "moved"}],
                        [{"rooms": ["10", "12"], "design": "different"}]):
            with self.assertRaises(ValueError):
                f.with_planned_designs(old, changed, rooms)

    def test_assets_match_sources_and_fit_the_bed(self):
        self.assertEqual(0, f.main(["--check"]))
        parts = json.loads(f.PIECES.read_text())["pieces"]
        record = parts["fornost_small"]
        paths = [record["path"], *record["lod"]]
        previous = float("inf")
        for path, limit in zip(paths, f.LIMITS, strict=True):
            doc, verts, normals, indices = geometry(ROOT / path.removeprefix("res://"))
            self.assertEqual(len(doc["meshes"]), 1)
            self.assertEqual([m["name"] for m in doc["materials"]], ["HavensSmall", small_ground.MATERIAL])
            self.assertLessEqual(len(indices), limit)
            self.assertLess(len(indices), previous)
            previous = len(indices)
            self.assertGreater(float(min(verts[:, 1])), -0.15)
            self.assertLessEqual(max(abs(verts[:, 0])), record["gem"]["size"][0] / 2)
            self.assertLessEqual(-min(f.drawn(verts)[:, 2]), record["gem"]["size"][1] / 2)
            self.assertLess(f.drawn(verts)[:, 2].max(), f.APPROACH[0][1] + f.APPROACH[0][2])
            self.assertTrue(np.all(np.isfinite(verts)))
            points = verts[indices]
            cross = np.cross(points[:, 1] - points[:, 0], points[:, 2] - points[:, 0])
            self.assertTrue(np.all(np.einsum("ij,ij->i", cross, normals[indices].sum(axis=1)) > 0.0))
        _, verts, _, _ = geometry(ROOT / record["path"].removeprefix("res://"))
        np.testing.assert_allclose(np.ptp(verts, axis=0), [record["whole"][axis] for axis in ("width", "height", "depth")], atol=0.001)

    def test_world_gate_is_the_existing_double_leaf_way(self):
        gems = f.load(ROOT / GEMS_HAND)["gems"]
        row = next(g for g in gems if g.get("space") == f.SPACE)
        resolved, refused = socket_bed.resolve([row], {"mume:1685212": "3373"}, socket_bed.gem_pieces())
        self.assertFalse(refused)
        self.assertEqual(socket_fit.door_bearings(resolved[0]), [270.0])
        self.assertEqual(resolved[0]["exits"][0]["direction"], "north")
        self.assertFalse(resolved[0]["leaves"])
        gate = f.load(f.KIT / "bree_crowns.json")["gate_models"]["3373:north|3855:south"]
        self.assertEqual(gate["lift_frame"], row["space"])
        halves = sorted(resolved[0]["parts"], key=lambda part: part["at"])
        self.assertEqual([half["piece"] for half in halves], [gate["outer_pair"], gate["outer_pair"]])
        self.assertAlmostEqual(2 * f.GATE_X, sum(half["at"][0] for half in halves))
        self.assertAlmostEqual(f.GATE_X, f.load(f.PIECES)["pieces"]["fornost_small"]["gem"]["doors"][0]["at"])
        for half in halves:
            self.assertAlmostEqual(f.SOUTH, -half["at"][1])
            self.assertAlmostEqual(f.LEAF_WIDTH / 2, abs(half["at"][0] - f.GATE_X), places=4)
            self.assertLess(abs(half["at"][0] - f.GATE_X) + f.LEAF_WIDTH / 2, f.GATE_WIDTH / 2)
            self.assertLess(f.LEAF_RECORD["height"] * half["scale"], f.GATE_LINTEL)
        self.assertAlmostEqual(f.GATE_WIDTH, resolved[0]["doors"][0]["width"], places=5)
        self.assertFalse(row.get("curtain"))
        self.assertEqual(row["piece"], "fornost_small")

    def test_a_lifted_gate_hangs_where_a_steep_view_from_outside_meets_it(self):
        edges = {edge["key"]: edge for edge in f.load(WORLD / "edges.json.gz")["edges"]}
        lifted = {key: gate for key, gate in f.load(f.KIT / "bree_crowns.json")["gate_models"].items() if "lift_frame" in gate}
        self.assertTrue(lifted)
        for key, gate in lifted.items():
            wall, opening = city_ring.course_wall(None)[3], edges[key]["doorway"]["opening"]["height"]
            self.assertGreater(wall, gate["at"], key)
            self.assertLess(wall - gate["at"], opening / 4, key)

    def test_closed_and_swinging_gate_leaves_fit_the_reserved_clearance(self):
        town = next(g for g in f.load(ROOT / GEMS_HAND)["gems"] if g.get("space") == f.SPACE)
        left, inside, right, outside = f.GATE_SWEEP
        for half in town["parts"]:
            record = f.load(f.PIECES)["pieces"][half["piece"]]
            width = record["width"] * half["scale"]
            thickness = record["depth"] * half["scale"] / 2
            x, north = half["at"]
            sign = math.copysign(1.0, x - f.GATE_X)
            hinge = x + sign * width / 2
            for angle in range(81):
                theta = math.radians(angle)
                for distance in (0.0, width):
                    for across in (-thickness, thickness):
                        swept_x = hinge - sign * distance * math.cos(theta) + sign * across * math.sin(theta)
                        swept_z = -north - distance * math.sin(theta) + across * math.cos(theta)
                        self.assertGreater(swept_x, left)
                        self.assertLess(swept_x, right)
                        self.assertGreater(swept_z, inside)
                        self.assertLess(swept_z, outside)
        low = np.array([left, f.GROUND_LIFT, inside]) + 0.00001
        high = np.array([right, f.LEAF_HEIGHT, outside]) - 0.00001
        record = f.load(f.PIECES)["pieces"]["fornost_small"]
        for path in [record["path"], *record["lod"]]:
            _, verts, _, indices = geometry(ROOT / path.removeprefix("res://"))
            triangles = f.drawn(verts[indices])
            overlaps = np.all(triangles.max(axis=1) > low, axis=1) & np.all(triangles.min(axis=1) < high, axis=1)
            self.assertFalse(np.any(overlaps), path)

    def test_ground_and_approach_are_lifted_above_the_bed(self):
        record = f.load(f.PIECES)["pieces"]["fornost_small"]
        for path in [record["path"], *record["lod"]]:
            _, verts, normals, indices = geometry(ROOT / path.removeprefix("res://"))
            heights = verts[indices][:, :, 1]
            upward = np.all(normals[indices][:, :, 1] > 0.99, axis=1)
            at_bed = np.all(np.abs(heights) < 0.00001, axis=1)
            raised = np.all(np.abs(heights - f.GROUND_LIFT) < 0.00001, axis=1)
            self.assertFalse(np.any(at_bed & upward), path)
            self.assertTrue(np.any(raised & upward), path)

    def test_the_paved_road_runs_from_the_real_one_to_the_gate(self):
        if not (WORLD / "surface.json").is_file():
            self.skipTest("no baked world")
        record, baked = f.load(f.PIECES)["pieces"]["fornost_small"], small_ground.socket_row(WORLD, f.GEM)
        if waits_for_bake(gem_row(f.GEM), baked):
            self.skipTest("the shipped land is older than the town's row: it waits for the next bake")
        self.assertTrue(baked_as_told(gem_row(f.GEM), baked), baked)
        heights, (east, north) = small_ground.load_world_height_fine(WORLD), stands_at(gem_row(f.GEM))

        def land(x: float, z: float) -> float:
            return small_ground.sample_world_height(heights, (east + x) / small_ground.CELL, (north - z) / small_ground.CELL) - baked["level"]
        for path, above in zip([record["path"], *record["lod"]], (0.13, 0.15, 0.27), strict=True):
            _, verts, _, indices = geometry(ROOT / path.removeprefix("res://"))
            corners = f.drawn(verts[indices])
            corners = corners[np.all(corners[:, :, 2] > f.SOUTH + 0.01, axis=1)]
            spots = small_ways.curved(f.APPROACH, 0.2)
            for i, share in ((i, share) for i in range(len(spots)) for share in (-0.8, -0.45, 0.0, 0.45, 0.8)):
                x, z = spots[i][:2] + f.small_approach.side_of(spots, i) * spots[i][2] * share
                if z < f.BED + 0.1 or z > f.APPROACH[0][1] - 0.4:
                    continue
                a, b, c = (corners[:, k, :] for k in range(3))
                whole = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
                kept = np.abs(whole) > 1e-9
                a, b, c, whole = a[kept], b[kept], c[kept], whole[kept]
                second = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (z - a[:, 2]) * (c[:, 0] - a[:, 0])) / whole
                third = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / whole
                under = (second >= -1e-6) & (third >= -1e-6) & (second + third <= 1.0 + 1e-6)
                self.assertTrue(under.any(), (path, x, z, "the road has a hole"))
                top = (a[:, 1] + second * (b[:, 1] - a[:, 1]) + third * (c[:, 1] - a[:, 1]))[under].max()
                self.assertGreater(top, land(x, z), (path, x, z, "the road lies under the land"))
                self.assertLess(top, land(x, z) + above, (path, x, z, "the road floats"))

    def test_the_castle_and_its_tower_stand_beside_the_town_as_one_picture(self):
        town, castle = gem_row(f.GEM), gem_row("gem.fornost-old-castle")
        records = f.load(f.PIECES)["pieces"]
        _, verts, _, _ = geometry(ROOT / records["fornost_small"]["path"].removeprefix("res://"))
        east = stands_at(town)[0]
        west_wall = east + float(f.drawn(verts)[:, 0].min())
        castle_side = stands_at(castle)[0] + castle["size"][0] / 2.0
        self.assertGreaterEqual(west_wall, castle_side)
        self.assertLessEqual(west_wall - castle_side, small_ground.CELL / 2)
        town_bed = east - records["fornost_small"]["gem"]["size"][0] / 2.0 - socket_bed.BORDER
        self.assertGreaterEqual(town_bed, castle_side + socket_bed.BORDER)
        self.assertLess(abs(east + f.APPROACH[0][0] - 218 * small_ground.CELL), small_ground.CELL / 2)
        tower = next(p for p in castle["parts"] if p["piece"] == "fr1128_citadel_tower")
        tall = records[tower["piece"]]["height"] * tower["scale"]
        self.assertLessEqual(tall, 2.5 * records["fornost_small"]["height"])
        self.assertGreater(tall, records["fornost_small"]["height"])
        self.assertLess(castle["size"][0], records["fornost_small"]["width"])

    def test_no_gem_part_hangs_over_the_land(self):
        if not (WORLD / "surface.json").is_file():
            self.skipTest("no baked world")
        heights = small_ground.load_world_height_fine(WORLD)
        rows = {row["id"]: row for row in f.load(ROOT / GEMS_HAND)["gems"]}
        pieces, boxes = gem_layout.pieces(), f.load(STAND_INS)["models"]
        hanging, seen, waiting = {}, set(), set()
        for baked in f.load(WORLD / "surface.json")["sockets"]["list"]:
            row = rows.get(baked["id"])
            if not row or not baked.get("drawn"):
                continue
            if waits_for_bake(row, baked):
                waiting.add(row["id"])
                continue
            for part in stood_parts(row, baked, pieces):
                record = pieces.get(part["piece"])
                box = record and boxes.get(record["path"])
                if not box or box[0] in SPANNING:
                    continue
                seen.add(row["id"])
                gap = foot_over_land(part, baked, record, box, lambda x, y: small_ground.sample_world_height(heights, x, y))
                share = float((gap > FOOT_LIFT).mean())
                key = row["id"], part["piece"], tuple(part["at"])
                if share > HANGING_SHARE and key not in KNOWN_HANGING:
                    hanging[key] = round(share, 2), round(float(gap.max()), 2)
        self.assertEqual({}, hanging)
        self.assertIn("gem.fornost-old-castle", seen | waiting)
        if waiting:
            self.skipTest("the shipped land is older than the rows of %s: they wait for the next bake" % ", ".join(sorted(waiting)))

    def test_the_castle_deck_runs_from_the_gate_over_the_dike(self):
        row, boxes, pieces = gem_row("gem.fornost-old-castle"), f.load(STAND_INS)["models"], gem_layout.pieces()
        parts = {part["piece"]: part for part in row["parts"]}
        gate, deck = parts["fr1128_old_castle_gate"], parts["single_rope_bridge_mossy"]
        reach = {part["piece"]: boxes[pieces[part["piece"]]["path"]][2][2] * part["scale"] / 2.0 for part in (gate, deck)}
        between = deck["at"][1] - reach[deck["piece"]] - (gate["at"][1] + reach[gate["piece"]])
        self.assertTrue(-0.05 <= between <= 0.15, between)
        if not (WORLD / "surface.json").is_file():
            self.skipTest("no baked world")
        heights = small_ground.load_world_height_fine(WORLD)
        record, baked = pieces[deck["piece"]], small_ground.socket_row(WORLD, row["id"])
        if waits_for_bake(row, baked):
            self.skipTest("the shipped land is older than the castle's row: it waits for the next bake")
        self.assertTrue(baked_as_told(row, baked), baked)
        gap = foot_over_land(deck, baked, record, boxes[record["path"]], lambda x, y: small_ground.sample_world_height(heights, x, y))
        along = gap.reshape(41, 41).mean(axis=1)
        self.assertLess(max(along[0], along[-1]), 0.4)
        self.assertGreater(along[20], 1.0)

    def test_the_icon_keeps_its_outline_when_the_town_shares_the_minas_approach(self):
        plan = f.load(f.ICON_PLAN)
        rows = {"17856": [217.5, -13.5, 1, 1, 3], "116184": [223.0, -5.5, 0.5, 1, 0], "116914": [223.5, -8.1875, 5, 0.375, 0],
                "116915": [228.5, -8.5, 1, 1, 0], "116913": [222.5, -8.5, 1, 1, 0]}
        drawn = f.icon_rooms(rows, plan)
        self.assertEqual(set(drawn), {"116184", "116913", "17856"})
        self.assertEqual(drawn["17856"][4], 2)
        self.assertEqual(rows["17856"][4], 3)
        self.assertEqual(f.centre(drawn["116184"]), (225.0, -5.0))
        self.assertEqual(drawn["116913"], rows["116913"])
        self.assertEqual(rows["116184"][2], 0.5)

    def test_ring_leaves_the_stated_cliff_unwalled(self):
        course, = f.load(f.ICON_PLAN)["ring_course"]
        cliff, = f.ring_course.cliff_segments(course)
        entry = (217.0, -13.5)
        town = {"entry": entry, "courses": [course], "cuts": [("3855", entry, "stone")]}
        builder = f.MeshBuilder()
        f.add_ring(builder, town, 0)
        mid = tuple((a + b) / 2 for a, b in zip(cliff["a"], cliff["b"], strict=True))
        px, pz = f.point(town, mid)
        vertices = np.asarray(builder.verts)
        distance = np.hypot(vertices[:, 0] + px, vertices[:, 2] + pz)
        self.assertGreater(distance.min(), 0.6)
        gate = next(w for w in f.ring_course.wall_segments(course) if f.gate_spans(town, w))
        start, end, room = f.gate_spans(town, gate)[0]
        self.assertEqual("3855", room)
        self.assertAlmostEqual(f.GATE_WIDTH, end - start)


if __name__ == "__main__":
    unittest.main()
