# reads: world
from __future__ import annotations

import gzip
import json
import unittest
from collections import defaultdict
from itertools import pairwise
from pathlib import Path

import numpy as np

from bake.planes import building_size
from bake.shared import grid, keyed_table
from tools import level_error
from tools.house_lab import hobbit_parts, hobbit_plans, hobbit_view, part_mesh

ROOT = Path(__file__).resolve().parents[1]
ROWS = json.loads((ROOT / "tools" / "house_lab" / "hobbit_rows.json").read_text(encoding="utf-8"))
TABLE = json.loads(hobbit_parts.TABLE.read_text(encoding="utf-8"))
CLEAR = 1.2


def plan_of(house):
    return json.loads((hobbit_plans.OUT / f"{house}.json").read_text(encoding="utf-8"))


def outer_rows():
    return json.loads(hobbit_plans.OUTER.read_text(encoding="utf-8"))["spaces"]


def held_way(key):
    with gzip.open(ROOT / "data" / "world" / "edges.json.gz", "rt", encoding="utf-8") as handle:
        return json.load(handle)["sides"]["rows"][key]


def points_of(house):
    stood = {row["key"]: row["origin"] for row in plan_of(house)["placements"] if "only" in row}
    return np.concatenate([each["vertices"] + np.array(stood[f"{kind}/near"]) for kind in ("walls", "roof") for each in part_mesh.read(hobbit_parts.FOLDER / f"{house}-{kind}-near.glb")])


