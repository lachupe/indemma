from __future__ import annotations

import unittest

import numpy as np

from bake.cave_shell import mesh, packing, rooms, secrets
from bake.cave_shell.field import StoreyField
from bake.ways import way_encode, way_records
from tests.test_cave_shell import heights_over


class GroundLanding(unittest.TestCase):
    def descent(self, hidden=False, reverse=False, outside=True, stairs=False):
        tunnel = rooms.Room("1", "Tunnel", "TUNNEL", 1.5, 1.5, 1.0, 1.0, 1, 0.25, "", "natural", False)
        land = rooms.Room("2", "Field", "FIELD", 2.5, 1.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        place = rooms.Place("test", {"1": tunnel, "2": land})
        if outside:
            place.open_land = frozenset({"2"})
        cx, cy = tunnel.centre
        x, y = cx + tunnel.half[0], cy + 2.0
        profile = [(x + 3, 0.0, -y), (x + 0.5, 0.0, -y), (x, 5.0, -y), (x - 3, 5.0, -y)]
        ground = {"profile": way_records.Packed(reversed(profile) if reverse else profile), "face": [] if stairs else [1, 2]}
        end = {"ground": True, "branch": "ground", "far": "2", "way": "stairs" if stairs else "ladder",
               "arrow": True, "at": [x - 3 - cx, y - cy, 0.0], "place": way_encode.gd_native({"ground_way": ground})}
        rooms.spot_ways(place, {"ends": {"1": {"down": end}}}, {("1", "down")} if hidden else set())
        return place, [tunnel.centre, (x - 3, y), (x, y)]

    def check_walk(self, floor, points, level):
        for start, finish in zip(points, points[1:]):
            for x, y in np.linspace(start, finish, 17):
                heights = heights_over(floor, x, y)
                self.assertTrue(heights, (x, y))
                self.assertAlmostEqual(max(heights), level + mesh.FLOOR_OVER, delta=0.05)

    def test_floor_reaches_the_arrow_and_upper_lip_for_either_profile_order(self):
        for reverse in (False, True):
            place, points = self.descent(reverse=reverse)
            self.assertFalse(secrets.wanted(place, 1))
            self.check_walk(mesh.build(StoreyField(place, 1))["floor"], points, place.rooms["1"].floor)

    def test_discovery_opens_only_the_patch(self):
        place, points = self.descent(hidden=True)
        main = StoreyField(place, 1)
        self.assertFalse(place.passages)
        [(key, row, raw)] = secrets.patches(place, 1, main=main)
        self.assertEqual((key, row["other"]), ("1:down", "2"))
        floor = packing.unpack_tile(raw)[packing.BATCHES["floor"]]
        self.check_walk(floor[:3], points, place.rooms["1"].floor)
        self.assertFalse(heights_over(mesh.build(main)["floor"], *points[-1]))

    def test_no_landing_for_a_ground_stair_or_another_cave(self):
        for place, _ in (self.descent(stairs=True), self.descent(outside=False)):
            self.assertFalse(place.passages)
            self.assertFalse(place.hidden_passages)
