from __future__ import annotations

import dataclasses
import itertools
import json
import math
import tempfile
import unittest
from pathlib import Path
from typing import ClassVar

import numpy as np

from bake.edges import doorway_openings
from bake.room_rules import wall_kits
from bake.room_rules.side_records import plot_house
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab import block_roof as B
from tools.house_lab import elven_homes, elven_roofs, hedge_parts, part_mesh, past_walls, ring_parts
from tools.house_lab import flight as L
from tools.house_lab import hull as H

ROOT = Path(__file__).resolve().parents[1]
CAP = 2600
LEAF_CAP = 600
ROCK = "cavekit/gate"


def gates(kit: str, piece: str) -> list[str]:
    row = wall_kits.row(kit)
    return sorted({wall_kits.kit_file(own) for own in [row["files"][piece], *row.get("variants", {}).get(piece, [])]})


def hewn_kits() -> list[str]:
    return [kit for kit in wall_kits.kits() if wall_kits.has_piece(kit, "gate_hewn")]


def own_gates() -> list[str]:
    return sorted({file for kit in hewn_kits() for file in gates(kit, "gate_hewn")})


class WideDoorways(unittest.TestCase):
    def test_a_hall_that_gets_carved_walls_keeps_the_width_of_its_rock_doorways(self):
        rock = doorway_openings.of(ROCK)
        for kit in hewn_kits():
            for file in gates(kit, "gate_hewn"):
                opening = doorway_openings.of(file)
                self.assertGreaterEqual(opening["width"], rock["width"], file)
                self.assertGreaterEqual(opening["height"], rock["height"], file)
                self.assertIn(opening["shape"], (rock["shape"], doorway_openings.STEPPED), file)

    def test_a_doorway_stands_as_high_as_the_wall_beside_it(self):
        for kit in hewn_kits():
            _, wall = part_mesh.bounds(part_mesh.read(ROOT / "assets" / (wall_kits.kit_file(wall_kits.row(kit)["files"]["wall"]) + ".glb")))
            for file in gates(kit, "gate_hewn"):
                low, high = part_mesh.bounds(part_mesh.read(ROOT / "assets" / (file + ".glb")))
                self.assertAlmostEqual(float(high[1]), float(wall[1]), delta=0.02, msg=file)
                self.assertAlmostEqual(float(low[1]), 0.0, delta=0.005, msg=file)
                self.assertTrue(np.allclose(low[[0, 2]], -high[[0, 2]], atol=0.01), file)

    def test_modelled_doorways_are_closed_outward_and_within_their_cap(self):
        self.assertTrue(own_gates())
        for file in own_gates():
            mesh = part_mesh.read(ROOT / "assets" / (file + ".glb"))
            self.assertEqual(part_mesh.open_edges(mesh), 0, file)
            self.assertEqual(part_mesh.turned_away(mesh), 0, file)
            self.assertLessEqual(part_mesh.triangles(mesh), CAP, file)
            for each in mesh:
                self.assertTrue(np.allclose(np.linalg.norm(each["normals"], axis=1), 1.0, atol=1e-3), file)


class LeavesOfWideDoorways(unittest.TestCase):
    def made_for(self):
        rows = {(kit, gate): leaf for kit in wall_kits.kits() for gate, leaf in wall_kits.row(kit).get("gate_leaves", {}).items()}
        self.assertTrue(rows)
        return rows

    def test_a_leaf_made_for_a_gate_fills_it_unstretched(self):
        for (kit, gate), leaf in self.made_for().items():
            hung = 2 if leaf["pair"] else 1
            for file in gates(kit, gate):
                opening = doorway_openings.of(file)
                self.assertAlmostEqual(leaf["size"][0] * hung, opening["width"], delta=0.02, msg=file)
                self.assertAlmostEqual(leaf["size"][1], opening["height"], delta=0.02, msg=file)

    def test_its_model_is_closed_outward_as_large_as_its_row_and_light(self):
        for leaf in self.made_for().values():
            mesh = part_mesh.read(ROOT / "assets" / (wall_kits.kit_file(leaf["file"]) + ".glb"))
            low, high = part_mesh.bounds(mesh)
            self.assertTrue(np.allclose(high - low, leaf["size"], atol=0.01), leaf["file"])
            self.assertAlmostEqual(float(low[1]), 0.0, delta=0.005, msg=leaf["file"])
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), leaf["file"])
            self.assertLessEqual(part_mesh.triangles(mesh), LEAF_CAP, leaf["file"])


LOOKS = json.loads((ROOT / "data" / "house_kit" / "elven_looks.json").read_text(encoding="utf-8"))
PARTS = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))
SHAPES = {name: (B.Profile(**shape["profile"]), elven_roofs.finish_of(LOOKS, shape, "")) for name, shape in LOOKS["shapes"].items()}
BLOCKS = {
    "one": [(0, 0)], "row": [(0, 0), (1, 0), (2, 0)], "corner": [(0, 0), (0, 1), (0, 2), (1, 0)], "tee": [(0, 0), (1, 0), (2, 0), (1, 1)],
    "square": [(0, 0), (1, 0), (0, 1), (1, 1)], "ring": [(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)],
    "cross": [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)],
}


def planned(spots: list[tuple[int, int]], shape: str, houses: dict[str, str] | None = None) -> dict[str, list[dict]]:
    cells = [B.Cell(f"{x}:{y}", x, y) for x, y in spots]
    held = B.covers(cells, set(), None, houses)
    inner = B.inner_corners(held)
    return {c.cell.key: B.rows_of(c, *SHAPES[shape], inner[c.cell.key]) for c in held}


def standing(rows: list[dict], side: str) -> list[dict]:
    return [r for r in rows if r["part"] == "gable" and r["key"].split("/")[1].startswith(side)]


def compile_solids(raw: list[tuple[list, list]]) -> list[tuple[tuple[float, float, float, float], list]]:
    compiled = []
    for points, faces in raw:
        compiled_faces = []
        smin_x = smin_z = math.inf
        smax_x = smax_z = -math.inf
        for face in faces:
            ring = [points[i] for i in face]
            flat = H.ccw([(p[0], p[2]) for p in ring])
            if abs(H.area(flat)) < 1e-4:
                continue
            xs = [p[0] for p in flat]
            zs = [p[1] for p in flat]
            fmin_x, fmax_x = min(xs) - 1e-6, max(xs) + 1e-6
            fmin_z, fmax_z = min(zs) - 1e-6, max(zs) + 1e-6
            a, b, c = ring[0], ring[1], ring[2]
            ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
            vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
            nx = uy * vz - uz * vy
            ny = uz * vx - ux * vz
            nz = ux * vy - uy * vx
            compiled_faces.append((fmin_x, fmax_x, fmin_z, fmax_z, flat, a[0], a[1], a[2], nx / ny, nz / ny))
            if fmin_x < smin_x:
                smin_x = fmin_x
            if fmax_x > smax_x:
                smax_x = fmax_x
            if fmin_z < smin_z:
                smin_z = fmin_z
            if fmax_z > smax_z:
                smax_z = fmax_z
        if compiled_faces:
            compiled.append(((smin_x, smax_x, smin_z, smax_z), compiled_faces))
    return compiled


def sheets(block: dict[str, list[dict]]) -> list:
    out = []
    for key, rows in block.items():
        x, y = (int(v) * CELL_UNITS for v in key.split(":"))
        for row in rows:
            if row["part"] != "roof_plane":
                continue
            points = [[p[0] + row["origin"][0] + x, p[1] + row["origin"][1], p[2] + row["origin"][2] - y] for p in row["points"]]
            out.append((points, row["faces"]))
    return compile_solids(out)