class HobbitPlans(unittest.TestCase):
    def test_the_plans_are_what_the_tool_writes(self):
        for house in hobbit_plans.SPANS:
            self.assertEqual(hobbit_plans.plan(TABLE, house), plan_of(house), house)

    def test_a_plan_names_each_part_at_each_level_and_one_door(self):
        for house in hobbit_plans.SPANS:
            rows = plan_of(house)["placements"]
            self.assertEqual({row["only"] for row in rows if "only" in row}, set(hobbit_parts.LEVELS))
            for row in rows:
                part = row.get("file") or (row["part"] if "only" in row else "")
                self.assertTrue(not part or (ROOT / "assets" / "house_parts" / f"{part}.glb").is_file(), part)
            leaves = [row for row in rows if row["part"] == "door_leaf"]
            self.assertEqual([row["key"] for row in leaves], plan_of(house)["faces"]["front"]["leaves"], house)
            panes = sum(1 for name, _, _ in hobbit_parts.openings_of(TABLE["houses"][house]) if name.startswith("window"))
            self.assertEqual(sum(row["part"] == "window_pane" for row in rows), panes, house)

    def test_the_metal_of_a_door_wears_the_shared_metals(self):
        materials = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
        for house in hobbit_plans.SPANS:
            plan = json.loads((hobbit_plans.OUT / f"{house}.json").read_text(encoding="utf-8"))
            door = next(row for row in plan["placements"] if row["part"] == "door_leaf")
            held = {each["surface"] for each in part_mesh.read(hobbit_parts.FOLDER / f"{house}-leaf.glb")} - {"body"}
            self.assertEqual(door["surfaces"], {surface: {"material": {"trim": "iron", "accent": "brass"}[surface]} for surface in held}, house)
            for finish in door["surfaces"].values():
                self.assertGreater(materials[finish["material"]]["metal"], 0.0)
                self.assertNotIn("layer", materials[finish["material"]])

    def test_the_errors_are_what_the_tool_writes(self):
        self.assertEqual(hobbit_plans.error_table(), json.loads(hobbit_plans.ERRORS.read_text(encoding="utf-8")))

    def test_a_part_records_how_far_each_level_lies_from_the_one_before(self):
        table = json.loads(hobbit_plans.ERRORS.read_text(encoding="utf-8"))["parts"]
        for house in hobbit_plans.SPANS:
            rows = {row["key"]: row for row in plan_of(house)["placements"] if "only" in row}
            held = {key: part_mesh.read(ROOT / "assets" / "house_parts" / f"{row['part']}.glb") for key, row in rows.items()}
            for kind in hobbit_plans.KINDS:
                errors = table[rows[f"{kind}/near"]["part"].removesuffix("-near")]
                self.assertLess(0.0, errors[0])
                self.assertLess(errors[0], errors[1])
                for error, (fine, coarse) in zip(errors, pairwise(hobbit_parts.LEVELS), strict=True):
                    wholes = ([each for part in hobbit_plans.KINDS for each in held[f"{part}/{level}"]] for level in (fine, coarse))
                    self.assertGreaterEqual(error, level_error.of_part(held[f"{kind}/{fine}"], held[f"{kind}/{coarse}"], *wholes), (house, kind, coarse))
                    self.assertLessEqual({each["surface"] for each in held[f"{kind}/{coarse}"]}, {each["surface"] for each in held[f"{kind}/near"]})

    def test_the_error_of_a_level_is_the_distance_between_the_surfaces(self):
        def square(high, half=4.0, name="body"):
            spots = np.array([[-half, high, -half], [half, high, -half], [half, high, half], [-half, high, half]])
            return {"surface": name, "vertices": spots, "triangles": np.array([[0, 1, 2], [0, 2, 3]])}

        for fine, coarse, error in (([square(0.0)], [square(0.0)], 0.0), ([square(0.0)], [square(0.3)], 0.3), ([square(0.0), square(0.5, 0.2, "trim")], [square(0.0)], 0.5), ([square(0.0)], [square(0.0), square(0.5, 0.2, "trim")], 0.5)):
            self.assertAlmostEqual(level_error.of_part(fine, coarse, fine, coarse), error, places=6)

    def test_a_house_stands_within_its_rooms_at_its_own_size(self):
        for house in hobbit_plans.SPANS:
            low, size, points = np.array(plan_of(house)["low"]), np.array(plan_of(house)["size"]), points_of(house)
            for axis in (0, 2):
                self.assertGreaterEqual(points[:, axis].min(), low[axis], house)
                self.assertLessEqual(points[:, axis].max(), low[axis] + size[axis], house)
            self.assertAlmostEqual(building_size.named_fit(size[0], size[2], size), 1.0, places=6, msg=house)

    def test_the_way_from_the_door_to_the_edge_is_free(self):
        for house in hobbit_plans.SPANS:
            plan, points = plan_of(house), points_of(house)
            leaf = next(row for row in plan["placements"] if row["part"] == "door_leaf")
            x, _, z = leaf["origin"]
            sill = plan["faces"]["front"]["opening"]["sill"]
            before = points[(np.abs(points[:, 0] - x) < CLEAR) & (points[:, 2] > z + 0.35) & (points[:, 1] < 2.0)]
            self.assertLessEqual(before[:, 1].max(initial=0.0), sill + 0.05, house)

    def test_the_rooms_hold_the_house_and_the_door_meets_its_way(self):
        hand = keyed_table.load(str(ROOT / "data" / "overlays" / "layout_hand.json"))["rooms"]
        rects = {}
        for key in ROWS["rows"]["rooms"]:
            line = hand[key]
            at, size = line["position"]["at"], line.get("size", {}).get("cells", [1.0, 1.0])
            rects[key] = np.array((at[0] - size[0] / 2, at[1] - size[1] / 2, at[0] + size[0] / 2, at[1] + size[1] / 2)) * grid.CELL_UNITS
        for house, model in (("great-house", 1.0), ("stone-hall", -1.0)):
            held = {key: rect for key, rect in rects.items() if ROWS["rows"]["rooms"][key]["house_model"].endswith(f"/{house}.json")}
            whole = np.array([*np.min([r[:2] for r in held.values()], axis=0), *np.max([r[2:] for r in held.values()], axis=0)])
            plan = plan_of(house)
            self.assertEqual([float(v) for v in whole[2:] - whole[:2]], [plan["size"][0], plan["size"][2]], house)
            leaf = next(row for row in plan["placements"] if row["part"] == "door_leaf")
            door = (whole[0] + whole[2]) / 2 - model * leaf["origin"][0]
            room = rects["mume:8490842" if house == "great-house" else "mume:10599586"]
            self.assertAlmostEqual(door, (room[0] + room[2]) / 2, places=6, msg=house)

    def test_the_outer_rows_are_what_the_tool_writes(self):
        held = {spec["space"]: hobbit_plans.outer_row(hobbit_plans.plan(TABLE, spec["plan"]), spec) for spec in ROWS["houses"].values() if "space" in spec}
        self.assertEqual(held, outer_rows())

    def test_a_house_at_a_front_stands_at_its_own_size_in_its_cell_with_its_door_on_its_side(self):
        for space, row in outer_rows().items():
            plan = plan_of(row["key"])
            sideways = row["door_side"] in ("east", "west")
            self.assertEqual(row["size"], plan["size"][::-1] if sideways else plan["size"], space)
            self.assertLessEqual(max(row["size"][0], row["size"][2]), grid.CELL_UNITS, space)
            self.assertAlmostEqual(building_size.named_fit(row["size"][0], row["size"][2], row["size"]), 1.0, places=6, msg=space)
            leaf = next(each for each in row["placements"] if each["part"] == "door_leaf" or each["key"] == "leaf/far")
            axis, sign = {"east": (0, 1.0), "west": (0, -1.0), "south": (2, 1.0), "north": (2, -1.0)}[row["door_side"]]
            self.assertGreater(sign * leaf["origin"][axis], 0.0, space)
            self.assertEqual(row["door_foot"], [leaf["origin"][0], 0.0, leaf["origin"][2]], space)
            self.assertEqual(leaf["yaw"], {"south": 0.0, "east": 90.0, "north": 180.0, "west": 270.0}[row["door_side"]], space)

    def test_a_turned_house_keeps_each_part_where_it_stood_to_its_door(self):
        for house in hobbit_plans.SPANS:
            plan = plan_of(house)
            for side, out in (("south", (0.0, 1.0)), ("east", (1.0, 0.0)), ("north", (0.0, -1.0)), ("west", (-1.0, 0.0))):
                spec = {"door": {"side": side}, "rooms": [], "way": "", "way_opening": [], "leaf_kind": ""}
                right = (out[1], -out[0])
                for stood, made in zip(hobbit_plans.outer_row(plan, spec)["placements"], plan["placements"], strict=True):
                    x, y, z = made["origin"]
                    np.testing.assert_allclose(stood["origin"], [x * right[0] + z * out[0], y, x * right[1] + z * out[1]], atol=1e-6, err_msg=f"{house} {side} {made['key']}")
                    heading = np.radians(stood["yaw"] - made["yaw"])
                    np.testing.assert_allclose([np.sin(heading), np.cos(heading)], out, atol=1e-6, err_msg=f"{house} {side} {made['key']}")

    def test_a_house_at_a_front_hangs_on_the_way_the_world_holds(self):
        for space, row in outer_rows().items():
            if "way" not in row:
                self.assertEqual(row["leaf_kind"], "none", space)
                self.assertNotIn("way_opening", row, space)
                self.assertNotIn("door_leaf", {each["part"] for each in row["placements"]}, space)
                continue
            held = held_way(row["way"])
            self.assertEqual(held["drawer"], f"model:{space}")
            self.assertEqual(row["leaf_kind"], held["leaf"]["kind"], space)
            self.assertEqual(row["way_opening"], [held["opening"]["width"], held["opening"]["height"]], space)
            faces = {face["room"]: face["dir"] for face in held["faces"].values()}
            self.assertEqual(len(faces), 2, space)
            self.assertTrue(set(row["rooms"]) <= set(faces), space)
            self.assertEqual({faces[room] for room in row["rooms"]}, {row["door_side"]}, space)

    def test_the_scene_of_the_hill_homes_stands_each_timber_front_clear_of_the_next(self):
        held, views = hobbit_view.hill_homes()
        names = {name for name, spec in hobbit_plans.fronts().items() if TABLE["houses"][spec["plan"]].get("front") == "timber"}
        self.assertEqual(set(hobbit_view.ROW), names)
        self.assertEqual({view.split(":")[0] for view in views} & {f"{name}-{end}" for name in names for end in ("ten", "door")}, {f"{name}-{end}" for name in names for end in ("ten", "door")})
        middles = defaultdict(set)
        for part in held["parts"]:
            self.assertTrue((ROOT / "assets" / f"{part['file']}.glb").is_file(), part["file"])
            middles[part["about"][2]].add(part["about"][0])
        self.assertEqual(len(middles[hobbit_view.HILL_ROW]), len(names))
        self.assertGreaterEqual(np.diff(sorted(middles[hobbit_view.HILL_ROW])).min(), max(hobbit_plans.SPANS[hobbit_plans.fronts()[name]["plan"]][0] for name in names))

    def test_the_two_great_windows_look_west(self):
        rows = [row for row in plan_of("great-house")["placements"] if row["part"] == "window_pane" and row["size"][0] > 1.3]
        self.assertEqual([row["yaw"] for row in rows], [90.0, 90.0])


if __name__ == "__main__":
    unittest.main()
