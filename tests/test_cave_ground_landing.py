from __future__ import annotations

import itertools
import struct
import unittest

import numpy as np

from bake.cave_shell import mesh, packing, rooms, secrets
from bake.cave_shell.field import StoreyField
from bake.ways import way_encode, way_records
from tests.test_cave_shell import heights_over


def sampled_floor(field, room):
    raw = packing.pack_fields([(room.id, *mesh.room_field(field, room))])
    columns, rows, west, north = struct.unpack_from("<HHff", raw, 8)
    heights = np.frombuffer(raw, "<i2", count=columns * rows, offset=20 + columns * rows).reshape(rows, columns)
    cx, cy = room.centre

    def floor(x, y):
        u, v = x - cx - west, cy - y - north
        i, j = int(u), int(v)
        a, b = heights[j:j + 2, i:i + 2] @ np.array([1 - (u - i), u - i])
        return room.floor + (a + (b - a) * (v - j)) / packing.FLOOR_STEPS

    return floor


class GroundLanding(unittest.TestCase):
    def descent(self, hidden=False, reverse=False, outside=True, stairs=False):
        tunnel = rooms.Room("1", "Tunnel", "TUNNEL", 1.5, 1.5, 1.0, 1.0, 1, 0.25, "", "natural", False)
        land = rooms.Room("2", "Field", "FIELD", 2.5, 1.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        place = rooms.Place("test", {"1": tunnel, "2": land})
        if outside:
            place.open_land = frozenset({"2"})
        cx, cy = tunnel.centre
        x, y = cx + tunnel.half[0], cy + 2.375
        profile = [(x + 3, 0.0, -y), (x + 0.5, 0.0, -y), (x, 5.0, -y), (x - 3, 5.0, -y)]
        ground = {"profile": way_records.Packed(reversed(profile) if reverse else profile), "face": [] if stairs else [1, 2]}
        end = {"ground": True, "branch": "ground", "far": "2", "way": "stairs" if stairs else "ladder",
               "arrow": True, "at": [x - 3 - cx, y - cy, 0.0], "place": way_encode.gd_native({"ground_way": ground})}
        rooms.spot_ways(place, {"ends": {"1": {"down": end}}}, {("1", "down")} if hidden else set())
        return place, [tunnel.centre, (x - 3, y), (x, y)]

    def check_walk(self, floor, points, field):
        room = field.place.rooms["1"]
        sample = sampled_floor(field, room)
        for start, finish in itertools.pairwise(points):
            for x, y in np.linspace(start, finish, 17):
                heights = heights_over(floor, x, y)
                self.assertTrue(heights, (x, y))
                self.assertAlmostEqual(max(heights), room.floor + mesh.FLOOR_OVER, delta=0.05)
                self.assertAlmostEqual(sample(x, y), max(heights), delta=0.05)

    def test_floor_reaches_the_arrow_and_upper_lip_for_either_profile_order(self):
        for reverse in (False, True):
            place, points = self.descent(reverse=reverse)
            self.assertFalse(secrets.wanted(place, 1))
            field = StoreyField(place, 1)
            self.check_walk(mesh.build(field)["floor"], points, field)

    def test_discovery_opens_only_the_patch(self):
        place, points = self.descent(hidden=True)
        main = StoreyField(place, 1)
        self.assertFalse(place.passages)
        closed, _ = self.descent(outside=False)
        sealed = StoreyField(closed, 1)
        np.testing.assert_array_equal(mesh.room_field(main, place.rooms["1"])[2], mesh.room_field(sealed, closed.rooms["1"])[2])
        [(key, row, raw)] = secrets.patches(place, 1, main=main)
        self.assertEqual((key, row["other"]), ("1:down", "2"))
        floor = packing.unpack_tile(raw)[packing.BATCHES["floor"]]
        self.check_walk(floor[:3], points, main)
        self.assertFalse(heights_over(mesh.build(main)["floor"], *points[-1]))

    def test_other_hidden_passages_keep_their_ordinary_floor(self):
        place, _ = self.descent(hidden=True)
        place.hidden_landings.clear()
        self.assertTrue(place.hidden_passages)
        self.assertFalse(list(mesh.floor_passages(StoreyField(place, 1))))

    def test_no_landing_for_a_ground_stair_or_another_cave(self):
        for place, _ in (self.descent(stairs=True), self.descent(outside=False)):
            self.assertFalse(place.passages)
            self.assertFalse(place.hidden_passages)
