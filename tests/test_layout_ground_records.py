"""The ground records over the live layout state (bake/layout_py/ground_records.py, ground_edges.py, land_read.py; FEAT.599 land 9f):
a record keeps GroundChoice.records' key order and drops what is absent; a room on land opens a side to the land where no room stands
beside it, a room beside it, a ledge's climb side or a raised floor closes it; a SHALLOW room's marsh is the land folder's story, the
unbaked marsh where there is none. Made-up rooms on a made-up land.

    python3 -m unittest tests.test_layout_ground_records
"""
import json
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.layout_py import ground_edges, ground_records, land_read, map_layout
from bake.layout_py.godot_values import GodotObject, Vector2, Vector3i
from bake.shared import godot_variant

OPEN_SIDE = [Vector2(-ground_edges.LAND_PAST, ground_edges.LAND_PAST)]


def laid(rooms):
    catalogue = GodotObject("MapCatalogue", {"rooms": {}, "cells": {}, "server_ids": {}})
    layout = map_layout.new(catalogue)
    for rid, (x, y, terrain) in rooms.items():
        layout.rooms[rid] = {"fields": {"terrain": [terrain]}, "map_position_enu": [x, y, 0], "exits": {}}
        layout.cells.setdefault(Vector3i(x, y, 0), []).append(rid)
    return layout


def world_of(layout):
    def field(rid, key, fallback=""):
        return str(layout.rooms[rid]["fields"].get(key, [fallback])[0])

    return SimpleNamespace(catalogue=SimpleNamespace(field=field))


class RecordOrder(unittest.TestCase):
    def test_a_record_keeps_the_godot_key_order_and_drops_what_is_absent(self):
        grounds = ground_records.Grounds(SimpleNamespace(catalogue=None), laid({}))
        said = {"cr": ["", "x"], "f": 1.5, "S": True, "gc": (0.0, 0.0, 0.0, 1.0), "rl": None, "e": None}
        grounds.asks = {key: (lambda rid, key=key: said.get(key)) for key in ground_records.ORDER}
        self.assertEqual(list(grounds.record("a")), ["f", "S", "gc", "cr"])


class LandSpans(unittest.TestCase):
    def spans(self, rooms, asked="a", land=lambda cell: True, raised=0.0):
        layout = laid(rooms)
        if raised:
            layout.land.elevation[asked] = raised
        with mock.patch.object(ground_edges.map_layout, "has_land", lambda layout: True), \
                mock.patch.object(ground_edges.land_read, "cell_land", lambda layout, cell: land(cell)):
            return ground_edges.land_spans(world_of(layout), layout, asked, 0, True)

    def test_a_room_alone_on_land_opens_every_side_whole(self):
        self.assertEqual(self.spans({"a": (0, 0, "FIELD")}), [OPEN_SIDE] * 4)

    def test_a_room_beside_closes_that_side(self):
        spans = self.spans({"a": (0, 0, "FIELD"), "b": (1, 0, "FIELD")})
        self.assertEqual(spans[2], [])
        self.assertEqual(spans[0], OPEN_SIDE)

    def test_no_land_beside_opens_nothing_there(self):
        spans = self.spans({"a": (0, 0, "FIELD")}, land=lambda cell: cell[0] != -1)
        self.assertEqual(spans[0], [])
        self.assertEqual(spans[1], OPEN_SIDE)

    def test_a_raised_floor_opens_no_side(self):
        self.assertEqual(self.spans({"a": (0, 0, "FIELD")}, raised=3.0), [[], [], [], []])

    def test_the_climb_side_of_a_ledge_stays_closed(self):
        layout = laid({"a": (0, 0, "FIELD")})
        layout.land.ledge_rooms["a"] = True
        layout.land.border_ways["a:up"] = {"ledge": True, "side": 1, "to": "b", "rise": 4.0}
        self.assertEqual(land_read.climb_side(layout, "a"), 1)
        with mock.patch.object(ground_edges.map_layout, "has_land", lambda layout: True), \
                mock.patch.object(ground_edges.land_read, "cell_land", lambda layout, cell: True):
            spans = ground_edges.land_spans(world_of(layout), layout, "a", 0, True)
        self.assertEqual(spans[1], [])
        self.assertEqual(spans[3], OPEN_SIDE)


class Marshiness(unittest.TestCase):
    def marsh(self, terrain, story):
        layout = laid({"a": (0, 0, terrain)})
        with tempfile.TemporaryDirectory() as folder:
            if story is not None:
                path = os.path.join(folder, "heights.json")
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump(story, handle)
                godot_variant.write_twin(path)
                layout.ground.land.props["surface"] = SimpleNamespace(heights_path=path)
            return ground_edges.marshiness(world_of(layout), layout, "a")

    def test_the_story_says_a_shallow_rooms_marsh(self):
        self.assertEqual(self.marsh("SHALLOW", {"marshiness": {"a": 0.75}}), 0.75)

    def test_a_shallow_room_the_story_does_not_name_is_unbaked(self):
        self.assertEqual(self.marsh("SHALLOW", {"marshiness": {"b": 0.75}}), ground_edges.MARSH_UNBAKED)

    def test_no_land_folder_is_unbaked(self):
        self.assertEqual(self.marsh("SHALLOW", None), ground_edges.MARSH_UNBAKED)

    def test_dry_ground_is_no_marsh(self):
        self.assertEqual(self.marsh("FIELD", {"marshiness": {"a": 0.75}}), 0.0)

    def test_a_store_surface_uses_its_loaded_heights_doc(self):
        layout = laid({"a": (0, 0, "SHALLOW")})
        layout.ground.land.props["surface"] = SimpleNamespace(
            heights_path="store:land_surface.land/heights.json",
            heights_doc={"marshiness": {"a": 0.65}},
        )
        self.assertEqual(ground_edges.marshiness(world_of(layout), layout, "a"), 0.65)


if __name__ == "__main__":
    unittest.main()
