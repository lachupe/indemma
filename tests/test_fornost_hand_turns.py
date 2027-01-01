from __future__ import annotations

import json
import math
import re
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import fornost_gatehouse, part_mesh

ROOT = Path(__file__).resolve().parents[1]
HALF = 8.0
NORTH, EAST, SOUTH = 0.0, 90.0, 180.0
STREET, ABOVE_THE_GATE, IN_THE_POOL = "mume:10609179", "mume:4294321", "mume:10342579"
WALKED_IN = {
    "mume:12586685": NORTH,
    "mume:5762737": NORTH,
    "mume:1666975": NORTH,
    "mume:11802755": NORTH,
    "mume:946555": EAST,
    "mume:10730154": EAST,
    "mume:16114030": SOUTH,
    "mume:4669777": SOUTH,
}


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _client_turns() -> tuple[dict[str, float], float]:
    plan = (ROOT / "src/shared/rooms/prop_plan.gd").read_text(encoding="utf-8")
    into = re.search(r"const INTO_ROOM: Dictionary = (\{.*?\})", plan)
    compass = re.search(r"deg_to_rad\(([\d.]+) - bearing\)", (ROOT / "src/shared/map/compass.gd").read_text(encoding="utf-8"))
    if into is None or compass is None:
        raise AssertionError("the client's formula has moved: read it again")
    return json.loads(into[1]), float(compass[1])


INTO_ROOM, UNTURNED = _client_turns()
OUTWARD = {"north": (0.0, -1.0), "east": (1.0, 0.0), "south": (0.0, 1.0), "west": (-1.0, 0.0)}


def placed(row: dict, points: np.ndarray) -> np.ndarray:
    bearing, up = float(row["facing"]), 0.0
    if row["anchor"] == "wall":
        side = row["side"]
        out = OUTWARD[side]
        run = -HALF + min(max(row["along"], 0.0), 1.0) * 2 * HALF
        depth = HALF - row["off"]
        x, z = (run, out[1] * depth) if side in ("north", "south") else (out[0] * depth, run)
        bearing, up = bearing + INTO_ROOM[side], row["up"]
    else:
        x, z = row["at"][0], -row["at"][1]
    yaw = math.radians(UNTURNED - bearing)
    cos, sin = math.cos(yaw), math.sin(yaw)
    east = points[:, 0] * cos + points[:, 2] * sin + x
    south = -points[:, 0] * sin + points[:, 2] * cos + z
    return np.stack([east, -south, points[:, 1] + up], axis=1)


class FornostHandTurnsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.pieces = _load("data/props/imported_pieces.json")["pieces"]
        cls.rooms = _load("data/overlays/readings.json")["rooms"]

    def parts(self, piece: str) -> list[dict]:
        return part_mesh.read(ROOT / self.pieces[piece]["path"].removeprefix("res://"))

    def world(self, row: dict) -> np.ndarray:
        return placed(row, np.concatenate([part["vertices"] for part in self.parts(row["pieces"][0])]))

    def hand(self, room: str) -> dict[str, dict]:
        return {row["pieces"][0]: row for row in self.rooms[room]["hand"]}

    def test_the_ropes_cross_the_street_between_the_fronts(self):
        for piece, row in self.hand(STREET).items():
            points = self.world(row)
            low, high = points.min(axis=0), points.max(axis=0)
            with self.subTest(piece=piece):
                self.assertLessEqual(float(abs(points[:, :2]).max()), HALF)
                if piece == "fornost_washing_house_front":
                    self.assertGreater(high[0] - low[0], 2 * (high[1] - low[1]))
                    self.assertGreater(low[1], HALF / 2)
                else:
                    self.assertLess(low[1], -HALF + 0.3)
                    self.assertGreater(high[1], HALF - 0.3)
                    self.assertLess(high[0] - low[0], 2.0)

    def test_the_ropes_hang_clear_of_one_another(self):
        boxes = [(points.min(axis=0), points.max(axis=0)) for points in map(self.world, self.hand(STREET).values())]
        for k, (low, high) in enumerate(boxes):
            for other_low, other_high in boxes[k + 1:]:
                self.assertTrue(bool(((low >= other_high) | (high <= other_low)).any()))

    def test_the_pot_pours_through_the_holes_and_its_frame_stands_clear_of_the_bars(self):
        rows = self.hand(ABOVE_THE_GATE)
        pot = np.concatenate([part["vertices"] for part in self.parts("fornost_oil_pot")])
        world = placed(rows["fornost_oil_pot"], pot)
        bars = self.world(rows["fornost_barred_opening"])
        below = self.world(rows["fornost_passage_below"])
        rim = world[(abs(pot[:, 0]) < 0.05) & (pot[:, 1] > 1.0)]
        middle = rows["fornost_barred_opening"]["at"][1]
        lip = rim[np.argmin(abs(rim[:, 1] - middle))]
        self.assertLess(abs(lip[1] - middle), fornost_gatehouse.HOLE[1] / 2)
        frame = world[pot[:, 1] < 0.17]
        self.assertGreaterEqual(frame[:, 1].min(), bars[:, 1].max())
        for axis in (0, 1):
            self.assertGreaterEqual(below[:, axis].min(), bars[:, axis].min())
            self.assertLessEqual(below[:, axis].max(), bars[:, axis].max())

    def test_the_step_of_the_basin_lies_on_the_side_of_its_only_way(self):
        (row,) = self.rooms[IN_THE_POOL]["hand"]
        points = self.world(row)
        self.assertGreater(-points[:, 1].min(), points[:, 1].max() + 0.3)

    def test_each_floor_picture_stands_upright_for_a_walker_on_his_way_in(self):
        for room, heading in WALKED_IN.items():
            (row,) = self.rooms[room]["hand"]
            (part,) = self.parts(row["pieces"][0])
            points, v = placed(row, part["vertices"]), part["coords"][:, 1]
            top, foot = points[v <= v.min() + 0.01].mean(axis=0), points[v >= v.max() - 0.01].mean(axis=0)
            up = (top - foot)[:2] / np.linalg.norm((top - foot)[:2])
            ahead = (math.sin(math.radians(heading)), math.cos(math.radians(heading)))
            with self.subTest(room=room, piece=row["pieces"][0]):
                np.testing.assert_allclose(up, ahead, atol=0.02)


if __name__ == "__main__":
    unittest.main()
