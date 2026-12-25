# tier: fast
"""The rules of the dressing of Caras Galadhon (tools/house_lab/lorien_city.py): the wall closes, the ground stays under it."""
# guards: tools/house_lab/lorien_city.py tools/house_lab/lorien_parts.py data/house_kit/lorien_city.json data/house_kit/mallorn_frames.json
import base64
import json
import math
import os
import unittest
from itertools import pairwise

import numpy as np

from tools.house_lab import lorien_city as city
from tools.house_lab import lorien_parts as parts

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
        row = rows[city.GATE_PIECE]
        turn = row["turn"]
        radius = row["curve"][0]
        centre = np.array(row["at"], float)
        way = np.array((math.sin(turn), math.cos(turn)))
        line_at = centre + way * radius
        outside = line_at + way * 10.7
        inside = line_at - way * 8.6
        for point, cell in ((outside, (421.5, -147.5)), (inside, (421.5, -146.5))):
            middle = city.spot(cell)
            self.assertLess(abs(point[0] - middle[0]), city.CELL / 2, cell)
            self.assertLess(abs(point[1] - middle[1]), city.CELL / 2, cell)

    def test_paving_meets_the_bridge_only_from_the_south(self):
        bridge_x, bridge_z = city.spot((420.5, -147.5))
        south = bridge_z + city.CELL / 2
        self.assertTrue(all(abs(p[0] - bridge_x) < 1e-6 for p in self.ground.causeway))
        self.assertTrue(all(p[1] >= south - 1e-6 for p in self.ground.causeway))
        x, z = np.meshgrid(np.arange(bridge_x - 8, bridge_x + 8.1, 1.0), np.arange(60.0, 82.1, 1.0))
        self.assertLess(float(self.ground.paved(x, z).max()), 0.3)
        x, z = np.meshgrid(np.arange(bridge_x - 16, bridge_x - 9.9, 1.0), np.arange(60.0, 90.1, 1.0))
        self.assertLess(float(self.ground.raised(x, z).max()), 0.3)

    def test_the_fosse_is_as_deep_on_both_sides_of_the_bridge_and_under_it(self):
        bridge_x = city.spot((420.5, -147.5))[0]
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
        middle, turn, radius, long = city.pieces()[city.GATE_PIECE][1]
        scale = long / parts.WALL_LONG
        tangent = np.array((math.cos(turn), -math.sin(turn)))
        axis = np.array((math.sin(turn), math.cos(turn)))
        origin = np.array(middle) + axis * radius
        door = origin + tangent * parts.PASS_AT * scale
        outer, inner = door + axis * (parts.PASS_TO - 0.5), door + axis * (parts.EDGE_IN + 0.2)
        gate, path = city.spot((421.5, -147.5)), city.spot((421.5, -146.5))
        self.assertTrue(abs(outer[0] - gate[0]) < 8 and abs(outer[1] - gate[1]) < 8, outer)
        self.assertTrue(abs(inner[0] - path[0]) < 8 and abs(inner[1] - path[1]) < 8, inner)
        way = [city.spot((420.5, -148.5)), city.spot((420.5, -147.5)), outer, inner, inner - axis * 3.0]
        for a, b in pairwise(way):
            for t in np.linspace(0.0, 1.0, 61):
                p = a + (b - a) * t
                here, foot = city.off_line(np.array([p[0]]), np.array([p[1]]), self.ground.line)
                height = float(np.interp(float(here[0]), [q[0] for q in parts.PROFILE], [q[1] for q in parts.PROFILE]))
                if bool(foot[0]) and height >= 0.35:
                    across = float((p - origin) @ tangent) / scale
                    self.assertLess(abs(across - parts.PASS_AT), parts.PASS_HALF - 0.1 / scale, (p, float(here[0]), across))

    def test_no_floor_of_a_room_is_buried(self):
        rooms = {(422.0, -143.0): {"id": "a", "terrain": "FOREST"}}
        a = city.spot((422.0, -143.0))
        x, z = np.meshgrid(np.arange(-8, 9, 2.0) + a[0], np.arange(-8, 9, 2.0) + a[1])
        self.assertTrue(np.all(city.Ground(rooms).level(x, z) <= 0.0 + 0.2))


class TheFiles(unittest.TestCase):
    def test_every_model_is_there(self):
        said = scene()
        files = {group["file"] for group in said["lawn"] + said["forest"]["groups"]} | {city.FOLDER + form % row["kind"] for row in said["wall"] for form in ("rampart-%s", "rampart-%s-far", "rampart-blades-%s")} | {city.FOLDER + "gate-frame", city.FOLDER + "gate-landing"}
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
        bridge_x = city.spot((420.5, -147.5))[0]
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

    def test_the_lintel_and_posts_of_the_gate_stand_in_the_bank(self):
        skin = parts.rampart("rampart-a", passage=True).surface
        middle = (skin.shape[0] - 1) // 2 + parts.PASS_SHIFT
        step = parts.WALL_LONG / 52
        mouths = [float(np.interp(parts.PASS_HIGH, [q[1] for q in parts.PROFILE[3:8]], [q[0] for q in parts.PROFILE[3:8]])), float(np.interp(parts.PASS_HIGH, [q[1] for q in parts.PROFILE[19:13:-1]], [q[0] for q in parts.PROFILE[19:13:-1]]))]
        for z, inward in ((mouths[0], 1.0), (mouths[1], -1.0)):
            row = int(np.argmin(abs(skin[middle, :, 2] - (z + inward * 1.2))))
            for side in (-1, 1):
                column = middle + side * int(round((parts.PASS_HALF + 0.9) / step))
                self.assertGreater(float(skin[column, row, 1]), parts.PASS_HIGH + 0.55, (z, side))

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
