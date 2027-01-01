import json
import math
import tempfile
import unittest
from itertools import combinations
from pathlib import Path

import numpy as np

from bake.inputs import hand_layers
from bake.shared import keys, mapxml
from bake.sockets import socket_bed
from tests.test_chimney_stair import hits
from tests.test_havens_quays import _component_signed_volumes, _read_single_mesh
from tools.house_lab import chimney_crossing as crossing
from tools.house_lab import chimney_stair as stair
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
BODY = 0.613
LEVEL = 0.035
FLUSH = 0.007
HEADROOM = 3.2
REACH = 8.0
TOUCH = 0.002
STEP = 0.2


def read(path):
    return json.loads((ROOT / path).read_text())


def world_corners(mesh, middle):
    corners = mesh[0]["vertices"][mesh[0]["triangles"]].astype(float)
    return np.stack((-corners[:, :, 0], corners[:, :, 1], -corners[:, :, 2]), axis=2) + middle


def spots_in(plan):
    a, b, c, d = (np.array(p) for p in plan)
    across = [np.linspace(0.004, 0.996, max(2, math.ceil(np.linalg.norm(side) / STEP) + 1)) for side in (b - a, d - a)]
    return [(a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v for u in across[0] for v in across[1]]


def axes_of(solid):
    count = len(solid.low)
    rims = [solid.low[(k + 1) % count] - solid.low[k] for k in range(count)] + [solid.high[k] - solid.low[k] for k in range(count)]
    faces = [np.cross(solid.low[1] - solid.low[0], solid.low[2] - solid.low[0]), np.cross(solid.high[1] - solid.high[0], solid.high[2] - solid.high[0])]
    faces += [np.cross(solid.low[(k + 1) % count] - solid.low[k], solid.high[k] - solid.low[k]) for k in range(count)]
    return np.array(rims), np.array(faces)


def touching(one, other):
    (rims, faces), (rims_b, faces_b) = axes_of(one), axes_of(other)
    axes = np.concatenate((faces, faces_b, np.cross(rims[:, None], rims_b[None]).reshape(-1, 3)))
    size = np.linalg.norm(axes, axis=1)
    axes = axes[size > 1e-9] / size[size > 1e-9, None]
    a, b = (np.concatenate((each.low, each.high)) @ axes.T for each in (one, other))
    return bool((np.maximum(a.min(axis=0) - b.max(axis=0), b.min(axis=0) - a.max(axis=0)) <= TOUCH).all())


class ChimneyCrossing(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec, cls.stair = crossing.read_spec(), stair.read_spec()
        cls.mesh = _read_single_mesh(crossing.MODEL)
        cls.corners = world_corners(cls.mesh, crossing.middle_of(cls.spec))
        cls.treads = world_corners(_read_single_mesh(stair.MODEL), stair.middle_of(cls.stair))
        cls.solids = crossing.solids_of(cls.spec)
        boxes = np.array([(np.minimum(s.low.min(axis=0), s.high.min(axis=0)), np.maximum(s.low.max(axis=0), s.high.max(axis=0))) for s in cls.solids])
        cls.near = {k: set() for k in range(len(cls.solids))}
        for a, b in combinations(range(len(cls.solids)), 2):
            if (boxes[a, 0] <= boxes[b, 1] + TOUCH).all() and (boxes[b, 0] <= boxes[a, 1] + TOUCH).all() and touching(cls.solids[a], cls.solids[b]):
                cls.near[a].add(b)
                cls.near[b].add(a)
        cls.gems = [row for row in hand_layers.gems() if row.get("piece") == crossing.PIECE]

    def top(self, corners, x, z, below=1.5):
        found = hits(corners, x, z)
        found = found[found <= below]
        return float(found.max()) if len(found) else -math.inf

    def floor(self, x, z):
        return max(self.top(self.corners, x, z, 0.05), self.top(self.treads, x, z, self.stair["treads"][1] + 0.01))

    def test_model_is_closed_reproducible_and_catalogued(self):
        with tempfile.TemporaryDirectory() as folder:
            made = Path(folder) / crossing.MODEL.name
            crossing.write_all(made)
            self.assertEqual(made.read_bytes(), crossing.MODEL.read_bytes())
        self.assertEqual(part_mesh.turned_away(self.mesh), 0)
        self.assertEqual(part_mesh.open_edges(self.mesh), 0)
        self.assertGreater(min(_component_signed_volumes(self.mesh)), 0)
        piece = read("data/props/imported_pieces.json")["pieces"][crossing.PIECE]
        self.assertEqual(piece, crossing.piece_record(self.spec))
        points = self.mesh[0]["vertices"]
        for axis, name in enumerate(("width", "height", "depth")):
            self.assertAlmostEqual(float(np.ptp(points[:, axis])), piece[name], delta=0.01)
        for axis in (0, 2):
            self.assertAlmostEqual(float(points[:, axis].max() + points[:, axis].min()), 0.0, delta=0.001)

    def test_whole_floor_is_carried_at_its_height(self):
        inner = self.spec["parapet_inner"]
        for name, row in self.spec["floor"].items():
            for x, z in spots_in(row["plan"]):
                if name.startswith("stub") and abs(z) >= inner:
                    continue
                off = self.floor(x, z) - row["top"]
                self.assertTrue(-LEVEL <= off <= self.stair["treads"][1] + 0.001, (name, x, z, off))
                self.assertLessEqual(self.top(self.corners, x, z), row["top"] + FLUSH, (name, x, z))

    def test_twenty_bodies_stand_wholly_on_it_and_touch_nothing(self):
        crowd = [np.array(p) for p in self.spec["crowd"]]
        self.assertEqual(len(crowd), 20)
        self.assertGreaterEqual(min(float(np.linalg.norm(a - b)) for a, b in combinations(crowd, 2)), 2 * 0.6 + 0.013)
        for spot in crowd:
            for reach in (0.0, BODY / 2, BODY):
                for turn in range(32):
                    x, z = spot + reach * np.array((math.cos(turn * math.pi / 16), math.sin(turn * math.pi / 16)))
                    self.assertLess(abs(self.floor(x, z)), LEVEL, (x, z))
                    self.assertLess(self.top(self.corners, x, z), 0.02, (x, z))

    def test_stair_alone_owns_pillar_treads_and_climb(self):
        core = self.stair["core"]
        inside = (self.stair["radius"]["core"] - core["recess"]) * math.cos(math.pi / core["sides"])
        for x in np.arange(-inside, inside, 0.25):
            for z in np.arange(-inside, inside, 0.25):
                if math.hypot(x, z) < self.spec["ring"]["root"] * 0.95:
                    self.assertEqual(len(hits(self.corners, x, z)), 0, (x, z))
        turn = stair.turn_of(self.stair)
        for k, height in enumerate(self.stair["treads"]):
            for radius in np.linspace(self.stair["radius"]["core"], self.stair["radius"]["outer"] - 0.02, 7):
                for share in (0.1, 0.5, 0.9):
                    angle = (k + share) * turn
                    self.assertLess(self.top(self.corners, radius * math.cos(angle), radius * math.sin(angle)), height, (k, radius))
        for x, y, z in stair.climb_points(self.stair):
            for side in range(16):
                over = self.top(self.corners, x + BODY * math.cos(side * math.pi / 8), z + BODY * math.sin(side * math.pi / 8), y + 2.0)
                self.assertLess(over, y + 0.3, (x, y, z))

    def test_stair_leaves_headroom_over_the_crossing(self):
        for name, row in self.spec["floor"].items():
            for x, z in spots_in(row["plan"]):
                if math.hypot(x, z) <= self.stair["radius"]["core"]:
                    continue
                over = np.concatenate((hits(self.treads, x, z), hits(self.corners, x, z)))
                over = over[over > 1.5]
                self.assertTrue(not len(over) or over.min() >= HEADROOM, (name, x, z))

    def rooted(self, k):
        solid = self.solids[k]
        points = np.concatenate((solid.low, solid.high))
        if solid.part not in ("stub", "ring"):
            return False
        in_wall = np.abs(points[:, 0]) >= self.spec["wall"] + 1.0
        in_core = (np.hypot(points[:, 0], points[:, 2]) <= 5.0) & (points[:, 1] >= self.stair["core"]["bottom"]) & (points[:, 1] <= self.stair["core"]["top"])
        return in_wall.sum() >= 4 or in_core.sum() >= 4

    def test_every_piece_has_a_load_path_into_stone(self):
        reached = {k for k in self.near if self.rooted(k)}
        edge = list(reached)
        while edge:
            fresh = self.near[edge.pop()] - reached
            reached |= fresh
            edge += fresh
        self.assertEqual([self.solids[k].part for k in self.near if k not in reached], [])

    def parts_by(self, k):
        return [self.solids[n].part for n in self.near[k]]

    def test_timber_bears_on_what_should_carry_it(self):
        stone = {"stub", "ring"}
        for k, solid in enumerate(self.solids):
            beside = self.parts_by(k)
            if solid.part == "plank":
                self.assertGreaterEqual(sum(part in stone or part == "bearer" for part in beside), 2, k)
            elif solid.part == "bearer":
                self.assertGreaterEqual(beside.count("beam"), 2, k)
            elif solid.part == "post":
                self.assertTrue({"beam", "iron"} <= set(beside), k)
            elif solid.part == "strut":
                self.assertTrue("beam" in beside and "stub" in beside, k)
        lines = {(way, side): [k for k, s in enumerate(self.solids) if s.part == "beam" and np.sign(s.low[0][2]) == way and np.sign(s.low[0][0]) == side]
                 for way in (-1, 1) for side in (-1, 1)}
        for line in lines.values():
            self.assertEqual({part for k in line for part in self.parts_by(k)} & stone, stone)
            self.assertEqual(sum("post" in self.parts_by(k) for k in line), 3)

    def test_plan_keeps_to_the_cells_it_may_stand_over(self):
        low, high = crossing.box_of(self.solids)
        self.assertGreaterEqual(low[2], -REACH)
        self.assertLessEqual(high[2], REACH)

    def test_authored_row_fits_its_rooms(self):
        if not self.gems:
            self.skipTest("no chimney crossing is authored")
        rooms = mapxml.read_map(ROOT / "data/map")
        for row in self.gems:
            self.assertEqual(hand_layers.gem_fault(row), "")
            self.assertEqual((row["turn"], row["scale"]), (0, 1.0))
        for placed in socket_bed.floor_rows(self.gems, keys.room_index(rooms), socket_bed.gem_pieces(), rooms):
            self.assertTrue(placed["drawn"] and placed["laid"], placed["reason"])


if __name__ == "__main__":
    unittest.main()