def tops(solids: list, x: float, z: float) -> list[float]:
    found = []
    for (smin_x, smax_x, smin_z, smax_z), faces in solids:
        if x < smin_x or x > smax_x or z < smin_z or z > smax_z:
            continue
        best = None
        for fmin_x, fmax_x, fmin_z, fmax_z, flat, ax, ay, az, kx, kz in faces:
            if x < fmin_x or x > fmax_x or z < fmin_z or z > fmax_z or not H.contains(flat, x, z, -1e-6):
                continue
            height = ay - (kx * (x - ax) + kz * (z - az))
            best = height if best is None else max(best, height)
        if best is not None:
            found.append(float(best))
    return found


class BlockRoofs(unittest.TestCase):
    blocks: ClassVar[dict[tuple[str, str], dict[str, list[dict]]]]
    block_solids: ClassVar[dict[tuple[str, str], list]]
    written: ClassVar[dict]

    @classmethod
    def setUpClass(cls):
        cls.blocks = {(shape, name): planned(spots, shape) for shape in SHAPES for name, spots in BLOCKS.items()}
        cls.block_solids = {key: sheets(block) for key, block in cls.blocks.items()}
        cls.written = json.loads((ROOT / "data" / "house_kit" / "elven_roofs.json").read_text(encoding="utf-8"))

    def test_every_spot_of_a_joined_block_lies_under_one_sheet_at_the_height_of_its_neighbours(self):
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            solids = self.block_solids[(shape, name)]
            held = set(spots)
            for x, y in spots:
                for at in ((-7.3, -7.1), (-7.1, 7.4), (7.33, -7.13), (7.13, 7.07), (0.4, 0.3), (-0.3, 5.3), (5.2, -0.4), (-5.1, 0.3), (3.3, 3.1), (-3.3, 3.6), (0.2, -7.9)):
                    px, pz = x * CELL_UNITS + at[0], -y * CELL_UNITS + at[1]
                    found = tops(solids, px, pz)
                    self.assertEqual(len(found), 1, (shape, name, x, y, at, found))
                for side, (dx, dz) in B.SIDES.items():
                    if (x + dx, y - dz) not in held:
                        continue
                    for v in (-7.5, -4.2, 0.6, 3.7, 7.6):
                        near = [tops(solids, x * CELL_UNITS + dx * r + abs(dz) * v, -y * CELL_UNITS + dz * r + abs(dx) * v) for r in (7.999, 8.001)]
                        self.assertEqual([len(n) for n in near], [1, 1], (shape, name, x, y, side, v))
                        self.assertAlmostEqual(near[0][0], near[1][0], delta=0.03, msg=(shape, name, x, y, side, v))

    def test_the_strips_of_a_slope_share_their_edges_with_no_step_and_no_gap(self):
        roofs = {f"{part}/{key}": roof["placements"] for part in ("roofs", "homes") for key, roof in self.written[part].items()}
        for (shape, name), block in self.blocks.items():
            roofs.update({f"{shape}/{name}/{key}": rows for key, rows in block.items()})
        joints = 0
        for name, rows in roofs.items():
            solids = sheets({"0:0": rows})
            for fall, (dx, dz) in B.SIDES.items():
                ends: dict[int, dict[str, set]] = {}
                for row in (r for r in rows if r["part"] == "roof_plane" and r["key"].startswith(f"roof/{fall}-")):
                    strip = int(row["key"].split("-")[1])
                    spots_of = [tuple(a + b for a, b in zip(p, row["origin"], strict=True)) for p in row["points"]]
                    down = [round(p[0] * dx + p[2] * dz, 6) for p in spots_of]
                    for end, at in (("near", min(down)), ("far", max(down))):
                        edge = [p for p, d in zip(spots_of, down, strict=True) if d == at]
                        ends.setdefault(strip, {"near": set(), "far": set()})[end].add((at, round(max(p[1] for p in edge), 6)))
                        middle = [(min(p[i] for p in edge) + max(p[i] for p in edge)) / 2 for i in range(3)]
                        if (end == "near" and strip == 0) or max(p[2 if dx else 0] for p in edge) - min(p[2 if dx else 0] for p in edge) < 0.1:
                            continue
                        inward = 0.001 if end == "near" else -0.001
                        self.assertEqual(len(tops(solids, middle[0] + dx * inward, middle[2] + dz * inward)), 1, (name, row["key"], end))
                for strip, held in ends.items():
                    if strip + 1 in ends:
                        joints += 1
                        self.assertEqual(held["far"], ends[strip + 1]["near"], (name, fall, strip))
                        self.assertEqual(len(held["far"]), 1, (name, fall, strip))
        self.assertGreater(joints, 1000)

    def test_a_roof_meets_its_wall_all_round(self):
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            held = set(spots)
            for key, rows in self.blocks[(shape, name)].items():
                x, y = (int(v) for v in key.split(":"))
                for side, (dx, dz) in B.SIDES.items():
                    if (x + dx, y - dz) in held:
                        continue
                    closed = [r for r in rows if r["part"] in ("eave_run", "gable") and r["key"].split("/")[1].startswith(side)]
                    self.assertTrue(closed, (shape, name, key, side))
                    low = min(r["origin"][1] - r["size"][1] / 2 for r in closed)
                    self.assertLessEqual(low, SHAPES[shape][0].wall_top + 1e-6, (shape, name, key, side))

    def test_a_house_ends_in_a_wall_of_its_own_where_the_next_is_another_house(self):
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            apart = planned(spots, shape, {f"{x}:{y}": f"{x}:{y}" for x, y in spots})
            as_one = planned(spots, shape, {f"{x}:{y}": "one" for x, y in spots})
            solids = sheets(apart)
            for x, y in spots:
                key = f"{x}:{y}"
                for side, (dx, dz) in B.SIDES.items():
                    if (x + dx, y - dz) not in spots:
                        continue
                    self.assertFalse(standing(as_one[key], side), (shape, name, key, side))
                    wall = [r for r in standing(apart[key], side) if max(r["size"]) > 0]
                    along = 0 if dz else 2
                    self.assertAlmostEqual(sum(r["size"][along] for r in wall), CELL_UNITS, places=2, msg=(shape, name, key, side))
                    self.assertTrue(all(abs(r["origin"][2 - along]) + r["size"][2 - along] / 2 <= CELL_UNITS / 2 + 1e-6 for r in wall), (shape, name, key, side))
                    for r in wall:
                        for px, py, pz in (p for p in r["points"] if p[1] > r["size"][1] / -2 + 0.01):
                            at = r["origin"][0] + px * 0.98 + x * CELL_UNITS, r["origin"][2] + pz * 0.98 - y * CELL_UNITS
                            gap = max(tops(solids, *at)) - r["origin"][1] - py
                            self.assertTrue(-0.02 < gap < 0.35, (shape, name, key, side, gap))

    def test_an_eave_seen_far_off_stays_under_its_tiles(self):
        for shape, (name, _spots) in itertools.product(SHAPES, BLOCKS.items()):
            block = self.blocks[(shape, name)]
            solids = self.block_solids[(shape, name)]
            for key, rows in block.items():
                x, y = (int(v) * CELL_UNITS for v in key.split(":"))
                for row in (r for r in rows if r["part"] == "eave_run"):
                    turn = math.radians(row["yaw"])
                    for px, py, pz in row["points"]:
                        px *= 0.98
                        at = row["origin"][0] + px * math.cos(turn) + pz * math.sin(turn) + x, row["origin"][2] - px * math.sin(turn) + pz * math.cos(turn) - y
                        for top in tops(solids, *at):
                            self.assertLess(row["origin"][1] + py, top, (shape, name, key, row["key"]))

    def test_runs_fit_the_parts_that_are_laid_for_them(self):
        takes = {part: spec for spec in PARTS["pieces"].values() for part in spec.get("takes", [])}
        written = self.written["roofs"].values()
        for roof in written:
            if not roof.get("clear_ceiling"):
                continue
            rows = roof["placements"]
            keys = {row["key"] for row in rows}
            width, depth = (size * CELL_UNITS for size in roof["size"])
            if all(key.startswith("glass/") for key in keys):
                dx, dz = width / round(width / 2), depth / round(depth / 2)
                spans = {"glass_frame": {(0.14, 0.22, round(depth + 0.14, 4)), (round(dx - 0.14, 4), 0.22, 0.14)},
                         "glass_pane": {(round(dx - 0.14, 4), 0.035, round(dz - 0.14, 4))}}
                self.assertEqual({row["part"] for row in rows}, set(spans))
                for row in rows:
                    self.assertEqual(row["shape"], "box")
                for part, sizes in spans.items():
                    actual = {tuple(row["size"]) for row in rows if row["part"] == part and row["shape"] == "box"}
                    self.assertEqual(actual, sizes, part)
            elif any(key.startswith("dome/") for key in keys):
                box_spans = {
                    "eave_run": {(round(width + 1.1, 4), 0.5, 0.8), (0.8, 0.5, round(depth - 0.5, 4))},
                    "spire": {(0.65, 0.36, 0.65), (0.24, 1.6, 0.24)},
                }
                self.assertEqual({row["part"] for row in rows}, set(box_spans) | {"look_eave", "glass_frame", "roof_plane"})
                for part, sizes in box_spans.items():
                    actual = {tuple(row["size"]) for row in rows if row["part"] == part and row["shape"] == "box"}
                    self.assertEqual(actual, sizes, part)
                hulls = [row for row in rows if row["shape"] == "hull"]
                self.assertEqual(len(hulls), len(rows) - 6)
                glass_hulls = [row for row in hulls if row["part"] == "roof_plane"]
                self.assertEqual(len(glass_hulls), 48)
                for row in glass_hulls:
                    self.assertEqual(row["material"], "clear_glass", row["key"])
                for row in hulls:
                    self.assertGreaterEqual(row["origin"][1], roof["wall_top"], row["key"])
                    self.assertTrue(all(v > 0.0 for v in row["size"]), row["key"])
                    self.assertLessEqual(max(abs(row["origin"][0]) + row["size"][0] * 0.5, abs(row["origin"][2]) + row["size"][2] * 0.5), max(width, depth) * 0.5 + 0.1, row["key"])
            elif any(key.startswith("oculus/") for key in keys):
                box_spans = {
                    "eave_run": {(round(width + 2.8, 4), 0.32, 1.5), (round(width + 2.8, 4), 0.32, 0.8), (1.5, 0.32, round(depth - 1.0, 4))},
                    "glass_frame": {(7.64, 0.36, 0.42), (0.42, 0.36, 6.8)},
                    "ridge_run": {(7.64, 0.1, 0.42), (0.42, 0.1, 6.8)},
                }
                self.assertEqual({row["part"] for row in rows}, set(box_spans) | {"roof_plane", "hip_run"})
                for part, sizes in box_spans.items():
                    actual = {tuple(row["size"]) for row in rows if row["part"] == part and row["shape"] == "box"}
                    self.assertEqual(actual, sizes, part)
                hulls = [row for row in rows if row["shape"] == "hull"]
                self.assertEqual(len(hulls), 8)
                self.assertFalse(any(row["material"] == "clear_glass" for row in rows))
                for row in hulls:
                    self.assertGreaterEqual(row["origin"][1], roof["wall_top"], row["key"])
                    self.assertTrue(all(v > 0.0 for v in row["size"]), row["key"])
                    self.assertLessEqual(row["origin"][2] + row["size"][2] * 0.5, depth * 0.5 + 1e-4, row["key"])
            else:
                self.fail(f"unrecognized clear_ceiling roof: {roof.get('block')}")
        plain = {shape["verge"] for shape in LOOKS["shapes"].values() if "verge" in shape} | {part for look in LOOKS["looks"].values() for part in look.get("dress", {}).get("plain", [])}
        for rows in [rows for block in self.blocks.values() for rows in block.values()] + [roof["placements"] for roof in written if not roof.get("clear_ceiling")]:
            for row in rows:
                if row["shape"] in ("box", "profile") and row["part"] not in plain:
                    low, high = takes[row["part"]]["size"]
                    self.assertTrue(all(a - 1e-3 <= v <= b + 1e-3 for a, v, b in zip(low, row["size"], high, strict=True)), row)

    def test_no_tile_comes_up_through_the_floor_of_a_room_one_storey_higher(self):
        storey = LEVEL_HEIGHT
        for shape, name in itertools.product(SHAPES, ("one", "row", "corner")):
            profile, look = SHAPES[shape]
            spots = BLOCKS[name]
            covers = B.covers([B.Cell(f"{x}:{y}", x, y) for x, y in spots], set())
            around = {(x + dx, y + dy) for x, y in spots for dx in (-1, 0, 1) for dy in (-1, 0, 1)} - set(spots)
            for ax, ay in sorted(around):
                rows = {f"{x}:{y}": [x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0] for x, y in spots}
                rows["above"] = [ax - 0.5, ay - 0.5, 1.0, 1.0, 1, 0.0]
                for c in covers:
                    self.assertEqual(elven_roofs.clear_of_floors({**rows, "above": rows["above"][:4] + [0, storey]}, c, profile), elven_roofs.clear_of_floors(rows, c, profile))
                self.assertEqual([elven_roofs.clear_of_floors({**rows, "above": rows["above"][:4] + [0, 0.0]}, c, profile) for c in covers], covers)
                self.assertEqual([elven_roofs.clear_of_floors({**rows, "above": rows["above"][:4] + [3, 0.0]}, c, profile) for c in covers], covers)
                held = [elven_roofs.clear_of_floors(rows, c, profile) for c in covers]
                inner = B.inner_corners(held)
                solids = sheets({c.cell.key: B.rows_of(c, profile, look, inner[c.cell.key]) for c in held})
                for px, pz in itertools.product((-7.9, -7.3, 0.3, 7.3, 7.9), repeat=2):
                    for top in tops(solids, ax * CELL_UNITS + px, -ay * CELL_UNITS + pz):
                        self.assertLessEqual(top, storey + 1e-6, (shape, name, ax, ay, px, pz))

    def test_an_eave_that_meets_a_higher_floor_at_its_corner_ends_at_the_corner(self):
        profile, _ = SHAPES[LOOKS["shape"]]
        cover = B.covers([B.Cell("own", 0, 0)], set())[0]
        rows = {"own": [-0.5, -0.5, 1.0, 1.0, 0, 0.0], "above": [0.5, 0.5, 1.0, 1.0, 1, 0.0]}
        held = elven_roofs.clear_of_floors(rows, cover, profile)
        self.assertEqual((held.over, held.short), (cover.over, (("north", "east"),)))

    def test_two_eaves_that_meet_a_higher_floor_at_an_outward_corner_both_run_on_to_it(self):
        cover = next(c for c in B.covers([B.Cell(f"{x}:{y}", x, y) for x, y in BLOCKS["corner"]], set()) if c.cell.key == "0:0")
        rows = {"0:0": [-0.5, -0.5, 1.0, 1.0, 0, 0.0], "above": [-1.5, -1.5, 1.0, 1.0, 1, 0.0]}
        for shape, (profile, look) in SHAPES.items():
            held = elven_roofs.clear_of_floors(rows, cover, profile)
            self.assertEqual((held.over, held.short), (cover.over, (("south", "west"), ("west", "south"))), shape)
            made = B.rows_of(held, profile, look)
            for side, axis in (("south", 0), ("west", 2)):
                runs = [r for r in made if r["key"].startswith(f"eave/{side}")]
                self.assertAlmostEqual(sum(r["size"][0] for r in runs), CELL_UNITS, places=2, msg=(shape, side, axis))
            self.assertFalse([r for r in made if r["part"] == "eave_corner"], shape)

    def test_the_lip_of_every_shape_lies_in_the_eave_that_is_laid_under_it(self):
        for shape, (profile, look) in SHAPES.items():
            for half in (CELL_UNITS / 4, CELL_UNITS / 2):
                lip = profile.height(half + profile.eave, half) - profile.wall_top
                self.assertGreater(lip, profile.thick, (shape, half))
                self.assertLess(lip, look["sizes"]["eave_run"][1], (shape, half))

    def test_a_spire_stands_on_its_ridge(self):
        low, _ = part_mesh.bounds(part_mesh.read(ROOT / "assets" / "house_parts" / "elven" / "spire.glb"))
        for shape, name in itertools.product(SHAPES, BLOCKS):
            profile, _ = SHAPES[shape]
            for row in (r for rows in self.blocks[(shape, name)].values() for r in rows if r["part"] == "spire"):
                foot = row["origin"][1] + float(low[1]) - profile.height(0.0, CELL_UNITS / 2)
                self.assertLessEqual(foot, SHAPES[shape][1]["sizes"]["ridge_run"][1] / 2, (shape, name))
                self.assertGreater(foot, -0.2, (shape, name))

    def test_every_gable_window_stands_under_the_tiles(self):
        for shape, (profile, look) in SHAPES.items():
            wide = look["sizes"]["gable_light"][0]
            for along, up, high in look["lights"]:
                roof = profile.height(math.fabs(along) + wide / 2, CELL_UNITS / 2) - profile.thick
                self.assertLess(profile.wall_top + up + high / 2, roof, (shape, along))

    def test_a_curve_never_strays_from_its_chords(self):
        half = CELL_UNITS / 2
        stops = [s * half for s in B.STEPS] + [half + 1.3]
        for profile, _ in SHAPES.values():
            for a, b in itertools.pairwise(stops):
                for k in range(1, 8):
                    t = a + (b - a) * k / 8
                    chord = profile.height(a, half) + (profile.height(b, half) - profile.height(a, half)) * k / 8
                    self.assertLess(math.fabs(chord - profile.height(t, half)), 0.05)


