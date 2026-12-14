"""Step 8's found land in Python (bake/layout_py/found_tool.py, found_match.py, layout_found.py, overlay_bake.py): the rules of the
placement answers, their file, the read-back check and the game's overlay file, on made-up layouts and files.

    python3 -m pytest -q tests/test_layout_found_land.py
"""
import os
import struct
import sys
import tempfile
import unittest
import zlib

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]

from bake.layout_py import found_tool  # noqa: E402
from bake.layout_py import map_layout as ml  # noqa: E402
from bake.layout_py import found_match, layout_found, layout_placement, overlay_bake, overlay_load  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector3i  # noqa: E402
from bake.shared import game_file, godot_bytes  # noqa: E402


def room(rid, x, y, z=0, server=""):
    return {"room_id": rid, "server_id": server, "map_position_enu": [x, y, z]}


def catalogue(*rooms):
    held = {r["room_id"]: r for r in rooms}
    cells = {Vector3i(*r["map_position_enu"]): [r["room_id"]] for r in rooms}
    return GodotObject("MapCatalogue", {"rooms": held, "cells": cells, "server_ids": {}})


def space(sid, front, direction, members, low=(0, 0, 0), high=(0, 0, 0)):
    return {"id": sid, "front": {"room": front, "dir": direction}, "members": list(members),
            "box": {"low": Vector3i(*low), "high": Vector3i(*high)}}


def layout_with(records, answers):
    layout = ml.new(catalogue(room("1", 4, 5), room("2", 6, 5), room("3", 9, 9, 1)))
    for record in records:
        layout.frames.props["spaces"][record["id"]] = record
    layout.props["fit_answers"].update(answers)
    return layout


class Keys:
    def __init__(self, rooms):
        self.rooms = rooms

    def room_of_key(self, key):
        return key[len("mm:"):] if key.startswith("mm:") and key[len("mm:"):] in self.rooms else ""

    def stable_key(self, rid):
        return "mm:" + rid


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


class Placements(unittest.TestCase):
    def test_an_answer_keeps_the_fit_the_scale_to_a_thousandth_and_where_it_was_searched(self):
        records = [space("house:2", "2", "east", ["2", "3"], (8, 8, 0), (9, 9, 1)), space("cave:1", "1", "up", ["1"])]
        layout = layout_with(records, {"house:2": {"fit": [0, 1, 2, 3], "scale": 1.0 / 3.0}, "cave:1": {"fit": [], "scale": 0.0}})
        answers = found_match.placements(layout, lambda sid: sid.replace(":", ":mm:"))
        self.assertEqual(answers["house:mm:2"], {"by": "fit", "fit": [0, 1, 2, 3], "scale": 0.333,
                                                 "was": {"front": [6, 5, 0], "rooms": 2, "box": [[8, 8, 0], [9, 9, 1]], "side": 2}})
        self.assertEqual(answers["cave:mm:1"], {"by": "fit", "fit": [], "was": {"front": [4, 5, 0], "rooms": 1, "box": [[0, 0, 0], [0, 0, 0]],
                                                                                   "way": "up"}})

    def test_a_stored_answer_holds_while_the_space_stands_where_it_was_searched(self):
        record = space("house:2", "2", "east", ["2", "3"], (8, 8, 0), (9, 9, 1))
        layout = layout_with([record], {})
        read_back = gv.parse_json(gv.stringify({"was": found_match.placed_was(layout, record)}))
        self.assertTrue(found_match.placed_holds(layout, record, read_back))
        layout.places.props["local"]["2"] = Vector3i(7, 5, 0)
        self.assertFalse(found_match.placed_holds(layout, record, read_back))

    def test_a_stored_fit_is_used_only_where_it_holds_and_fits_the_reach(self):
        record = space("house:2", "2", "east", ["2", "3"], (8, 8, 0), (9, 9, 1))
        layout = layout_with([record], {})
        was = found_match.placed_was(layout, record)
        fits = layout.props["found_placed"]
        fits["fits"] = {"house:2": {"by": "fit", "fit": [1.0, 2.0, 2.0, 3.0], "was": was}}
        self.assertEqual(layout_placement.stored_fit(layout, record, 1, 2, 3), [1, 2, 2, 3])
        self.assertEqual(layout_placement.stored_fit(layout, record, 0, 2, 3), [])
        self.assertEqual(layout_placement.stored_fit(layout, record, 1, 1, 3), [])
        self.assertEqual(layout_placement.stored_fit(layout, record, 1, 2, 2), [])
        fits["fits"]["house:2"]["fit"] = []
        self.assertEqual(layout_placement.stored_fit(layout, record, 0, 2, 3), [0])
        self.assertEqual(layout_placement.stored_fit(layout, record, 1, 2, 3), [])
        fits["fits"]["house:2"]["was"] = dict(was, rooms=5)
        self.assertEqual(layout_placement.stored_fit(layout, record, 0, 2, 3), [])

    def test_only_the_spaces_found_json_holds_are_kept_under_their_portable_ids(self):
        records = [space("house:2", "2", "east", ["2"]), space("house:1", "1", "east", ["1"])]
        layout = layout_with(records, {"house:2": {"fit": [], "scale": 0.0}, "house:1": {"fit": [], "scale": 0.0}})
        answers = found_tool.land_answers(layout, {"spaces": {"house:mm:2": {}}}, Keys(layout.rooms))
        self.assertEqual(list(answers), ["house:mm:2"])


