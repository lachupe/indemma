from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.layout_py.overlay_check import patch_error
from tools.plant_levels import Model

ROOT = Path(__file__).resolve().parents[1]
CHUTE, FALL, BLOCKED = "mume:12201681", "mume:16379441", "mume:154961"
CLOSED = {FALL: ("east", 1.3), BLOCKED: ("west", 1.0)}
WAY, SHAFT, STEPS, STOREY, STAIR = np.array((-5.05, 5.05)), 0.7, 18, 9.2, (0.1, 0.64)
STEP = 0.1
FLOOR_GAP = 0.02


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def roof(across: np.ndarray, rise: float) -> np.ndarray:
    return 4.15 + rise * np.cos(np.minimum(np.abs(across) / 8.0, 1.0) * math.pi / 2) ** 0.55


def heights(faces: np.ndarray, spots: np.ndarray, axes: tuple[int, int, int]) -> np.ndarray:
    top = np.full(len(spots), -np.inf)
    first, second, value = axes
    for face in faces:
        a, b, c = face[:, [first, second]]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-10:
            continue
        near = np.flatnonzero(np.all((spots >= np.minimum(np.minimum(a, b), c) - 1e-9) & (spots <= np.maximum(np.maximum(a, b), c) + 1e-9), axis=1))
        p = spots[near]
        v = ((p[:, 0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[:, 1] - a[1])) / area
        w = ((b[0] - a[0]) * (p[:, 1] - a[1]) - (p[:, 0] - a[0]) * (b[1] - a[1])) / area
        inside = (v >= -1e-9) & (w >= -1e-9) & (v + w <= 1.0 + 1e-9)
        high = face[0, value] + v * (face[1, value] - face[0, value]) + w * (face[2, value] - face[0, value])
        top[near[inside]] = np.maximum(top[near[inside]], high[inside])
    return top


def placed(line: dict, pieces: dict) -> np.ndarray:
    row = pieces[line["pieces"][0]]
    model = Model((ROOT / row["path"].removeprefix("res://")).read_bytes())
    found = []
    for each in model.primitives():
        spots = np.asarray(model.read(each["attributes"]["POSITION"]), float)
        order = np.asarray(model.read(each["indices"])).reshape(-1) if "indices" in each else np.arange(len(spots))
        found.append(spots[order].reshape(-1, 3, 3))
    faces = np.concatenate(found)
    flat = faces.reshape(-1, 3)
    flat = (flat - (0.0, flat[:, 1].min(), 0.0)) * line["height"] / np.ptp(flat[:, 1])
    if line["anchor"] == "wall":
        run, out = (line["along"] - 0.5) * 16.0, 8.0 - line["off"]
        east, north, facing = {"north": (run, out, 180.0), "south": (run, -out, 0.0), "east": (out, -run, 270.0), "west": (-out, -run, 90.0)}[line["side"]]
        facing += line["facing"]
    else:
        (east, north), facing = line["at"], line["facing"]
    turn = math.radians(180.0 - facing)
    x, z = flat[:, 0], flat[:, 2]
    return np.column_stack((east + x * math.cos(turn) + z * math.sin(turn), north + x * math.sin(turn) - z * math.cos(turn), flat[:, 1] + line.get("up", 0.0))).reshape(-1, 3, 3)


def normals(faces: np.ndarray) -> np.ndarray:
    return np.cross(faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0])


def seen(faces: np.ndarray, eye: np.ndarray, looks: np.ndarray) -> np.ndarray:
    a, across, down = faces[:, 0], faces[:, 1] - faces[:, 0], faces[:, 2] - faces[:, 0]
    far = np.full(len(looks), np.inf)
    s = eye - a
    q = np.cross(s, across)
    for at, look in enumerate(looks):
        p = np.cross(look, down)
        area = np.einsum("ij,ij->i", across, p)
        front = area > 1e-9
        size = np.where(front, area, 1.0)
        u, v, t = np.einsum("ij,ij->i", s, p) / size, q @ look / size, np.einsum("ij,ij->i", down, q) / size
        met = t[front & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1.0 + 1e-6) & (t > 1e-6)]
        if len(met):
            far[at] = met.min()
    return far


