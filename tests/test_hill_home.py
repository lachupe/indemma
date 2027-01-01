from __future__ import annotations

import itertools
import json
import math
import unittest
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np

from bake.edges import kit_face, way_opening
from bake.room_rules import wall_kits
from tests import test_smial_rooms as rooms
from tools import house_drawers, old_kit
from tools.house_lab import bree_details, hobbit_parts, part_mesh, smial_rooms

ROOT = Path(__file__).resolve().parents[1]
HOME, KEY, SPACE = "114933", "mume:574955", "space:pintsize-s-modest-hobbit-home-home"
BODY, FREE, HUNG_IN = 0.3, 0.05, 0.46


def load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def crossings(tris: np.ndarray, axis: int, spot: tuple[float, float]) -> np.ndarray:
    others = [i for i in range(3) if i != axis]
    a, b, c = (tris[:, i][:, others] for i in range(3))
    turn = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1])
    flat = abs(turn) > 1e-9
    a, b, c, turn, tris = a[flat], b[flat], c[flat], turn[flat], tris[flat]
    u = ((b[:, 1] - c[:, 1]) * (spot[0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (spot[1] - c[:, 1])) / turn
    v = ((c[:, 1] - a[:, 1]) * (spot[0] - c[:, 0]) + (a[:, 0] - c[:, 0]) * (spot[1] - c[:, 1])) / turn
    held = (u >= 0) & (v >= 0) & (u + v <= 1)
    return np.sort(u[held] * tris[held, 0, axis] + v[held] * tris[held, 1, axis] + (1 - u - v)[held] * tris[held, 2, axis])


def nearest(tris: np.ndarray, turn: float, rise: float, step: float = 0.05) -> set[int]:
    """The triangles one sees above the ground, looking at the house from one side."""
    ct, st, cr, sr = math.cos(turn), math.sin(turn), math.cos(rise), math.sin(rise)
    seen = tris @ np.array([[ct, 0.0, -st], [-st * sr, cr, -ct * sr], [st * cr, sr, ct * cr]]).T
    low = seen[..., :2].min((0, 1))
    wide, high = np.ceil((seen[..., :2].max((0, 1)) - low) / step).astype(int) + 2
    depth, held = np.full((high, wide), -np.inf), np.full((high, wide), -1)
    for index, (a, b, c) in enumerate(seen):
        flat = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(flat) < 1e-9:
            continue
        one, two = (np.array([a, b, c])[:, :2].min(0) - low) // step, (np.array([a, b, c])[:, :2].max(0) - low) // step + 1
        x, y = np.meshgrid(np.arange(one[0], two[0] + 1), np.arange(one[1], two[1] + 1))
        px, py = x * step + low[0] - a[0], y * step + low[1] - a[1]
        u, v = (px * (c[1] - a[1]) - py * (c[0] - a[0])) / flat, (py * (b[0] - a[0]) - px * (b[1] - a[1])) / flat
        far = a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])
        up = tris[index, 0, 1] + u * (tris[index, 1, 1] - tris[index, 0, 1]) + v * (tris[index, 2, 1] - tris[index, 0, 1])
        x, y = x.astype(int), y.astype(int)
        won = (u >= 0) & (v >= 0) & (u + v <= 1) & (up > 0.02) & (far > depth[y, x])
        depth[y[won], x[won]], held[y[won], x[won]] = far[won], index
    return set(np.unique(held).tolist()) - {-1}


def drawn_at(at: float, reach: float) -> float:
    far = 7.5 - abs(at)
    return math.copysign(reach - far if far < 1.0 else abs(at) * (reach - 1.0) / 6.5, at)


