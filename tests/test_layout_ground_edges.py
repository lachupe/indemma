"""GroundEdges.cell_grounds over the live layout state (bake/layout_py/ground_edges.py, FEAT.599): a room's nine ground cells are kept
only when a blending neighbour's ground differs from its own; water beside a dry room, a street side a wall closes and a room that blends
with nothing keep none; a world room's empty neighbour takes the ground of a space's foot there that meets it. Made-up rooms in a
made-up frame.

    python3 -m unittest tests.test_layout_ground_edges
"""
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import ground_edges, map_layout
from bake.layout_py.godot_values import GodotObject, Vector3i

FRAME = "inn"
GREEN, BROWN = "6a7357", "7d705b"


def laid(rooms, frame=FRAME):
    catalogue = GodotObject("MapCatalogue", {"rooms": {}, "cells": {}, "server_ids": {}})
    layout = map_layout.new(catalogue)
    for rid, (x, y, terrain) in rooms.items():
        cell = Vector3i(x, y, 0)
        layout.rooms[rid] = {"fields": {"terrain": [terrain]}, "map_position_enu": [x, y, 0], "exits": {}}
        if frame == map_layout.WORLD:
            layout.cells.setdefault(cell, []).append(rid)
            continue
        layout.frames.frame_of[rid] = frame
        layout.frames.cells.setdefault(frame, {}).setdefault(cell, []).append(rid)
        layout.places.local[rid] = cell
    return layout


def world_of(layout, colours):
    def field(rid, key, fallback=""):
        return str(layout.rooms[rid]["fields"].get(key, [fallback])[0])

    return SimpleNamespace(catalogue=SimpleNamespace(field=field),
                           floors=SimpleNamespace(terrain_of=lambda rid: field(rid, "terrain"), water_terrain=lambda rid, fallback="": field(rid, "terrain", fallback)),
                           resolve=lambda rid: {"ground_color": colours[rid]} if rid in colours else {},
                           overlay=SimpleNamespace(data={"terrain": {}}),
                           layout=SimpleNamespace(under_bridge=lambda rid: ""))


class CellGrounds(unittest.TestCase):
    def grounds(self, rooms, colours, kinds, closed=(), frame=FRAME, asked="a"):
        layout = laid(rooms, frame)
        with mock.patch.object(ground_edges.water, "blend_kind", lambda w, rid: kinds.get(rid, -1)), \
                mock.patch.object(ground_edges.map_presentation, "boundary_closed", lambda w, rid, side: (rid, side) in closed):
            return ground_edges.cell_grounds(world_of(layout, colours), layout, asked)

    def test_one_ground_all_round_keeps_no_cells(self):
        rooms = {"a": (0, 0, "FIELD"), "b": (1, 0, "FIELD")}
        self.assertEqual(self.grounds(rooms, {}, {"a": 0, "b": 0}), [])

    def test_a_neighbour_of_another_colour_keeps_the_nine_cells(self):
        rooms = {"a": (0, 0, "FIELD"), "b": (1, 0, "FIELD")}
        cells = self.grounds(rooms, {"b": BROWN}, {"a": 0, "b": 0})
        self.assertEqual(len(cells), 9)
        self.assertEqual(cells[3], ground_edges.NO_GROUND)
        self.assertEqual(cells[4][:3], ground_edges.colour_of(GREEN)[:3])
        self.assertEqual(cells[5][:3], ground_edges.colour_of(BROWN)[:3])
        self.assertEqual(cells[5][3], 1.0)

    def test_a_neighbour_of_another_kind_differs(self):
        rooms = {"a": (0, 0, "FIELD"), "b": (0, 1, "FOREST")}
        self.assertTrue(self.grounds(rooms, {"b": GREEN}, {"a": 0, "b": 1}))

    def test_water_beside_a_dry_room_does_not_count(self):
        rooms = {"a": (0, 0, "FIELD"), "b": (1, 0, "WATER")}
        self.assertEqual(self.grounds(rooms, {}, {"a": 0, "b": 4}), [])

    def test_water_beside_a_wet_room_counts(self):
        rooms = {"a": (0, 0, "SHALLOW"), "b": (1, 0, "WATER")}
        self.assertTrue(self.grounds(rooms, {}, {"a": 5, "b": 4}))

    def test_a_marsh_differs_from_shallows_of_no_marsh(self):
        rooms = {"a": (0, 0, "SHALLOW"), "b": (1, 0, "FIELD")}
        cells = self.grounds(rooms, {"b": "556361"}, {"a": 5, "b": 5})
        self.assertTrue(cells)
        self.assertAlmostEqual(cells[4][3], 6.0 + ground_edges.MARSH_UNBAKED * 0.4, places=6)

    def test_a_street_side_a_wall_closes_does_not_blend(self):
        rooms = {"a": (0, 0, "CITY"), "b": (1, 0, "CITY")}
        kinds = {"a": 3, "b": 8}
        self.assertTrue(self.grounds(rooms, {"b": BROWN}, kinds))
        self.assertEqual(self.grounds(rooms, {"b": BROWN}, kinds, closed={("a", 2)}), [])
        self.assertEqual(self.grounds(rooms, {"b": BROWN}, kinds, closed={("b", 0)}), [])

    def test_a_room_that_blends_with_nothing_keeps_none(self):
        rooms = {"a": (0, 0, "INDOORS"), "b": (1, 0, "FIELD")}
        self.assertEqual(self.grounds(rooms, {"b": BROWN}, {"b": 0}), [])

    def test_a_bridge_lays_no_street_into_the_ground_beside_it(self):
        layout = laid({"a": (0, 0, "FIELD"), "b": (1, 0, "CITY")})
        w = world_of(layout, {})
        w.catalogue.undrawn = lambda rid: False
        w.sky = SimpleNamespace(indoor=lambda rid: False, look_sky=lambda rid: "open")
        w.overlay.rooms, w.overlay.data["areas"] = dict, {}
        w.people = SimpleNamespace(read_culture=lambda rid: "")
        for props, kind in (([], 3), (["lamp"], 3), (["bridge:marble@east"], -1)):
            w.room_props = lambda rid, props=props: props if rid == "b" else []
            with self.subTest(props=props), mock.patch.object(ground_edges.map_presentation, "boundary_closed", return_value=False):
                self.assertEqual(ground_edges.water.blend_kind(w, "b"), kind)
                self.assertEqual(bool(ground_edges.cell_grounds(w, layout, "a")), kind == 3)

    def test_a_world_room_beside_no_room_and_no_foot_keeps_none(self):
        rooms = {"a": (0, 0, "FIELD")}
        self.assertEqual(self.grounds(rooms, {}, {"a": 0}, frame=map_layout.WORLD), [])


if __name__ == "__main__":
    unittest.main()