def strand(swirl: list[float], rows: int = 64) -> np.ndarray:
    top, wide, foot, narrow, turns = swirl[:5]
    share = np.linspace(0.0, 1.0, rows + 1)
    gone = share * (1.0 + share) / 2.0
    turn, reach = math.tau * turns * gone, wide + (narrow - wide) * gone
    return np.column_stack((reach * np.cos(turn), reach * np.sin(turn), top + (foot - top) * gone))


class TharbadSewerEnds(unittest.TestCase):
    def setUp(self) -> None:
        self.rooms = read("data/overlays/readings.json")["rooms"]
        self.pieces = read("data/props/imported_pieces.json")["pieces"]

    def faces(self, line: dict) -> np.ndarray:
        return placed(line, self.pieces)

    def drawn(self, room: str, *names: str) -> list[np.ndarray]:
        found = [self.faces(line) for line in self.rooms[room]["hand"] if not names or line["pieces"][0] in names]
        self.assertTrue(found, names)
        return found

    def test_the_lines_are_ones_the_game_reads(self):
        for room in (CHUTE, FALL, BLOCKED):
            self.assertEqual(patch_error(self.rooms[room]), "")

    def test_a_closed_end_hides_its_wall_from_the_floor_to_the_roof(self):
        for room, (_, rise) in CLOSED.items():
            faces = np.concatenate(self.drawn(room))
            across = np.append(np.arange(-7.95, 7.95, STEP), 7.95)
            spots = np.array([(n, h) for n in across for h in np.arange(0.03, roof(np.array(n), rise) + 0.05, STEP)])
            self.assertTrue(np.isfinite(heights(faces, spots, (1, 2, 0))).all(), room)

    def test_a_closed_end_hides_its_wall_from_aslant_too(self):
        for room, (side, rise) in CLOSED.items():
            way = 1.0 if side == "east" else -1.0
            faces = np.concatenate(self.drawn(room))
            edge = np.append(np.arange(-7.98, 7.9, 0.57), 7.98)
            spots = np.array([(8.0 * way, n, h) for n in edge for h in np.linspace(0.05, roof(np.array(n), rise) - 0.02, 9)])
            for eye in ((0.0, 0.0, 1.65), (3.0, 6.8, 1.65), (3.0, -6.8, 1.65), (-6.5, 5.0, 3.5), (-6.5, -5.0, 3.5)):
                eye = np.array(eye) * (way, 1.0, 1.0)
                self.assertTrue((seen(faces, eye, spots - eye) < 1.0).all(), (room, tuple(eye)))

    def test_nothing_flat_lies_so_near_the_floor_that_it_flickers(self):
        for room in (CHUTE, FALL, BLOCKED):
            for line, faces in zip(self.rooms[room]["hand"], self.drawn(room), strict=True):
                if not line["pieces"][0].startswith("town_"):
                    continue
                way = normals(faces)
                flat = way[:, 2] > 0.999 * np.maximum(np.linalg.norm(way, axis=1), 1e-12)
                high = faces[flat][:, :, 2].max(axis=1)
                self.assertFalse(((high > -0.001) & (high < FLOOR_GAP)).any(), line["pieces"])

    def test_the_running_water_winds_down_over_the_dark_water_quicker_as_it_tightens(self):
        faces = self.drawn(CHUTE, "town_chute_water")[0]
        line = next(line for line in self.rooms[CHUTE]["hand"] if line["pieces"] == ["town_chute_water"])
        self.assertEqual(line["height"], self.pieces["town_chute_water"]["height"])
        swirls = self.pieces["town_chute_water"]["water"]["swirls"]
        self.assertTrue(swirls)
        for swirl in swirls:
            way = strand(swirl)
            self.assertLess(np.hypot(way[:, 0], way[:, 1]).max(), SHAFT)
            over = way[:, 2] - heights(faces, way[:, :2] + WAY, (0, 1, 2))
            self.assertGreater(over.min(), 0.03, swirl)
            self.assertLess(over.max(), 0.25, swirl)
            pace = np.linalg.norm(np.diff(way, axis=0), axis=1)
            self.assertGreater(pace[-1], pace[0] * 1.5, swirl)

    def test_a_closed_end_stays_by_its_wall_and_leaves_the_way_back_clear(self):
        for room, (side, _) in CLOSED.items():
            way = 1 if side == "east" else -1
            for line, faces in zip(self.rooms[room]["hand"], self.drawn(room), strict=True):
                spots = faces.reshape(-1, 3)
                if np.ptp(spots[:, 2]) > 0.25:
                    self.assertGreaterEqual((spots[:, 0] * way).min(), 5.0 - 0.001, line["pieces"])
                self.assertGreater((spots[:, 0] * way).min(), 1.0, line["pieces"])

    def test_the_blood_lies_flat_before_the_pile_and_runs_under_it(self):
        blood = self.drawn(FALL, "town_blood_pool")[0].reshape(-1, 3)
        pile = np.concatenate([faces for line, faces in zip(self.rooms[FALL]["hand"], self.drawn(FALL), strict=True) if line["pieces"] != ["town_blood_pool"]]).reshape(-1, 3)
        foot = pile[(pile[:, 2] < 0.3) & (np.abs(pile[:, 1] + 0.6) < 0.9), 0].min()
        self.assertLess(blood[:, 2].max(), 0.05)
        self.assertLess(blood[:, 0].min(), foot - 0.8)
        self.assertGreater(blood[:, 0].max(), foot)

    def test_no_water_lies_before_the_blocks(self):
        self.assertFalse([line for line in self.rooms[BLOCKED]["hand"] if line["prop"] == "pool"])
        self.assertNotIn("ground_cover", self.rooms[BLOCKED])

    def test_the_water_goes_once_round_the_shaft_and_down(self):
        faces = self.drawn(CHUTE, "town_chute_water")[0]
        turns = np.radians(np.arange(4.0, 357.0, 4.0))
        for reach in (0.35, 0.6):
            spots = np.column_stack((np.cos(turns), np.sin(turns))) * reach + WAY
            high = heights(faces, spots, (0, 1, 2))
            self.assertTrue(np.isfinite(high).all())
            self.assertGreater(high[0] - high[-1], 2.0)
            self.assertLess(np.diff(high).max(), 0.02)
        spots = faces.reshape(-1, 3)
        self.assertLessEqual(np.abs(spots[:, :2] - WAY).max(), SHAFT)
        self.assertLess(spots[:, 2].max(), 0.05)

    def test_the_throat_stays_open_and_no_step_shows_through_the_water(self):
        faces = self.drawn(CHUTE, "town_chute_water")[0]
        middle = np.array([(x, y) for x in (-0.03, 0.0, 0.03) for y in (-0.03, 0.0, 0.03)]) + WAY
        self.assertTrue(np.isneginf(heights(faces, middle, (0, 1, 2))).all())
        turns = np.radians(np.arange(3.0, 358.0, 5.0))
        for reach in np.linspace(STAIR[0] + 0.01, STAIR[1], 6):
            high = heights(faces, np.column_stack((np.cos(turns), np.sin(turns))) * reach + WAY, (0, 1, 2))
            tread = -(np.floor(turns / math.tau * STEPS) + 1.0) * STOREY / STEPS
            self.assertTrue((high > tread).all(), reach)

    def test_the_lip_leaves_the_drop_open_and_low_on_the_side_one_comes_from(self):
        spots = self.drawn(CHUTE, "town_chute_lip")[0]
        ring = np.array([(x, y) for x in np.arange(-0.5, 0.51, 0.1) for y in np.arange(-0.5, 0.51, 0.1)]) + WAY
        self.assertTrue(np.isneginf(heights(spots, ring, (0, 1, 2))).all())
        flat = spots.reshape(-1, 3)
        front = flat[(flat[:, 0] > WAY[0] + 0.62) & (np.abs(flat[:, 1] - WAY[1]) < 0.5)]
        self.assertLess(front[:, 2].max(), 0.25)

    def test_the_rocks_stand_at_the_edge_clear_of_the_drop(self):
        for faces in self.drawn(CHUTE, "town_snagged_rocks"):
            spots = faces.reshape(-1, 3)[:, :2]
            self.assertGreater(np.linalg.norm(spots - WAY, axis=1).min(), SHAFT + 0.3)
            self.assertLess(spots[:, 0].max(), -1.5)
            self.assertGreater(spots[:, 1].min(), 1.5)
            self.assertLessEqual(np.abs(spots).max(), 8.0)


if __name__ == "__main__":
    unittest.main()
