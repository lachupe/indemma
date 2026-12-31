"""Tharbad's city wall, laid by the bake's own passes from the baked map and today's hand rows, stands closed behind the houses at 11499, 11523, 11527
and 11556.

    python3 -m unittest tests.test_tharbad_ring_baked
"""
# reads: world
import json
import unittest
from pathlib import Path
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.inputs.spaces import drawn_floors, off_land
from bake.land import landform_field, side_ground
from bake.shared import paths
from bake.side_pieces import city_fillers, side_compose, side_frames, side_kits, side_portals

WORLD = Path(paths.ROOT) / "data" / "world"
OVERLAYS = str(Path(paths.ROOT) / "data" / "overlays")
NEEDS = ("heights.json", "edges.json.gz", "manifest.json")
TOWN = "space:tharbad"
CITY_WALL = "house_parts/tharbad/city-wall"
CELL = 16.0
BEHIND_M = 2.2
SEAM_M = 0.05


def laid_town(world_dir):
    """(Tharbad's rooms by id, its laid storeys)."""
    heights = json.loads((world_dir / "heights.json").read_text(encoding="utf-8"))
    rooms = heights["rooms"]
    table = pw.read_edges(str(world_dir / "edges.json.gz"))
    side_kits.use(table)
    hill, dry = landform_field.hill_and_dry(str(world_dir))
    forms = {room: row["landform"] for room, row in rooms.items() if row.get("landform")}
    ground = side_ground.ground_of(drawn_floors(rooms, fixed=heights.get("fixed")), forms, hill, off_land(rooms), dry)
    land = side_compose.land_world(paths.map_path(), ground, OVERLAYS, table)
    edges = side_portals.split(land, table, off=side_compose.off_of(ground))
    side_frames.table_rooms(land, table, paths.map_path(), OVERLAYS)
    town = {**table, "frames": {TOWN: table["frames"][TOWN]}}
    anchors = city_fillers.load
    with mock.patch.object(city_fillers, "load", lambda path, _: anchors(path, table)):
        framed = side_frames.lay(paths.map_path(), town, OVERLAYS, str(world_dir), frozenset(), None, edges, None)
    return table["frames"][TOWN]["rooms"], framed


def gaps(spans, low, high):
    """The stretches of low..high that no span covers."""
    found, reached = [], low
    for start, end in sorted(spans):
        if start > reached + SEAM_M and start < high:
            found.append((round(reached, 2), round(start, 2)))
        reached = max(reached, end)
    return found + ([(round(reached, 2), high)] if reached < high - SEAM_M else [])


@unittest.skipUnless(all((WORLD / name).is_file() for name in NEEDS), "no baked world")
class TharbadRingBaked(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms, cls.framed = laid_town(WORLD)
        cls.wall = [p for f in cls.framed for ps in f["result"]["pieces"].values() for p in ps if CITY_WALL in str(p.mesh)]

    def cell(self, room):
        """(low x, low y, high x, high y) of a room in metres."""
        x, y, wide, deep = (float(value) * CELL for value in self.rooms[room][:4])
        return x, y, x + wide, y + deep

    def across(self, x):
        return [(p.y - p.wr, p.y + p.wr) for p in self.wall if abs(p.x - x) < SEAM_M]

    def along(self, y):
        return [(p.x - p.wr, p.x + p.wr) for p in self.wall if abs(p.y - y) < SEAM_M]

    def test_nothing_of_the_town_fails_to_lay(self):
        self.assertEqual(side_frames.failures(self.framed), [])

    def test_the_east_wall_runs_unbroken_behind_11499_and_11527(self):
        line = self.cell("11573")[2] + BEHIND_M
        low, high = self.cell("11499")[1], self.cell("11527")[3]
        self.assertGreater(high - low, 4 * CELL)
        self.assertEqual(gaps(self.across(line), low, high), [])

    def test_the_wall_north_of_11556_and_beside_11523_runs_unbroken_to_the_corner_at_11530(self):
        line = self.cell("11556")[3] + BEHIND_M
        low, corner = self.cell("11556")[0], self.cell("11530")[0] - BEHIND_M
        self.assertGreater(corner - low, CELL)
        self.assertEqual(gaps(self.along(line), low, corner), [])
        self.assertTrue([1 for start, end in self.across(corner) if start < line + CELL / 4 and end > line], "the corner stays open")

    def test_a_gap_is_seen(self):
        self.assertEqual(gaps([(0.0, 4.0), (8.0, 12.0)], 0.0, 16.0), [(4.0, 8.0), (12.0, 16.0)])


if __name__ == "__main__":
    unittest.main()
