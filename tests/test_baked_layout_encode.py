import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.layout import baked_layout as B  # noqa: E402
from bake.layout_py.godot_values import Color, GodotObject, PackedFloat32Array, Vector2i, Vector3i  # noqa: E402
from bake.shared import game_file  # noqa: E402


def made(frames=None, lifted=None, land=None, **fields):
    rows = GodotObject("RoomRowsFile", {"rooms": {"1": {"k": 0, "tt": Color(0.5, 0.5, 0.5, 1.0)}}, "feet": {}, "paths": [{"cells": []}],
                                        "rank_count": 1, "paths_drawn": True})
    layout = GodotObject("MapLayout", dict(fields, room_rows=rows))
    for name, value in (("frames", frames), ("lifted", lifted), ("land", land)):
        if value is not None:
            layout.props[name] = value
    layout.meta["water_pace"] = {"1": 0.5}
    catalogue = GodotObject("MapCatalogue", {"rooms": {"9": {}, "1": {}, "10": {}}, "open_skies": {"1": True}})
    return catalogue, layout


class EncodeRules(unittest.TestCase):
    def test_an_int_is_tagged_unless_its_container_is_typed(self):
        lifted = GodotObject("RoomLifts", {"lifts": {"1": 0.25}, "subs": {"1": 2}})
        catalogue, layout = made(lifted=lifted, version=3)
        state = B.state_of(catalogue, layout)
        self.assertEqual(state["layout"]["version"], {"#": "i", "v": 3})
        self.assertEqual(state["layout"]["lifted"]["v"]["subs"], {"1": 2})
        self.assertEqual(state["room_rows"]["rank_count"], {"#": "i", "v": 1})
        self.assertEqual(state["rooms"], 3)
        self.assertEqual(state["room_ids"], ["1", "10", "9"])

    def test_a_string_name_is_bare_in_a_typed_container_and_tagged_in_an_untyped_one(self):
        frames = GodotObject("LayoutFrames", {"spaces": {"space:inn": {"parent": "", "name": "Inn"}}, "frame_of": {"1": "space:inn"},
                                              "order": ["space:inn"]})
        catalogue, layout = made(frames=frames, space_grounds={"space:inn": {"o": [game_file.Name("space:inn"), "1"]}})
        state = B.state_of(catalogue, layout)
        spaces = state["layout"]["frames"]["v"]
        self.assertEqual(spaces["spaces"]["space:inn"]["parent"], {"#": "n", "v": ""})
        self.assertEqual(spaces["spaces"]["space:inn"]["name"], "Inn")
        self.assertIs(type(spaces["frame_of"]["1"]), game_file.Name)
        self.assertIs(type(spaces["order"][0]), game_file.Name)
        self.assertEqual(state["layout"]["space_grounds"]["space:inn"]["o"], [{"#": "n", "v": "space:inn"}, "1"])

    def test_a_dictionary_keyed_by_other_than_strings_keeps_its_keys(self):
        catalogue, layout = made(forest={"seeds": {Vector2i(1, 2): ["r", 0, ["1"]]}, "voters": [Vector2i(3, 4)]})
        forest = B.state_of(catalogue, layout)["layout"]["forest"]
        self.assertEqual(forest["seeds"], {"#": "d", "k": [{"#": "v2i", "v": [1, 2]}], "v": [["r", {"#": "i", "v": 0}, ["1"]]]})
        self.assertEqual(forest["voters"], [{"#": "v2i", "v": [3, 4]}])

    def test_an_object_met_twice_keeps_one_id_given_after_its_fields(self):
        cross = GodotObject("", {"cell": Vector2i(0, 0), "side": 1, "offset": 0.5})
        path = GodotObject("PathRecord", {"kind": "road", "crossings": [cross, cross]})
        catalogue, layout = made(paths={"a": path})
        state = B.state_of(catalogue, layout)
        encoded = state["layout"]["paths"]["a"]
        crossings = encoded["v"]["crossings"]
        self.assertEqual([c["c"] for c in crossings], ["PathRecord.Crossing"] * 2)
        self.assertEqual([c["id"] for c in crossings], [0, 0])
        self.assertEqual(encoded["id"], 1)

    def test_runtime_handles_are_left_out_and_unfinite_floats_tagged(self):
        land = GodotObject("LandState", {"under": {}, "sampler": None, "elevation": {"1": math.inf}, "bank_words": None})
        catalogue, layout = made(land=land, sea_levels={"space:inn": {"0": math.nan}},
                                 grounds={"1": {"ed": PackedFloat32Array([1.0, -math.inf])}})
        state = B.state_of(catalogue, layout)
        self.assertEqual(list(state["layout"]["land"]["v"]), ["under", "elevation"])
        self.assertEqual(state["layout"]["land"]["v"]["elevation"]["1"], {"#": "f", "v": "inf"})
        self.assertEqual(state["layout"]["sea_levels"]["space:inn"]["0"], {"#": "f", "v": "nan"})
        self.assertEqual(state["layout"]["grounds"]["1"]["ed"], {"#": "pf", "v": [1.0, "-inf"]})

    def test_a_value_the_format_cannot_hold_is_refused(self):
        catalogue, layout = made(warnings=[(1, 2)])
        with self.assertRaises(B.NotALayout):
            B.state_of(catalogue, layout)

    def test_the_state_splits_and_its_bytes_read_back(self):
        catalogue, layout = made(frames=GodotObject("LayoutFrames", {"frame_of": {"1": "space:inn"}, "cells": {"space:inn": {Vector3i(0, 0, 0): ["1"]}}}))
        state = B.state_of(catalogue, layout)
        pieces = B.split(state)
        self.assertIn((B.ROOM, "1"), pieces)
        self.assertEqual(game_file.decode(game_file.encode(state, native=True)), state)


if __name__ == "__main__":
    unittest.main()