class HillHome(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.plan = load(f"data/house_kit/whole/{HOME}.json")
        cls.front = load("data/house_kit/outer/hobbit.json")["spaces"][SPACE]
        cls.spec = load("data/house_kit/hobbit_houses.json")["houses"][cls.front["key"]]
        cls.table = load("data/house_kit/hobbit_houses.json")
        cls.measure = smial_rooms.ROOMS[HOME].measure
        cls.hand = load("data/overlays/readings.json")["rooms"][KEY]
        ((cls.door, cls.sill),) = [(at, sill) for name, at, sill in cls.spec["bank"]["front"] if name.startswith("door")]
        cls.kit = load("data/overlays/layout_hand.json")["rooms"][KEY]["doorway_kits"]["east"]
        cls.things = cls.standing()

    @classmethod
    def standing(cls) -> dict[str, tuple[np.ndarray, np.ndarray]]:
        kinds, pieces, stand_ins = load("data/props/rules.json")["kinds"], load("data/props/imported_pieces.json")["pieces"], load("data/render/model_stand_ins.json")["models"]
        found = {}
        for item in cls.hand["hand"]:
            (name,) = item["pieces"]
            _shape, low, size, _sum = stand_ins[pieces[name]["path"]]
            bounds = {name: (np.array(low), np.array(low) + np.array(size))}
            ((_name, low, high),) = bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, kinds, pieces)
            middle = (np.array(low) + np.array(high)) / 2
            shift = np.array([drawn_at(middle[0], cls.measure.stand) - middle[0], 0.0, drawn_at(middle[2], cls.measure.stand) - middle[2]])
            found[item["prop"]] = (np.array(low) + shift, np.array(high) + shift)
        return found

    def mesh(self, kind: str, level: str) -> np.ndarray:
        return np.concatenate([each["vertices"][each["triangles"]] for each in part_mesh.read(hobbit_parts.FOLDER / f"{self.front['key']}-{kind}-{level}.glb")])

    def through(self, reach: float) -> list[tuple[float, float]]:
        high = self.table["openings"]["door-round"]["high"]
        turns = np.linspace(0.0, math.tau, 12, endpoint=False)
        return [(self.door + r * math.cos(t), self.sill + high / 2 + r * math.sin(t)) for r in (0.0, reach / 2, reach) for t in turns]

    def side(self, side: str) -> list[dict]:
        return [self.plan["miniature_ground"][k] for k in self.plan["frames"]["0.0"][side]["rows"]]

    def test_no_older_drawer_stands_beside_the_home(self) -> None:
        world = house_drawers.Baked()
        self.assertEqual([row["drawer"] for row in house_drawers.roofs(world) if HOME in row["rooms"]], ["kit_crown"])
        self.assertEqual([row["drawer"] for row in house_drawers.icons(world) if row["place"] == SPACE], ["kit_portal"])
        self.assertNotIn(HOME, load("data/house_kit/old_kit_exceptions.json")["rooms"])
        whole, _bare = old_kit.whole_rooms(str(ROOT), world)
        self.assertIn(HOME, whole)

    def test_the_front_hangs_one_leaf_that_turns_on_its_own_edge(self) -> None:
        (leaf,) = [row for row in self.front["placements"] if row["part"] == "door_leaf"]
        self.assertEqual(leaf["axis"], 1)
        across = math.hypot(leaf["pivot"][0] - leaf["origin"][0], leaf["pivot"][2] - leaf["origin"][2])
        self.assertAlmostEqual(across, leaf["size"][0] / 2, places=3)
        self.assertEqual(self.front["door_side"], "east")
        self.assertGreater(leaf["origin"][0], 0.0)

    def test_nothing_still_stands_behind_the_leaf(self) -> None:
        for level in ("near", "middle"):
            for kind in ("walls", "roof"):
                tris = self.mesh(kind, level)
                for spot in self.through(0.85):
                    found = crossings(tris, 2, spot)
                    self.assertEqual(found[found > -1.2].tolist(), [], (kind, level, spot))

    def test_the_leaf_clears_its_rim_and_the_step_before_it(self) -> None:
        wide = 2 * self.table["openings"]["door-round"]["half"]
        (leaf,) = [row for row in self.front["placements"] if row["part"] == "door_leaf"]
        self.assertLessEqual(leaf["size"][0], wide)
        for prop in self.front["props"]:
            along, out = -prop["at"][1], prop["at"][0]
            self.assertGreater(abs(along) - prop["across"] / 2, leaf["size"][0] / 2 + BODY, prop["model"])
            self.assertLessEqual(max(abs(along) + prop["across"] / 2, out + prop["deep"] / 2), self.front["size"][0] / 2, prop["model"])

    def test_the_hill_runs_out_into_the_ground_and_stands_aside(self) -> None:
        tris = self.mesh("roof", "near")
        flat = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        size, middle = np.linalg.norm(flat, axis=1), tris.mean(1)
        foot = (flat[:, 1] > 0) & (middle[:, 2] < -3.0) & (middle[:, 1] > 0.0) & (middle[:, 1] < 0.3) & (size > 0.02)
        steep = np.degrees(np.arccos(flat[foot][:, 1] / size[foot]))
        self.assertGreater(foot.sum(), 10)
        self.assertLess(np.median(steep), 30.0)
        high = {x: crossings(tris, 1, (x, -4.0)).max(initial=0.0) for x in (-3.0, 3.0)}
        self.assertGreater(high[3.0] - high[-3.0], 0.3)
        self.assertLess(tris[..., 1].max(), 3.7)
        under = [crossings(tris, 1, (x, z)) for x in (-3.0, 0.0, 3.0) for z in (-4.0, -7.0)]
        self.assertTrue(all(len(found) and found.min() < -0.2 for found in under))

    def turf(self, level: str) -> hobbit_parts.Solid:
        return hobbit_parts.Bank(self.table, self.spec["bank"], level).hill(level)

    def test_the_hill_is_one_closed_body_at_every_level(self) -> None:
        for level in hobbit_parts.LEVELS:
            body = self.turf(level)
            self.assertEqual(len(body.settled()), len(body.faces))
            edges = Counter(frozenset(pair) for face in body.faces for pair in zip(face, (*face[1:], face[0]), strict=True))
            self.assertEqual(set(edges.values()), {2}, level)
            reached, queue, beside = {0}, [0], defaultdict(set)
            for one, two in edges:
                beside[one].add(two)
                beside[two].add(one)
            while queue:
                fresh = beside[queue.pop()] - reached
                reached |= fresh
                queue += fresh
            self.assertEqual(len(reached), len(body.points), level)

    def test_the_turf_runs_from_the_brow_to_the_crest_without_a_cleft(self) -> None:
        tris = self.mesh("roof", "middle")
        for x in np.arange(-2.0, 2.01, 0.5):
            high = np.array([crossings(tris, 1, (x, z)).max() for z in np.arange(-0.1, -3.3, -0.1)])
            dip = np.minimum(np.maximum.accumulate(high), np.maximum.accumulate(high[::-1])[::-1]) - high
            self.assertLess(dip.max(), 0.15, x)

    def test_no_turf_an_eye_sees_from_above_is_steeper_than_a_bank(self) -> None:
        body = self.turf("near")
        tris = np.array(body.points)[body.settled()]
        flat = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        size, middle = np.linalg.norm(flat, axis=1), tris.mean(1)
        skin = (flat[:, 1] > 0.02 * size) & (middle[:, 1] > 0.0) & (middle[:, 2] < -1.5)
        self.assertLess(np.degrees(np.arccos(flat[skin][:, 1] / size[skin])).max(), 60.0)

    def test_one_sees_neither_the_hollow_nor_the_end_or_back_of_the_wall(self) -> None:
        bank = hobbit_parts.Bank(self.table, self.spec["bank"], "near")
        turf, wall = bank.hill("near"), bank.build()
        places = np.array([bank.line(x)[0] for x in np.linspace(-4.0, 4.0, 400)])
        behind = {k for k, p in enumerate(wall.points) if np.linalg.norm(places - (p[0], p[2]), axis=1).min() > 0.5}
        lining = {k for ring in turf.over for k in ring}
        tris, hidden = [], []
        for body, secret, pick in ((turf, lining, all), (wall, behind, any)):
            for face in body.settled():
                tris.append(np.array(body.points)[face])
                hidden.append(pick(k in secret for k in face.tolist()))
        half, high = (self.table["openings"]["door-round"][name] for name in ("half", "high"))
        left, right, low, top = self.door - half - FREE, self.door + half + FREE, self.sill - FREE, self.sill + high + FREE
        corners = [(left, low), (right, low), (right, top), (left, top)]
        leaf = np.array([(x, y, 0.01) for x, y in corners])
        tris += [leaf[[0, 1, 2]], leaf[[0, 2, 3]]]
        hidden += [False, False]
        for turn in np.linspace(0.0, math.tau, 16, endpoint=False):
            for rise in np.radians((3.0, 25.0, 55.0)):
                shown = nearest(np.array(tris), turn, rise)
                self.assertEqual([tris[k].round(2).tolist() for k in shown if hidden[k]], [], (round(math.degrees(turn)), round(math.degrees(rise))))

    def test_the_panelling_meets_the_door_ring_down_to_the_floor(self) -> None:
        turns = np.radians((215, 225, 235, 305, 315, 325))
        spots = np.array([(1.53 * math.cos(t), 1.0 + 1.53 * math.sin(t)) for t in turns])
        spots = np.vstack([spots, [(x, y) for x in (-1.45, 1.45) for y in (0.05, 0.5)]])
        spots = spots[spots[:, 1] > 0.03]
        held = np.zeros(len(spots), bool)
        for row in self.side("east"):
            if row["material"] == "oak" and row["part"] == "smial_panel":
                held |= rooms.covers(rooms.outline_at(rooms.seen_from_inside(row, "east"), self.measure.face - 0.02), spots)
        self.assertTrue(held[np.abs(spots[:, 0]) < 1.5].all())

    def test_one_window_is_the_only_light_inside_and_out(self) -> None:
        self.assertEqual(sum(row["part"] == "window_pane" for row in self.front["placements"]), 1)
        (pane,) = [row for row in self.plan["miniature_ground"] if row["part"] == "blind_glass"]
        (seen,) = [row for row in self.front["placements"] if row["part"] == "window_pane"]
        self.assertGreater(pane["origin"][0], 0.0)
        self.assertEqual(np.sign(pane["origin"][2]), np.sign(seen["origin"][2]))
        self.assertTrue(pane["view"])
        for item in self.hand["hand"]:
            self.assertNotRegex(item["prop"], "candle|lamp|lantern|hearth|stove|brazier|torch")

    def test_a_wall_is_one_wall(self) -> None:
        for side in smial_rooms.SIDES:
            along, up = np.meshgrid(np.arange(-3.3, 3.31, 0.17), np.arange(0.07, self.measure.tall - 0.1, 0.17))
            spots = np.stack([along.ravel(), up.ravel()], 1)
            count = np.zeros(len(spots), int)
            for row in self.side(side):
                if row["part"] == "smial_wall" and "corner" not in row["key"]:
                    count += rooms.covers(rooms.outline_at(rooms.seen_from_inside(row, side), self.measure.back - 0.3), spots)
            self.assertLessEqual(count.max(), 1, side)
            if not self.plan["frames"]["0.0"][side]["way"]:
                self.assertEqual(count.min(), 1, side)

    def test_the_doorway_is_a_round_hole_through_the_whole_wall(self) -> None:
        _east, _north, wide, tall = self.plan["frames"]["0.0"]["east"]["way"]
        turns = np.linspace(0.0, math.tau, 48, endpoint=False)
        for reach, free in ((wide / 2 - FREE, True), (wide / 2 + FREE, False)):
            spots = np.array([(reach * math.cos(t), tall / 2 + reach * math.sin(t)) for t in turns])
            spots = spots[spots[:, 1] > FREE]
            for depth in np.linspace(self.measure.stand + 0.01, self.measure.back - 0.01, 12):
                shut = np.zeros(len(spots), bool)
                for row in self.side("east"):
                    shut |= rooms.covers(rooms.outline_at(rooms.seen_from_inside(row, "east"), depth), spots)
                if free:
                    self.assertFalse(shut.any(), depth)
                elif depth > self.measure.face + smial_rooms.REBATE_DEEP:
                    self.assertTrue(shut.all(), depth)

    def test_the_inside_leaf_fills_its_hole_and_turns_free_of_the_wall(self) -> None:
        kit = wall_kits.row(self.kit)
        points = np.concatenate([each["vertices"] for each in part_mesh.read(hobbit_parts.WAYS / "door-leaf.glb")])
        points = points - (points.min(0) + points.max(0)) / 2
        points *= np.array([2.0, 2.0, kit["own_leaf"]["size"][2]]) / np.ptp(points, axis=0)
        points += np.array([-1.0, 1.0, kit["own_leaf"]["size"][2] / 2])
        walls = [(row["key"], rooms.seen_from_inside(row, "east")) for row in self.side("east")]
        depth = kit_face.in_stated_kit(self.kit)["opening"]["depth"]
        seat = self.measure.back - HUNG_IN - depth / 2
        self.assertAlmostEqual(seat, self.measure.stand, places=2)
        for turn in np.radians((0, 5, 15, 30, 50, 80)):
            along = 1.0 + points[:, 0] * math.cos(turn) - points[:, 2] * math.sin(turn)
            out = seat + points[:, 0] * math.sin(turn) + points[:, 2] * math.cos(turn)
            for key, wall in walls:
                for low in np.arange(max(wall[:, 2].min(), seat), min(wall[:, 2].max(), out.max()), 0.04):
                    near = (out >= low) & (out < low + 0.04)
                    if near.any():
                        cut = rooms.outline_at(wall, low + 0.02) if low + 0.02 <= wall[:, 2].max() else np.zeros((0, 2))
                        held = rooms.covers(cut, np.stack([along[near], points[near][:, 1]], 1))
                        self.assertFalse(held.any(), (key, round(math.degrees(turn))))

    def test_the_bake_gives_the_way_the_round_opening_both_plans_are_cut_for(self) -> None:
        opening = kit_face.in_stated_kit(self.kit)["opening"]
        self.assertEqual(opening["shape"], "arch")
        self.assertEqual(self.front["way_opening"], [opening["width"], opening["height"]])
        self.assertEqual(self.plan["frames"]["0.0"]["east"]["way"][2:], self.front["way_opening"])
        chosen = way_opening.fitted_leaf("plank", opening, [wall_kits.leaf_of(self.kit, "", "")])
        self.assertEqual((chosen["kind"], chosen["own"]), (self.front["leaf_kind"], True))

    def test_the_lid_lifts_and_nothing_else_closes_the_room(self) -> None:
        self.assertFalse(self.plan.get("under", False))
        self.assertTrue(self.plan["small"])
        self.assertEqual([(row["layer"], row["role"]) for row in self.plan["placements"]], [("roof", "cutaway")])
        (lid,) = self.plan["placements"]
        low = min(point[1] for point in lid["points"]) + lid["origin"][1]
        self.assertAlmostEqual(low, self.plan["wall_top"], places=3)
        reach = max(abs(point[0]) for point in lid["points"])
        self.assertGreaterEqual(reach, self.measure.back)

    def test_one_walks_from_the_door_to_the_bed_and_the_worktop(self) -> None:
        for name, (low, high) in self.things.items():
            self.assertLessEqual(max(-low[0], high[0], -low[2], high[2]), self.measure.stand, name)
        stops = {name: np.clip((0.0, 0.0), (low[0], low[2]), (high[0], high[2])) for name, (low, high) in self.things.items()}
        for name, stop in stops.items():
            line = [np.array((self.measure.stand, 0.0)), np.zeros(2), stop - stop / np.linalg.norm(stop) * (BODY + FREE)]
            for one, two in itertools.pairwise(line):
                for part in np.linspace(0.0, 1.0, 40):
                    at = one + (two - one) * part
                    for other, (low, high) in self.things.items():
                        away = math.hypot(max(low[0] - at[0], 0.0, at[0] - high[0]), max(low[2] - at[1], 0.0, at[1] - high[2]))
                        self.assertGreater(away, BODY, (name, other))

    def test_the_home_holds_what_its_words_name(self) -> None:
        self.assertEqual(sorted(self.things), ["bed", "counter", "shelf"])


if __name__ == "__main__":
    unittest.main()
