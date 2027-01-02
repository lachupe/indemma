# tier: fast
# guards: tools/house_lab/lorien_city.py tools/house_lab/lorien_parts.py data/house_kit/lorien_city.json data/house_kit/mallorn_frames.json
"""The rules of the dressing of Caras Galadhon (tools/house_lab/lorien_city.py): the wall closes, the ground stays under it."""
import base64
import json
import math
import os
import unittest
from itertools import pairwise

import numpy as np

from bake.inputs import hillside_spec
from tools.house_lab import lorien_city as city
from tools.house_lab import lorien_parts as parts
from tools.house_lab import part_mesh

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def scene(name="lorien_city.json"):
    with open(os.path.join(ROOT, "data/house_kit", name), encoding="utf-8") as handle:
        return json.load(handle)


class TheWall(unittest.TestCase):
    def setUp(self):
        self.ground = city.Ground({})

    def test_the_stretches_meet_and_keep_their_length(self):
        last = None
        for row in city.LINE:
            points = city.outline(row)
            if last is not None:
                self.assertLess(math.dist(last, points[0]), 0.05, row)
            last = points[-1]
            for _, _, _, long in city.runs(row):
                self.assertTrue(0.75 < long / parts.WALL_LONG < 1.25, (row, long))

    def test_the_outside_lies_on_the_right_hand(self):
        far, foot = city.off_line(np.array([120.0, 0.0, -120.0]), np.array([0.0, -120.0, 0.0]), self.ground.line)
        self.assertTrue(np.all(far > 0) and np.all(foot))
        self.assertLess(float(city.around(np.array(0.0), np.array(0.0), self.ground.line)), 0)

    def test_the_line_is_one_closed_ring_with_no_sharp_turn(self):
        line = city.joined()
        self.assertLess(math.dist(line[0], line[-1]), 0.05)
        ring = np.vstack([line, line[1:3]])
        ways = np.diff(ring, axis=0)
        angles = np.arctan2(ways[:, 1], ways[:, 0])
        turns = np.abs((np.diff(angles) + math.pi) % math.tau - math.pi)
        self.assertLess(float(np.degrees(turns.max())), 12.0)

    def test_the_pieces_follow_the_ring_whole_and_none_lies_on_its_outer_side(self):
        pieces = self.ground.pieces
        self.assertEqual(len(pieces), len(city.pieces()))
        for i, outline in enumerate(pieces):
            here, foot = city.off_line(outline[:, 0], outline[:, 1], self.ground.line)
            self.assertLess(float(np.abs(here).max()), 0.05, i)
            self.assertTrue(np.all(foot), i)
            nxt = pieces[(i + 1) % len(pieces)]
            self.assertLess(math.dist(outline[-1], nxt[0]), 0.05, i)
        for row in city.wall(__import__("random").Random(1)):
            self.assertEqual(row["curve"][2], city.WHOLE)

    def test_the_gate_piece_is_the_one_that_carries_the_passage(self):
        rows = city.wall(__import__("random").Random(7))
        self.assertEqual([r["kind"] for r in rows].count(city.GATE_KIND), 1)
        self.assertEqual(rows[city.GATE_PIECE]["kind"], city.GATE_KIND)
        self.assertEqual(rows[city.GATE_PIECE]["curve"][:2], [0.0, 1.0])

    def test_the_rooms_of_the_gate_are_where_the_map_has_them(self):
        cells = {row["id"]: cell for cell, row in city.rooms_of("space:lorien", whole=True)}
        with open(os.path.join(ROOT, "data/map/rooms/021.txt"), encoding="utf-8") as handle:
            text = handle.read()
        for room, cell in (("21954", city.BRIDGE_ROOM), ("21955", city.GATE_ROOM), ("21956", city.PATH_ROOM)):
            self.assertEqual(cells[room], cell, room)
            block = next(b for b in text.split("\nroom ") if "\nid %s\n" % room in b)
            said = next(row.split()[1:3] for row in block.split("\n") if row.startswith("coord "))
            self.assertEqual([float(v) for v in said], list(cell), room)

    def test_the_wall_runs_through_the_gates_room_between_the_path_and_the_bridge(self):
        off = lambda cell: float(city.off_line(*(np.array([v]) for v in city.spot(cell)), self.ground.line)[0][0])
        self.assertTrue(parts.FRONT_IN < off(city.GATE_ROOM) < parts.FRONT_OUT)
        self.assertGreater(off(city.BRIDGE_ROOM), 10.4)
        self.assertLess(off(city.PATH_ROOM), parts.FRONT_IN)
        self.assertGreater(off(city.ROAD_ROOM), parts.FOSSE_AT)
        foot, along, _ = city.gate_frame()
        self.assertLess(abs(float((city.spot(city.GATE_ROOM) - foot) @ along)), 0.05)

    def test_no_room_of_the_ground_lies_under_the_slope_but_the_gates(self):
        for cell, row in city.rooms_of("space:lorien").items():
            if row["id"] == "21955" or row["terrain"] in city.WET or row["terrain"] == "UNDERWATER":
                continue
            here = float(city.off_line(*(np.array([v]) for v in city.spot(cell)), self.ground.line)[0][0])
            self.assertFalse(-7.9 < here < 10.0, (row["id"], here))

    def test_a_room_of_the_hillside_is_ground_however_high_it_stands(self):
        ground = {row["id"] for row in city.rooms_of("space:lorien").values()}
        self.assertEqual(hillside_spec.on_map("data/map")["space:lorien"].rooms - ground, set())

    def test_no_tree_of_the_grove_stands_in_a_room_of_the_ground(self):
        rooms = {row["id"]: city.spot(cell) for cell, row in city.rooms_of("space:lorien").items()}
        for x, z, *_ in scene()["grove"]:
            for room, (east, south) in rooms.items():
                self.assertGreater(max(abs(x - east), abs(z - south)), city.CELL / 2, (room, x, z))

    def test_the_bridge_goes_due_south_from_its_room_to_the_road(self):
        for south in (0.0, parts.SPAN_TO):
            self.assertLess(math.dist(city.on_gate(*parts.on_span(0.0, south)), city.spot(city.BRIDGE_ROOM) + (0.0, south)), 0.05)
        self.assertGreater(city.spot(city.BRIDGE_ROOM)[1] + parts.SPAN_TO, city.spot(city.ROAD_ROOM)[1] - 1.0)

    def test_the_gates_own_door_hangs_in_the_front(self):
        table = scene("mallorn_frames.json")
        seat = table["gates"][city.GATE_WAY]["seats"]["a"]
        door = city.spot(city.BRIDGE_ROOM) + (city.CELL / 2, 0.0)
        at = door + (seat["at"][1], -seat["at"][0])
        self.assertLess(math.dist(at, city.on_gate(0.0, parts.LEAF_AT)), 0.01)
        turn = seat["turn"] + math.pi / 2
        self.assertLess(math.dist((math.sin(turn), math.cos(turn)), city.gate_frame()[2]), 0.001)
        self.assertEqual(sorted(table["laid"]), ["21954", "21955"])

    def test_both_fronts_stand_in_the_slope_and_nothing_of_them_comes_before_its_foot(self):
        made = parts.Fine("front")
        parts.front(made, parts.FRONT_OUT, 1, parts.ground_at(parts.FRONT_OUT), 0.2)
        parts.cheeks(made, parts.FRONT_OUT, 10.62, True)
        spots = np.array([row[:3] for row in made.rows])
        self.assertLess(float(spots[:, 2].max()), 10.95)
        over = spots[(np.abs(spots[:, 0]) > parts.FRONT_HALF + 0.05) & (spots[:, 2] < 10.0)]
        ground = np.interp(over[:, 2], [q[0] for q in parts.PROFILE], [q[1] for q in parts.PROFILE])
        self.assertLess(float((over[:, 1] - ground).max()), 0.2)

    def test_the_far_wall_is_cut_as_wide_as_the_near_one(self):
        for columns in (52, 13):
            xs = parts.gate_columns(columns)
            self.assertLess(float(np.abs(xs - parts.FRONT_HALF).min()), 1e-9)
            self.assertLess(float(np.abs(xs + parts.FRONT_HALF).min()), 1e-9)

    def test_paving_meets_the_bridge_only_from_the_south(self):
        bridge_x, bridge_z = city.spot(city.BRIDGE_ROOM)
        south = bridge_z + city.CELL / 2
        self.assertTrue(all(abs(p[0] - bridge_x) < 1e-6 for p in self.ground.causeway))
        self.assertTrue(all(p[1] >= south - 1e-6 for p in self.ground.causeway))
        x, z = np.meshgrid(np.arange(bridge_x - 8, bridge_x + 8.1, 1.0), np.arange(60.0, 82.1, 1.0))
        self.assertLess(float(self.ground.paved(x, z).max()), 0.3)
        x, z = np.meshgrid(np.arange(bridge_x - 16, bridge_x - 9.9, 1.0), np.arange(60.0, 90.1, 1.0))
        self.assertLess(float(self.ground.raised(x, z).max()), 0.3)

    def test_the_fosse_is_as_deep_on_both_sides_of_the_bridge_and_under_it(self):
        bridge_x = city.spot(city.BRIDGE_ROOM)[0]
        ring = city.joined()
        depths = []
        for a, b in pairwise(ring):
            way = (b - a) / np.linalg.norm(b - a)
            mid = (a + b) / 2
            away = np.array((-way[1], way[0]))
            if float(city.off_line(np.array([mid[0] + away[0] * 3]), np.array([mid[1] + away[1] * 3]), ring)[0][0]) < 0:
                away = -away
            p = mid + away * parts.FOSSE_AT
            depths.append((float(mid[0]), float(self.ground.level(np.array([p[0]]), np.array([p[1]]))[0]), bool(mid[1] > 40)))
        for x, depth, _ in depths:
            self.assertLess(depth, parts.WATER_LEVEL - 0.1, (x, depth))
        west = [d for x, d, south in depths if south and x < bridge_x - 4]
        east = [d for x, d, south in depths if south and bridge_x + 4 < x < bridge_x + 36]
        self.assertTrue(west and east)
        self.assertLess(abs(float(np.mean(west)) - float(np.mean(east))), 0.1)

    def test_laid_ground_lies_below_the_water_along_every_water_line(self):
        said = scene()
        land = said["land"]
        wide = round(2 * land["reach"] / land["spacing"]) + 1
        level = np.frombuffer(base64.b64decode(land["level"]), "<i2").reshape(wide, wide) / 100.0
        lines = said["water"]["lines"]
        self.assertEqual(len(lines), 1)
        ring = np.array(lines[0], float)
        self.assertLess(math.dist(ring[0], ring[-1]), 0.01)
        worst = -99.0
        for a, b in pairwise(ring):
            way = (b - a) / np.linalg.norm(b - a)
            side = np.array((-way[1], way[0]))
            for share in (0.0, 0.5):
                for across in (-said["water"]["half"], 0.0, said["water"]["half"]):
                    p = a + (b - a) * share + side * across
                    u = (p[0] + land["reach"]) / land["spacing"]
                    v = (p[1] + land["reach"]) / land["spacing"]
                    i, j = int(np.clip(math.floor(u), 0, wide - 2)), int(np.clip(math.floor(v), 0, wide - 2))
                    fu, fv = u - i, v - j
                    height = (level[j, i] * (1 - fu) + level[j, i + 1] * fu) * (1 - fv) + (level[j + 1, i] * (1 - fu) + level[j + 1, i + 1] * fu) * fv
                    worst = max(worst, float(height))
        self.assertLess(worst, parts.WATER_LEVEL, worst)

    def test_every_wall_piece_edge_lies_below_the_laid_ground(self):
        for edge, low in ((parts.PROFILE[0][0], parts.PROFILE[0][1]), (parts.PROFILE[-1][0], parts.PROFILE[-1][1])):
            for _, (middle, turn, radius, long) in city.pieces():
                for x in np.linspace(-long / 2, long / 2, 9):
                    at = turn + x / radius if radius else turn
                    away = np.array((math.sin(at), math.cos(at))) if radius else np.array((math.sin(turn), math.cos(turn)))
                    base = middle + away * radius if radius else middle + x * np.array((math.cos(turn), -math.sin(turn)))
                    p = base + away * edge
                    ground = float(self.ground.level(np.array([p[0]]), np.array([p[1]]))[0])
                    self.assertGreater(ground, low + 0.02, (edge, p, ground, low))

    def test_the_ground_stays_under_the_wall(self):
        x, z = np.meshgrid(np.arange(-110, 111, 2.0), np.arange(-110, 111, 2.0))
        here, foot = city.off_line(x, z, self.ground.line)
        under = foot & (here > parts.EDGE_IN + 1) & (here < parts.EDGE_OUT - 1)
        wall = np.interp(here, [p[0] for p in parts.PROFILE], [p[1] for p in parts.PROFILE])
        self.assertTrue(np.all(self.ground.level(x, z)[under] < wall[under]))

    def test_no_ground_is_taken_away_where_no_wall_piece_stands(self):
        said = scene()["land"]
        wide = round(2 * said["reach"] / said["spacing"])
        laid = np.frombuffer(base64.b64decode(said["laid"]), "<i2").reshape(wide, wide)
        axis = np.linspace(-said["reach"], said["reach"], wide + 1)
        x, z = np.meshgrid(axis, axis)
        here, foot = city.off_line(x, z, self.ground.line)
        under = foot & (here > parts.EDGE_IN) & (here < parts.EDGE_OUT)
        bare = under[:-1, :-1] & under[1:, :-1] & under[:-1, 1:] & under[1:, 1:]
        far = np.hypot(x, z) > said["reach"] + 1.0
        gone = far[:-1, :-1] & far[1:, :-1] & far[:-1, 1:] & far[1:, 1:]
        holes = np.argwhere((laid == 0) & ~bare & ~gone)
        self.assertEqual(len(holes), 0, [(float(axis[i]), float(axis[j])) for j, i in holes[:12]])

    def test_the_way_from_the_road_through_the_bridge_and_the_gate_can_be_walked_at_the_drawn_height(self):
        stops = city.walks()
        way = [city.spot(city.ROAD_ROOM), city.spot(city.BRIDGE_ROOM), *(np.array(p) for p in stops["21954|21955"]), city.spot(city.GATE_ROOM), *(np.array(p) for p in stops["21955|21956"]), city.spot(city.PATH_ROOM)]
        foot, along, _ = city.gate_frame()
        for a, b in pairwise(way):
            for t in np.linspace(0.0, 1.0, 61):
                p = a + (b - a) * t
                here, on = city.off_line(np.array([p[0]]), np.array([p[1]]), self.ground.line)
                height = float(np.interp(float(here[0]), [q[0] for q in parts.PROFILE], [q[1] for q in parts.PROFILE]))
                if bool(on[0]) and height >= 0.35:
                    self.assertLess(abs(float((p - foot) @ along)), parts.LEAF_WIDE - 0.2, (p, float(here[0])))

    def test_the_room_behind_the_gate_keeps_the_lane_clear(self):
        middle = city.spot(city.PATH_ROOM)
        strips = city.clear()["21956"]
        for off in np.arange(-1.2, parts.MOUTH_IN - 1.0, -0.4):
            for across in np.linspace(-parts.PASS_HALF, parts.PASS_HALF, 9):
                x, z = city.on_gate(across, off) - middle
                self.assertTrue(any(a <= x <= a + wide and b <= z <= b + deep for a, b, wide, deep in strips), (across, off))
        self.assertFalse(any(a <= 0.0 <= a + wide and b <= 0.0 <= b + deep for a, b, wide, deep in strips))

    def test_the_causeway_comes_down_to_the_brink_beside_the_bridge(self):
        bridge_x = city.spot(city.BRIDGE_ROOM)[0]
        x, z = (v.ravel() for v in np.meshgrid(np.arange(-70.0, -20.0, 0.5), np.arange(75.0, 95.0, 0.5)))
        ring = city.around(x, z, self.ground.line)
        brink = (ring > parts.EDGE_OUT + 0.1) & (ring < parts.EDGE_OUT + 0.6) & (np.abs(x - bridge_x) > 4.7)
        self.assertGreater(int(brink.sum()), 20)
        self.assertLess(float(self.ground.level(x, z)[brink].max()), parts.OUTSIDE + 0.5)

    def test_no_floor_of_a_room_is_buried(self):
        rooms = {(422.0, -143.0): {"id": "a", "terrain": "FOREST"}}
        a = city.spot((422.0, -143.0))
        x, z = np.meshgrid(np.arange(-8, 9, 2.0) + a[0], np.arange(-8, 9, 2.0) + a[1])
        self.assertTrue(np.all(city.Ground(rooms).level(x, z) <= 0.0 + 0.2))


