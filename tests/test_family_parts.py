from __future__ import annotations

import itertools
import json
import math
import unittest
from pathlib import Path
from typing import ClassVar

import numpy as np

from bake.edges import doorway_openings
from bake.room_rules import wall_kits
from bake.room_rules.side_records import plot_house
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab import block_roof as B
from tools.house_lab import elven_roofs, part_mesh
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
                self.assertEqual(opening["shape"], rock["shape"], file)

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


def sheets(block: dict[str, list[dict]]) -> list[tuple[list, list]]:
    out = []
    for key, rows in block.items():
        x, y = (int(v) * CELL_UNITS for v in key.split(":"))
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
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            solids = sheets(planned(spots, shape))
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

    def test_a_roof_meets_its_wall_all_round(self):
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            held = set(spots)
            for key, rows in planned(spots, shape).items():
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
        for shape, (name, spots) in itertools.product(SHAPES, BLOCKS.items()):
            block = planned(spots, shape)
            solids = sheets(block)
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
        written = json.loads((ROOT / "data" / "house_kit" / "elven_roofs.json").read_text(encoding="utf-8"))["roofs"].values()
        plain = {shape["verge"] for shape in LOOKS["shapes"].values() if "verge" in shape}
        for rows in [rows for shape in SHAPES for spots in BLOCKS.values() for rows in planned(spots, shape).values()] + [roof["placements"] for roof in written]:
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
                        self.assertLessEqual(top, storey + profile.lap, (shape, name, ax, ay, px, pz))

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

    def rows(self, group: dict[str, tuple]) -> dict[str, list]:
        return {room: [*rect, 0, 0.0, 1.0, "kkkk", "roofed", "CITY", "", ""] for room, rect in group.items()}

    def shares(self, rows: dict[str, list], shape: str) -> tuple[dict[str, dict], dict[str, dict]]:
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
        return out

    def test_the_rooms_lie_under_one_roof_whose_ridge_follows_the_longer_side(self):
        for shape, (name, group) in itertools.product(SHAPES, self.groups.items()):
            rows, profile = self.rows(group), SHAPES[shape][0]
            solids = self.solids(rows, self.shares(rows, shape)[1])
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
        for shape, (name, group) in itertools.product(SHAPES, self.groups.items()):
            rows = self.rows(group)
            made = self.shares(rows, shape)[1]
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
            rows = self.rows(self.groups["a cell and a half"])
            alone = elven_roofs.roofs_in(Mapped(rows, ()), "space:made-up", rows, LOOKS, shape)
            self.assertEqual(self.shares(rows, shape)[0], alone, shape)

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


