"""The ground records over the live layout state (bake/layout_py/ground_records.py, ground_edges.py, land_read.py; FEAT.599 land 9f):
a record keeps GroundChoice.records' key order and drops what is absent; a room on land opens a side to the land where no room stands
beside it, a room beside it, a ledge's climb side or a raised floor closes it; a SHALLOW room's marsh is the land folder's story, the
unbaked marsh where there is none. Made-up rooms on a made-up land.

    python3 -m unittest tests.test_layout_ground_records
"""
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]

import test_layout_land_input as land_test  # noqa: E402
from bake.layout_py import ground_edges, ground_records, land_read, map_layout, world_surface as ws  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector2, Vector3i  # noqa: E402
from bake.shared import land_surface_pieces, store  # noqa: E402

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

    return SimpleNamespace(catalogue=SimpleNamespace(field=field), floors=SimpleNamespace(water_terrain=lambda rid: field(rid, "terrain")))


class RecordOrder(unittest.TestCase):
    def test_a_record_keeps_the_godot_key_order_and_drops_what_is_absent(self):
        grounds = ground_records.Grounds(SimpleNamespace(catalogue=None), laid({}))
        said = {"cr": ["", "x"], "f": 1.5, "S": True, "gc": (0.0, 0.0, 0.0, 1.0), "rl": None, "e": None}
        grounds.asks = {key: (lambda rid, key=key: said.get(key)) for key in ground_records.ORDER}
        self.assertEqual(list(grounds.record("a")), ["f", "S", "gc", "cr"])


class ModelFloors(unittest.TestCase):
    def grounds(self, *rows):
        surface = ws.WorldSurface.__new__(ws.WorldSurface)
        surface.read_sockets({"list": [], "floor": list(rows)})
        grounds = ground_records.Grounds(SimpleNamespace(catalogue=None), laid({"a": (0, 0, "FIELD"), "b": (1, 0, "FIELD")}))
        self.enterContext(mock.patch.object(ground_records.ground_choice, "land_of", return_value=SimpleNamespace(surface=surface)))
        return grounds

    def test_only_a_drawn_model_that_says_so_is_a_rooms_floor(self):
        row = {"id": "gem.stair", "drawn": True, "rooms": {"b": "on"}, "floor_of": ["a"]}
        for given, said in ((row, True), (dict(row, drawn=False), None), ({k: v for k, v in row.items() if k != "floor_of"}, None)):
            with self.subTest(given=given), mock.patch.object(ground_records.Grounds, "surfaced", return_value=None):
                grounds = self.grounds(given)
                self.assertEqual((grounds.model_floor("a"), grounds.model_floor("b")), (said, None))

    def test_a_room_whose_ground_the_land_draws_stops_the_bake(self):
        grounds = self.grounds({"id": "gem.stair", "drawn": True, "rooms": {"b": "on"}, "floor_of": ["a"]})
        with mock.patch.object(ground_records.Grounds, "surfaced", return_value=True):
            self.assertIsNone(grounds.model_floor("b"))
            with self.assertRaisesRegex(ValueError, "gem.stair: floor_of names a"):
                grounds.model_floor("a")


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
        if story is not None:
            layout.ground.land.props["surface"] = SimpleNamespace(heights_doc=story)
        return ground_edges.marshiness(world_of(layout), layout, "a")

    def test_the_story_says_a_shallow_rooms_marsh(self):
        self.assertEqual(self.marsh("SHALLOW", {"marshiness": {"a": 0.75}}), 0.75)

    def test_a_shallow_room_the_story_does_not_name_is_unbaked(self):
        self.assertEqual(self.marsh("SHALLOW", {"marshiness": {"b": 0.75}}), ground_edges.MARSH_UNBAKED)

    def test_no_land_folder_is_unbaked(self):
        self.assertEqual(self.marsh("SHALLOW", None), ground_edges.MARSH_UNBAKED)

    def test_dry_ground_is_no_marsh(self):
        self.assertEqual(self.marsh("FIELD", {"marshiness": {"a": 0.75}}), 0.0)

    def test_a_store_surface_reads_marshiness_from_heights_var(self):
        layout = laid({"a": (0, 0, "SHALLOW")})
        heights = {"rooms": {"a": {"floor": 3, "land": True}}, "fixed": {"a": {"floor": 3.0}},
                   "spaces": {}, "marshiness": {"a": 0.65}}
        water = ([{"id": 1, "level": 0.5}], [[0, 0, 1, 1]])
        with tempfile.TemporaryDirectory() as tmp:
            folder = land_test.made_land(os.path.join(tmp, "land"), owned=[(0, 0)], water=water, heights=heights)
            store_path = os.path.join(tmp, "pieces.sqlite")
            land_surface_pieces.put_folder(store_path, "land", folder)
            store_surf = land_surface_pieces.open_store("land", store_path)
            surface = ws.WorldSurface.of_store(store_surf, require_heights=True)
            layout.ground.land.props["surface"] = surface
            self.assertEqual(ground_edges.marshiness(world_of(layout), layout, "a"), 0.65)


