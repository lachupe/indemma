from __future__ import annotations

import json
import math
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.shared import way_shape
from bake.ways import room_slots
from tests.test_bree_details import _coplanar_overlaps, _mesh_triangles
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks, smial_rooms, smial_things, whole_houses

ROOT = Path(__file__).resolve().parents[1]
HOME, CELLAR = "118124", "118125"
BODY = 0.45
DEPTHS = (7.48, 7.6, 7.75, 7.9)


def load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def spread(row: dict) -> np.ndarray:
    turn = math.radians(row["yaw"])
    if row["shape"] == "hull":
        points = np.array(row["points"], float)
    else:
        half = np.array(row["size"]) / 2
        points = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * half
    cos, sin = math.cos(turn), math.sin(turn)
    turned = np.stack([cos * points[:, 0] + sin * points[:, 2], points[:, 1], -sin * points[:, 0] + cos * points[:, 2]], 1)
    return turned + np.array(row["origin"])


def seen_from_inside(row: dict, side: str) -> np.ndarray:
    (ax, az), (ox, oz) = smial_rooms.ALONG[side], smial_rooms.OUT[side]
    at = spread(row)
    return np.stack([at[:, 0] * ax + at[:, 2] * az, at[:, 1], at[:, 0] * ox + at[:, 2] * oz], 1)


def outline_at(points: np.ndarray, depth: float) -> np.ndarray:
    near, far = points[:, 2].min(), points[:, 2].max()
    if not near - 1e-6 <= depth <= far + 1e-6:
        return np.zeros((0, 2))
    cut = []
    for i, one in enumerate(points):
        for two in points[i:]:
            low, high = sorted((one[2], two[2]))
            if low - 1e-6 <= depth <= high + 1e-6:
                part = 0.0 if high - low < 1e-9 else (depth - one[2]) / (two[2] - one[2])
                cut.append((one + (two - one) * part)[:2])
                if high - low < 1e-9:
                    cut.append(two[:2])
    return hull(np.array(cut))


def hull(points: np.ndarray) -> np.ndarray:
    spots = sorted({(round(float(x), 5), round(float(y), 5)) for x, y in points})
    if len(spots) < 3:
        return np.zeros((0, 2))
    lines = []
    for run in (spots, spots[::-1]):
        line: list[tuple[float, float]] = []
        for p in run:
            while len(line) > 1 and (line[-1][0] - line[-2][0]) * (p[1] - line[-2][1]) - (line[-1][1] - line[-2][1]) * (p[0] - line[-2][0]) <= 0:
                line.pop()
            line.append(p)
        lines += line[:-1]
    return np.array(lines)


def covers(outline: np.ndarray, spots: np.ndarray) -> np.ndarray:
    if len(outline) < 3:
        return np.zeros(len(spots), bool)
    held = np.ones(len(spots), bool)
    for one, two in zip(outline, np.roll(outline, -1, 0), strict=True):
        held &= (two[0] - one[0]) * (spots[:, 1] - one[1]) - (two[1] - one[1]) * (spots[:, 0] - one[0]) >= -1e-4
    return held


def slot(direction: str, facing: float) -> dict:
    deep = [way_shape.number("wall_kit")] * 4
    return room_slots.place_in_slot("winding", "up", "ne", deep, [False] * 4) | {"way": "winding", "facing": facing}


def doorstep(direction: str, anchor: dict, away: float = 0.0) -> tuple[float, float]:
    x, y, z = way_shape.mouth(anchor)
    east, _up, south = way_shape.in_room(direction, anchor, (x, y, z - away))
    return float(east), float(south)


def tread_under(tris: np.ndarray, x: float, z: float, top: float) -> float:
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    turn = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    flat = abs(turn) > 1e-9
    a, b, c, turn = a[flat], b[flat], c[flat], turn[flat]
    u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (z - a[:, 2]) * (c[:, 0] - a[:, 0])) / turn
    v = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / turn
    high = a[:, 1] + u * (b[:, 1] - a[:, 1]) + v * (c[:, 1] - a[:, 1])
    return float(high[(u >= 0) & (v >= 0) & (u + v <= 1) & (high < top)].max())