class Mapped:
    def __init__(self, rows: dict[str, list], capped: tuple[str, ...]):
        roof = {"culture_around": "elven"}
        self.clusters = {room: {"rooms": [room], "capped": [room in capped], "roof": roof} for room in rows if room != "9"}
        self.rooms = {room: {"stops_eave": row[8] == "roofed"} for room, row in rows.items()}

    def words(self, room: str) -> tuple[str, str]:
        return "a house", ""


def stood(x: float, y: float, storey: int, sky: str = "roofed", lift: float = 0.0) -> list:
    return [x - 0.5, y - 0.5, 1.0, 1.0, storey, lift, 1.0, "kkkk", sky]


class RoofsUnderFloors(unittest.TestCase):
    row: ClassVar[dict[str, list]] = {"1": stood(0, 0, 0), "2": stood(1, 0, 0), "3": stood(2, 0, 0)}

    def plan(self, rows: dict[str, list], shape: str, capped: tuple[str, ...] = ()) -> dict[str, dict]:
        return elven_roofs.roofs_in(Mapped(rows, capped), "space:made-up", rows, LOOKS, shape)

    def past(self, roof: dict, side: str) -> float:
        dx, dz = B.SIDES[side]
        axis = 0 if dx else 2
        return max((dx + dz) * r["origin"][axis] + r["size"][axis] / 2 for r in roof["placements"] if r["part"] in ("roof_plane", "gable", "spire") or r["key"].startswith("verge/"))

    def small(self, wide: float, deep: float, x: float, y: float, storey: int = 0, lift: float = 0.0) -> list:
        return [x - wide / 2, y - deep / 2, wide, deep, storey, lift, math.sqrt(wide * deep), "kkkk", "roofed"]

    def test_a_small_room_wears_a_roof_in_its_own_units_and_changes_no_other(self):
        for shape in SHAPES:
            rows = {**self.row, "4": self.small(1.0, 0.5, 0, 0.75)}
            alone = self.plan(rows, shape, ("4",))
            self.assertNotIn("4", alone)
            made = self.plan(rows, shape)
            self.assertEqual({room: made[room] for room in alone}, alone, shape)
            roof, tall = made["4"], math.sqrt(0.5)
            self.assertAlmostEqual(roof["tall"], tall)
            self.assertEqual(roof["size"], [1.0, 0.5])
            profile = SHAPES[shape][0]
            self.assertLess(abs(self.past(roof, "south") * tall - CELL_UNITS / 4), 0.6 * tall, (shape, "the full room beside it stops the roof"))
            self.assertGreater(self.past(roof, "north") * tall, CELL_UNITS / 4 + 0.5 * profile.eave * tall, (shape, "the open side keeps its eave"))

    def test_a_small_room_under_a_room_has_no_roof_and_one_over_it_clears_the_floor_beside(self):
        for shape in SHAPES:
            low = {"4": self.small(1.0, 0.5, 0, 0)}
            self.assertEqual(self.plan({**low, "1": stood(0, 0, 1)}, shape, ("4",)).get("4"), None)
            free = self.past(self.plan(low, shape)["4"], "north")
            held = self.past(self.plan({**low, "5": stood(0, 0.75, 1, lift=-1.5)}, shape)["4"], "north")
            self.assertLess(held, free, shape)

    def test_units_of_a_small_room_keep_what_touches_touching(self):
        rows = {"4": self.small(1.0, 0.5, 0, 0.75), "1": stood(0, 0, 0), "2": stood(0, 0, 1)}
        seen = past_walls.in_units_of(rows, "4")
        self.assertEqual(elven_roofs.touching(seen["4"], seen["1"]), elven_roofs.touching(rows["4"], rows["1"]))
        self.assertAlmostEqual(past_walls.level_of(seen["2"]), LEVEL_HEIGHT / math.sqrt(0.5), places=2)

    def test_houses_with_nothing_over_them_keep_their_roofs(self):
        for shape in SHAPES:
            self.assertEqual(set(self.plan(self.row, shape)), {"1", "2", "3"}, shape)

    def test_a_covered_house_gets_no_roof_and_the_neighbours_close_theirs(self):
        for shape, over in itertools.product(SHAPES, (stood(1, 0, 1), stood(1, 0, 0, "open", LEVEL_HEIGHT))):
            roofs = self.plan({**self.row, "9": over}, shape, ("2",))
            self.assertEqual(set(roofs), {"1", "3"}, shape)
            for room, side in (("1", "east"), ("3", "west")):
                self.assertEqual(roofs[room]["beside"], {}, (shape, room))
                closed = standing(roofs[room]["placements"], side)
                self.assertGreaterEqual(sum(r["size"][2] for r in closed), CELL_UNITS - 0.01, (shape, room))
                self.assertLessEqual(self.past(roofs[room], side), CELL_UNITS / 2 + 1e-3, (shape, room))

    def test_a_gable_beside_a_higher_room_ends_on_its_wall(self):
        for shape in SHAPES:
            roofs = self.plan({**self.row, "9": stood(-1, 0, 1, "open")}, shape)
            self.assertEqual(set(roofs), {"1", "2", "3"}, shape)
            self.assertLessEqual(self.past(roofs["1"], "west"), CELL_UNITS / 2 + 1e-3, shape)
            self.assertGreater(self.past(roofs["3"], "east"), CELL_UNITS / 2 + 0.5, shape)


