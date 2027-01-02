from __future__ import annotations

import json
import os
import unittest

import numpy as np

from tools.house_lab import burned_back as B

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME, PAINTED = "painted_house_burned_back", "painted_house"
LOT = 8.0 / 0.85
PAINT = ("c1b399", "3d5652")
BURNED = (B.SOOT, B.CHAR)


def read(name: str) -> dict:
    with open(os.path.join(ROOT, "data", "house_kit", name), encoding="utf-8") as handle:
        return json.load(handle)


def corners(row: dict) -> np.ndarray:
    if row["shape"] == "hull":
        return np.add(row["origin"], row["points"])
    half = np.array(row["size"]) / 2
    points = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * half
    pitch, yaw = np.radians(row.get("pitch", 0.0)), np.radians(row.get("yaw", 0.0))
    tilt = np.array(((1, 0, 0), (0, np.cos(pitch), -np.sin(pitch)), (0, np.sin(pitch), np.cos(pitch))))
    turn = np.array(((np.cos(yaw), 0, np.sin(yaw)), (0, 1, 0), (-np.sin(yaw), 0, np.cos(yaw))))
    return points @ (turn @ tilt).T + row["origin"]


def planes(row: dict) -> tuple[np.ndarray, np.ndarray]:
    points = corners(row)
    faces = row["faces"] if row["shape"] == "hull" else [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    normals, reach = [], []
    for face in faces:
        a, b, c = points[face[:3]]
        normal = np.cross(b - a, c - a)
        normal /= np.linalg.norm(normal)
        if normal @ (points.mean(axis=0) - a) > 0:
            normal = -normal
        normals.append(normal)
        reach.append(normal @ a)
    return np.array(normals), np.array(reach)


def first_hits(bodies: list, eye: np.ndarray, targets: np.ndarray) -> np.ndarray:
    ways = targets - eye
    nearest, hit = np.full(len(ways), np.inf), np.full(len(ways), -1)
    for i, (normals, reach) in enumerate(bodies):
        speed, room = ways @ normals.T, reach - normals @ eye
        with np.errstate(divide="ignore", invalid="ignore"):
            at = room / speed
        enter = np.where(speed < 0, at, -np.inf).max(axis=1)
        leave = np.where(speed > 0, at, np.inf).min(axis=1)
        met = (enter <= leave) & (enter > 0) & (enter < nearest) & ~((speed == 0) & (room < 0)).any(axis=1)
        nearest[met], hit[met] = enter[met], i
    return hit


def solids(house: dict) -> list:
    return [row for row in house["placements"] if row["shape"] in ("box", "hull")]


def triangles(row: dict) -> int:
    if row["shape"] == "hull":
        return sum(len(face) - 2 for face in row["faces"])
    return {"box": 12, "cylinder": 64, "anchor": 0}[row["shape"]]


def looks(house: dict) -> set:
    return {(row["material"], row.get("colour"), row["layer"]) for row in house["placements"] if row["shape"] != "anchor"}


def seen(house: dict, colours: tuple, eyes: list) -> set:
    rows = solids(house)
    bodies = [planes(row) for row in rows]
    targets = []
    for row in rows:
        if row.get("colour") in colours:
            points = corners(row)
            middle = points.mean(axis=0)
            targets += [middle, *(middle + (points - middle) * 0.97)]
    found = set()
    for eye in eyes:
        hits = first_hits(bodies, np.array(eye), np.array(targets))
        found |= {rows[i]["key"] for i in hits if i >= 0 and rows[i].get("colour") in colours}
    return found


class BurnedBackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.designs = read("ring_houses.json")
        cls.house, cls.painted = cls.designs[NAME], cls.designs[PAINTED]

    def test_the_plot_of_the_two_streets_has_it(self) -> None:
        self.assertEqual(read("street_plots.json")["mume:7826068"]["design"], NAME)
        self.assertEqual(read("street_plots.json")["mume:7826068"]["side"], "north")

    def test_the_front_half_is_the_painted_house(self) -> None:
        mine = {row["key"]: row for row in self.house["placements"]}
        front = [row for row in self.painted["placements"] if B.depth_of(row)[0] >= B.CUT and not row["part"].startswith("chimney")]
        self.assertGreater(len(front), 100)
        for row in front:
            self.assertEqual(mine.get(row["key"]), row)
        self.assertTrue(any(row["part"] == "gable" for row in front))

    def test_no_paint_stands_behind_the_cut(self) -> None:
        for row in self.house["placements"]:
            if row.get("colour") in PAINT or row["material"] == "glass" or (row["shape"] == "anchor" and not row["part"].startswith("chimney")):
                self.assertGreaterEqual(B.depth_of(row)[0], B.CUT - 1e-6, row["key"])

    def test_every_hull_is_closed_and_bulges_nowhere(self) -> None:
        for row in self.house["placements"]:
            if row["shape"] != "hull":
                continue
            points = corners(row)
            edges = [(face[i], face[(i + 1) % len(face)]) for face in row["faces"] for i in range(len(face))]
            self.assertEqual(len(edges), len(set(edges)), row["key"])
            self.assertEqual(set(edges), {(b, a) for a, b in edges}, row["key"])
            for face in row["faces"]:
                a, b, c = points[face[:3]]
                normal = np.cross(b - a, c - a)
                self.assertLess(((points - a) @ (normal / np.linalg.norm(normal))).max(), 2e-3, row["key"])

    def test_nobody_sees_paint_from_the_alley_nor_fire_from_the_street(self) -> None:
        across, heights = (-9.3, -5.0, 0.0, 5.0, 9.3), (1.0, 1.7, 3.5)
        alley = [(x, y, -z) for x in across for y in heights for z in (9.6, 14.0, 19.0, 28.0)]
        street = [(x, y, z) for x in across for y in heights for z in (9.6, 14.0, 19.0, 28.0)]
        self.assertEqual(seen(self.house, PAINT, alley), set())
        self.assertEqual(seen(self.house, BURNED, street), set())
        self.assertGreater(len(seen(self.house, BURNED, alley)), 25)
        self.assertGreater(len(seen(self.house, PAINT, street)), 40)

    def test_no_line_of_sight_or_step_runs_through(self) -> None:
        rows = solids(self.house)
        bodies = [planes(row) for row in rows]
        for y, wide in ((0.3, 9.3), (1.7, 9.3), (3.0, 9.3), (4.0, 9.3), (5.0, 7.9), (6.5, 7.9), (7.8, 7.9)):
            targets = np.array([(x, y, 7.0) for x in np.linspace(-wide, wide, 140)])
            for eye in (-9.3, 0.0, 9.3):
                hits = first_hits(bodies, np.array((eye, 1.7, -12.0)), targets)
                self.assertEqual([tuple(at) for at in targets[hits < 0]], [], eye)
        ahead = np.array([(x, y, 0.0) for x in np.linspace(-7.95, 7.95, 160) for y in (0.3, 1.0, 1.7, 2.5, 3.5)])
        hits = first_hits(bodies, np.array((0.0, 0.0, -1e5)), ahead)
        self.assertGreaterEqual(hits.min(), 0)
        self.assertLess(max(corners(rows[hit])[:, 2].min() for hit in hits), -7.25)

    def test_the_roof_covers_the_seam(self) -> None:
        rows = solids(self.house)
        below = np.array([(x, 0.0, z) for x in np.linspace(-8.7, 8.7, 90) for z in np.linspace(B.BACK - 0.05, 7.9, 60)])
        hits = first_hits([planes(row) for row in rows], np.array((0.0, 1e5, 0.0)), below)
        self.assertLessEqual({rows[hit]["part"] for hit in hits}, {"roof_plane", "ridge", "chimney_cap"})

    def test_it_stays_on_its_plot_and_below_its_front(self) -> None:
        for row in self.house["placements"]:
            if row["shape"] == "anchor":
                continue
            points = corners(row)
            self.assertLess(np.abs(points[:, [0, 2]]).max(), LOT, row["key"])
            if row.get("colour") in BURNED:
                self.assertLess(points[:, 1].max(), 16.5, row["key"])

    def test_it_costs_no_more_than_the_others(self) -> None:
        others = [house for name, house in self.designs.items() if name != NAME]
        self.assertLessEqual(len(self.house["placements"]), max(len(house["placements"]) for house in others))
        self.assertLessEqual(sum(map(triangles, self.house["placements"])), max(sum(map(triangles, house["placements"])) for house in others))
        self.assertLessEqual(len(looks(self.house)), max(len(looks(house)) for house in others))

    def test_the_front_can_face_each_street(self) -> None:
        for quarters, side in enumerate(("south", "east", "north", "west")):
            house = B.burned_back(self.painted, "turned", quarters)
            keys = [row["key"] for row in house["placements"]]
            self.assertEqual(len(keys), len(set(keys)))
            turn = np.radians(90 * quarters)
            back = -np.array((np.sin(turn), 0, np.cos(turn)))
            painted = np.vstack([corners(row) for row in house["placements"] if row.get("colour") in PAINT])
            self.assertLessEqual((painted @ back).max(), -B.CUT + 1e-3)
            named = np.vstack([corners(row) for row in house["placements"] if row["part"] == "base_course" and row["key"].startswith(side + "/")])
            self.assertLess((named @ back).max(), -6.9, side)

    def test_other_houses_take_a_burned_back(self) -> None:
        house = B.burned_back(self.designs["white_house"], "white")
        self.assertTrue(set(BURNED) <= {row.get("colour") for row in house["placements"]})
        with self.assertRaises(ValueError):
            B.burned_back(self.designs["quay_house"], "low")


if __name__ == "__main__":
    unittest.main()
