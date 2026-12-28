import json
import math
import unittest
from pathlib import Path

from bake.edges import door_look, plots
from bake.shared import grid, map_seed
from tools.house_lab import ingrove_props, log_houses, part_mesh, plot_houses

ROOT = Path(__file__).resolve().parents[1]
HALF = grid.CELL_UNITS / 2


def readings():
    return json.loads((ROOT / "data/overlays/readings.json").read_text(encoding="utf-8"))["rooms"]


def seed_rooms():
    return map_seed.read_cached(ROOT / "data/map").rooms


def plan_of(design):
    return json.loads((plot_houses.OUT / f"{design}.json").read_text(encoding="utf-8"))


def cage_rooms():
    return [room for room in seed_rooms() if "former use was as a trap for large game" in " ".join(room.first("description", "").split())]


def bounds(room, layout):
    hand = layout.get(room.key, {})
    x, y, _ = hand.get("local", {}).get("at", room.coord())
    width, depth = hand.get("size", {}).get("cells", (1.0, 1.0))
    return x - width / 2, y - depth / 2, x + width / 2, y + depth / 2


class MirroredHallwayTest(unittest.TestCase):
    def test_log_houses_with_an_internal_stair_have_upper_storeys_and_plank_lining(self):
        by_id = {room.id: room for room in seed_rooms()}
        multi_storey = []
        for design, row in log_houses.table()["houses"].items():
            members = {int(room) for room in row["rooms"].split(",")}
            if any(exit.dir in ("up", "down") and any(int(target) in members for target in exit.to) for room in members for exit in by_id[room].exits):
                multi_storey.append(design)
                plot = plots.Plot.read(design)
                self.assertGreater(plot.storeys, 1, design)
                plan = plan_of(design)
                self.assertEqual("plank", plan["finish"]["lining"])
                upper = {int(p["key"].split("/", 1)[0][1:]) for p in plan["placements"] if p["key"].split("/", 1)[0][1:].isdigit() and p["key"].startswith("s")}
                self.assertTrue(set(range(1, plot.storeys)) <= upper, design)
        self.assertTrue(multi_storey, "no log house with a stair between its own rooms was exercised")

    def test_hallway_props_glbs_match_imported_pieces_bounds(self):
        imported = json.loads((ROOT / "data/props/imported_pieces.json").read_text(encoding="utf-8"))["pieces"]
        for name in ("hall-mirror", *ingrove_props.GUEST_DOORS):
            glb = ROOT / "assets/house_parts/vale_village" / f"{name}.glb"
            self.assertTrue(glb.is_file(), f"missing {glb}")
            low, high = part_mesh.bounds(part_mesh.read(glb))
            width = high[0] - low[0]
            height = high[1] - low[1]
            depth = high[2] - low[2]
            key = "vale_" + name.replace("-", "_")
            self.assertIn(key, imported)
            entry = imported[key]
            self.assertEqual(entry["path"], f"res://assets/house_parts/vale_village/{name}.glb")
            self.assertAlmostEqual(width, entry["width"], places=2)
            self.assertAlmostEqual(height, entry["height"], places=2)
            self.assertAlmostEqual(depth, entry["depth"], places=2)
            self.assertAlmostEqual(low[1], 0.0, places=3)

    def test_mirrored_hallways_show_their_distinct_door_colours_and_mirrors_facing_in(self):
        hallways = [room for room in seed_rooms() if "mirrored hallway" in " ".join(room.first("description", "").split()).lower()]
        self.assertTrue(hallways)
        authored = readings()
        palette = {"vale_" + name.replace("-", "_") for name in ingrove_props.GUEST_DOORS}
        self.assertEqual(len(palette), len(set(ingrove_props.GUEST_DOORS.values())), "guest doors need genuinely distinct paints")
        for room in hallways:
            entry = authored[room.key]
            self.assertTrue(entry["curated"])
            hand = entry["hand"]
            doors = [item["pieces"][0] for item in hand if item["pieces"][0] in palette]
            mirrors = [item for item in hand if "vale_hall_mirror" in item["pieces"]]
            self.assertEqual(set(doors), palette)
            self.assertEqual(len(doors), len(set(doors)))
            sides = set()
            for item in hand:
                self.assertEqual(item["prop"], "wall_relief")
                x, y = item["at"]
                self.assertLessEqual(max(abs(x), abs(y)), HALF - 0.5)
                side = (270 if x > 0 else 90) if abs(x) > abs(y) else (180 if y > 0 else 0)
                self.assertEqual(side, item["facing"] % 360)
                if item in mirrors:
                    sides.add(side)
            self.assertEqual(sides, {0, 90, 180, 270}, "the mirrored hall needs a mirror on every wall")
            self.assertFalse(any(exit.dir in ("north", "east", "south", "west") for exit in room.exits), "painted guest doors are decorative")