def ground(x: float, y: float, sky: str = "roofed", terrain: str = "CITY", lift: float = 0.0) -> list:
    return [*stood(x, y, 0, sky, lift), terrain, "", ""]


def way(room: str, side: str, to: str, back: str, hidden: bool = True) -> dict:
    return {"faces": {f: {"room": one, "dir": facing, "exit": True, "secret": hidden, "covered": hidden} for f, one, facing in (("a", room, side), ("b", to, back))}}


class SecretHouses(unittest.TestCase):
    def test_the_houses_that_are_secret_are_those_of_the_game(self):
        sky = {"hall": "roofed", "cache": "roofed", "street": "open"}
        for case in json.loads((ROOT / "tests" / "secret_house_cases.json").read_text(encoding="utf-8")):
            ways = [{"faces": {"a": {"room": one, "far": other, "dir": side, "exit": True, "secret": bool(hidden), "covered": hidden == "covered"},
                               "b": {"room": other, "far": one, "dir": back, "exit": True, "secret": bool(behind), "covered": behind == "covered"}}}
                    for one, side, hidden, other, back, behind in case["ways"]]
            found = elven_roofs.secret_houses([["cache"]], ways, sky, lambda _room, case=case: [case["stair"]] if "stair" in case else [])
            self.assertEqual(found, [["cache"]] if case["secret"] else [], case["said"])

    def test_the_neighbours_of_a_secret_house_have_the_roofs_of_a_map_without_it(self):
        rows = {"1": stood(0, 0, 0), "2": stood(1, 0, 0), "3": stood(5, 0, 0)}
        for shape in SHAPES:
            def plan(left: dict[str, list], shape: str = shape) -> dict[str, dict]:
                return elven_roofs.roofs_in(Mapped(left, ()), "space:made-up", left, LOOKS, shape)

            roofs, bare = plan(rows), plan({room: row for room, row in rows.items() if room != "2"})
            made = elven_roofs.alone_in(rows, roofs, [["2"]], plan)
            self.assertEqual(set(made), {"1"}, shape)
            self.assertEqual([variant["without"] for variant in made["1"]], [["2"]], shape)
            merged = {**roofs["1"], **{field: value for field, value in made["1"][0].items() if field != "without"}}
            self.assertEqual(merged, bare["1"], shape)
            self.assertEqual(elven_roofs.alone_in(rows, roofs, [], plan), {}, shape)


