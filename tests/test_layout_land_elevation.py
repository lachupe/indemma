"""The elevation layers on land (FEAT.599 6w/8s, bake/layout_py terrain_facts, land_read, map_elevation): which open land cells a
world room sees round it, which climbs its border ways give, and the cave shells the land steps read, on made-up maps.

    python3 -m pytest -q tests/test_layout_land_elevation.py
"""
import os
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from bake.layout_py import terrain_facts, land_read, map_elevation  # noqa: E402
from bake.layout_py import world_surface as ws  # noqa: E402
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Opaque, Vector3i  # noqa: E402
from bake.tiles import pack  # noqa: E402
from test_layout_elevation import made, room  # noqa: E402

WEST, NORTH, WIDE, DEEP = -2, 2, 5, 5


def on_land(rooms, land_cells=(), claimed=()):
    catalogue, overlay, layout = made(rooms)
    bits = bytearray(WIDE * DEEP)
    for x, y in land_cells:
        bits[(NORTH - y) * WIDE + (x - WEST)] |= ws.LandCellFacts.LAND
    layout.land.props["sampler"] = Opaque("callable", "WorldSurface::height_at")
    layout.ground.land.props.update(source=2, land_cells=ws.LandCellFacts(WEST, NORTH, WIDE, DEEP, bytes(bits)), surface=None)
    layout.props["claimed"] = GodotObject("RoomClaims", {"cells": {"": {Vector3i(x, y, 0): "space:a" for x, y in claimed}}})
    return catalogue, overlay, layout


def bit(dx, dy):
    return 1 << ((dy + 1) * 3 + (dx + 1))


class LandRound(unittest.TestCase):
    def test_open_land_round_a_world_room_is_marked(self):
        rooms = {"1": room("1", 0, "FIELD", "A Field", {})}
        _, _, layout = on_land(rooms, land_cells=[(1, 0), (0, 1), (-1, -1)])
        self.assertEqual(terrain_facts.land_cells_round(layout, "1"), bit(1, 0) | bit(0, 1) | bit(-1, -1))

    def test_a_room_or_a_claimed_cell_is_not_open_land(self):
        rooms = {"1": room("1", 0, "FIELD", "A Field", {}), "2": room("2", 1, "FIELD", "A Meadow", {})}
        _, _, layout = on_land(rooms, land_cells=[(1, 0), (-1, 0), (0, 1)], claimed=[(0, 1)])
        self.assertEqual(terrain_facts.land_cells_round(layout, "1"), bit(-1, 0))

    def test_no_land_marks_nothing(self):
        rooms = {"1": room("1", 0, "FIELD", "A Field", {})}
        _, _, layout = made(rooms)
        layout.land.props["sampler"] = NULL_CALLABLE
        self.assertEqual(terrain_facts.land_cells_round(layout, "1"), 0)
        self.assertFalse(land_read.cell_land(layout, Vector3i(1, 0, 0)))


class Climbs(unittest.TestCase):
    def test_a_ledge_way_is_the_rooms_climb_and_a_ledge_between_its_cells(self):
        rooms = {"1": room("1", 0, "HILLS", "A Hillside", {"east": "2"}), "2": room("2", 1, "HILLS", "A Ridge", {"west": "1"})}
        _, _, layout = on_land(rooms)
        layout.land.ledge_rooms["1"] = True
        layout.land.border_ways["1:up"] = {"ledge": True, "side": 2, "to": "2", "rise": 3.0}
        self.assertEqual(land_read.climb_side(layout, "1"), 2)
        self.assertEqual(land_read.climbs_of(layout, "1")[0]["kind"], "path")
        self.assertTrue(terrain_facts.ledge_between(layout, Vector3i(0, 0, 0), Vector3i(1, 0, 0)))
        self.assertTrue(terrain_facts.ledge_between(layout, Vector3i(1, 0, 0), Vector3i(0, 0, 0)))
        self.assertFalse(terrain_facts.ledge_between(layout, Vector3i(0, 0, 0), Vector3i(0, 1, 0)))

    def test_an_eased_way_is_no_climb(self):
        rooms = {"1": room("1", 0, "HILLS", "A Hillside", {})}
        _, _, layout = on_land(rooms)
        layout.land.ledge_rooms["1"] = True
        layout.land.border_ways["1:up"] = {"eased": True, "side": 2, "to": "2", "rise": 1.0}
        self.assertEqual(land_read.climb_side(layout, "1"), -1)


class CaveShells(unittest.TestCase):
    def test_the_shell_owns_its_frames_rooms_and_the_first_door_holds(self):
        header = {"frames": {"space:a": {"rock": "aa", "rooms": ["5", "6"], "doors": {"5:north": {"leaf": "plug"}}},
                             "space:b": {"rooms": ["7"], "doors": {"5:north": {"leaf": "arch"}}}},
                  "tile": 128, "materials": ["cave|floor"], "formations": ["rubble"], "layers": ["", "ice"]}
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, map_elevation.CAVE_SHELL)
            pack.write_store(path, header, [])
            catalogue = GodotObject("MapCatalogue", {"bake_folder": folder}, {})
            store = map_elevation.shell_store(catalogue)
            self.assertIs(map_elevation.shell_store(catalogue), store)
        self.assertEqual(store.owned, {"5": True, "6": True, "7": True})
        self.assertEqual(store.frame_of["7"], "space:b")
        self.assertEqual(store.rock_of, {"5": "aa", "6": "aa", "7": ""})
        self.assertEqual(store.doors, {"5:north": {"leaf": "plug"}})
        self.assertIsInstance(store.tile, float)
        self.assertEqual(store.layers, ["", "ice"])

    def test_no_shell_file_owns_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            catalogue = GodotObject("MapCatalogue", {"bake_folder": folder}, {})
            self.assertEqual(map_elevation.shell_store(catalogue).owned, {})


if __name__ == "__main__":
    unittest.main()
