"""The Entrance to the Mines (36): one hewn hall round the shaft with a roof that is no flat lid, and what its words name standing clear of its rock and its ways.

    python3 -m unittest tests.test_mine_entrance
"""
from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from bake.cave_shell import isles, mesh, openings
from bake.cave_shell.field import StoreyField
from bake.edges import doorway_openings
from bake.inputs import hall_outline
from tests.test_bree_details import _mesh_triangles
from tests.test_cave_hall_as_laid import laid
from tests.test_cave_shell import segment_hits

ROOT = Path(__file__).resolve().parents[1]
ROOM, HALL = "36", "Entrance to the Mines"
KEY = "mume:14220688"
LADDER = (-6.1, 0.0)
SHAFT = (-7.05, -0.9, -5.45, 0.9)
LADDER_HALF = (0.6, 0.45)
GATE = "house_parts/dwarven/gate-wide"
BODY, HEAD, EVERY = 0.45, 2.2, 0.25
LEVEL_BAND, LEVEL_RUN = 0.3, 0.45
SPREAD = 1.5


def load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def heights_over(v: np.ndarray, tri: np.ndarray, x: np.ndarray, z: np.ndarray) -> np.ndarray:
    a, b, c = (v[tri[:, k]] for k in range(3))
    out = np.full(len(x), np.nan)
    turn = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    a, b, c, turn = (part[abs(turn) > 1e-9] for part in (a, b, c, turn))
    for i, (px, pz) in enumerate(zip(x, z, strict=True)):
        u = ((px - a[:, 0]) * (c[:, 2] - a[:, 2]) - (pz - a[:, 2]) * (c[:, 0] - a[:, 0])) / turn
        w = ((b[:, 0] - a[:, 0]) * (pz - a[:, 2]) - (b[:, 2] - a[:, 2]) * (px - a[:, 0])) / turn
        on = (u >= -1e-9) & (w >= -1e-9) & (u + w <= 1.0 + 1e-9)
        if on.any():
            out[i] = (a[on, 1] + u[on] * (b[on, 1] - a[on, 1]) + w[on] * (c[on, 1] - a[on, 1])).min()
    return out


def level_run(roof: np.ndarray) -> float:
    """The share of the longest stretch of the samples `roof` whose heights stay within LEVEL_BAND of each other."""
    longest = max((n - m for m in range(len(roof)) for n in range(m + 1, len(roof) + 1) if np.ptp(roof[m:n]) <= LEVEL_BAND), default=0)
    return longest / len(roof)


def lid_faults(v: np.ndarray, tri: np.ndarray, middle: tuple[float, float], reach: float) -> list[str]:
    """What makes the built ceiling a flat lid: its heights too close together, or a level stretch too long on a section east-west or north-south."""
    at, found, all_of = np.arange(-reach, reach, 0.5), [], []
    for off in np.arange(-6.0, 6.1, 3.0):
        for name, x, z in (("east-west", middle[0] + at, np.full(len(at), middle[1] + off)), ("north-south", np.full(len(at), middle[0] + off), middle[1] + at)):
            roof = heights_over(v, tri, x, z)
            roof = roof[np.isfinite(roof)]
            all_of.append(roof)
            if level_run(roof) > LEVEL_RUN:
                found.append("%s at %.0f is level over %.0f%%" % (name, off, 100 * level_run(roof)))
    low, high = np.percentile(np.concatenate(all_of), (10, 90))
    if high - low < SPREAD:
        found.append("the roof spreads over %.2f only" % (high - low))
    return found