def home(x: float, y: float, storey: int = 0, door: str = "south", form: str = "street", **said) -> elven_homes.Home:
    return elven_homes.Home(stood(x, y, storey), "", door, said.get("open", False), said.get("lone", False), form, said.get("rise", 0.0))


class LegendHomes(unittest.TestCase):
    said: ClassVar[dict] = LOOKS["homes"]

    def plan(self, homes: dict[str, elven_homes.Home], rows: dict[str, list] | None = None) -> dict[str, dict]:
        every = {**(rows or {}), **{room: held.row for room, held in homes.items()}}
        return elven_roofs.roofs_in(Mapped(rows or {}, ()), "space:made-up", every, LOOKS, "", homes)

    def solids(self, homes: dict[str, elven_homes.Home]) -> list[tuple[list, list]]:
        spots = {room: ":".join(str(round(held.row[i] + 0.5)) for i in (0, 1)) for room, held in homes.items()}
        return sheets({spots[room]: roof["placements"] for room, roof in self.plan(homes).items()})

    def formed(self, homes: dict[str, elven_homes.Home], salt: str = "") -> dict[str, elven_homes.Home]:
        return elven_homes.with_forms(homes, {room: f"mume:{salt}{room}" for room in homes}, self.said)

    def test_a_home_keeps_its_form_when_the_rooms_are_numbered_anew(self):
        homes = {str(at): home(3 * at, 0) for at in range(1, 9)}
        moved = {str(100 - at): homes[str(at)] for at in range(1, 9)}
        keys = {room: f"mume:{room}" for room in homes}
        first = elven_homes.with_forms(homes, keys, self.said)
        again = elven_homes.with_forms(moved, {str(100 - int(room)): key for room, key in keys.items()}, self.said)
        self.assertEqual([first[str(at)][-2:] for at in range(1, 9)], [again[str(100 - at)][-2:] for at in range(1, 9)])

    def test_homes_apart_wear_every_form_and_height(self):
        made = self.formed({str(at): home(3 * at, 0) for at in range(1, 41)}).values()
        self.assertEqual({held.form for held in made}, set(self.said["forms"]))
        self.assertEqual({held.rise for held in made}, set(self.said["rises"]))

    def test_homes_wall_to_wall_never_wear_one_form(self):
        for salt in map(str, range(12)):
            made = self.formed({"1": home(0, 0), "2": home(1, 0), "3": home(2, 0)}, salt)
            self.assertNotEqual(made["1"].form, made["2"].form, salt)
            self.assertNotEqual(made["2"].form, made["3"].form, salt)

    def test_every_form_has_the_gables_it_names(self):
        for door in B.SIDES:
            along = {side for side in B.SIDES if side not in (door, B.FACING[door])}
            self.assertEqual(set(elven_homes.gables_of("street", door)), along)
            self.assertEqual(set(elven_homes.gables_of("front", door)), set(B.SIDES) - along)
            self.assertEqual(set(elven_homes.gables_of("wing", door)), along | {door})
            self.assertEqual(elven_homes.gables_of("hipped", door), (door,))

    def test_every_form_and_height_closes_and_keeps_its_windows_under_the_tiles(self):
        for form, rise, door in itertools.product(self.said["forms"], self.said["rises"], B.SIDES):
            solids = self.solids({"1": home(0, 0, door=door, form=form, rise=rise)})
            for px, pz in itertools.product((-7.3, -3.1, 0.3, 3.2, 7.5), (-7.1, -2.9, 0.5, 3.6, 7.4)):
                self.assertEqual(len(tops(solids, px, pz)), 1, (form, rise, door, px, pz))
        profile, look = SHAPES[LOOKS["shape"]]
        for rise in self.said["rises"]:
            own = dataclasses.replace(profile, rise=rise)
            for along, up, high in look["lights"]:
                self.assertLess(own.wall_top + up + high / 2, own.height(math.fabs(along) + look["sizes"]["gable_light"][0] / 2, CELL_UNITS / 2) - own.thick, (rise, along))

    def test_a_slope_counts_its_courses_and_its_weather_over_the_whole_fall(self):
        for form in self.said["forms"]:
            planes = [row for row in self.plan({"1": home(0, 0, form=form)})["1"]["placements"] if row["part"] == "roof_plane"]
            slopes = {}
            for row in planes:
                slopes.setdefault((row["key"].split("/")[1].split("-")[0]), []).append(row)
            self.assertEqual(any("valley" in row["fall"] for row in planes), form == "wing")
            for rows in slopes.values():
                self.assertEqual(len({(round(row["origin"][1] + row["fall"]["eave"], 3), round(row["origin"][1] + row["fall"]["ridge"], 3)) for row in rows}), 1)
                steps = {int(row["key"].split("-")[1]): row for row in rows}
                for i, row in steps.items():
                    self.assertGreaterEqual(max(p[1] for p in row["points"]), row["fall"]["eave"])
                    if i + 1 in steps:
                        self.assertGreater(steps[i + 1]["fall"]["run"], row["fall"]["run"])

    def test_two_homes_wall_to_wall_share_a_ridge_or_close_their_ends(self):
        roofs = self.plan({"1": home(0, 0), "2": home(1, 0)})
        self.assertEqual((roofs["1"]["beside"], roofs["2"]["beside"]), ({"east": "2"}, {"west": "1"}))
        apart = self.plan({"1": home(0, 0), "2": home(1, 0, lone=True)})
        for room, side in (("1", "east"), ("2", "west")):
            self.assertEqual(apart[room]["beside"], {})
            self.assertGreaterEqual(sum(row["size"][2] for row in standing(apart[room]["placements"], side)), CELL_UNITS - 0.01)

    def test_no_roof_runs_past_the_corner_of_a_home_that_touches_it_there(self):
        for one, other in itertools.product(self.said["forms"], repeat=2):
            solids = self.solids({"1": home(0, 0, form=one, rise=0.9), "2": home(1, 1, form=other, rise=0.68)})
            for px, pz in [*itertools.product((8.1, 8.6, 9.2), (-8.2, -8.7, -9.1)), *itertools.product((6.8, 7.4, 7.9), (-6.7, -7.3, -7.8))]:
                self.assertEqual(len(tops(solids, px, pz)), 1, (one, other, px, pz))

    def test_a_home_under_a_room_has_walls_and_no_roof(self):
        self.assertEqual(self.plan({"1": home(0, 0)}, {"5": stood(0, 0, 1)})["1"]["placements"], [])
        self.assertTrue(self.plan({"1": home(0, 0)}, {"5": stood(0, 0, 4)})["1"]["placements"])

    def test_a_room_has_its_roof_back_where_the_home_over_it_is_unknown(self):
        homes = {"1": home(0, 0, 1, lone=True)}
        rows = {"5": stood(0, 0, 0)}
        every = {**rows, "1": homes["1"].row}

        def plan(left: dict[str, list]) -> dict[str, dict]:
            return elven_roofs.roofs_in(Mapped(rows, ()), "space:made-up", left, LOOKS, "", homes)

        roofs = plan(every)
        self.assertEqual(roofs["5"]["placements"], [])
        alone = elven_roofs.alone_in(every, roofs, [["1"]], plan)
        self.assertEqual([variant["without"] for variant in alone["5"]], [["1"]])
        self.assertEqual(alone["5"][0]["placements"], self.plan({}, rows)["5"]["placements"])

    def test_every_mix_of_unknown_homes_has_its_own_roof_and_the_most_unknown_comes_first(self):
        homes = {"1": home(0, 0, lone=True), "2": home(1, 0), "3": home(2, 0, lone=True)}
        every = {room: held.row for room, held in homes.items()}

        def plan(left: dict[str, list]) -> dict[str, dict]:
            return elven_roofs.roofs_in(Mapped({}, ()), "space:made-up", left, LOOKS, "", homes)

        alone = elven_roofs.alone_in(every, plan(every), [["1"], ["3"]], plan)
        self.assertEqual([variant["without"] for variant in alone["2"]], [["1", "3"], ["1"], ["3"]])

    def test_a_garden_under_the_sky_has_walls_and_no_roof(self):
        self.assertEqual(self.plan({"1": home(0, 0, open=True)})["1"]["placements"], [])


