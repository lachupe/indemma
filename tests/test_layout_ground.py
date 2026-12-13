import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import map_elevation, map_layout, space_elevation, terrain_facts
from bake.layout_py.godot_values import NULL_CALLABLE, GodotObject, Vector3i
from bake.shared import relief_height

FRAME = "space:t"


def room(rid, x, y, terrain, exits=None, storey=0):
    rows = {}
    for direction, target in (exits or {}).items():
        rows[direction] = {"outgoing": [target], "flags": ["EXIT"], "door_name": ""}
    return {"room_id": rid, "server_id": "", "name": "Room " + rid, "fields": {"terrain": [terrain], "description": ["A plain place."]},
            "exits": rows, "map_position_enu": [x, y, storey]}


def made(rooms, frame=FRAME, elevation=None, bake_folder=""):
    cells = {}
    for rid, entry in rooms.items():
        p = entry["map_position_enu"]
        cells.setdefault(Vector3i(p[0], p[1], p[2]), []).append(rid)
    obj = GodotObject
    layout = obj("MapLayout", {
        "rooms": rooms, "cells": cells, "_world_cells": {} if frame else cells, "paths_drawn": False,
        "frames": obj("LayoutFrames", {"spaces": {}, "frame_of": dict.fromkeys(rooms, frame) if frame else {},
                                       "cells": {frame: cells} if frame else {}, "chain": {}, "groups": {}, "group_of": {},
                                       "fronts_from": {}, "order": []}),
        "rects": obj("RoomRects", {"sizes": {}, "centres": {}, "scales": {}, "realised": {}, "authored": {}}),
        "places": obj("RoomPlaces", {"local": {}, "hand": {}}),
        "lifted": obj("RoomLifts", {"lifts": {}, "subs": {}}),
        "claimed": obj("SpaceClaims", {"cells": {}}),
        "doors": obj("SpaceDoors", {"front_ways": {}}),
        "land": obj("LandState", {"elevation": dict(elevation or {}), "elevation_records": {}, "border_ways": {}, "ledge_rooms": {},
                                  "under": {}, "under_paths": {}, "bridges": {}, "decks": {}, "sampler": NULL_CALLABLE}),
        "ground": obj("GroundChoice", {"land": obj("GroundLand", {"source": 0, "surface": None})}),
    })
    catalogue = obj("MapCatalogue", {"rooms": rooms, "cells": {}, "layout": layout, "bake_folder": bake_folder})
    overlay = obj("MapOverlay", {"data": {"rooms": {}, "areas": {}, "regions": {}, "terrain": {}}, "found": {}})
    return catalogue, overlay, layout


def square(centre, around, exits=None):
    rooms = {"c": room("c", 0, 0, centre, exits)}
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx or dy:
                rid = "n%d%d" % (dx + 1, dy + 1)
                rooms[rid] = room(rid, dx, dy, around)
    return rooms


def view_of(catalogue, overlay, layout):
    return space_elevation.Solver(catalogue, overlay, layout).reads.catalogue


class Relief(unittest.TestCase):
    def test_hills_all_round_rise_to_the_hill_height(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"))
        relief = terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(relief[2:11], [relief_height.r(3.4)] * 9)
        self.assertEqual(len(relief), 12)

    def test_a_way_up_beside_flattens_the_shared_rise(self):
        rooms = square("HILLS", "HILLS")
        rooms["n21"]["exits"]["up"] = {"outgoing": ["c"], "flags": ["EXIT"], "door_name": ""}
        catalogue, overlay, layout = made(rooms)
        relief = terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c")
        self.assertEqual(relief[2], relief_height.r(3.4))
        self.assertEqual(relief[6], relief_height.r(3.4))
        self.assertEqual(relief[9], 0.0)

    def test_no_hills_asked_no_relief(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"))
        self.assertEqual(terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c", False), [])

    def test_a_world_grid_floor_has_no_relief_row(self):
        catalogue, overlay, layout = made(square("HILLS", "HILLS"), frame="")
        self.assertTrue(terrain_facts.grid_floor(layout, "c"))
        self.assertEqual(terrain_facts.relief_of(view_of(catalogue, overlay, layout), layout, "c"), [])


class Controls(unittest.TestCase):
    def test_no_elevation_no_controls(self):
        catalogue, overlay, layout = made(square("FIELD", "FIELD"))
        self.assertEqual(map_elevation.controls(view_of(catalogue, overlay, layout), layout, "c"), [])

    def test_a_joined_neighbour_meets_halfway(self):
        rooms = {"a": room("a", 0, 0, "FIELD", {"east": "b"}), "b": room("b", 1, 0, "FIELD", {"west": "a"})}
        catalogue, overlay, layout = made(rooms, elevation={"a": 2.0})
        lift = map_elevation.controls(view_of(catalogue, overlay, layout), layout, "a")
        self.assertEqual(lift[3], -1.0)
        self.assertEqual(lift[1], 0.0)

    def test_an_unjoined_cliff_is_no_slope(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"a": 2.0})
        view = view_of(catalogue, overlay, layout)
        self.assertFalse(map_elevation.continuous(view, layout, "a", 2, "b"))
        self.assertEqual(map_elevation.controls(view, layout, "a")[3], 0.0)


class Across(unittest.TestCase):
    def test_a_raised_neighbour_shows_a_face(self):
        rooms = {"a": room("a", 0, 0, "FIELD"), "b": room("b", 1, 0, "FIELD")}
        catalogue, overlay, layout = made(rooms, elevation={"b": 3.0})
        step = map_elevation.across(view_of(catalogue, overlay, layout), layout, "a", 2)
        self.assertEqual((step["room"], step["rise"], step["joined"], step["face"]), ("b", 3.0, False, True))

    def test_nothing_beside_nothing_across(self):
        catalogue, overlay, layout = made({"a": room("a", 0, 0, "FIELD")})
        self.assertEqual(map_elevation.across(view_of(catalogue, overlay, layout), layout, "a", 0), {})


class GroundAt(unittest.TestCase):
    def test_the_ground_is_the_relief_height_at_the_point(self):
        catalogue, overlay, layout = made(square("MOUNTAINS", "HILLS"))
        solver = space_elevation.Solver(catalogue, overlay, layout)
        relief = terrain_facts.relief_of(solver.reads.catalogue, layout, "c")
        self.assertEqual(solver.ground_at("c", (6.0, 7.0)), relief_height.relief_height(relief, (6.0, -7.0)))
        self.assertEqual(solver.ground_at("nowhere", (6.0, 7.0)), 0.0)


class Shells(unittest.TestCase):
    def test_no_shell_file_owns_nothing(self):
        catalogue, overlay, layout = made({"a": room("a", 0, 0, "CAVERN")})
        self.assertFalse(map_elevation.shell_owns(view_of(catalogue, overlay, layout), "a"))
        self.assertEqual(catalogue.meta["cave_shells"].owned, {})

    def test_a_shell_file_is_not_read_here(self):
        with tempfile.TemporaryDirectory() as folder:
            open(os.path.join(folder, map_elevation.CAVE_SHELL), "wb").close()
            catalogue, overlay, layout = made({"a": room("a", 0, 0, "CAVERN")}, bake_folder=folder)
            with self.assertRaises(map_layout.Unported):
                map_elevation.shell_owns(view_of(catalogue, overlay, layout), "a")


if __name__ == "__main__":
    unittest.main()