class UntoldSides(unittest.TestCase):
    towns: ClassVar[dict[str, dict[str, tuple]]] = {
        "a half behind a cell": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, -0.5, 1.0, 0.5)}, "a row": {"1": (0.0, 0.0, 1.0, 1.0), "2": (1.0, 0.0, 1.0, 1.0), "3": (2.0, 0.0, 1.0, 1.0)},
        "two rows": {"1": (0.0, 0.0, 1.0, 1.0), "2": (1.0, 0.0, 1.0, 1.0), "3": (0.0, 1.0, 1.0, 1.0), "4": (1.0, 1.0, 1.0, 1.0)},
        "a cell to the north": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, 1.0, 1.0, 1.0)}, "a cell to the south": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, -1.0, 1.0, 1.0)},
        "a column": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, 1.0, 1.0, 1.0), "3": (0.0, -1.0, 1.0, 1.0)}, "a lone cell": {"1": (0.0, 0.0, 1.0, 1.0)},
        "two halves on one side": {"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, -1.0, 0.5, 1.0), "3": (0.5, -1.0, 0.5, 1.0)},
    }

    def rows(self, town: dict[str, tuple]) -> dict[str, list]:
        return {room: [*rect, 0, 0.0, 1.0, "kkkk", "roofed", "CITY", "", ""] for room, rect in town.items()}

    def plan(self, rows: dict[str, list], shape: str, shown: set[tuple[str, str]] = frozenset()) -> dict[str, dict]:
        return elven_roofs.roofs_in(Mapped(rows, ()), "space:made-up", rows, LOOKS, shape, shown)

    def drawn(self, roof: dict, untold: dict) -> dict[str, dict]:
        return {row["key"]: row for row in [row for row in roof["placements"] if row["key"] not in untold["gone"]] + untold["placements"]}

    def test_a_side_beside_unknown_rooms_alone_is_that_of_a_house_with_nothing_there(self):
        for shape, name in itertools.product(SHAPES, sorted({*self.towns} - {"two rows"})):
            rows = self.rows(self.towns[name])
            roof = self.plan(rows, shape)["1"]
            plans = roof.get("untold", [])
            self.assertEqual(len(plans), 2 ** len(roof.get("tells", {})) - 1, (shape, name))
            self.assertEqual(bool(plans), len(rows) > 1, (shape, name))
            for untold in plans:
                gone = {room for side in untold["sides"] for room in roof["tells"][side]}
                alone = self.plan({room: row for room, row in rows.items() if room not in gone}, shape)["1"]
                self.assertEqual(self.drawn(roof, untold), {row["key"]: row for row in alone["placements"]}, (shape, name, untold["sides"]))
                self.assertEqual(untold["beside"], alone["beside"], (shape, name, untold["sides"]))

    def test_a_ridge_and_a_gutter_towards_unknown_rooms_end_in_a_gable_and_an_eave(self):
        for shape in SHAPES:
            roof = self.plan(self.rows(self.towns["two rows"]), shape)["1"]
            self.assertEqual([untold["sides"] for untold in roof["untold"]], [["north"], ["east"], ["north", "east"]], shape)
            for untold in roof["untold"]:
                kinds = {tuple(key.split("-")[0].split("/")) for key in self.drawn(roof, untold)}
                for side, open_edge in (("north", "eave"), ("east", "verge")):
                    freed = side in untold["sides"]
                    self.assertEqual((open_edge, side) in kinds, freed, (shape, untold["sides"], side))
                    self.assertEqual(side in untold["beside"], not freed, (shape, untold["sides"], side))
                self.assertFalse({("head", side) for side in untold["sides"]} & kinds, (shape, untold["sides"]))

    def test_every_room_of_a_side_is_named(self):
        named = {name: self.plan(self.rows(town), "gentle")["1"].get("tells", {}) for name, town in self.towns.items()}
        self.assertEqual(named, {"a half behind a cell": {"south": ["2"]}, "a row": {"east": ["2"]}, "two rows": {"north": ["3"], "east": ["2"]}, "a cell to the north": {"north": ["2"]},
                                 "a cell to the south": {"south": ["2"]}, "a column": {"north": ["2"], "south": ["3"]}, "a lone cell": {}, "two halves on one side": {"south": ["2", "3"]}})

    def test_the_wall_of_a_ground_room_tells_too(self):
        rows = {"1": stood(0, 0, 0), "2": stood(0, 1, 0), "3": stood(1, 0, 0), "9": stood(0, 0, 1)}
        world = Mapped(rows, ("1",))
        self.assertEqual(elven_roofs.walls_under(world, rows, ["1"], set()), {"1": {"north": ["2"], "east": ["3"]}})
        self.assertEqual(elven_roofs.walls_under(world, rows, ["1"], {("1", "east")}), {"1": {"north": ["2"]}})
        self.assertEqual(elven_roofs.walls_under(world, {"1": rows["1"]}, ["1"], set()), {})

    def test_a_higher_room_beside_it_tells_too(self):
        for shape in SHAPES:
            rows = {"1": stood(0, 0, 0), "9": stood(-1, 0, 1, "open")}
            roof, alone = self.plan(rows, shape)["1"], self.plan({"1": rows["1"]}, shape)["1"]
            self.assertEqual(roof["tells"], {"west": ["9"]}, shape)
            self.assertEqual(self.drawn(roof, roof["untold"][0]), {row["key"]: row for row in alone["placements"]}, shape)
            self.assertNotIn("tells", alone, shape)

    def test_a_way_in_view_needs_no_such_plan_and_a_hidden_one_does(self):
        rows = self.rows(self.towns["a row"])
        for hidden in (True, False):
            shown = elven_roofs.ways_shown([way("1", "east", "2", "west", hidden)])
            self.assertEqual(shown, set() if hidden else {("1", "east"), ("2", "west")})
            self.assertEqual("tells" in self.plan(rows, "gentle", shown)["1"], hidden)

    def test_a_known_house_of_joined_rooms_tells_of_its_neighbours_and_not_of_its_own_rooms(self):
        rows = self.rows({"1": (0.0, 0.0, 1.0, 1.0), "2": (0.0, 1.0, 1.0, 0.5), "9": (0.0, 1.5, 1.0, 1.0)})
        for shape in SHAPES:
            world = Mapped(rows, ())
            roofs = elven_roofs.roofs_in(world, "space:made-up", rows, LOOKS, shape)
            share = elven_roofs.shares_in(world, rows, LOOKS, roofs, [["1", "2"]], shape)
            self.assertEqual((roofs["1"]["tells"], share["1"]["tells"], share["1"]["untold"]), ({"north": ["2"]}, {}, []), shape)
            self.assertEqual((roofs["2"]["tells"], share["2"]["tells"]), ({"north": ["9"], "south": ["1"]}, {"north": ["9"]}), shape)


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


if __name__ == "__main__":
    unittest.main()