class PaintedDoors(unittest.TestCase):
    around: ClassVar[dict[str, list]] = {"1": ground(0, 0), "12": ground(0, 1, "open"), "13": ground(1, 0, "open"), "14": ground(0, -1, "open"), "15": ground(-1, 0, "open")}
    hidden: ClassVar[dict[str, dict]] = {side: way("1", side, to, back) for side, to, back in (("north", "12", "south"), ("east", "13", "west"), ("south", "14", "north"), ("west", "15", "east"))}
    keys = tuple(f"mume:{at}" for at in range(30))

    def painted(self, rows: dict, ways: list[dict], key: str = "mume:1", blocks: dict[str, str] | None = None, clusters: tuple = ()) -> dict[str, str]:
        frames = {"space:made-up": {"rooms": rows}}
        roofs = {room: {"family": "elven", "block": block, "frame": "space:made-up"} for room, block in (blocks or {"1": "1"}).items()}
        made = elven_roofs.house_table(roofs, elven_roofs.columns_of(list(clusters), roofs, frames), frames, ways, dict.fromkeys(rows, key))
        for house in made.values():
            self.assertEqual(sum("painted" in made[room] for room in house["rooms"]), 1)
        return {room: house["painted"] for room, house in made.items() if "painted" in house}

    def test_the_side_is_the_houses_own_wherever_the_hidden_way_is(self):
        seen = set()
        for key in self.keys:
            found = {self.painted(self.around, [hidden], key)["1"] for hidden in self.hidden.values()}
            self.assertEqual(len(found), 1, key)
            seen |= found
        self.assertEqual(seen, set(self.hidden), "every side is some house's, so the hidden side is too")

    def test_only_a_house_whose_every_way_out_is_hidden_has_one(self):
        seen = way("1", "west", "15", "east", hidden=False)
        self.assertEqual(self.painted(self.around, []), {})
        self.assertEqual(self.painted(self.around, [self.hidden["south"], seen]), {})

    def test_a_hidden_door_its_own_words_name_is_never_painted_shut(self):
        for names, painted in ((("a",), False), (("a", "b"), False), (("b",), False), ((), True)):
            door = way("1", "north", "12", "south")
            for face in names:
                door["faces"][face]["covered"] = False
            if names == ("b",):
                door["faces"]["b"]["room"], door["faces"]["a"]["room"] = "1", "12"
                door["faces"]["b"]["dir"], door["faces"]["a"]["dir"] = "north", "south"
            for ways in ([door], [door, self.hidden["south"]]):
                self.assertEqual(bool(self.painted(self.around, ways)), painted, (names, len(ways)))
        street = way("1", "north", "12", "south")
        street["faces"]["b"]["covered"] = False
        self.assertTrue(self.painted(self.around, [street]), "a door the street's words alone name is not the house's own")

    def test_it_faces_a_street_before_any_other_open_room(self):
        rows = {room: row if room in ("1", "14") else [*row[:9], "FIELD", "", ""] for room, row in self.around.items()}
        self.assertEqual({self.painted(rows, [self.hidden["north"]], key)["1"] for key in self.keys}, {"south"})

    def test_it_faces_no_ground_a_storey_below(self):
        upper = {**self.around, "1": ground(0, 0, lift=LEVEL_HEIGHT)}
        self.assertEqual(self.painted(upper, [self.hidden["north"]]), {})

    def test_a_ground_room_under_its_roofed_upper_room_has_one_and_never_the_room_upstairs(self):
        rows = {**self.around, "2": ground(0, 0, lift=LEVEL_HEIGHT), "3": ground(0, 0, lift=-LEVEL_HEIGHT)}
        for key in self.keys:
            self.assertEqual(set(self.painted(rows, [self.hidden["north"]], key, {"2": "2"}, (["1", "2", "3"],))), {"1"}, key)
        seen = way("1", "west", "15", "east", hidden=False)
        self.assertEqual(self.painted(rows, [self.hidden["north"], seen], blocks={"2": "2"}, clusters=(["1", "2", "3"],)), {})
        self.assertEqual(self.painted(rows, [self.hidden["north"]], blocks={"2": "2"}, clusters=(["1"], ["2"])), {}, "another house's roof")
        self.assertEqual(self.painted({**rows, "2": ground(5, 0, lift=LEVEL_HEIGHT)}, [self.hidden["north"]], blocks={"2": "2"}, clusters=(["1", "2"],)), {}, "an upper room that is not over it")

    def test_rooms_under_one_roof_or_joined_by_a_visible_way_are_one_house(self):
        rows = {**self.around, "2": ground(1, 0), "13": ground(2, 0, "open")}
        inner, out = way("1", "east", "2", "west", hidden=False), way("2", "east", "13", "west", hidden=False)
        apart, block = {"1": "1", "2": "2"}, {"1": "1", "2": "1"}
        for blocks, ways in ((apart, [inner]), (block, [])):
            self.assertEqual(len(self.painted(rows, [self.hidden["north"], *ways], blocks=blocks)), 1)
            self.assertEqual(self.painted(rows, [self.hidden["north"], out, *ways], blocks=blocks), {}, "the other room's door is the house's")
        self.assertEqual(set(self.painted(rows, [self.hidden["north"], out], blocks=apart)), {"1"}, "two houses that only touch")
        self.assertEqual(set(self.painted(rows, [self.hidden["north"], out, way("1", "east", "2", "west")], blocks=apart)), {"1"}, "a hidden way joins no houses")


