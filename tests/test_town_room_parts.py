from __future__ import annotations

import json
import math
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.layout_py.overlay_check import patch_error
from tools.house_lab import bree_stone_parts as bree
from tools.house_lab import town_room_parts as parts
from tools.plant_levels import Model

ROOT = Path(__file__).resolve().parents[1]
MEMOIR, MARQUEE, MAYOR = "mume:13708690", "mume:8414000", "mume:2290925"
DOORS = {MEMOIR: "south", MARQUEE: "north", MAYOR: "south"}


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def vertices(path: Path) -> np.ndarray:
    model = Model(path.read_bytes())
    return np.concatenate([model.read(each["attributes"]["POSITION"]) for each in model.primitives()])


class TownRoomParts(unittest.TestCase):
    def setUp(self) -> None:
        self.pieces = read("data/props/imported_pieces.json")["pieces"]
        self.rooms = read("data/overlays/readings.json")["rooms"]
        sizes = read("data/overlays/layout_hand.json")["rooms"]
        self.cells = {room: sizes[room].get("size", {}).get("cells", [1.0, 1.0]) for room in DOORS}

    def inside(self, room: str) -> np.ndarray:
        return np.array(self.cells[room]) * parts.CELL / 2 - bree.CORE

    def placed(self, room: str, line: dict) -> np.ndarray:
        spots = vertices(ROOT / self.pieces[line["pieces"][0]]["path"].removeprefix("res://")).astype(float)
        spots *= line["height"] / np.ptp(spots[:, 1])
        spots[:, 1] -= spots[:, 1].min()
        if line["anchor"] == "wall":
            self.assertEqual(line["side"], "north")
            east, north, facing = (line["along"] - 0.5) * parts.CELL, parts.CELL / 2 - line["off"], 180.0
        else:
            east, north = np.array(line["at"]) * self.cells[room]
            facing = line["facing"]
        turn = math.radians(180.0 - facing)
        x, z = spots[:, 0], spots[:, 2]
        return np.column_stack((east + x * math.cos(turn) + z * math.sin(turn), north + x * math.sin(turn) - z * math.cos(turn), spots[:, 1] + line.get("up", 0.0)))

    def lines(self, room: str, piece: str) -> list[np.ndarray]:
        found = [self.placed(room, line) for line in self.rooms[room]["hand"] if line["pieces"] == [piece]]
        self.assertTrue(found, piece)
        return found

    def test_the_files_are_what_the_script_models(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch("sys.argv", ["town_room_parts", "--out", folder]), mock.patch("builtins.print"):
            parts.main()
            for name in parts.PARTS:
                self.assertEqual((Path(folder) / f"{name}.glb").read_bytes(), (parts.FOLDER / f"{name}.glb").read_bytes(), name)

    def test_rows_hold_the_measures_and_lines_are_ones_the_game_reads(self):
        for key, row in self.pieces.items():
            if row.get("kit") == "town-rooms-1226":
                spots = vertices(ROOT / row["path"].removeprefix("res://"))
                np.testing.assert_allclose(np.ptp(spots, axis=0), [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=key)
        for room in DOORS:
            self.assertEqual(patch_error(self.rooms[room]), "")

    def test_everything_stands_in_the_room_and_off_the_way_in(self):
        for room, door in DOORS.items():
            half = self.inside(room)
            for line in self.rooms[room]["hand"]:
                spots = self.placed(room, line)
                self.assertTrue(np.all(np.abs(spots[:, :2]) <= half + 0.05), line["pieces"])
                lane = (np.abs(spots[:, 0]) < 1.5) & (spots[:, 1] * (1 if door == "north" else -1) > 1.0)
                self.assertFalse(lane.any(), line["pieces"])

    def test_curve_and_canvas_run_from_wall_to_wall(self):
        for room, piece, reach in ((MEMOIR, "town_marble_curve", parts.CURVE), (MARQUEE, "town_canvas_corner", parts.CUT)):
            half = self.inside(room)
            for spots in self.lines(room, piece):
                depth = half - np.abs(spots[:, :2])
                self.assertLess(depth.min(axis=0).max(), 0.02, piece)
                np.testing.assert_allclose(depth.max(axis=0), [reach, reach], atol=0.06, err_msg=piece)

    def test_furniture_stands_before_the_canvas_and_apart(self):
        half = self.inside(MARQUEE)
        spans = []
        for line in self.rooms[MARQUEE]["hand"]:
            if line["pieces"] == ["town_canvas_corner"]:
                continue
            spots = self.placed(MARQUEE, line)
            self.assertLess(np.abs(spots[:, :2]).sum(axis=1).max(), half.sum() - parts.CUT - 0.3, line["pieces"])
            low, high = spots[:, :2].min(axis=0), spots[:, :2].max(axis=0)
            for other_low, other_high in spans:
                self.assertTrue(np.any(low > other_high) or np.any(high < other_low), line["pieces"])
            spans.append((low, high))

    def test_the_bed_has_its_head_to_the_wall_and_the_pattern_lies_on_the_boards(self):
        line, = (row for row in self.rooms[MARQUEE]["hand"] if row["pieces"] == ["made_bed_box"])
        own = read("data/props/rules.json")["kinds"]["bed"]["pieces"][0]
        spots = self.placed(MARQUEE, {**line, "facing": line["facing"] - math.degrees(own["yaw"])})
        self.assertLess(spots[spots[:, 2].argmax(), 1], spots[:, 1].mean())
        pattern, = self.lines(MAYOR, "town_red_pattern")
        boards = parts.CELL / 2 - bree.CORE - 0.034
        self.assertTrue(np.all((pattern[:, 1] < boards) & (pattern[:, 1] > boards - 0.02)))
        self.assertLess(pattern[:, 2].max(), bree.HEAD)


if __name__ == "__main__":
    unittest.main()
