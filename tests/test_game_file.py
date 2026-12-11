"""The game's binary files (bake/shared/game_file.py, ADR 0310): Godot's Variant encoding with its native kinds, the row file and the one
decoder. The native kinds' bytes are the ones var_to_bytes() gives in Godot (tests/fixtures/world_pack/native_fixture.bin, written by
tests/world_pack_twins_smoke.gd --fixture); what the decoder reads is what the encoder wrote."""
from __future__ import annotations

import array
import json
import os
import struct
import sys
import tempfile
import unittest
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import game_file as gf, game_rows, godot_variant  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "world_pack")


def payload(data: bytes) -> bytes:
    return gf.payload_of(data)[4:]


class NativeKinds(unittest.TestCase):
    def test_native_values(self):
        self.assertEqual(gf.encode(3, native=True), struct.pack("<Ii", 2, 3))
        self.assertEqual(gf.encode(2 ** 40, native=True), struct.pack("<Iq", 2 | 1 << 16, 2 ** 40))
        self.assertEqual(gf.encode(1.5, native=True), struct.pack("<If", 3, 1.5))
        self.assertEqual(gf.encode(b"abcde", native=True), struct.pack("<II", 29, 5) + b"abcde\0\0\0")
        self.assertEqual(gf.encode(array.array("q", [1, -2]), native=True), struct.pack("<IIqq", 31, 2, 1, -2))
        self.assertEqual(gf.encode(array.array("f", [0.5]), native=True), struct.pack("<IIf", 32, 1, 0.5))

    def test_native_kinds_are_godots_bytes(self):
        value = {
            "vec3i": gf.Vec3i(1, -2, 3), "vec3": gf.Vec3(0.5, -1.25, 3.0), "vec2": gf.Vec2(0.5, 2.0),
            "vec2i": gf.Vec2i(4, -5), "vec4": gf.Vec4(1.0, 2.0, 3.0, 4.0), "rect": gf.Rect(1.0, 2.0, 3.0, 4.0),
            "colour": gf.Colour(0.5, 0.25, 1.0, 1.0),
            "transform": gf.Transform(1.0, 4.0, 7.0, 2.0, 5.0, 8.0, 3.0, 6.0, 9.0, 10.0, 11.0, 12.0),
            "name": gf.Name("space:inn"), "strings": gf.Strings(["", "abc", "é", "abcd"]),
            "vec2s": gf.Vec2s([1.0, 2.0, 3.0, 4.0]), "vec3s": gf.Vec3s([1.0, 2.0, 3.0]),
            "colours": gf.Colours([0.5, 0.25, 1.0, 1.0]),
            "cells": {gf.Vec3i(1, 2, 3): ["7"], gf.Vec2i(4, 5): 2},
            "ints": array.array("q", [1, -2]), "doubles": array.array("d", [0.1, 2.0]), "count": 7,
            "singles": array.array("f", [0.5, -1.25]), "ints32": array.array("i", [1, -2]), "bytes": bytes([0, 1, 255]),
            "by_int": {gf.Int(7): True},
        }
        with open(os.path.join(FIXTURE, "native_fixture.bin"), "rb") as handle:
            godots = handle.read()
        self.assertEqual(gf.encode(value, native=True), godots)
        decoded = gf.decode(godots)
        self.assertEqual(decoded, value)
        self.assertEqual([type(decoded[name]) for name in value], [type(item) for item in value.values()])

    def test_a_native_value_is_no_list_of_its_numbers(self):
        self.assertFalse(gf.same(gf.Vec2(0.0, 0.0), [0.0, 0.0]))
        self.assertFalse(gf.same(gf.Vec3(1.0, 2.0, 3.0), gf.Vec3s([1.0, 2.0, 3.0])))
        self.assertTrue(gf.same(gf.Colour(0.0, 0.0, 0.0, 1.0), gf.Colour(0.0, 0.0, 0.0, 1.0)))
        self.assertEqual(gf.encode({gf.Int(7): True}, native=True), struct.pack("<IIIiIi", 27, 1, 2, 7, 1, 1))

    def test_a_twin_and_a_plain_encode_are_the_same_bytes(self):
        value = {"z": [1, 0.1, None, True, "é"], "a": {"x": 2 ** 40 + 1}}
        self.assertEqual(gf.encode(value), godot_variant.encode(value))


