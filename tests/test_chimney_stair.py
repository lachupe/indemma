import json
import math
import re
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path

import numpy as np

from bake.inputs import hand_layers
from bake.shared import grid, keys, mapxml
from bake.sockets import socket_bed
from tests.test_havens_quays import _component_signed_volumes, _read_single_mesh
from tools.house_lab import chimney_stair as stair
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
STEEPEST = 50.0
LONGEST = 2.0
HEADROOM = 3.2
BODY = 0.613
STEP_DOWN = 0.3
FEET_OFF = 0.02
GRID = ("corner", "step", "heights")


def read(path):
    return json.loads((ROOT / path).read_text())


def hits(corners, x, z):
    a, b, c = corners[:, 0], corners[:, 1], corners[:, 2]
    area = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    flat = np.abs(area) > 1e-9
    a, b, c, area = a[flat], b[flat], c[flat], area[flat]
    u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (z - a[:, 2]) * (c[:, 0] - a[:, 0])) / area
    v = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / area
    over = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
    return (a[:, 1] + u * (b[:, 1] - a[:, 1]) + v * (c[:, 1] - a[:, 1]))[over]


class ChimneyStair(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = stair.read_spec()
        cls.mesh = _read_single_mesh(stair.MODEL)
        corners = cls.mesh[0]["vertices"][cls.mesh[0]["triangles"]].astype(float)
        cls.corners = np.stack((-corners[:, :, 0], corners[:, :, 1], -corners[:, :, 2]), axis=2) + stair.middle_of(cls.spec)
        cls.gems = [row for row in hand_layers.gems() if row.get("piece") == stair.PIECE]
        cls.tops = {key: row for key, row in read("data/places/model_tops.json")["tops"].items() if row["gem"] in {gem["id"] for gem in cls.gems}}

    def surface(self, x, z, below):
        under = hits(self.corners, x, z)
        under = under[under <= below]
        return float(under.max()) if len(under) else -math.inf

    def test_model_is_closed_reproducible_and_catalogued(self):
        with tempfile.TemporaryDirectory() as folder:
            made = Path(folder) / stair.MODEL.name
            stair.write_all(made)
            self.assertEqual(made.read_bytes(), stair.MODEL.read_bytes())
        self.assertEqual(part_mesh.turned_away(self.mesh), 0)
        self.assertEqual(part_mesh.open_edges(self.mesh), 0)
        self.assertGreater(min(_component_signed_volumes(self.mesh)), 0)
        piece = read("data/props/imported_pieces.json")["pieces"][stair.PIECE]
        self.assertEqual(piece, stair.piece_record(self.spec))
        points = self.mesh[0]["vertices"]
        for axis, name in enumerate(("width", "height", "depth")):
            self.assertAlmostEqual(float(np.ptp(points[:, axis])), piece[name], delta=0.01)

    def test_treads_rise_by_steps_a_figure_takes(self):
        heights = [0.0, *self.spec["treads"], self.spec["landing"]["height"]]
        rises = [b - a for a, b in pairwise(heights)]
        self.assertGreater(min(rises), 0.0)
        self.assertLess(max(rises), 0.25)
        self.assertAlmostEqual(heights[-1], grid.LEVEL_HEIGHT)

    def test_every_stone_is_built_into_the_core(self):
        core = self.spec["core"]
        inside = (self.spec["radius"]["core"] - core["recess"]) * math.cos(math.pi / core["sides"])
        for solid in stair.solids_of(self.spec):
            points = np.concatenate((solid.low, solid.high))
            if solid.part == "core":
                continue
            reach = np.hypot(points[:, 0], points[:, 2])
            rooted = points[(reach < inside) & (points[:, 1] >= core["bottom"]) & (points[:, 1] <= core["top"])]
            self.assertGreaterEqual(len(rooted), 4, solid.part)
            self.assertGreaterEqual(points[:, 1].min(), core["bottom"], solid.part)

    def test_solid_boxes_hold_the_core_and_leave_the_ring(self):
        boxes, grow = stair.solid_boxes(self.spec), 0.3
        core = self.spec["radius"]["core"]

        def held(radius, angle):
            x, z = radius * math.cos(angle), radius * math.sin(angle)
            return any(x0 - grow < x < x1 + grow and z0 - grow < z < z1 + grow for x0, z0, x1, z1 in boxes)

        for angle in np.linspace(-math.pi, 0.0, 721):
            self.assertFalse(held(core + 0.6, angle), angle)
            self.assertTrue(held(core - 0.45, angle), angle)

    def test_pillar_record_is_the_core_of_the_model(self):
        pillar = stair.pillar_record(self.spec)
        made = [solid for solid in stair.solids_of(self.spec) if solid.part == "core"]
        self.assertEqual(len(made), round((pillar["top"] - pillar["foot"]) / pillar["course"]))
        for k, solid in enumerate(made):
            self.assertAlmostEqual(solid.low[0][1], pillar["foot"] + k * pillar["course"])
            self.assertAlmostEqual(math.hypot(solid.low[0][0], solid.low[0][2]), pillar["radius"] - pillar["recess"] * (k % 2))
            self.assertEqual(solid.colour, pillar["colours"][k % len(pillar["colours"])])

    def test_climb_keeps_its_feet_on_the_stone_and_clear_of_the_core(self):
        points = stair.climb_points(self.spec)
        for a, b in pairwise(points):
            step = b - a
            self.assertLessEqual(float(np.linalg.norm(step)), LONGEST)
            self.assertLessEqual(math.degrees(math.atan2(abs(step[1]), math.hypot(step[0], step[2]))), STEEPEST)
            for share in np.linspace(0.0, 1.0, 9):
                x, y, z = a + step * share
                self.assertGreater(math.hypot(x, z) - self.spec["radius"]["core"], BODY)
                for turn in range(8):
                    side = [BODY * f(turn * math.pi / 4) for f in (math.cos, math.sin)]
                    if z + side[1] < 0.0 < x:
                        continue
                    self.assertLess(abs(self.surface(x + side[0], z + side[1], y + 0.6) - y), 0.6, (x, y, z, turn))
        for x, y, z in points:
            self.assertAlmostEqual(self.surface(x, z, y + 1.0), y, delta=FEET_OFF)

    def test_climb_has_headroom(self):
        for a, b in pairwise(stair.climb_points(self.spec)):
            for share in np.linspace(0.0, 1.0, 5):
                x, y, z = a + (b - a) * share
                over = hits(self.corners, x, z)
                over = over[over > y + 0.5]
                self.assertTrue(not len(over) or over.min() - y >= HEADROOM, (x, y, z))

    def test_floor_beneath_the_landing_keeps_headroom(self):
        landing = self.spec["landing"]
        for x in np.arange(-landing["end"] + 0.1, -self.spec["radius"]["core"] - 0.1, 0.2):
            for z in np.arange(-landing["half_width"] + 0.05, landing["half_width"], 0.1):
                over = hits(self.corners, x, z)
                self.assertGreaterEqual(float(over.min()), HEADROOM, (x, z))

    def test_authored_rows_are_the_model(self):
        self.assertEqual(len(self.tops), len(self.gems))
        for row in self.gems:
            self.assertEqual(hand_layers.gem_fault(row), "")
            self.assertEqual((row["turn"], row["scale"]), (0, 1.0))
        for row in self.tops.values():
            made = stair.top_record(self.spec, row["foot"], row["gem"])
            self.assertEqual({name: row[name] for name in row if name not in GRID}, {name: made[name] for name in made if name not in GRID})

    def test_a_body_at_the_edge_of_its_walk_stands_on_stone(self):
        if not self.tops:
            self.skipTest("no chimney stair is authored")
        edge = float(re.search(r"^const EDGE: float = ([0-9.]+)$", (ROOT / "src/runtime/rooms/model_top.gd").read_text(), re.M)[1])
        middle = stair.middle_of(self.spec)
        for row in self.tops.values():
            corner, step, heights = np.array(row["corner"]), row["step"], np.array(row["heights"])
            size = (np.array(heights.shape)[::-1] - 1) * step
            for line, column in np.ndindex(heights.shape):
                x, z = middle[[0, 2]] - corner - np.array([column, line]) * step
                self.assertAlmostEqual(self.surface(x, z, heights[line, column] + 0.5), heights[line, column], delta=FEET_OFF)
            low, high = corner + edge, corner + size - edge
            self.assertTrue((low < high).all())
            for spot in (row["stand"], row["climb"][-1][::2]):
                self.assertTrue((low <= spot).all() and (spot <= high).all(), spot)
            for east in np.linspace(low[0], high[0], 41):
                for south in np.linspace(low[1], high[1], 9):
                    x, z = middle[[0, 2]] - (east, south)
                    self.assertGreater(math.hypot(x, z) - self.spec["radius"]["core"], BODY)
                    for turn in range(32):
                        side = [BODY * f(turn * math.pi / 16) for f in (math.cos, math.sin)]
                        below = heights.max() - self.surface(x + side[0], z + side[1], heights.max() + 0.5)
                        self.assertLess(abs(below), STEP_DOWN, (x, z, turn))

    def test_authored_rows_fit_their_rooms_and_are_seen_from_both_ends(self):
        if not self.gems:
            self.skipTest("no chimney stair is authored")
        rooms = mapxml.read_map(ROOT / "data/map")
        index = keys.room_index(rooms)
        places = [set(place["rooms"]) for place in read("data/seen_together.json")["places"]]
        for placed in socket_bed.floor_rows(self.gems, index, socket_bed.gem_pieces(), rooms):
            self.assertTrue(placed["drawn"] and placed["laid"], placed["reason"])
        for key, row in self.tops.items():
            ways = {direction: targets for direction, targets, _ in rooms[index[row["foot"]]]["exits"]}
            self.assertIn(index[key], ways["up"])
            self.assertTrue(any({key, row["foot"]} <= place for place in places), "both ends are drawn from either")


if __name__ == "__main__":
    unittest.main()