class Hall(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.pilot = load("data/cave_shell_pilot.json")
        cls.row = cls.pilot["isles"][HALL]
        cls.place = laid({**cls.pilot, "isles": {HALL: cls.row}})[HALL]
        cls.room = cls.place.rooms[ROOM]
        cls.field = StoreyField(cls.place, cls.room.storey)
        cls.parts = mesh.build(cls.field)
        cls.hall = cls.place.isles[0]
        cls.floor = cls.room.floor

    def world(self, east: float, north: float) -> tuple[float, float]:
        return self.room.centre[0] + east, -(self.room.centre[1] + north)

    def corners(self, *names: str) -> tuple[np.ndarray, np.ndarray]:
        tris = np.concatenate([self.parts[name][0][np.asarray(self.parts[name][-1], int).reshape(-1, 3)] for name in names if name in self.parts])
        return tris.reshape(-1, 3), np.arange(3 * len(tris)).reshape(-1, 3)

    def test_the_floor_goes_all_the_way_round_the_shaft(self) -> None:
        x0, y0, x1, y1 = SHAFT
        ring = [(x, y) for x in np.linspace(x0 - 2.5, x1 + 2.5, 12) for y in np.linspace(y0 - 2.5, y1 + 2.5, 12)]
        east, north = np.array(ring).T
        self.assertTrue((self.field(self.room.centre[0] + east, self.room.centre[1] + north) < -BODY).all())

    def test_the_hollow_is_large_and_high(self) -> None:
        line = np.array(self.hall.outline)
        area = 0.5 * abs(np.dot(line[:, 0], np.roll(line[:, 1], -1)) - np.dot(line[:, 1], np.roll(line[:, 0], -1)))
        self.assertGreater(area, 1.5 * 16.0 * 16.0)
        self.assertGreater(self.parts["ceiling"][0][:, 1].max() - self.floor, 9.0)

    def test_the_roof_is_no_flat_lid(self) -> None:
        middle = self.world(-4.5, -4.5)
        v, tri = self.corners("ceiling")
        self.assertEqual(lid_faults(v, tri, middle, 14.0), [])

    def test_a_flat_lid_and_a_raised_one_are_found(self) -> None:
        middle = self.world(-4.5, -4.5)
        v, tri = self.corners("ceiling")
        flat, raised = v.copy(), v.copy()
        flat[:, 1] = self.floor + 9.0
        deep = hall_outline.within(self.hall.outline, v[:, 0], -v[:, 2])
        raised[:, 1] = self.floor + 7.0 + 4.3 * np.clip(deep / 2.0, 0.0, 1.0)
        for lid in (flat, raised):
            self.assertTrue(lid_faults(lid, tri, middle, 14.0))

    def test_every_look_from_the_hall_ends_on_a_face_or_in_its_way(self) -> None:
        points, tri = self.corners("floor", "walls", "walls_high", "ceiling")
        far, open_way = 60.0, self.hall.openings[0]
        lost = []
        for east, north in ((0.0, 0.0), (-3.0, -9.0), (-12.0, -4.0), (5.0, -5.0), (0.0, 3.0)):
            x, z = self.world(east, north)
            for lift in np.radians((-35.0, -12.0, -2.0, 6.0, 15.0, 30.0, 50.0, 75.0)):
                for turn in np.radians(np.arange(0.0, 360.0, 7.5)):
                    way = np.array((math.cos(lift) * math.cos(turn), math.sin(lift), math.cos(lift) * math.sin(turn)))
                    eye = np.array((x, self.floor + 1.5, z))
                    if segment_hits(eye, eye + way * far, points, tri).any():
                        continue
                    s, d = openings.placed(open_way, np.array((eye[0], eye[0] + way[0])), np.array((-eye[2], -eye[2] - way[2])))[:2]
                    if d[1] > d[0]:
                        on = -d[0] / (d[1] - d[0])
                        if openings.within(open_way, np.array([s[0] + (s[1] - s[0]) * on]), np.array([eye[1] + way[1] * on - self.floor]))[0] > -openings.LAP:
                            continue
                    lost.append((east, north, round(math.degrees(lift)), round(math.degrees(turn), 1)))
        self.assertEqual(lost, [])

    def test_the_way_north_is_as_wide_as_its_gate_and_the_rock_laps_over_the_gate(self) -> None:
        way, gate = self.hall.openings[0], doorway_openings.of(GATE)
        stone = np.array(_mesh_triangles(ROOT / "assets" / (GATE + ".glb")), float).reshape(-1, 3)
        self.assertGreaterEqual(way.width, gate["width"])
        self.assertGreaterEqual(way.height, gate["height"])
        self.assertLessEqual(way.width / 2.0 + openings.ROUGH, abs(stone[:, 0]).max())
        self.assertLessEqual(way.height + openings.ROUGH, stone[:, 1].max())

    def test_the_walks_are_free_of_rock(self) -> None:
        points, tri = self.corners("walls", "walls_high", "ceiling")
        for start, end in (((0.0, 0.0), (0.0, 8.0)), ((0.0, 0.0), (SHAFT[2], 0.0))):
            (x0, z0), (x1, z1) = self.world(*start), self.world(*end)
            along = np.array((x1 - x0, z1 - z0)) / math.hypot(x1 - x0, z1 - z0)
            for side in (-BODY, 0.0, BODY):
                for high in (0.3, 1.0, HEAD):
                    off = (-along[1] * side, along[0] * side)
                    self.assertFalse(segment_hits((x0 + off[0], self.floor + high, z0 + off[1]), (x1 + off[0], self.floor + high, z1 + off[1]), points, tri).any(), (end, side, high))


class Crown(unittest.TestCase):
    LINE = ((0.0, 0.0), (20.0, 0.0), (20.0, 16.0), (0.0, 16.0))

    @staticmethod
    def field(*halls: isles.Isles):
        return type("Field", (), {"storey": 0, "place": type("Place", (), {"isles": halls})()})()

    def hall(self, east: float, rise: float) -> isles.Isles:
        line = tuple((x + east, y) for x, y in self.LINE)
        return isles.Isles("hall", 0, ((east, 0.0, east + 20.0, 16.0),), (), (), line, (0.0, 6.0, 8.0), (), rise)

    def setUp(self) -> None:
        x, y = np.meshgrid(np.arange(-10.0, 60.0, 0.7), np.arange(-10.0, 30.0, 0.7))
        self.x, self.y, self.base = x, y, np.full(x.shape, 5.0)
        self.roof = self.base + 0.3 * np.sin(x)
        self.away = np.full(x.shape, 6.0)

    def crowned(self, *halls: isles.Isles) -> np.ndarray:
        return isles.crowned(self.field(*halls), self.x, self.y, self.away, self.base, self.roof)

    def test_nothing_outside_the_hall_moves(self) -> None:
        out = self.crowned(self.hall(0.0, 4.0))
        inside = hall_outline.within(self.LINE, self.x.ravel(), self.y.ravel()).reshape(self.x.shape) > 0.0
        self.assertTrue(np.array_equal(out[~inside], self.roof[~inside]))
        self.assertGreater(np.ptp(out[inside]), 2.0)

    def test_a_hall_without_a_rise_keeps_its_roof(self) -> None:
        self.assertTrue(np.array_equal(self.crowned(self.hall(0.0, 0.0)), self.roof))

    def test_two_halls_side_by_side_never_add_up(self) -> None:
        one, two = self.hall(0.0, 4.0), self.hall(20.0, 6.0)
        both, first, second = self.crowned(one, two), self.crowned(one), self.crowned(two)
        self.assertTrue(np.allclose(both, np.where(self.x < 20.0, first, second)))
        self.assertLessEqual(both[self.x < 20.0].max(), 9.0 + 1e-9)
        self.assertLessEqual(both.max(), 11.0 + 1e-9)

    def test_the_crown_stands_in_place_of_the_other_roof(self) -> None:
        deep = hall_outline.within(self.LINE, self.x.ravel(), self.y.ravel()).reshape(self.x.shape) >= isles.CROWN_FROM
        other = isles.crowned(self.field(self.hall(0.0, 4.0)), self.x, self.y, self.away, self.base, self.roof + 3.0)
        self.assertTrue(np.allclose(other[deep], self.crowned(self.hall(0.0, 4.0))[deep]))

    def test_a_rise_in_the_dark_or_none_at_all_is_refused(self) -> None:
        def room(ceiling: float, unseen: bool):
            return type("Room", (), {"ceiling": ceiling, "unseen": unseen, "dark": 0.0})()

        for rise, held in ((4.0, room(0.0, True)), (0.0, room(7.0, False)), (isles.RISE_MOST + 1.0, room(7.0, False))):
            with self.assertRaises(ValueError):
                isles.rise_of("hall", {"roof": {"rise": rise}}, [held])


class Things(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.row = load("data/overlays/readings.json")["rooms"][KEY]
        cls.pieces = load("data/props/imported_pieces.json")["pieces"]
        cls.kinds = load("data/props/rules.json")["kinds"]
        Hall.setUpClass()

    def tris(self, item: dict) -> np.ndarray:
        piece = self.pieces[item["pieces"][0]]
        path = ROOT / piece["path"].removeprefix("res://")
        size, turn = item["height"] / piece["height"], math.radians(180.0 - item["facing"])
        if path.exists() and "house_parts" in piece["path"]:
            tris = np.array(_mesh_triangles(path), float) * size
        else:
            wide, deep = piece["width"] * size / 2.0, piece["depth"] * size / 2.0
            tris = np.array([[(x, y, z) for z in (-deep, 0.0, deep)] for x in (-wide, wide) for y in (0.0, item["height"])])
        x, z = tris[..., 0].copy(), tris[..., 2].copy()
        tris[..., 0] = math.cos(turn) * x + math.sin(turn) * z + item["at"][0]
        tris[..., 2] = -math.sin(turn) * x + math.cos(turn) * z - item["at"][1]
        return tris

    def named(self, prop: str) -> list[dict]:
        return [item for item in self.row["hand"] if item["prop"] == prop]

    def test_what_the_words_name_stands_there_and_what_they_do_not_is_gone(self) -> None:
        for prop in ("shaft_fence", "hoist_platform", "ore_buckets"):
            self.assertTrue(self.named(prop), prop)
            self.assertIn(prop, self.kinds)
        self.assertEqual({"fence_run", "timber_outlook"} - set(self.row["suppress"]), set())
        for item in self.row["hand"]:
            self.assertEqual({"pieces", "anchor", "at", "facing", "height"} - set(item), set(), item["prop"])

    def test_the_fence_goes_round_the_shaft_and_opens_east(self) -> None:
        (fence,) = self.named("shaft_fence")
        tris = self.tris(fence).reshape(-1, 3)
        x0, y0, x1, y1 = SHAFT
        self.assertLess(tris[:, 0].min(), x0)
        self.assertGreater(tris[:, 0].max(), x1)
        self.assertLess((-tris[:, 2]).min(), y0)
        self.assertGreater((-tris[:, 2]).max(), y1)
        points, middle = self.tris(fence).reshape(-1, 3), np.array(((x0 + x1) / 2.0, 0.95, 0.0))
        shut = []
        for turn in np.arange(0.0, 360.0, 2.0):
            way = np.array((math.cos(math.radians(turn)), 0.0, -math.sin(math.radians(turn)))) * 4.0
            hit = any(segment_hits(middle + (0.0, up, 0.0), middle + way + (0.0, up, 0.0), points, np.arange(len(points)).reshape(-1, 3)).any() for up in (-0.05, 0.0, 0.05))
            shut.append(hit)
        open_at = [turn for turn, hit in zip(np.arange(0.0, 360.0, 2.0), shut, strict=True) if not hit]
        self.assertTrue(open_at)
        self.assertLess(max(min(turn, 360.0 - turn) for turn in open_at), 32.0)

    def test_the_ladder_and_the_walks_stay_free(self) -> None:
        column = (LADDER[0] - LADDER_HALF[1], -LADDER_HALF[0], LADDER[0] + LADDER_HALF[1], LADDER_HALF[0])
        walks = [column, (LADDER[0], -BODY, 0.0, BODY), (-BODY, -BODY, BODY, 8.0)]
        for item in self.row["hand"]:
            tris = self.tris(item)
            low, high = tris.min(axis=1), tris.max(axis=1)
            standing = (high[:, 1] > 0.06) & (low[:, 1] < HEAD)
            for x0, y0, x1, y1 in walks:
                over = standing & (low[:, 0] < x1) & (high[:, 0] > x0) & (-high[:, 2] < y1) & (-low[:, 2] > y0)
                self.assertFalse(over.any(), (item["prop"], (x0, y0, x1, y1)))
            flat = (low[:, 0] < column[2]) & (high[:, 0] > column[0]) & (-high[:, 2] < column[3]) & (-low[:, 2] > column[1]) & (low[:, 1] < HEAD)
            self.assertFalse(flat.any(), item["prop"])

    def test_the_platform_leans_out_over_the_shaft(self) -> None:
        (platform,) = self.named("hoist_platform")
        tris = self.tris(platform)
        inside = (tris[..., 0].min(axis=1) < SHAFT[2] - 0.3) & (tris[..., 0].max(axis=1) > SHAFT[0]) & (abs(tris[..., 2]).max(axis=1) < SHAFT[3] + 0.3)
        self.assertTrue((inside & (tris[..., 1].max(axis=1) < 0.06)).any())
        self.assertGreater(tris[inside][..., 1].max(), HEAD)

    def test_the_buckets_stand_in_the_southern_end(self) -> None:
        for item in self.named("ore_buckets"):
            self.assertLess(item["at"][1], -8.0)

    def test_everything_stands_on_the_floor_clear_of_the_rock(self) -> None:
        for item in self.row["hand"]:
            tris = self.tris(item)
            self.assertAlmostEqual(tris[..., 1].min(), 0.0, 2)
            points = np.unique(tris.reshape(-1, 3)[:, (0, 2)].round(2), axis=0)
            room = Hall.room
            deep = Hall.field(room.centre[0] + points[:, 0], room.centre[1] - points[:, 1])
            self.assertLess(deep.max(), -0.4, item["prop"])

    def test_nothing_stands_in_another(self) -> None:
        boxes = []
        for item in self.row["hand"]:
            if item["prop"] != "hoist_platform":
                tris = self.tris(item).reshape(-1, 3)
                boxes.append((item["prop"], tris[:, (0, 2)].min(axis=0), tris[:, (0, 2)].max(axis=0)))
        for i, (one, low, high) in enumerate(boxes):
            for two, least, most in boxes[i + 1:]:
                self.assertFalse(((low < most) & (high > least)).all(), (one, two))


if __name__ == "__main__":
    unittest.main()
