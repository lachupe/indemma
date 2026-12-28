"""Step 8 (bake/layout/transform_layout.py produce) and what it writes for the game beside the layout: the found layer's text
(bake/layout_py/layout_found.py) and the game's overlay file (overlay_bake.py), on made-up values.

    python3 -m pytest -q tests/test_layout_found_land.py
"""
import os
import struct
import sys
import tempfile
import unittest
import zlib
from types import SimpleNamespace
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]

from bake.layout import transform_layout  # noqa: E402
from bake.layout_py import land_input, layout_found, overlay_bake  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector3i  # noqa: E402
from bake.layout_rooms import solve  # noqa: E402
from bake.shared import game_file, godot_bytes  # noqa: E402
from bake.side_pieces import side_pieces_file  # noqa: E402
from bake.ways import way_records  # noqa: E402


def room(rid, x, y, z=0, server=""):
    return {"room_id": rid, "server_id": server, "map_position_enu": [x, y, z]}


def catalogue(*rooms):
    held = {r["room_id"]: r for r in rooms}
    cells = {Vector3i(*r["map_position_enu"]): [r["room_id"]] for r in rooms}
    return GodotObject("MapCatalogue", {"rooms": held, "cells": cells, "server_ids": {}})


class GodotJsonText(unittest.TestCase):
    def test_whole_floats_keep_a_point_ints_do_not_keys_sorted(self):
        self.assertEqual(gv.stringify({"b": 1.0, "a": [0.0, 0.25, 3, -2.5], "c": "x\"\n\t"}),
                         '{"a":[0.0,0.25,3,-2.5],"b":1.0,"c":"x\\"\\n\\t"}')

    def test_fourteen_significant_digits_and_the_indent(self):
        self.assertEqual(gv.stringify(1.0 / 3.0), "0.333333333333333")
        self.assertEqual(gv.stringify(123.456789012345678), "123.456789012346")
        self.assertEqual(gv.stringify({"a": [], "b": {}, "c": [1]}, " "), '{\n "a": [],\n "b": {},\n "c": [\n  1\n ]\n}')

    def test_whole_numbers_makes_exactly_whole_floats_ints(self):
        self.assertEqual(gv.whole_numbers({"a": [2.0, 2.5, -0.0]}), {"a": [2, 2.5, 0]})
        self.assertIsInstance(gv.whole_numbers(3.0), int)


class TheFoundText(unittest.TestCase):
    def test_the_found_layer_text_spreads_its_sections_and_inlines_the_rest(self):
        written = {"world": "mume", "schema": 4.0, "found": {"format": 1.0}, "spaces": {"b": {"z": [1.0, 2.5], "a": True}}, "facts": {"sky": {"1": "open"}}}
        self.assertEqual(layout_found.layout_text(written), '{\n\t"facts": {\n\t\t"sky": {\n\t\t\t"1": "open"\n\t\t}\n\t},\n'
                         '\t"found": {"format": 1},\n\t"schema": 4,\n\t"spaces": {\n\t\t"b": {"a": true, "z": [1, 2.5]}\n\t},\n\t"world": "mume"\n}\n')


