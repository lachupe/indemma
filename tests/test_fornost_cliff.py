from __future__ import annotations

import gzip
import json
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.inputs import ring_course  # noqa: E402
from bake.shared.grid import CITY_WALL_HEIGHT, LEVEL_HEIGHT  # noqa: E402
from bake.side_pieces import frame_land  # noqa: E402
from bake.side_pieces.shell_rock import DRAWN_REACH  # noqa: E402

TOWN = "space:fornost-erain"
EDGES = ROOT / "data/world/edges.json.gz"
POND, PARK, GARDEN = "3852", "3851", "119733"
MOUTH, TUNNEL, CAVERN = "4020", "4019", "4018"
SEWER = (MOUTH, TUNNEL, CAVERN)
KEYS = {MOUTH: "mume:10465586", TUNNEL: "mume:8088625", CAVERN: "mume:14142963", POND: "mume:640209"}
STEP = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}


def cell(row: list) -> tuple[float, float]:
    return row[0] + 0.5, row[1] + 0.5


@unittest.skipUnless(EDGES.exists(), "no baked edges here")
class FornostCliff(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with gzip.open(EDGES) as handle:
            table = json.load(handle)
        cls.hand = json.loads((ROOT / "data/overlays/layout_hand.json").read_text())["rooms"]
        cls.rows = {room: list(row) for room, row in table["frames"][TOWN]["rooms"].items()}
        for room in SEWER:
            at = cls.hand[KEYS[room]]["local"]["at"]
            cls.rows[room][0], cls.rows[room][1], cls.rows[room][4] = at[0] - 0.5, at[1] - 0.5, at[2]
        cls.doors = {}
        for edge in table["edges"]:
            for here, there, side in ((edge.get("a"), edge.get("b"), edge.get("dir_a")), (edge.get("b"), edge.get("a"), edge.get("dir_b"))):
                if here in cls.rows and here not in SEWER and there and there not in cls.rows and side in STEP:
                    east, north = cell(cls.rows[here])
                    cls.doors[there] = (east + STEP[side][0], north + STEP[side][1], cls.rows[here][4])
        courses = ring_course.read()[TOWN]
        cls.land = frame_land.make(cls.rows, shelled=set(SEWER), town_courses=courses)
        cls.shell = frame_land.shell_plane(cls.rows, set(SEWER), (), cls.land)

    def heights(self, row: list) -> np.ndarray:
        px, py = frame_land.point_axes(self.land.west, self.land.north, self.land.wide, self.land.deep)
        x0, y0, x1, y1 = frame_land.lattice_rect(row)
        return self.land.height[np.ix_((py > y0) & (py < y1), (px > x0) & (px < x1))]

    def test_the_tunnel_is_west_of_the_pond_and_a_storey_over_it(self):
        pond = self.rows[POND]
        for room in SEWER:
            self.assertLess(cell(self.rows[room])[0], cell(pond)[0], room)
            self.assertGreater(self.rows[room][4], pond[4], room)
        for here, there in ((POND, MOUTH), (MOUTH, TUNNEL), (TUNNEL, CAVERN)):
            a, b = cell(self.rows[here]), cell(self.rows[there])
            self.assertEqual(abs(a[0] - b[0]) + abs(a[1] - b[1]), 1.0, "%s and %s are not side by side" % (here, there))

    def test_the_sewer_lies_deep_in_the_rock(self):
        for room in (TUNNEL, CAVERN):
            self.assertGreater(self.heights(self.rows[room]).min(), 3 * LEVEL_HEIGHT, room)
        self.assertGreater(np.median(self.heights(self.rows[MOUTH])), 3 * LEVEL_HEIGHT)
        px, py = frame_land.point_axes(self.shell.west, self.shell.north, self.shell.wide, self.shell.deep)
        plane = self.shell.planes[1]
        hill = frame_land.on_lattice(self.land.hill, self.land, self.shell.west, self.shell.north, plane.shape)
        within = {cell(self.rows[room]) for room in SEWER}
        for room in SEWER:
            x0, y0, x1, y1 = frame_land.lattice_rect(self.rows[room])
            mid = (x0 + x1) / 2, (y0 + y1) / 2
            past = DRAWN_REACH / 2
            drawn = {"north": (mid[0], y1 + past), "east": (x1 + past, mid[1]), "south": (mid[0], y0 - past), "west": (x0 - past, mid[1])}
            for side, (east, north) in STEP.items():
                beside = (cell(self.rows[room])[0] + east, cell(self.rows[room])[1] + north)
                if beside in within or (room, side) == (MOUTH, "east"):
                    continue
                for x, y, cliff in ((*drawn[side], False), (x0 + 0.5 + east, y0 + 0.5 + north, True)):
                    at = int(np.argmin(abs(py - y))), int(np.argmin(abs(px - x)))
                    if not cliff or hill[at]:
                        self.assertTrue(plane[at], "%s has no rock to the %s" % (room, side))

    def test_the_cliff_stands_straight_over_the_pond_and_the_park(self):
        for room in (POND, PARK):
            self.assertLess(self.heights(self.rows[room]).max(), 0.5, room)
            beside = [self.rows[room][0] - 1, *self.rows[room][1:]]
            self.assertGreater(self.heights(beside).max(), 2 * CITY_WALL_HEIGHT, room)

    def test_the_cliff_keeps_to_the_size_of_the_town(self):
        self.assertLess(self.land.height.max(), 4 * CITY_WALL_HEIGHT)

    def test_no_room_or_home_of_the_town_is_under_the_sewer(self):
        over = {cell(self.rows[room]): room for room in SEWER}
        self.assertTrue(GARDEN in self.doors or GARDEN in self.rows)
        for room, row in self.rows.items():
            if room not in SEWER:
                for (east, north), sewer in over.items():
                    clear = abs(cell(row)[0] - east) >= (row[2] + 1) / 2 or abs(cell(row)[1] - north) >= (row[3] + 1) / 2
                    self.assertTrue(clear, "%s is over %s" % (sewer, room))
        for home, (east, north, _storey) in self.doors.items():
            self.assertNotIn((east, north), over, home)

    def test_the_stream_falls_out_of_the_sewers_end_into_the_pond(self):
        pond, mouth = self.rows[POND], self.rows[MOUTH]
        fall = self.hand[KEYS[POND]]["waterfall"]
        east, north = STEP[fall["side"]]
        across = (cell(mouth)[0] - cell(pond)[0], cell(mouth)[1] - cell(pond)[1])
        self.assertGreater(across[0] * east + across[1] * north, 0.0, "the fall is not on the side the sewer's end lies")
        floor = (mouth[4] - pond[4]) * LEVEL_HEIGHT
        self.assertGreater(fall["hole"], 0.0)
        self.assertLess(fall["hole"], floor + LEVEL_HEIGHT, "the hole is over the tunnel's ceiling")


if __name__ == "__main__":
    unittest.main()
