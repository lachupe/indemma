# reads: world
from __future__ import annotations

import json
import os
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from bake.edges import way_sides
from bake.shared import outer_crowns
from bake.ways import way_records
from tools import house_drawers
from tools.house_lab import alkarambar, hobbit_plans, home_site, homes, outer_homes, outer_ruins, refit_ways
from tools.house_lab import outer_crowns as outer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTER_PATH = os.path.join(ROOT, "data", "house_kit", "outer_crowns.json")


class OuterCrownsTest(unittest.TestCase):
    def test_each_leaf_of_one_house_with_two_doors_is_its_own_ways_door(self) -> None:
        leaves = [{"part": "door_leaf", "way": ["1", "south"], "origin": [-8.0, 1.3, -7.5]},
                  {"part": "door_leaf", "way": ["2", "south"], "origin": [8.0, 1.3, -7.5]}]
        portal = {"space": "space:two-doors", "face": "a", "piece": "house"}
        with mock.patch.object(outer_crowns, "kit_plans", return_value={"space:two-doors": {"placements": leaves}}):
            front = {"a": "1", "dir_a": "south", "portal": dict(portal, hand_front={"along": 8.0})}
            second = {"a": "2", "dir_a": "south", "portal": portal}
            self.assertEqual(way_sides.front_along(front, "a"), 0.0)
            self.assertIsNone(way_sides.front_along(second, "a"))
            for edge in (front, second):
                self.assertEqual(way_sides.model_of(None, edge, edge["portal"])[0], "model:space:two-doors")

    def test_door_follows_moved_opening_and_hinge(self) -> None:
        fixture = outer._khuzur_fixture()
        for hinge, axis in (("low", 1), ("high", -1)):
            opening = replace(fixture.openings[0], at=outer.q(6), hinge=hinge)
            shifted = replace(fixture, openings=(opening, *fixture.openings[1:]))
            doc = outer._extract_outer(shifted, ["a", "b"])
            leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
            self.assertEqual(doc["door_foot"], [-10, 0, -8])
            self.assertEqual(leaf["axis"], axis)
            self.assertEqual(leaf["pivot"][0], leaf["origin"][0] + axis * leaf["size"][0] / 2)
            self.assertEqual(leaf["origin"][1] - leaf["size"][1] / 2, doc["door_foot"][1])
            self.assertFalse(any(p["part"] in ("backing", "blind_glass") and
                                 p["key"].startswith(leaf["key"].rsplit("/", 1)[0] + "/") for p in doc["placements"]))

    def test_recorded_aperture_drives_both_jambs_and_the_leaf(self):
        window = {"at": [1, 8], "width": 2.75, "height": 3.4}
        face = {"room": "a", "dir": "north", "exit": True, "window": window}
        outside = dict(window, at=[1, -8])
        row = {"drawer": "model:test", "states": ["open", "closed"], "faces": {
            "a": {"room": "street", "window": outside}, "b": face},
            "leaf": {"kind": "plank", "size": [2.75, 3.4]}}

        def build():
            return outer.portal_plan(outer._khuzur_fixture(), ["a", "b"], "test", {"way": row})

        doc = build()
        self.assertEqual(doc["door_foot"], [-7, 0, -8])
        leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
        self.assertEqual(leaf["size"][:2], [window["width"], window["height"]])
        jambs = [p for p in doc["placements"] if p["part"] == "door" and "/jamb-" in p["key"]]
        self.assertEqual(len(jambs), 2)
        for jamb in jambs:
            self.assertAlmostEqual(abs(jamb["origin"][0] - leaf["origin"][0]), (jamb["size"][0] + window["width"]) / 2)
        row["states"].remove("closed")
        with self.assertRaisesRegex(ValueError, "operable"):
            build()
        row["states"].append("closed")
        outside["width"] = 4.5
        with self.assertRaisesRegex(ValueError, "incompatible"):
            build()
        window["width"] = 4.5
        row["leaf"]["size"][0] = 4.5
        with self.assertRaises(ValueError):
            build()

    def test_a_place_stands_in_one_outer_file(self):
        with tempfile.TemporaryDirectory() as kit:
            os.mkdir(os.path.join(kit, "outer"))
            for name, spaces in (("outer_crowns", {"a": 1}), ("outer/forts", {"b": 2}), ("outer/homes", {"c": 3})):
                with open(os.path.join(kit, name + ".json"), "w", encoding="utf-8") as handle:
                    json.dump({"spaces": spaces}, handle)
            self.assertEqual(house_drawers.outer_rows(kit), {"a": 1, "b": 2, "c": 3})
            with open(os.path.join(kit, "outer", "more.json"), "w", encoding="utf-8") as handle:
                json.dump({"spaces": {"b": 4}}, handle)
            with self.assertRaisesRegex(ValueError, "more.json draws again b"):
                house_drawers.outer_rows(kit)

    def test_the_game_lists_every_outer_file_and_no_space_is_in_two(self):
        with open(os.path.join(ROOT, "src", "runtime", "houses", "house_kit_crown.gd"), encoding="utf-8") as handle:
            listed = handle.read().split("const OUTER_FILES", 1)[1].split("= [", 1)[1].split("]", 1)[0]
        names = {path.strip().strip('"').rsplit("/", 1)[1] for path in listed.split(",") if "res://" in path}
        folder = Path(ROOT) / "data" / "house_kit" / "outer"
        self.assertEqual(names, {path.name for path in folder.glob("*.json")})
        house_drawers.outer_rows(os.path.join(ROOT, "data", "house_kit"))

    def test_a_front_in_a_hall_wall_is_a_legend_row_around_the_ways_own_leaf(self):
        with open(os.path.join(ROOT, "data", "house_kit", "outer", "rock_homes.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["spaces"]
        self.assertEqual(rows["space:the-entrance-home"]["rooms"], ["17260"])
        for space, held in rows.items():
            self.assertIs(held["legend"], True, space)
            self.assertFalse(any(part["part"] == "door_leaf" for part in held["placements"]), space)

    def test_the_census_counts_a_legend_row_only_for_a_record_with_its_house(self):
        world = SimpleNamespace(outer={"space:home": {}}, homes={}, town_fronts={})
        way, front = {"room": "street", "dir": "north"}, "street"

        def drawer(record, facts):
            return house_drawers.icon_drawer(world, "space:home", record, way, front, facts, ())

        home = {"display": "legendhome", "icon": "house"}
        self.assertEqual(drawer(home, {"lh": {"culture": "dwarven"}}), "kit_portal")
        self.assertEqual(drawer(home, {}), "")
        self.assertEqual(drawer(dict(home, outside="none"), {}), "")

    def test_khuzur_outer_crown_valid(self) -> None:
        with open(OUTER_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-outer-1")
        spaces = doc.get("spaces") or {}
        self.assertIn("space:house-15120", spaces)
        khuzur = spaces["space:house-15120"]
        self.assertEqual(khuzur.get("rooms"), ["15120", "15121"])
        self.assertTrue(khuzur.get("old"))
        door_foot = khuzur.get("door_foot")
        self.assertIsInstance(door_foot, list)
        self.assertEqual(len(door_foot), 3)
        self.assertAlmostEqual(door_foot[1], 0.0, places=4)
        self.assertLess(door_foot[2], 0.0)
        placements = khuzur.get("placements") or []
        self.assertGreater(len(placements), 100)
        plinths = [p for p in placements if p.get("part") == "plinth"]
        glass = [p for p in placements if p.get("part") == "blind_glass"]
        doors = [p for p in placements if p.get("part") == "door_leaf"]
        self.assertGreaterEqual(len(plinths), 8)
        self.assertGreaterEqual(len(glass), 4)
        self.assertEqual(len(doors), 1)
        for p in plinths:
            self.assertLess(p["origin"][1] - p["size"][1] * 0.5, -4.0)
        for p in placements:
            self.assertIn("origin", p)
            self.assertIn("size", p)
            self.assertIn("shape", p)
            if p["shape"] == "hull":
                self.assertIn("points", p)
                self.assertIn("faces", p)

    def test_the_houses_with_fittings_of_their_own_are_stored_as_their_builders_lay_them(self) -> None:
        rows = way_records.read_sides(way_records.path_in(outer.EDGES_PATH.parent))
        made = {outer.KHUZUR: outer.khuzur_plan(rows), alkarambar.SPACE: alkarambar.plan()}
        with open(OUTER_PATH, encoding="utf-8") as handle:
            stored = json.load(handle)["spaces"]
        for space, plan in made.items():
            with self.subTest(space=space):
                self.assertEqual(json.loads(json.dumps(plan)), stored[space])
                leaf = next(row for row in plan["placements"] if row["part"] == "door_leaf")
                self.assertTrue(leaf["fittings"])

    def _yard(self) -> dict:
        with open(OUTER_PATH, encoding="utf-8") as handle:
            return json.load(handle)["spaces"]["space:the-inner-yard"]

    def test_inner_yard_is_walled_on_three_sides_with_one_plain_opening_at_the_way_in(self) -> None:
        house = self._yard()
        self.assertNotIn("way", house)
        self.assertEqual(house["leaf_kind"], "none")
        self.assertEqual(house["door_side"], "north")
        walls = [p for p in house["placements"] if p["part"] == "yard_wall"]
        self.assertFalse(any(p["part"] in ("arch", "archway", "pillar") for p in house["placements"]))
        foot_x, _, foot_z = house["door_foot"]
        near = [p for p in walls if abs(p["origin"][2] - foot_z) < 0.5]
        full = [p for p in near if p["origin"][1] - p["size"][1] / 2 <= 0.0 and p["size"][1] >= 3.5]
        self.assertEqual(len(full), 2)
        reach = sorted((p["origin"][0] - p["size"][0] / 2, p["origin"][0] + p["size"][0] / 2) for p in full)
        gap = reach[1][0] - reach[0][1]
        self.assertAlmostEqual(gap, 2.75, places=3)
        self.assertLess(reach[0][1], foot_x)
        self.assertGreater(reach[1][0], foot_x)
        lintel, = [p for p in near if p not in full]
        self.assertAlmostEqual(lintel["origin"][1] - lintel["size"][1] / 2, 3.4, places=3)
        self.assertAlmostEqual(lintel["size"][0], gap, places=3)
        for p in walls:
            self.assertGreaterEqual(p["origin"][1] + p["size"][1] / 2, 3.5)
            self.assertLessEqual(p["origin"][1] + p["size"][1] / 2, 4.5)
        sides = {"west": [p for p in walls if p["origin"][0] > 7],
                 "far": [p for p in walls if p["origin"][2] > 7],
                 "near": near}
        self.assertTrue(all(sides.values()))
        self.assertFalse([p for p in walls if p["origin"][0] < -7.5 and p["size"][2] > 1])

    def test_inner_yard_walls_and_house_stay_inside_the_cell_and_the_house_stands_east(self) -> None:
        house = self._yard()
        for p in house["placements"]:
            half = [p["size"][0] / 2, p["size"][2] / 2]
            if p["yaw"] % 180 == 90:
                half.reverse()
            reach = {"roof_plane": 0.6, "ridge": 0.6}.get(p["part"], 0.25 if p["part"] != "yard_wall" else 0.0)
            self.assertLessEqual(abs(p["origin"][0]) + half[0], 8.0 + reach + 1e-6, p["key"])
            self.assertLessEqual(abs(p["origin"][2]) + half[1], 8.0 + reach + 1e-6, p["key"])
        body = [p for p in house["placements"] if p["part"] not in ("yard_wall", "plinth", "roof_plane", "ridge")]
        self.assertTrue(body)
        self.assertTrue(all(p["origin"][0] < 1.0 for p in body))
        self.assertLess(sum(1 for p in body if p["origin"][0] > 0), 4)
        self.assertTrue(any(p["part"] == "roof_plane" and p["material"] == "tile" for p in house["placements"]))
        door, = [p for p in house["placements"] if p["part"] == "door" and p["key"].startswith("east/")]
        self.assertGreater(door["yaw"] % 360, 0)

    def test_mansion_and_yard_wall_close_the_street_side(self) -> None:
        house = self._yard()
        half = abs(house["door_foot"][2])
        spans = []
        for piece in house["placements"]:
            x, y, z = piece["origin"]
            width, height, depth = piece["size"]
            if piece["yaw"] % 180 == 90:
                width, depth = depth, width
            if x - width / 2 <= -half + 1e-6 and y - height / 2 <= 0.0 and y + height / 2 >= 3.5:
                spans.append((z - depth / 2, z + depth / 2))
        end = -half
        for start, stop in sorted(spans):
            self.assertLessEqual(start, end + 1e-6)
            end = max(end, stop)
        self.assertAlmostEqual(end, half)

    def test_inner_yard_fountain_stands_in_the_yard_clear_of_the_house_and_the_opening(self) -> None:
        house = self._yard()
        fountain, = house["props"]
        x, z = fountain["at"]
        reach = fountain["across"] / 2
        self.assertGreater(x - reach, 0.0)
        self.assertLess(x + reach, 7.5)
        self.assertLess(abs(z) + reach, 7.5)
        self.assertTrue(fountain["model"].endswith(".glb"))

    @staticmethod
    def entrance_rows(side: str, width: float = 2.95, height: float = 3.5) -> dict:
        window = {"at": [0.0, 0.0], "width": width, "height": height}
        row = {"drawer": "model:test", "states": ["open", "closed"], "leaf": {"kind": "plank", "size": [width, height]}, "faces": {
            "a": {"room": "street", "dir": "north", "exit": True, "window": dict(window)},
            "b": {"room": "in", "dir": side, "exit": True, "window": dict(window)}}}
        return {"way": row}

    def test_a_home_stands_at_the_way_with_a_door_of_its_own_size(self):
        for kind in homes.table()["types"]:
            for side in ("north", "south", "east", "west"):
                doc = outer.home_plan(homes.look_of(kind, "test"), "test", False, "test", ["in"], self.entrance_rows(side))
                leaf, = [p for p in doc["placements"] if p["part"] == "door_leaf"]
                self.assertEqual(leaf["size"][:2], homes.table()["doors"][homes.table()["types"][kind]["door"]])
                self.assertEqual(doc["door_side"], side)
                self.assertEqual(doc["way_opening"], [2.95, 3.5])
                self.assertEqual(doc["leaf_kind"], "plank")

    def test_a_home_refuses_a_way_whose_faces_disagree(self):
        rows = self.entrance_rows("south")
        rows["way"]["faces"]["a"]["window"]["width"] = 1.0
        with self.assertRaisesRegex(ValueError, "incompatible"):
            outer.home_plan(homes.look_of("hut", "test"), "test", False, "test", ["in"], rows)

    def test_the_name_decides_the_home_before_the_kind(self):
        self.assertEqual(outer.home_kind(["inside the barn"], "farm"), "barn")
        self.assertEqual(outer.home_kind(["a hut"], "hut"), "hut")
        self.assertEqual(outer.home_kind(["a farm"], "farm"), "farmhouse")
        self.assertEqual(outer.home_kind(["a hole"], "hobbit hole"), "")

    def test_the_stored_homes_are_what_the_rule_makes(self):
        with open(OUTER_PATH, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        for space in outer.HOMES:
            held = spaces[space]
            look = held["look"]
            made = homes.laid(homes.Look.from_saved(look), look["seed"], held["door_side"])
            self.assertEqual(json.loads(json.dumps(made["placements"])), held["placements"])

    def test_the_stored_homes_fit_the_way_they_stand_at(self):
        path = way_records.path_in(outer.EDGES_PATH.parent)
        if not os.path.exists(path):
            self.skipTest("no baked ways")
        with open(OUTER_PATH, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        rows = way_records.read_sides(path)
        for space in outer.HOMES:
            held, row = spaces[space], rows[spaces[space]["way"]]
            for face in row["faces"].values():
                self.assertEqual(held["way_opening"], [face["window"]["width"], face["window"]["height"]], space)
            leaf, = [p for p in held["placements"] if p["part"] == "door_leaf"]
            self.assertTrue(all(part <= whole for part, whole in zip(leaf["size"][:2], held["way_opening"], strict=True)), space)

    def test_operable_outer_homes_match_both_faces_and_the_leaf_of_the_baked_way(self):
        path = way_records.path_in(outer.EDGES_PATH.parent)
        rows = way_records.read_sides(path) if os.path.exists(path) else way_records.sides(house_drawers.Baked.read(str(outer.EDGES_PATH)))
        spaces = json.loads(outer_homes.OUT_PATH.read_text(encoding="utf-8"))["spaces"]
        for space, _, _ in outer_homes.OPERABLE_HOMES:
            with self.subTest(space=space):
                held = spaces[space]
                row = rows[held["way"]]
                self.assertEqual(row["drawer"], "model:" + space)
                self.assertIn("closed", row["states"])
                self.assertEqual(held["leaf_kind"], row["leaf"]["kind"])
                self.assertEqual(held["way_opening"], row["leaf"]["size"])
                self.assertEqual(len(row["faces"]), 2)
                inside = [face["dir"] for face in row["faces"].values() if face["room"] in held["rooms"] and face["exit"]]
                self.assertEqual(inside, [held["door_side"]])
                for face in row["faces"].values():
                    window = face["window"]
                    self.assertEqual(held["way_opening"], [window["width"], window["height"]])

    def test_every_stored_outer_plan_has_the_opening_and_the_leaf_of_its_baked_way(self):
        path = way_records.path_in(outer.EDGES_PATH.parent)
        if not os.path.exists(path):
            self.skipTest("no baked ways")
        rows = way_records.read_sides(path)
        for table in (outer.OUT_PATH, outer_homes.OUT_PATH, hobbit_plans.OUTER, outer_ruins.OUT_PATH):
            for space, held in json.loads(table.read_text(encoding="utf-8"))["spaces"].items():
                if table == outer_ruins.OUT_PATH:
                    with self.subTest(space=space):
                        front = [row for row in rows.values() if row.get("drawer") == "model:" + space
                                 and any(face["room"] in held["rooms"] and face["dir"] == held["door_side"] for face in row["faces"].values())]
                        shown = [row for row in front if not any(face["room"] not in held["rooms"] and face.get("covered") for face in row["faces"].values())]
                        self.assertEqual("way" in held, any("closed" in row["states"] for row in shown))
                if held.get("way"):
                    with self.subTest(space=space):
                        leaf, = [part for part in held["placements"] if part["part"] == "door_leaf"]
                        facts = refit_ways.way_facts(space, held, rows)
                        self.assertEqual(held.get("way_opening", leaf["size"][:2]), facts["way_opening"])
                        self.assertEqual(held["leaf_kind"], facts["leaf_kind"])

    @unittest.skip("parked for FIX.2105 by the user, 2026-12-27: rocks stand at the old mountain hut until the next bake")
    def test_the_outer_homes_fit_their_ways_door_sides_and_sites(self):
        path = os.path.join(ROOT, "data", "house_kit", "outer", "homes.json")
        with open(path, encoding="utf-8") as handle:
            spaces = json.load(handle)["spaces"]
        self.assertTrue(spaces)
        all_rows = house_drawers.outer_rows(os.path.join(ROOT, "data", "house_kit"))
        for space, held in spaces.items():
            self.assertIn(space, all_rows)
            look = held["look"]
            made = homes.laid(homes.Look.from_saved(look), look["seed"], held["door_side"])
            if held["leaf_kind"] == "none":
                self.assertNotIn("way", held)
                self.assertFalse(any(p["part"] == "door_leaf" for p in held["placements"]))
                expected = [p for p in json.loads(json.dumps(made["placements"])) if p["part"] != "door_leaf"]
            else:
                self.assertIn("way", held)
                self.assertEqual(len([p for p in held["placements"] if p["part"] == "door_leaf"]), 1)
                expected = json.loads(json.dumps(made["placements"]))
            self.assertEqual(expected, held["placements"])
        ways_path = way_records.path_in(outer.EDGES_PATH.parent)
        if not os.path.exists(ways_path):
            return
        world = house_drawers.Baked(ROOT)
        rows = way_records.read_sides(ways_path)
        ground = home_site.read(Path(ROOT) / "data" / "world", world.spaces)
        for space, held in spaces.items():
            record = world.spaces[space]
            members = [str(room) for room in record.get("claimed") or record["members"]]
            (key, face, row), _ = outer_homes._entries(space, members, rows, record["front"]["room"])
            self.assertEqual(held["door_side"], face["dir"], space)
            if held["leaf_kind"] == "none":
                self.assertEqual(row["leaf"]["kind"], "none", space)
            else:
                self.assertEqual(held["way"], key, space)
                self.assertIn("closed", row["states"], space)
                for end in row["faces"].values():
                    self.assertEqual(held["way_opening"], [end["window"]["width"], end["window"]["height"]], space)
                leaf, = [p for p in held["placements"] if p["part"] == "door_leaf"]
                self.assertTrue(all(part <= whole for part, whole in zip(leaf["size"][:2], held["way_opening"], strict=True)), space)
            outside = next(h for h in row["faces"].values() if h["room"] == face["far"])
            fit = record["front_fit"]
            door = tuple(at * home_site.CELL_UNITS + toward + along for at, toward, along in zip(fit["at"], fit["toward"], outside["window"]["at"], strict=True))
            site = home_site.Site(space, door, face["dir"], record["land"])
            look = homes.Look.from_saved(held["look"])
            near = replace(ground, homes={k: r for k, r in ground.homes.items() if k != space})
            self.assertEqual(home_site.problem(site, look, near), "", space)


if __name__ == "__main__":
    unittest.main()