class BearTrapTest(unittest.TestCase):
    def test_cage_yard_is_open_to_the_street_opposite_its_hidden_way(self):
        fences = json.loads((ROOT / "data/house_kit/street_fences.json").read_text(encoding="utf-8"))
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        cages = cage_rooms()
        self.assertTrue(cages)
        for cage in cages:
            west, south, east, north = bounds(cage, layout)
            roads = [room for room in seed_rooms() if room.first("area") == cage.first("area") and room.first("terrain") == "CITY"]
            shared = []
            for road in roads:
                left, bottom, right, top = bounds(road, layout)
                if min(north, top) > max(south, bottom):
                    if math.isclose(east, left):
                        shared.append((road, "east", "west"))
                    if math.isclose(west, right):
                        shared.append((road, "west", "east"))
                if min(east, right) > max(west, left):
                    if math.isclose(north, bottom):
                        shared.append((road, "north", "south"))
                    if math.isclose(south, top):
                        shared.append((road, "south", "north"))
            hidden = {exit.dir for exit in cage.exits if "HIDDEN" in exit.door_flags}
            exposed = [(road, own, other) for road, own, other in shared if other in hidden]
            self.assertTrue(exposed, cage.key)
            for road, own, other in exposed:
                edge = next((edge for edge in fences if set(edge.split("|")) == {f"{cage.id}:{own}", f"{road.id}:{other}"}), "")
                self.assertIn(edge, fences, (cage.first("name"), road.first("name")))
                self.assertEqual(0.0, fences[edge]["height"])

    def test_cage_is_unique_placed_toward_the_hidden_way_and_has_barrels_beside_it(self):
        cages = cage_rooms()
        self.assertTrue(cages)
        authored = readings()
        cardinal = {"west": (-1.0, 0.0), "east": (1.0, 0.0), "north": (0.0, 1.0), "south": (0.0, -1.0)}
        for room in cages:
            hand = authored[room.key]["hand"]
            cage, = [item for item in hand if item["pieces"] == ["vale_bear_cage"]]
            hidden = [exit for exit in room.exits if "HIDDEN" in exit.door_flags]
            self.assertTrue(hidden)
            yaw = math.radians(180.0 - cage["facing"])
            lock = (-math.cos(yaw), -math.sin(yaw))
            self.assertTrue(any(math.dist(lock, cardinal[exit.dir]) < 0.001 for exit in hidden))
            barrels = [item for item in hand if item["pieces"] == ["rustic_barrel"]]
            self.assertGreater(len(barrels), 1)
            self.assertEqual(len({tuple(item["at"]) for item in barrels}), len(barrels))
            for barrel in barrels:
                self.assertGreater(math.dist(barrel["at"], cage["at"]), 0.0)
                self.assertLess(math.dist(barrel["at"], cage["at"]), HALF)

    def test_hidden_cage_ways_have_sealed_and_discovered_house_variants(self):
        opposite = {"east": "west", "west": "east", "north": "south", "south": "north"}
        designs = log_houses.table()["houses"]
        covered = 0
        for cage in cage_rooms():
            for exit in cage.exits:
                if "HIDDEN" not in exit.door_flags:
                    continue
                for target in exit.to:
                    candidates = [design for design, row in designs.items() if int(target) in {int(room) for room in row["rooms"].split(",")}]
                    self.assertTrue(candidates, (cage.key, target))
                    for design in candidates:
                        plot = plots.Plot.read(design)
                        plan = plan_of(design)
                        side = opposite[exit.dir]
                        hidden_cells = {f"{x}.{y}": ways[side] for (x, y), ways in plot.hidden.items() if side in ways}
                        self.assertTrue(hidden_cells, design)
                        for cell, way in hidden_cells.items():
                            self.assertEqual([], plan["frames"][cell][side]["way"])
                            opened = [door for door in plan["doors"] if door["side"] == side and cell in door["ways"]]
                            self.assertTrue(opened, (design, cell))
                            for door in opened:
                                self.assertEqual([way.width, way.height], door["frames"][cell]["way"][2:])
                            covered += 1
                look = door_look.of({"door": {"named": "", "called": "", "cover": "wall", "flags": exit.door_flags},
                                     "kit": {"cause": "building", "kit": "mannish"}, "faces": 3, "hand_open": False})
                self.assertEqual("wall", look["cover"])
                self.assertTrue(look["walled"])
        self.assertGreater(covered, 0)


class IngroveDetailsTest(unittest.TestCase):
    def test_every_log_house_design_has_plank_plot(self):
        log_table = json.loads((ROOT / "data/house_kit/log_houses.json").read_text(encoding="utf-8"))
        self.assertTrue(log_table["houses"])
        for design in log_table["houses"]:
            plan = plan_of(design)
            self.assertGreater(plan.get("wall_top", 0.0), 0.0)
            self.assertEqual(plan["finish"]["lining"], "plank")


if __name__ == "__main__":
    unittest.main()