class TheFiles(unittest.TestCase):
    def test_no_daylight_falls_through_a_leaf_of_the_gate(self):
        leaf = part_mesh.read(os.path.join(ROOT, "assets", city.FOLDER + "gate-leaf.glb"))
        corners = np.concatenate([each["vertices"][each["triangles"]] for each in leaf])
        core = corners[np.all(np.abs(corners[:, :, 2]) < 1e-4, axis=1)]
        turns = np.cross(core[:, 1] - core[:, 0], core[:, 2] - core[:, 0])[:, 2] / 2.0
        for face in (-1.0, 1.0):
            self.assertGreaterEqual(float(np.sum(np.maximum(turns * face, 0.0))), parts.LEAF_WIDE * parts.LEAF_HIGH - 1e-3, face)
        self.assertLessEqual(float(core[:, :, 1].min()), 0.0)
        self.assertGreaterEqual(float(core[:, :, 0].max()), parts.LEAF_WIDE + 0.004)

    def test_every_model_is_there(self):
        said = scene()
        files = {group["file"] for group in said["lawn"] + said["forest"]["groups"]} | {city.FOLDER + form % row["kind"] for row in said["wall"] for form in ("rampart-%s", "rampart-%s-far", "rampart-blades-%s")} | {city.FOLDER + form for form in ("gate-frame", "gate-landing", "gate-far", "gate-leaf", "flet-lamp", "flet-crystal")}
        for file in files:
            self.assertTrue(os.path.exists(os.path.join(ROOT, "assets", file + ".glb")), file)

    def test_the_baked_ground_outside_the_wall_is_cut_and_the_city_lays_its_own(self):
        line = city.Ground({}).line
        cuts = scene("mallorn_frames.json")["frames"]["space:lorien"]["cuts"]
        land = scene()["land"]
        reach, spacing = land["reach"], land["spacing"]
        wide = round(2 * reach / spacing)
        laid = np.frombuffer(base64.b64decode(land["laid"]), dtype="<i2").reshape(wide, wide)
        paved = np.frombuffer(base64.b64decode(land["paved"]), dtype="<i2").reshape(wide + 1, wide + 1)
        samples = [(x, z) for x in range(-130, -41, 6) for z in range(76, 112, 6)] + [(-60.0, 92.0), (-56.0, 96.0), (-64.0, 90.0)]
        for x, z in samples:
            self.assertTrue(any(a <= x < a + w and b <= z < b + h for a, b, w, h in cuts), (x, z))
            if float(city.off_line(np.array([float(x)]), np.array([float(z)]), line)[0][0]) > 22.0:
                self.assertEqual(int(laid[int((z + reach) // spacing), int((x + reach) // spacing)]), 1, (x, z))
        bridge_x = city.spot(city.BRIDGE_ROOM)[0]
        for x in range(-130, -55, 2):
            for z in range(76, 112, 2):
                if abs(x - bridge_x) > 9.0:
                    here = int(paved[int(round((z + reach) / spacing)), int(round((x + reach) / spacing))])
                    ring, _ = city.off_line(np.array([float(x)]), np.array([float(z)]), line)
                    if here > 30:
                        self.assertTrue(city.ROAD[0] - 1.5 < float(ring[0]) < city.ROAD[1] + 1.5, (x, z, float(ring[0])))

    def test_the_bake_lays_the_wall_tops_as_grass_and_keeps_the_gate_built(self):
        from bake.shared import wood_city
        held = city.json.load(city.gzip.open(os.path.join(ROOT, "data/world/edges.json.gz")))["frames"]["space:lorien"]["rooms"]
        rooms = {}
        for path in ("021", "022", "119"):
            with open(os.path.join(ROOT, "data/map/rooms/%s.txt" % path), encoding="utf-8") as handle:
                text = handle.read()
            for block in text.split("\nroom ")[1:]:
                lines = block.split("\n")
                ident = [row[3:] for row in lines if row.startswith("id ")]
                if ident and ident[0] in held:
                    rooms[ident[0]] = {"name": next(row[5:] for row in lines if row.startswith("name ")), "terrain": next(row[8:] for row in lines if row.startswith("terrain "))}
        laid = wood_city.laid(rooms, {"city": {"rooms": list(held)}})
        for wall_top in ("22040", "22041", "22042", "22047"):
            self.assertEqual(laid[wall_top]["terrain"], wood_city.GROUND, wall_top)
        for built in ("21954", "21955", "22043", "22044", "22046"):
            self.assertEqual(laid[built]["terrain"], rooms[built]["terrain"], built)

    def test_the_landing_is_an_abutment_in_the_bank_and_does_not_reach_the_fosse_floor(self):
        made = parts.landing("gate-landing")
        low = min(row[1] for row in made.rows)
        self.assertGreater(low, parts.WATER_LEVEL + 2.5)

    def test_the_old_bank_and_fosse_of_the_hand_are_gone_from_the_city(self):
        with open(os.path.join(ROOT, "data/overlays/layout_hand.json"), encoding="utf-8") as handle:
            held = json.load(handle)["spaces"]["space:lorien"]
        self.assertNotIn("earthworks", held)

    def test_a_flet_stands_in_a_frame_of_the_table(self):
        table = scene("mallorn_frames.json")
        for key, row in table["flets"].items():
            self.assertIn(row["frame"], table["frames"], key)
            self.assertEqual(len(row["trunk"]), 2, key)


if __name__ == "__main__":
    unittest.main()