class Decoder(unittest.TestCase):
    def test_decode_reads_what_encode_writes(self):
        value = {"b": [1.0, 2.5, None, True, "é", 0.1, float(2 ** 40 + 1)], "a": {"x": "abc", "": []}}
        self.assertEqual(gf.decode(gf.encode(value)), value)

    def test_decode_reads_godots_own_bytes(self):
        with open(os.path.join(FIXTURE, "variant_fixture.bin"), "rb") as handle:
            made = gf.decode(handle.read())
        with open(os.path.join(FIXTURE, "variant_fixture.json"), encoding="utf-8") as handle:
            self.assertEqual(made, json.load(handle, parse_int=float))

    def test_a_file_written_is_the_file_read(self):
        value = {"k": ["x" * (gf.BLOCK + 9), 3.0]}
        with tempfile.TemporaryDirectory() as tmp:
            path = gf.write_file(os.path.join(tmp, "a.var"), godot_variant.file_bytes(value))
            self.assertEqual(gf.read_file(path), value)

    def test_a_kind_the_hand_over_never_holds_stops_the_read(self):
        with self.assertRaises(gf.NotDecoded):
            gf.decode(struct.pack("<Ii", 24, 0))
        with self.assertRaises(gf.NotDecoded):
            gf.decode(struct.pack("<II", gf.ARRAY | 1 << 16, 0))


class RowFile(unittest.TestCase):
    def test_rows_file_drops_what_the_defaults_say(self):
        defaults = {"room": {"indoor": False, "depth": 0.0, "exits": {}, "tint": [1.0, 1.0]}, "exit": {"visible": False, "target": ""}}
        rows = [{"indoor": False, "depth": 0.0, "exits": {}, "tint": [1.0, 1.0]},
                {"indoor": 0.0, "depth": False, "exits": {"north": {"visible": True, "target": ""}}, "tint": [1.0, 2.0], "more": None}]
        table = {"rows": rows, "keys": {"1": 0, "2": 1}, "defaults": "room", "nested": {"exits": "exit"}}
        held = payload(gf.rows_file({"n": 2}, defaults, {"rooms": table}))
        sparse = [{}, {"indoor": 0.0, "depth": False, "exits": {"north": {"visible": True}}, "tint": [1.0, 2.0], "more": None}]
        encoded = [gf.encode(row, native=True) for row in sparse]
        starts = array.array("q", [0, len(encoded[0]), len(encoded[0]) + len(encoded[1])])
        self.assertEqual(held, gf.encode({"format": "rows", "version": 1, "head": {"n": 2}, "defaults": defaults, "tables": {
            "rooms": {"index": {"1": 0, "2": 1}, "starts": starts, "bytes": b"".join(encoded), "defaults": "room", "nested": {"exits": "exit"}, "packed": ""}}},
            native=True))
        packed = payload(gf.rows_file({"n": 2}, defaults, {"rooms": dict(table, packed="deflate")}))
        at = packed.index(struct.pack("<II", 29, 0)[:4], packed.index(b"bytes")) + 8
        (size,) = struct.unpack("<I", packed[at:at + 4])
        self.assertEqual(zlib.decompressobj().decompress(packed[at + 4:])[:size], encoded[0])
        with self.assertRaises(ValueError):
            gf.rows_file({}, defaults, {"rooms": dict(table, keys={"9": 2})})

    def test_a_row_file_decodes_to_its_rows(self):
        defaults = {"room": {"indoor": False}}
        table = {"rows": [{"indoor": True, "at": gf.Vec3i(1, 2, 3)}, {"indoor": False}], "keys": {"a": 0, "b": 1}, "defaults": "room",
                 "packed": "deflate"}
        doc = gf.decode(gf.rows_payload({"n": 2}, defaults, {"rooms": table}))
        held = doc["tables"]["rooms"]
        rows = []
        for at in range(2):
            data = bytes(held["bytes"][held["starts"][at]:held["starts"][at + 1]])
            (size,) = struct.unpack_from("<I", data)
            rows.append(gf.decode(zlib.decompress(data[4:])[:size]))
        self.assertEqual(rows, [{"indoor": True, "at": gf.Vec3i(1, 2, 3)}, {}])
        self.assertEqual((doc["head"], doc["defaults"], held["index"]), ({"n": 2}, defaults, {"a": 0, "b": 1}))

    def test_rows_fixture_is_current(self):
        for name, packed in (("rows_fixture.var", ""), ("rows_packed.var", gf.DEFLATE)):
            with open(os.path.join(FIXTURE, name), "rb") as handle:
                held = gf.payload_of(handle.read())
            doc = godot_variant.json_value(os.path.join(FIXTURE, "rows_fixture.json"))
            self.assertEqual(held, gf.payload_of(game_rows.rows_document_file(doc, packed)), name)


if __name__ == "__main__":
    unittest.main()