class TheStep(unittest.TestCase):
    def test_the_map_is_laid_out_once_and_its_own_layers_are_the_games(self):
        made = SimpleNamespace(state=SimpleNamespace(overlay="the layers", catalogue="the map", layout=SimpleNamespace(props={})))
        land = SimpleNamespace(people={})
        done = []

        def step(name, result):
            return lambda *given, **_named: done.append((name, given)) or result
        with mock.patch.object(way_records, "game_ends", return_value={}), mock.patch.object(land_input, "of_step", return_value=land), \
                mock.patch.object(solve, "lay_out", side_effect=step("laid out", made)), \
                mock.patch.object(side_pieces_file, "read_header", return_value={"wall_cover": {"1:west": [460, 2]}}), \
                mock.patch.object(transform_layout, "baked", side_effect=step("records", "the state")), \
                mock.patch.object(overlay_bake, "write", side_effect=step("overlay", None)):
            state = transform_layout.produce("map", "in", "out", {}, {}, {}, (), "project", framed={"1": 4})
        self.assertEqual(state, "the state")
        self.assertEqual(made.state.layout.props, {"framed_sides": {"1": 4}, "wall_cover": {"1:west": [460, 2]}})
        self.assertEqual(done, [("laid out", ("map", {}, {}, solve.PROPS_LAYER, "project", land)), ("records", (made,)),
                                ("overlay", ("the layers", "the map", "out", solve.PROPS_LAYER))])

    def test_step_8_refuses_side_pieces_without_the_wall_table(self):
        with mock.patch.object(way_records, "game_ends", return_value={}), \
                mock.patch.object(side_pieces_file, "read_header", return_value={"schema": 4}), \
                self.assertRaisesRegex(transform_layout.NoLandHere, "wall_cover.*rebake"):
            transform_layout.produce("unused.mm2", "in", "out", {}, {}, {}, (), framed={})

    def test_step_8_refuses_missing_way_records(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(transform_layout.NoLandHere):
                transform_layout.produce("unused.mm2", folder, os.path.join(folder, "out"), {}, {}, {}, (), framed={})


class TheGameOverlay(unittest.TestCase):
    def test_overlay_var_is_godots_file_typed_room_ids_four_kib_blocks_and_the_magic_at_the_end(self):
        overlay = GodotObject("MapOverlay", {"data": {"rooms": {}}, "sources": ["/x/layer.json", "res://a.json"], "found": {},
                                             "unplaced": {}, "warnings": [],
                                             "provenance_index": {"rooms": {"1": gv.PackedInt32Array([0, 2])}}, "provenance_paths": ["", "/x/layer.json"]})
        data = overlay_bake.file_bytes(overlay, catalogue(room("2", 0, 0), room("10", 1, 0)), "/x/layer.json")
        self.assertEqual(data[:4], b"GCPF")
        self.assertEqual(data[-4:], b"GCPF")
        self.assertEqual(struct.unpack_from("<II", data, 4), (1, godot_bytes.GODOT_BLOCK))
        payload = game_file.payload_of(data)
        state = game_file.decode(payload[4:4 + struct.unpack_from("<I", payload)[0]])
        self.assertIsInstance(state["room_ids"], game_file.Typed)
        self.assertEqual((list(state["room_ids"]), state["room_ids"].kind), (["10", "2"], godot_bytes.STRING))
        self.assertEqual(state["sources"][0], overlay_bake.PROPS_PATH)
        self.assertEqual(list(state["provenance_index"]["rooms"]["1"]), [0, 2])
        self.assertEqual(state["version"], overlay_bake.VERSION)

    def test_a_typed_dictionary_is_written_and_read_with_its_kinds(self):
        value = game_file.TypedDict({"a": {}}, key=godot_bytes.STRING, value=godot_bytes.DICTIONARY)
        made = game_file.decode(game_file.encode(value, native=True))
        self.assertEqual((made, made.key, made.value), ({"a": {}}, godot_bytes.STRING, godot_bytes.DICTIONARY))

    def test_a_godot_file_is_cut_in_four_kib_blocks_each_its_own_zlib_stream(self):
        data = godot_bytes.godot_stored(b"x" * 5000)
        count = (5000 + 4) // godot_bytes.GODOT_BLOCK + 1
        sizes = struct.unpack_from("<%dI" % count, data, 16)
        first = data[16 + 4 * count:16 + 4 * count + sizes[0]]
        self.assertEqual(len(zlib.decompress(first)), godot_bytes.GODOT_BLOCK)
        self.assertEqual(game_file.payload_of(data[:-4])[4:], b"x" * 5000)


if __name__ == "__main__":
    unittest.main()