class JoinedHouses(unittest.TestCase):
    groups: ClassVar[dict[str, dict[str, tuple]]] = {
        "two halves in a row": {"1": (0.0, 0.0, 0.5, 1.0), "2": (0.5, 0.0, 0.5, 1.0)}, "two halves behind each other": {"1": (0.0, 0.0, 1.0, 0.5), "2": (0.0, 0.5, 1.0, 0.5)},
        "a cell and a half": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, 1.0, 1.0, 0.5)}, "a half and a cell": {"1": (0.0, 0.0, 0.5, 1.0), "2": (0.5, 0.0, 1.0, 1.0)},
        "two cells": {"1": (0.0, 0.0, 1.0, 1.0), "2": (1.0, 0.0, 1.0, 1.0)}, "a half between two halves": {"1": (0.0, 0.0, 1.0, 0.5), "2": (0.0, 0.5, 1.0, 0.5), "3": (0.0, 1.0, 1.0, 0.5)},
    }

    shared: ClassVar[dict[tuple[str, str], tuple[dict[str, list], dict[str, dict], dict[str, dict]]]]

    @classmethod
    def setUpClass(cls):
        cls.shared = {}
        for shape, (name, group) in itertools.product(SHAPES, cls.groups.items()):
            rows = cls.rows(group)
            roofs, joined = cls.shares(rows, shape)
            cls.shared[(shape, name)] = (rows, roofs, joined)

    @classmethod
    def rows(cls, group: dict[str, tuple]) -> dict[str, list]:
        return {room: [*rect, 0, 0.0, 1.0, "kkkk", "roofed", "CITY", "", ""] for room, rect in group.items()}

    @classmethod
    def shares(cls, rows: dict[str, list], shape: str) -> tuple[dict[str, dict], dict[str, dict]]:
        world = Mapped(rows, ())
        roofs = elven_roofs.roofs_in(world, "space:made-up", rows, LOOKS, shape)
        made = elven_roofs.shares_in(world, rows, LOOKS, roofs, [sorted(room for room in rows if room != "9")], shape)
        return roofs, {room: {**roofs[room], **share} for room, share in made.items()}

    def outline(self, rows: dict[str, list]) -> tuple[float, float, float, float]:
        return min(r[0] for r in rows.values()), min(r[1] for r in rows.values()), max(r[0] + r[2] for r in rows.values()), max(r[1] + r[3] for r in rows.values())

    def solids(self, rows: dict[str, list], roofs: dict[str, dict]) -> list:
        out = []
        for room, roof in roofs.items():
            x, y = elven_roofs.middle(rows[room])
            for r in (r for r in roof["placements"] if r["part"] == "roof_plane"):
                out.append(([[p[0] + r["origin"][0] + x * CELL_UNITS, p[1] + r["origin"][1], p[2] + r["origin"][2] - y * CELL_UNITS] for p in r["points"]], r["faces"]))
        return compile_solids(out)

    def test_the_rooms_lie_under_one_roof_whose_ridge_follows_the_longer_side(self):
        for shape, name in itertools.product(SHAPES, self.groups):
            rows, _, joined = self.shared[(shape, name)]
            profile = SHAPES[shape][0]
            solids = self.solids(rows, joined)
            west, south, east, north = self.outline(rows)
            for i, j in itertools.product(range(12), repeat=2):
                x, y = west + (east - west) * (i + 0.47) / 12, south + (north - south) * (j + 0.43) / 12
                found = tops(solids, x * CELL_UNITS, -y * CELL_UNITS)
                self.assertEqual(len(found), 1, (shape, name, x, y))
                across = [abs(y - (south + north) / 2), abs(x - (west + east) / 2)]
                wanted = [profile.height(gap * CELL_UNITS, CELL_UNITS / 2) for gap in across]
                along = [0] if east - west > north - south else [1] if north - south > east - west else [0 if "row" in name else 1]
                self.assertAlmostEqual(found[0], wanted[along[0]], delta=0.05, msg=(shape, name, x, y))

    def test_each_room_ends_under_the_tiles_in_a_wall_of_its_own_and_only_the_houses_ends_have_gable_boards(self):
        for shape, name in itertools.product(SHAPES, self.groups):
            _, _, made = self.shared[(shape, name)]
            ends = []
            for room, roof in made.items():
                for side, mate in roof["beside"].items():
                    self.assertEqual(made[mate]["beside"][B.FACING[side]], room, (shape, name))
                    wall = standing(roof["placements"], side)
                    self.assertAlmostEqual(sum(r["size"][0 if B.SIDES[side][1] else 2] for r in wall), CELL_UNITS, places=2, msg=(shape, name, room))
                    self.assertFalse([r for r in roof["placements"] if r["key"].split("/")[0] in ("verge", "eave", "spire", "light") and r["key"].split("/")[1].startswith(side)], (shape, name, room))
                ends += [r["key"] for r in roof["placements"] if r["part"] == "spire"]
            self.assertEqual(len(ends), 2, (shape, name))
            self.assertEqual(len({roof["block"] for roof in made.values()}), 1, (shape, name))

    def test_a_joined_house_leaves_the_roofs_of_all_rooms_as_they_are_until_it_is_known(self):
        for shape in SHAPES:
            rows, roofs, _ = self.shared[(shape, "a cell and a half")]
            alone = elven_roofs.roofs_in(Mapped(rows, ()), "space:made-up", rows, LOOKS, shape)
            self.assertEqual(roofs, alone, shape)

    def test_rooms_no_ridge_runs_through_are_no_house(self):
        for group in ({"1": (0.0, 0.0, 0.5, 1.0), "2": (1.0, 0.0, 0.5, 1.0)}, {"1": (0.0, 0.0, 0.5, 1.0), "2": (0.5, 0.0, 0.5, 0.5)}, {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, 1.0, 0.5, 1.0)}):
            with self.subTest(group=group), self.assertRaises(elven_roofs.NoJoin):
                self.shares(self.rows(group), "gentle")

    def house_of_rows(self, said: list[dict], roofs: dict[str, dict], under: dict[str, str], rows: dict[str, list], icon: str = "town") -> list[list[str]]:
        ids = {f"mume:{room}": room for room in ("1", "2", "5", "6")}
        return elven_roofs.joined_houses(said, ids, roofs, under, {"space:made-up": {"rooms": rows}}, lambda _frame: icon)

    def test_a_row_joins_rooms_a_hidden_door_parts_and_nothing_else_does(self):
        roofs = {room: {"family": "elven", "block": room, "frame": "space:made-up"} for room in ("1", "2")}
        hidden, said = way("1", "east", "2", "west"), {"rooms": ["mume:1", "mume:2"], "room": "1, 2", "source": "a person", "why": "one house"}
        rows = {"1": ground(0, 0), "2": ground(1, 0)}
        joined = self.house_of_rows([said, {"rooms": ["mume:5", "mume:6"], "room": "5, 6"}], roofs, {}, rows)
        self.assertEqual(joined, [["1", "2"]])
        self.assertEqual(elven_roofs.houses_of(roofs, {}, [hidden]), [["1"], ["2"]])
        self.assertEqual(elven_roofs.houses_of(roofs, {}, [hidden], joined), [["1", "2"]])
        frames = {"space:made-up": {"rooms": rows}}
        made = elven_roofs.house_table(roofs, {}, frames, [hidden], {"1": "mume:1", "2": "mume:2"}, joined, [])
        self.assertEqual([made[room]["joined"] for room in ("1", "2")], [["1", "2"]] * 2)
        self.assertEqual(elven_roofs.house_table(roofs, {}, frames, [hidden], {"1": "mume:1", "2": "mume:2"}), {})
        with self.assertRaises(elven_roofs.NoJoin):
            self.house_of_rows([said], {"1": roofs["1"]}, {}, rows)
        self.assertEqual(self.house_of_rows([said], {"1": roofs["1"], "3": roofs["2"]}, {"2": "3"}, rows), [["1", "2"]], "a ground room counts under its own upper room")

    def test_a_row_for_elven_rooms_keeps_the_rule_of_every_joined_house(self):
        roofs = {room: {"family": "elven", "block": room, "frame": "space:made-up"} for room in ("1", "2")}
        said, rows = {"rooms": ["mume:1", "mume:2"], "room": "1, 2", "source": "a person", "why": "one house"}, {"1": ground(0, 0), "2": ground(1, 0)}
        self.assertEqual(self.house_of_rows([said], roofs, {}, rows), [["1", "2"]])
        large = {**rows, "2": [0.5, -0.5, 1.5, 1.0, *rows["2"][4:]]}
        for facts, held, icon, why in (({"source": ""}, rows, "town", "its source"), ({"why": ""}, rows, "town", "its reason"), ({}, rows, "village", "outside a town"),
                                       ({}, large, "town", "more than 2 cells"), ({}, {**rows, "2": ground(0, 2)}, "town", "one rectangle"),
                                       ({}, {**rows, "2": ground(1, 0, lift=LEVEL_HEIGHT)}, "town", "one floor")):
            with self.subTest(why=why), self.assertRaisesRegex(plot_house.BadJoin, why):
                self.house_of_rows([{**said, **facts}], roofs, {}, held, icon)

    def test_the_outer_wall_runs_on_past_a_seam_unless_another_wall_meets_it_there(self):
        rows = {**self.rows(self.groups["a cell and a half"]), "7": ground(1.5, 0.5, "open"), "8": ground(1.5, 0.5, "open", lift=LEVEL_HEIGHT)}
        yard = {"a": "7", "b": "", "dir_a": "north", "kit_a": {"kit": "elven"}}
        both = [["1", "east", "north"], ["1", "west", "north"]]
        own = {"a": "1", "b": "7", "dir_a": "east", "dir_b": "west", "kit_a": {"kit": "elven_house"}}
        for edges, wanted in (([], both), ([own], both), ([{**yard, "kit_a": {}}], both), ([{**yard, "dir_a": "south"}], both), ([{**yard, "a": "8"}], both), ([yard], both[1:])):
            with self.subTest(edges=edges):
                self.assertEqual(sorted(elven_roofs.runs_on(rows, edges, ["1", "2"])), wanted)