class Workers(unittest.TestCase):
    def test_one_and_four_workers_produce_identical_ground_records(self):
        from bake.layout import baked_layout
        from bake.layout_rooms import solve
        from bake.ways import ground_asks
        from tests import test_layout_layers, test_layout_pieces
        with tempfile.TemporaryDirectory() as tmp:
            small = test_layout_layers.Small(os.path.join(tmp, "world"))
            many = test_layout_layers.rooms(True)
            for k in range(12):
                rid = 10 + k
                terrain = ("FIELD", "FOREST", "HILLS", "ROAD")[k % 4]
                many[rid] = [str(100 + rid), "Meadow %d" % k, "Bree", terrain, (10 + k, 0, 0), {}, {}, "Open grass."]
            test_layout_pieces.write_map(small.map, many)
            made = solve.lay_out(small.map, {}, {}, solve.PROPS_LAYER, small.project)
            made.readers.attach(made.world)
            asks = ground_asks.GroundAsks(solve.ways_laid(made))
            reads, _ = made.views()
            layout = made.state.layout
            with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "1"}):
                one = ground_records.records(reads, layout, made.world, asks)
            with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "4"}):
                four = ground_records.records(reads, layout, made.world, asks)
            self.assertEqual(list(one), list(four))
            enc_one = baked_layout.Encoder().value(one)
            enc_four = baked_layout.Encoder().value(four)
            self.assertEqual(store.canon(enc_one), store.canon(enc_four))
            self.assertGreaterEqual(len(one), 12)

    def test_one_and_four_workers_store_the_same_layout_for_the_ways_steps(self):
        from bake.layout_rooms import solve
        from bake.shared import piece_runner
        from bake.ways import land_ways
        from tests import test_layout_layers, test_layout_pieces
        with tempfile.TemporaryDirectory() as tmp:
            small = test_layout_layers.Small(os.path.join(tmp, "world"))
            many = test_layout_layers.rooms(True)
            many.update({10 + k: [str(110 + k), "Meadow %d" % k, "Bree", ("FIELD", "FOREST", "HILLS", "ROAD")[k % 4], (10 + k, 0, 0), {}, {},
                                  "Open grass."] for k in range(12)})
            test_layout_pieces.write_map(small.map, many)
            states = []
            for workers in (1, 4):
                made = solve.lay_out(small.map, {}, {}, solve.PROPS_LAYER, small.project)
                with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers)}):
                    states.append(store.canon(land_ways.baked_ways(made)))
                self.assertEqual(piece_runner.RUNS[-1][0::2][:2], ("layout_grounds", workers))
                self.assertEqual(made.state.layout.claimed.nested_version, made.state.layout.version)
            self.assertEqual(states[0], states[1])

    def test_records_match_unshared_grounds_on_hills_borders_and_two_digit_ids(self):
        from bake.layout import baked_layout
        from bake.layout_py import map_elevation, storey_rule
        from bake.layout_rooms import solve
        from bake.ways import ground_asks
        from tests import test_layout_layers, test_layout_pieces
        self.assertEqual(storey_rule._sorted(["10", "2", "1", "20", "3"]), ["1", "2", "3", "10", "20"])
        with tempfile.TemporaryDirectory() as tmp:
            small = test_layout_layers.Small(os.path.join(tmp, "world"))
            many = test_layout_layers.rooms(True)
            many.update({
                20: ["120", "Meadow", "Bree", "FIELD", (10, 0, 0), {"east": [21], "up": [24]}, {}, "Open grass."],
                21: ["121", "Hilltop", "Bree", "ROAD", (11, 0, 0), {"west": [20], "east": [22]}, {}, "A rocky hill road."],
                22: ["122", "Woods", "Bree", "FOREST", (12, 0, 0), {"west": [21], "north": [23]}, {}, "Dense trees."],
                23: ["123", "Crag", "Bree", "MOUNTAINS", (12, 1, 0), {"south": [22]}, {}, "Steep mountain rock."],
                24: ["124", "High Path", "Bree", "HILLS", (10, 0, 1), {"down": [20], "east": [25]}, {}, "A ridge path."],
                25: ["125", "High Road", "Bree", "ROAD", (11, 0, 1), {"west": [24], "east": [26]}, {}, "A steep mountain road."],
                26: ["126", "High Woods", "Bree", "FOREST", (12, 0, 1), {"west": [25]}, {}, "High pines."],
            })
            test_layout_pieces.write_map(small.map, many)
            made = solve.lay_out(small.map, {}, {}, solve.PROPS_LAYER, small.project)
            made.readers.attach(made.world)
            layout = made.state.layout
            layout.land.elevation.update({"24": 0.0, "25": 3.0, "26": 1.0})
            asks = ground_asks.GroundAsks(solve.ways_laid(made))
            reads, _ = made.views()
            got = ground_records.records(reads, layout, made.world, asks)
            direct = {}
            for rid in layout.rooms:
                fresh = ground_records.Grounds(reads, layout, made.world, asks)
                direct[str(rid)] = fresh.record(str(rid))
            self.assertTrue(any("rf" in rec for rec in got.values()))
            self.assertTrue(any("cg" in rec for rec in got.values()))
            self.assertTrue(any("ct" in rec for rec in got.values()))
            self.assertEqual(got["20"]["cg"][5], ground_edges.ground_cell(ground_edges.blend_ground(made.world, layout, "21")))
            self.assertNotEqual(got["20"]["cg"][5], got["20"]["cg"][4])
            for rid in ("24", "25", "26"):
                self.assertEqual(list(got[rid]["ct"]), list(map_elevation.controls(reads.catalogue, layout, rid)))
            self.assertNotEqual(list(got["24"]["ct"]), list(got["25"]["ct"]))
            self.assertEqual(
                store.canon(baked_layout.Encoder().value(got)),
                store.canon(baked_layout.Encoder().value(direct)),
            )


if __name__ == "__main__":
    unittest.main()