class SmialRooms(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.plans = {room: load(f"data/house_kit/whole/{room}.json") for room in (HOME, CELLAR)}
        cls.kinds = load("data/props/rules.json")["kinds"]
        cls.pieces = load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = load("data/render/model_stand_ins.json")["models"]
        readings = load("data/overlays/readings.json")["rooms"]
        cls.rooms = {room: readings[smial_rooms.ROOMS[room].key] for room in (HOME, CELLAR)}
        cls.ways = {room: cls.doorways(plan) for room, plan in cls.plans.items()}
        cls.stairs = {HOME: ("down", slot("down", 90.0)), CELLAR: ("up", slot("up", 270.0))}
        cls.things = {room: [cls.box(item) for item in cls.rooms[room]["hand"]] for room in (HOME, CELLAR)}

    @staticmethod
    def doorways(plan: dict) -> dict[str, tuple[float, float, float]]:
        found = {}
        for side, row in plan["frames"]["0.0"].items():
            if row["way"]:
                (ax, az), (east, north, wide, tall) = smial_rooms.ALONG[side], row["way"]
                found[side] = (east * ax - north * az, wide, tall)
        return found

    def walk(self, room: str) -> list[tuple[float, float]]:
        line = [(0.0, 0.0), doorstep(*self.stairs[room], away=1.0), doorstep(*self.stairs[room])]
        for side, (at, _wide, _tall) in self.ways[room].items():
            (ax, az), (ox, oz) = smial_rooms.ALONG[side], smial_rooms.OUT[side]
            line.insert(0, (at * ax + 7.3 * ox, at * az + 7.3 * oz))
        return line

    @classmethod
    def box(cls, item: dict) -> tuple[str, np.ndarray, np.ndarray]:
        bounds = {}
        for name in item["pieces"]:
            _shape, low, size, _sum = cls.stand_ins[cls.pieces[name]["path"]]
            bounds[name] = (np.array(low), np.array(low) + np.array(size))
        ((name, low, high),) = bree_details.room_item_world_aabbs(item, [1.0, 1.0], bounds, cls.kinds, cls.pieces)
        return name, np.array(low), np.array(high)

    def side(self, room: str, side: str) -> list[dict]:
        rows = self.plans[room]["miniature_ground"]
        return [rows[k] for k in self.plans[room]["frames"]["0.0"][side]["rows"]]

    def open_at(self, room: str, side: str, spots: np.ndarray, depth: float) -> np.ndarray:
        shut = np.zeros(len(spots), bool)
        for row in self.side(room, side):
            if row["part"] != "blind_glass":
                shut |= covers(outline_at(seen_from_inside(row, side), depth), spots)
        return ~shut

    def test_the_wall_is_shut_but_for_its_doorway_and_its_round_windows(self) -> None:
        along, up = np.meshgrid(np.arange(-6.3, 6.31, 0.15), np.arange(0.05, 4.1, 0.15))
        spots = np.stack([along.ravel(), up.ravel()], 1)
        for room, ways in self.ways.items():
            for side in smial_rooms.SIDES:
                free = np.zeros(len(spots), bool)
                edge = np.zeros(len(spots), bool)
                if side in ways:
                    at, wide, tall = ways[side]
                    free |= (abs(spots[:, 0] - at) < wide / 2) & (spots[:, 1] < tall)
                for at in smial_rooms.ROOMS[room].portholes.get(side, ()):
                    away = np.hypot(spots[:, 0] - at, spots[:, 1] - smial_rooms.EYE)
                    edge |= away < smial_rooms.SPLAY
                for depth in DEPTHS:
                    with self.subTest(room=room, side=side, depth=depth):
                        found = self.open_at(room, side, spots, depth)
                        self.assertEqual(spots[(found != free) & ~edge].tolist(), [])

    def test_the_round_wood_leaves_the_whole_doorway_open(self) -> None:
        for side, (at, wide, tall) in self.ways[HOME].items():
            along, up = np.meshgrid(np.linspace(at - wide / 2 + 0.02, at + wide / 2 - 0.02, 21), np.linspace(0.02, tall - 0.02, 27))
            spots = np.stack([along.ravel(), up.ravel()], 1)
            for depth in (7.37, 7.41, 7.45, *DEPTHS):
                self.assertTrue(self.open_at(HOME, side, spots, depth).all(), depth)

    def test_a_porthole_is_round_open_and_has_a_view(self) -> None:
        seen = 0
        for side in smial_rooms.SIDES:
            panes = [row for row in self.side(HOME, side) if row["part"] == "blind_glass"]
            for pane in panes:
                middle = seen_from_inside(pane, side).mean(0)
                self.assertEqual(pane["view"], "archet")
                turns, ray = np.arange(0.2, math.tau, 0.37), np.arange(0.0, 0.9, 0.005)
                spots = np.array([(middle[0] + r * math.cos(turn), middle[1] + r * math.sin(turn)) for turn in turns for r in ray])
                opened = self.open_at(HOME, side, spots, 7.919).reshape(len(turns), len(ray))
                reach = [ray[~line][0] for line in opened]
                self.assertLess(max(reach) - min(reach), 0.03)
                self.assertGreater(min(reach), 0.4)
                self.assertLess(abs(middle[1] - 1.75), 0.3)
                seen += 1
        self.assertGreaterEqual(seen, 2)

    def test_no_window_looks_into_the_hill(self) -> None:
        (front,) = self.ways[HOME]
        ox, oz = smial_rooms.OUT[front]
        for room in self.ways:
            for row in self.plans[room]["miniature_ground"]:
                if row["part"] == "blind_glass":
                    self.assertEqual(room, HOME)
                    self.assertGreater(row["origin"][0] * ox + row["origin"][2] * oz, 0.0, row["key"])

    def test_nothing_of_the_wall_stands_in_the_room_or_past_the_cell(self) -> None:
        for room, plan in self.plans.items():
            for row in plan["miniature_ground"]:
                at = spread(row)
                self.assertLessEqual(abs(at[:, [0, 2]]).max(), smial_rooms.ROCK + 1e-6, (room, row["key"]))
                self.assertGreaterEqual(at[:, 1].min(), -1e-6, (room, row["key"]))
                if "corner" not in row["key"]:
                    self.assertGreaterEqual(abs(at[:, [0, 2]]).max(1).min(), smial_rooms.STAND - 1e-3, (room, row["key"]))

    def test_one_walks_from_the_door_to_the_stair_and_from_its_foot(self) -> None:
        for room in self.ways:
            line = self.walk(room)
            for (ax, az), (bx, bz) in zip(line, line[1:], strict=False):
                for part in np.linspace(0.0, 1.0, 40):
                    x, z = ax + (bx - ax) * part, az + (bz - az) * part
                    for name, low, high in self.things[room]:
                        away = math.hypot(max(low[0] - x, 0.0, x - high[0]), max(low[2] - z, 0.0, z - high[2]))
                        self.assertTrue(away > BODY or high[1] < 0.1, (room, name, round(float(x), 2), round(float(z), 2)))
            boxes = self.things[room]
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (line[-2][0], 0.0, line[-2][1])), room)

    def test_the_stair_has_free_floor_all_round(self) -> None:
        for room, things in self.things.items():
            west, north, wide, deep = (float(v) for v in way_shape.stairwell_rect(*self.stairs[room]))
            east, south = west + wide, north + deep
            for name, low, high in things:
                away = max(low[0] - east, west - high[0], low[2] - south, north - high[2])
                self.assertGreater(away, 0.6, (room, name))

    def test_things_stand_on_the_floor_inside_the_walls_and_not_in_each_other(self) -> None:
        for room, things in self.things.items():
            for k, (name, low, high) in enumerate(things):
                self.assertLessEqual(max(-low[0], high[0], -low[2], high[2]), smial_rooms.STAND, (room, name))
                self.assertLess(abs(low[1]), 0.01, (room, name))
                for other, a, b in things[k + 1:]:
                    apart = max(a[0] - high[0], low[0] - b[0], a[2] - high[2], low[2] - b[2])
                    self.assertGreater(apart, 0.0, (room, name, other))

    def test_furniture_leaves_the_portholes_free(self) -> None:
        for name, low, high in self.things[HOME]:
            for pane in self.plans[HOME]["miniature_ground"]:
                if pane["part"] == "blind_glass" and high[1] > smial_rooms.EYE - smial_rooms.GLASS:
                    x, _y, z = pane["origin"]
                    self.assertGreater(max(low[0] - x, x - high[0], low[2] - z, z - high[2]), 0.7, (name, pane["key"]))

    def test_the_cellar_holds_dozens_of_hooped_casks(self) -> None:
        self.assertGreaterEqual(sum(self.casks_in(item) for item in self.rooms[CELLAR]["hand"] if item["prop"] == "barrel"), 24)

    def casks_in(self, item: dict) -> int:
        path = ROOT / self.pieces[item["pieces"][0]]["path"].removeprefix("res://")
        spots: dict[tuple[float, ...], int] = {}
        joined: list[int] = []

        def root(k: int) -> int:
            while joined[k] != k:
                k = joined[k]
            return k

        for tri in _mesh_triangles(path):
            ends = []
            for point in tri:
                key = tuple(np.round(point.astype(float), 4))
                if key not in spots:
                    spots[key] = len(joined)
                    joined.append(len(joined))
                ends.append(root(spots[key]))
            for end in ends:
                joined[root(end)] = root(ends[0])
        bodies: dict[int, list[tuple[float, ...]]] = {}
        for key, k in spots.items():
            bodies.setdefault(root(k), []).append(key)
        sizes = [np.ptp(np.array(body), axis=0) for body in bodies.values()]
        return sum(1 for size in sizes if size[2] > 0.8 and size[0] > 0.6 and size[1] > 0.6)

    def test_the_cellars_floor_is_of_the_hills_own_stone(self) -> None:
        self.assertEqual(self.rooms[CELLAR]["materials"]["floor"], "rock")

    def test_the_cellars_own_models_are_whole_and_made_again_the_same(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            smial_things.generate(Path(tmp))
            for key, file, _shape, _build in smial_things.SPECS:
                path = smial_things.OUT_DIR / file
                mesh = part_mesh.read(path)
                self.assertEqual((Path(tmp) / file).read_bytes(), path.read_bytes(), key)
                self.assertEqual((part_mesh.open_edges(mesh), part_mesh.turned_away(mesh)), (0, 0), key)
                self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, key)

    def test_a_window_on_a_view_nobody_drew_stops_the_plan(self) -> None:
        for name in ("archett", "", "bree"):
            with self.assertRaises(whole_houses.NoHouse):
                whole_houses.views_held(HOME, {"miniature_ground": [{"view": "archet"}, {"view": name}]})
        for room, plan in self.plans.items():
            whole_houses.views_held(room, plan)

    def test_a_cask_stack_is_light_and_its_casks_stay_round_and_hooped(self) -> None:
        mesh = smial_things.cask_stack()
        self.assertLess(len(mesh.indices) // 3, 2700)
        points, tones = np.array(mesh.verts), np.array(mesh.cols)[:, :3]
        iron = points[np.isclose(tones, smial_things.IRON).all(1)]
        middle = np.array([0.0, 0.12 + 0.05 + 0.38])
        for low, high in ((-0.5, -0.36), (-0.3, -0.1), (0.1, 0.3), (0.36, 0.5)):
            hoop = iron[(iron[:, 2] > low) & (iron[:, 2] < high)][:, :2] - middle
            hoop = hoop[np.hypot(*hoop.T) < 0.405]
            around = np.unique(np.degrees(np.arctan2(hoop[:, 1], hoop[:, 0])).round() % 360)
            self.assertGreaterEqual(len(around), 14, (low, high))
            self.assertLessEqual(np.diff(np.append(around, around[0] + 360)).max(), 27, (low, high))

    def test_the_wooden_stair_is_named_for_both_ends_and_only_by_hand(self) -> None:
        for room, (direction, _anchor) in self.stairs.items():
            piece = self.pieces[self.rooms[room]["way_models"][direction]]
            self.assertEqual((piece["way"]["kind"], piece["way"]["hand_only"], piece["way"]["made_of"]), ("winding", True, "wood"))
            self.assertIn("stone", piece["way"]["materials"])

    def test_the_wooden_stair_has_a_tread_wherever_the_way_is_walked(self) -> None:
        steps, radius = int(way_shape.number("winding_steps")), way_shape.rows("routes")["winding_radius"]
        for room, (direction, anchor) in self.stairs.items():
            piece = self.pieces[self.rooms[room]["way_models"][direction]]
            tris = np.array(_mesh_triangles(ROOT / piece["path"].removeprefix("res://")), float)
            size = np.ptp(tris.reshape(-1, 3), axis=0)
            self.assertTrue(np.allclose(size, (piece["width"], piece["height"], piece["depth"]), atol=1e-3))
            self.assertLess(max(size[0], size[2]), min(anchor["size"]))
            reach, up = piece["height"], direction == "up"
            start = math.radians(piece["way"]["bottom_angle"] + 90 + (0 if up else piece["way"]["turn"]))
            cos, sin = math.cos(start), math.sin(start)
            x, z = tris[..., 0].copy(), tris[..., 2].copy()
            tris[..., 0], tris[..., 2] = cos * x + sin * z, -sin * x + cos * z
            tris[..., 1] -= 0.0 if up else reach
            for i in range(steps // 2 + 1):
                angle, height = (i + 0.5) * math.tau / steps, (i + 1) * reach / steps
                east, high = (math.sin(angle), height) if up else (-math.sin(angle), -height)
                self.assertAlmostEqual(tread_under(tris, east * radius, -math.cos(angle) * radius, high + 1.0), high, 3, (direction, i))


if __name__ == "__main__":
    unittest.main()