class HedgeEnds(unittest.TestCase):
    def test_no_face_of_a_modelled_hedge_is_wound_against_its_normals(self):
        with tempfile.TemporaryDirectory() as folder:
            for name, made in (("hedge-a", hedge_parts.Hedge), ("low-hedge-a", hedge_parts.LowHedge), ("garden-hedge-a", hedge_parts.GardenHedge), ("garden-hedge-b", hedge_parts.GardenHedge)):
                path = Path(folder) / f"{name}.glb"
                path.write_bytes(ring_parts.glb(name, "leaves", *made(name).arrays(), (hedge_parts.PICTURE, hedge_parts.NORMAL)))
                with self.subTest(made=name):
                    self.assertEqual(part_mesh.turned_away(part_mesh.read(path)), 0)

    def test_the_gardens_hedges_in_the_project_are_wound_with_their_normals(self):
        for name in ("low-hedge-a", "low-hedge-b", "garden-hedge-a", "garden-hedge-b"):
            with self.subTest(hedge=name):
                self.assertEqual(part_mesh.turned_away(part_mesh.read(ROOT / "assets" / "house_parts" / "bree_line" / f"{name}.glb")), 0)

    def test_a_clipped_hedge_stands_on_the_ground_with_a_level_top(self):
        for name in ("garden-hedge-a", "garden-hedge-b"):
            points = hedge_parts.GardenHedge(name).arrays()[0][:, :3]
            tops = [points[(points[:, 0] >= x) & (points[:, 0] < x + 0.25), 1].max() for x in np.arange(-1.0, 1.0, 0.25)]
            with self.subTest(hedge=name):
                self.assertGreaterEqual(points[:, 1].min(), 0.0)
                self.assertLess(max(tops) - min(tops), 0.1)


class DwarvenStairs(unittest.TestCase):
    spec = L.table()

    def test_a_flight_climbs_to_its_floor_by_even_steps_on_treads_of_one_depth(self):
        for rise in (2.3, 4.6, 9.2):
            for width in self.spec["widths"].values():
                wide = width or 12.0
                steps = [r for r in L.rows(rise, wide, 15.0, self.spec) if r["part"] == "step"]
                heights = sorted({r["origin"][1] for r in steps})
                self.assertAlmostEqual(heights[-1], rise, places=3)
                gaps = [b - a for a, b in zip([0.0] + heights[:-1], heights, strict=True)]
                self.assertTrue(all(abs(g - self.spec["step"]["rise"]) < 0.011 for g in gaps), gaps)
                for height in heights:
                    self.assertAlmostEqual(sum(r["size"][0] for r in steps if r["origin"][1] == height), wide, places=2)

    def test_a_run_longer_than_the_room_turns_on_a_landing_and_never_grows_steeper(self):
        turned = L.rows(4.6, 1.6, 6.0, self.spec)
        self.assertTrue(any(r["part"] == "landing" for r in turned))
        self.assertEqual({r["size"][2] for r in turned if r["part"] == "step"}, {self.spec["step"]["tread"]})
        reach = [r["origin"][2] for r in turned if r["part"] in ("step", "landing")]
        self.assertLessEqual(max(reach) - min(reach), 6.0)
        with self.assertRaises(ValueError):
            L.rows(4.6, 1.6, 3.0, self.spec)

    def test_a_straight_flight_that_fits_its_run_is_not_turned(self):
        for rise, run in ((0.69, 1.0), (1.09, 1.6), (1.29, 1.9)):
            with self.subTest(rise=rise, run=run):
                rows = L.rows(rise, 2.0, run, self.spec)
                self.assertEqual([r for r in rows if r["part"] == "landing"], [])

    def test_a_turn_takes_the_landing_out_of_its_run(self):
        with self.assertRaises(ValueError):
            L.rows(0.71, 1.0, 1.1, self.spec)

    def test_the_words_give_the_width(self):
        self.assertEqual([L.width_of(words, 12.0, self.spec) for words in ("a narrow stair", "Dark Stairs", "these wide stairs", "The Grand Stair")], [1.6, 4.0, 12.0, 12.0])
        self.assertEqual(L.width_of("Dark Stairs", 3.0, self.spec), 3.0)

    def test_the_parts_have_the_size_the_flight_lays(self):
        for part, (low, high) in {"step": ((-1.0, -0.2, None), (1.0, 0.0, None)), "landing": ((-1.0, -0.25, -1.0), (1.0, 0.0, 1.0)), "cheek": ((-0.5, -0.55, -0.16), (0.5, 0.13, 0.16)),
                                  "newel": ((-0.25, 0.0, -0.25), (0.25, 1.16, 0.25)), "broken": ((-1.0, -0.2, None), (None, 0.0, None))}.items():
            mesh = part_mesh.read(ROOT / "assets" / "house_parts" / "dwarven" / (self.spec["parts"][part] + ".glb"))
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), part)
            self.assertLessEqual(part_mesh.triangles(mesh), 300, part)
            for found, wanted in zip(part_mesh.bounds(mesh), (low, high), strict=True):
                for a, b in zip(found, wanted, strict=True):
                    if b is not None:
                        self.assertAlmostEqual(float(a), b, delta=0.01, msg=part)


    def test_the_elven_kits_have_a_stair_of_their_own_with_the_size_the_flight_lays(self):
        own = self.spec["elven"]
        self.assertEqual(set(own["kits"]) - set(wall_kits.kits()), set())
        self.assertFalse(set(own["kits"]) & set(self.spec["kits"]))
        sizes = {"step": ((-1.0, -0.2), (1.0, 0.0)), "cheek": ((-0.5, -0.55), (0.5, 0.13)), "newel": ((-0.25, 0.0), (0.25, 1.2))}
        for part, (low, high) in sizes.items():
            mesh = part_mesh.read(ROOT / "assets" / "house_parts" / own["folder"] / (own["parts"][part] + ".glb"))
            self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), part)
            self.assertLessEqual(part_mesh.triangles(mesh), 300, part)
            found = part_mesh.bounds(mesh)
            for have, want in zip(list(found[0][:2]) + list(found[1][:2]), list(low) + list(high), strict=True):
                self.assertLessEqual(abs(float(have)) - abs(want), 0.01 if part != "newel" else 0.06, part)
        step = part_mesh.bounds(part_mesh.read(ROOT / "assets" / "house_parts" / own["folder"] / (own["parts"]["step"] + ".glb")))
        dwarven = part_mesh.bounds(part_mesh.read(ROOT / "assets" / "house_parts" / "dwarven" / (self.spec["parts"]["step"] + ".glb")))
        self.assertTrue(np.allclose(step[0], dwarven[0], atol=0.01) and np.allclose(step[1], dwarven[1], atol=0.01))


if __name__ == "__main__":
    unittest.main()
