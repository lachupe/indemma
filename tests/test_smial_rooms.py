from __future__ import annotations

import json
import math
import tempfile
import unittest
from pathlib import Path

import numpy as np

from tests.test_bree_details import _coplanar_overlaps, _mesh_triangles
from tools.house_lab import bree_details, part_mesh, rivendell_landmarks, smial_rooms, smial_things

ROOT = Path(__file__).resolve().parents[1]
HOME, CELLAR = "118124", "118125"
WAYS = {HOME: {"north": (0.0, 2.0, 2.7)}, CELLAR: {}}
STAIR = ((2.55, -6.35), (6.35, -2.55))
ARRIVAL = (0.83, -1.43)
WALK = {HOME: [(0.0, -7.3), (0.0, -2.0), ARRIVAL, (2.5, -2.5)], CELLAR: [(0.0, 0.0), ARRIVAL, (2.5, -2.5)]}
BODY = 0.45
DEPTHS = (7.48, 7.6, 7.75, 7.9)


def load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def spread(row: dict) -> np.ndarray:
    """The corners of a row in the room's own metres."""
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
    """The convex outline a piece shows at one depth into the wall, as (along, up) round its middle."""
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


class SmialRooms(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.plans = {room: load(f"data/house_kit/whole/{room}.json") for room in (HOME, CELLAR)}
        cls.kinds = load("data/props/rules.json")["kinds"]
        cls.pieces = load("data/props/imported_pieces.json")["pieces"]
        cls.stand_ins = load("data/render/model_stand_ins.json")["models"]
        readings = load("data/overlays/readings.json")["rooms"]
        cls.rooms = {room: readings[smial_rooms.ROOMS[room].key] for room in (HOME, CELLAR)}
        cls.things = {room: [cls.box(item) for item in cls.rooms[room]["hand"]] for room in (HOME, CELLAR)}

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
        for room, ways in WAYS.items():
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
        for side, (at, wide, tall) in WAYS[HOME].items():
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
                self.assertTrue(pane["looks_out"])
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
        (front,) = WAYS[HOME]
        ox, oz = smial_rooms.OUT[front]
        for room in WAYS:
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
        for room, line in WALK.items():
            for (ax, az), (bx, bz) in zip(line, line[1:], strict=False):
                for part in np.linspace(0.0, 1.0, 40):
                    x, z = ax + (bx - ax) * part, az + (bz - az) * part
                    for name, low, high in self.things[room]:
                        away = math.hypot(max(low[0] - x, 0.0, x - high[0]), max(low[2] - z, 0.0, z - high[2]))
                        self.assertTrue(away > BODY or high[1] < 0.1, (room, name, round(float(x), 2), round(float(z), 2)))
            boxes = self.things[room]
            self.assertTrue(rivendell_landmarks.stand_clear_is_free(boxes, (ARRIVAL[0], 0.0, ARRIVAL[1])), room)

    def test_the_stair_has_free_floor_all_round(self) -> None:
        (west, north), (east, south) = STAIR
        for room, things in self.things.items():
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


if __name__ == "__main__":
    unittest.main()