class TheFile(unittest.TestCase):
    def test_found_land_is_sorted_one_space_of_indent_whole_numbers_as_ints(self):
        file = layout_found.land_file({"s:b": {"by": "fit", "fit": [0, 1, 2, 3], "scale": 1.0}, "s:a": {"by": "fit", "fit": []}}, "f0", "2f")
        self.assertEqual(layout_found.land_text(file), '{\n "format": 1,\n "land": "2f",\n "placements": "f0",\n "spaces": {\n  "s:a": {\n'
                         '   "by": "fit",\n   "fit": []\n  },\n  "s:b": {\n   "by": "fit",\n   "fit": [\n    0,\n    1,\n    2,\n    3\n   ],\n'
                         '   "scale": 1\n  }\n }\n}\n')

    def test_the_land_stamp_is_the_land_files_md5s_and_none_without_them(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(layout_found.land_stamp(folder), "none")
            with open(os.path.join(folder, "notes.txt"), "w") as handle:
                handle.write("x")
            self.assertEqual(layout_found.land_stamp(folder), "none")
            with open(os.path.join(folder, "height.bin"), "wb") as handle:
                handle.write(b"\x01")
            first = layout_found.land_stamp(folder)
            with open(os.path.join(folder, "height.bin"), "wb") as handle:
                handle.write(b"\x02")
            self.assertNotEqual(layout_found.land_stamp(folder), first)
            self.assertEqual(len(first), 12)

    def test_a_written_file_is_read_back_bound_and_one_of_another_format_is_none(self):
        keys = Keys({"7": {}})
        with tempfile.TemporaryDirectory() as folder:
            layout_found.write_land(folder, layout_found.land_file({"house:mm:7": {"by": "fit", "fit": []}}, "a", "b"))
            read = layout_found.read_found_land(keys, folder)
            self.assertEqual(list(read["spaces"]), ["house:7"])
            self.assertEqual(read["format"], 1.0)
            layout_found.write_land(folder, dict(layout_found.land_file({}, "a", "b"), format=2))
            self.assertEqual(layout_found.read_found_land(keys, folder), {})

    def test_the_found_layer_text_spreads_its_sections_and_inlines_the_rest(self):
        written = {"world": "mume", "schema": 4.0, "found": {"format": 1.0}, "spaces": {"b": {"z": [1.0, 2.5], "a": True}}, "facts": {"sky": {"1": "open"}}}
        self.assertEqual(layout_found.layout_text(written), '{\n\t"facts": {\n\t\t"sky": {\n\t\t\t"1": "open"\n\t\t}\n\t},\n'
                         '\t"found": {"format": 1},\n\t"schema": 4,\n\t"spaces": {\n\t\t"b": {"a": true, "z": [1, 2.5]}\n\t},\n\t"world": "mume"\n}\n')


class TheCheck(unittest.TestCase):
    def test_the_check_passes_only_on_the_same_fits_read_back_from_the_stored_form(self):
        searched = GodotObject("MapLayout", {"fit_answers": {"a": {"fit": [0, 1, 2, 3], "scale": 0.5}, "b": {"fit": [], "scale": 0.0}}})
        same = GodotObject("MapLayout", {"fit_answers": {"b": {"fit": [], "scale": 0.0}, "a": {"fit": [0, 1, 2, 3], "scale": 0.5}}})
        self.assertEqual(found_tool.land_check(searched, same, {"state": "stored"}), [])
        self.assertEqual(found_tool.land_check(searched, same, {"state": "computed"})[0][:39], "the placements are not read back from t")
        other = GodotObject("MapLayout", {"fit_answers": {"a": {"fit": [0, 1, 2, 2], "scale": 0.5}}})
        lines = found_tool.land_check(searched, other, {"state": "stored"})
        self.assertEqual(lines[0], "the fit answers differ")
        self.assertEqual(len(lines), 3)

    def test_step_8_refuses_missing_way_records(self):
        from bake.layout import transform_layout
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(transform_layout.NoLandHere):
                transform_layout.produce("unused.mm2", folder, os.path.join(folder, "out"), {}, {}, {})


class TheGameOverlay(unittest.TestCase):
    def test_the_game_overlay_is_laid_last_and_out_of_its_shipped_place(self):
        target = overlay_load.shipped()[0]
        layers = overlay_load.stack(target)
        self.assertEqual(layers[-1], target)
        self.assertEqual(layers.count(target), 1)
        self.assertNotIn(overlay_load.FOUND_LAYER, found_tool.tool_layers())

    def test_overlay_var_is_godots_file_typed_room_ids_four_kib_blocks_and_the_magic_at_the_end(self):
        overlay = GodotObject("MapOverlay", {"data": {"rooms": {}}, "sources": ["/x/props.json.gz", "res://a.json"], "found": {},
                                             "found_land": {"format": 1, "spaces": {}}, "unplaced": {}, "warnings": [],
                                             "provenance_index": {"rooms": {"1": gv.PackedInt32Array([0, 2])}}, "provenance_paths": ["", "/x/props.json.gz"]})
        data = overlay_bake.file_bytes(overlay, catalogue(room("2", 0, 0), room("10", 1, 0)), "/x/props.json.gz")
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
