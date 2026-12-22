from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.edges import doorway_openings
from bake.room_rules import wall_kits
from tools.house_lab import block_roof as B
from tools.house_lab import hull as H
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
CAP = 2600
ROCK = "cavekit/gate"


def gates(kit: str) -> list[str]:
    row = wall_kits.row(kit)
    return sorted({wall_kits.kit_file(own) for own in [row["files"]["gate"], *row.get("variants", {}).get("gate", [])]})


def own_gates() -> list[str]:
    return sorted({file for kit in wall_kits.kits() if wall_kits.has_piece(kit, "gate") for file in gates(kit) if file.startswith("house_parts/")})


class DwarvenDoorways(unittest.TestCase):
    def test_a_hall_that_gets_carved_walls_keeps_the_width_of_its_rock_doorways(self):
        rock = doorway_openings.of(ROCK)
        for kit in ("dwarven", "dwarven_ruined"):
            for file in gates(kit):
                opening = doorway_openings.of(file)
                self.assertGreaterEqual(opening["width"], rock["width"], file)
                self.assertGreaterEqual(opening["height"], rock["height"], file)
                self.assertEqual(opening["shape"], rock["shape"], file)

    def test_a_doorway_stands_as_high_as_the_wall_beside_it(self):
        for kit in ("dwarven", "dwarven_ruined"):
            _, wall = part_mesh.bounds(part_mesh.read(ROOT / "assets" / (wall_kits.kit_file(wall_kits.row(kit)["files"]["wall"]) + ".glb")))
            for file in gates(kit):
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


LOOKS = json.loads((ROOT / "data" / "house_kit" / "elven_looks.json").read_text(encoding="utf-8"))
PARTS = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))
PROFILE = B.Profile(**LOOKS["profile"])
LOOK = {**LOOKS["looks"][""], **{key: LOOKS[key] for key in ("root", "sizes", "seat")}}
BLOCKS = {
    "one": [(0, 0)], "row": [(0, 0), (1, 0), (2, 0)], "corner": [(0, 0), (0, 1), (0, 2), (1, 0)], "tee": [(0, 0), (1, 0), (2, 0), (1, 1)],
    "square": [(0, 0), (1, 0), (0, 1), (1, 1)], "ring": [(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)],
    "cross": [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)],
}


def planned(spots: list[tuple[int, int]]) -> dict[str, list[dict]]:
    cells = [B.Cell(f"{x}:{y}", x, y) for x, y in spots]
    held = B.covers(cells, set())
    inner = B.inner_corners(held)
    return {c.cell.key: B.rows_of(c, PROFILE, LOOK, inner[c.cell.key]) for c in held}


def sheets(block: dict[str, list[dict]]) -> list[tuple[list, list]]:
    out = []
    for key, rows in block.items():
        x, y = (int(v) * B.CELL for v in key.split(":"))
        for row in rows:
            if row["part"] != "roof_plane":
                continue
            points = [[p[0] + row["origin"][0] + x, p[1] + row["origin"][1], p[2] + row["origin"][2] - y] for p in row["points"]]
            out.append((points, row["faces"]))
    return out


def tops(solids: list, x: float, z: float) -> list[float]:
    found = []
    for points, faces in solids:
        best = None
        for face in faces:
            ring = [points[i] for i in face]
            flat = H.ccw([(p[0], p[2]) for p in ring])
            if abs(H.area(flat)) < 1e-4 or not H.contains(flat, x, z, -1e-6):
                continue
            a, b, c = (np.array(ring[i]) for i in (0, 1, 2))
            normal = np.cross(b - a, c - a)
            height = a[1] - (normal[0] * (x - a[0]) + normal[2] * (z - a[2])) / normal[1]
            best = height if best is None else max(best, height)
        if best is not None:
            found.append(float(best))
    return found


class BlockRoofs(unittest.TestCase):
    def test_every_spot_of_a_joined_block_lies_under_one_sheet_at_the_height_of_its_neighbours(self):
        for name, spots in BLOCKS.items():
            solids = sheets(planned(spots))
            held = set(spots)
            for x, y in spots:
                for at in ((-7.3, -7.1), (-7.1, 7.4), (7.33, -7.13), (7.13, 7.07), (0.4, 0.3), (-0.3, 5.3), (5.2, -0.4), (-5.1, 0.3), (3.3, 3.1), (-3.3, 3.6), (0.2, -7.9)):
                    px, pz = x * B.CELL + at[0], -y * B.CELL + at[1]
                    found = tops(solids, px, pz)
                    self.assertEqual(len(found), 1, (name, x, y, at, found))
                for side, (dx, dz) in B.SIDES.items():
                    if (x + dx, y - dz) not in held:
                        continue
                    for v in (-7.5, -4.2, 0.6, 3.7, 7.6):
                        near = [tops(solids, x * B.CELL + dx * r + abs(dz) * v, -y * B.CELL + dz * r + abs(dx) * v) for r in (7.999, 8.001)]
                        self.assertEqual([len(n) for n in near], [1, 1], (name, x, y, side, v))
                        self.assertAlmostEqual(near[0][0], near[1][0], delta=0.03, msg=(name, x, y, side, v))

    def test_a_roof_meets_its_wall_all_round(self):
        for name, spots in BLOCKS.items():
            held = set(spots)
            for key, rows in planned(spots).items():
                x, y = (int(v) for v in key.split(":"))
                for side, (dx, dz) in B.SIDES.items():
                    if (x + dx, y - dz) in held:
                        continue
                    closed = [r for r in rows if r["part"] in ("eave_run", "gable") and r["key"].split("/")[1].startswith(side)]
                    self.assertTrue(closed, (name, key, side))
                    low = min(r["origin"][1] - r["size"][1] / 2 for r in closed)
                    self.assertLessEqual(low, PROFILE.wall_top + 1e-6, (name, key, side))

    def test_runs_fit_the_parts_that_are_laid_for_them(self):
        takes = {part: spec for spec in PARTS["pieces"].values() for part in spec.get("takes", [])}
        written = json.loads((ROOT / "data" / "house_kit" / "elven_roofs.json").read_text(encoding="utf-8"))["roofs"].values()
        for rows in [rows for spots in BLOCKS.values() for rows in planned(spots).values()] + [roof["placements"] for roof in written]:
            for row in rows:
                if row["shape"] == "box":
                    low, high = takes[row["part"]]["size"]
                    self.assertTrue(all(a - 1e-3 <= v <= b + 1e-3 for a, v, b in zip(low, row["size"], high)), row)

    def test_a_curve_never_strays_from_its_chords(self):
        half = B.CELL / 2
        stops = [s * half for s in B.STEPS] + [half + PROFILE.eave]
        for a, b in zip(stops, stops[1:]):
            for k in range(1, 8):
                t = a + (b - a) * k / 8
                chord = PROFILE.height(a, half) + (PROFILE.height(b, half) - PROFILE.height(a, half)) * k / 8
                self.assertLess(math.fabs(chord - PROFILE.height(t, half)), 0.05)


if __name__ == "__main__":
    unittest.main()
