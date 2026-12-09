"""The world pack's binary twins (FEAT.519, ADR 0262): the bake's JSON files the game reads are read from their Godot-binary twins.

- The encoder (bake/godot_variant.py) writes Godot's Variant encoding: the bytes of a fixture are the ones var_to_bytes() gives in Godot
  (tests/fixtures/world_pack/variant_fixture.bin, written by tests/world_pack_twins_smoke.gd --fixture), and the file is FileAccess's
  compressed file holding store_var()'s layout. Same input, same bytes.
- The forbid (ratchet 0): no src/ GDScript parses a twinned file's JSON. A src file that names a twinned file (its literal name, or a
  BakeFolder constant of one) reads it through WorldPack, never JsonFile, JSON.parse or a gzip unpack.
- Every twinned file is a world-pack output the manifest names with its twin.
"""
# reads: world
from __future__ import annotations

import gzip
import json
import os
import re
import struct
import sys
import tempfile
import unittest
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import godot_variant, manifest  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "world_pack")

# The ways src/ reads a JSON file's value (JsonFile's readers, the engine's parse, a gzip unpack).
PARSE = re.compile(r"JsonFile\.(read|cached|fixed|read_quiet|read_if_exists|text_of|read_bytes_quiet)\(|JSON\.parse_string\(|JSON\.new\(\)|"
                   r"\.parse\(|decompress_dynamic\(")
# How src/ names a twinned file: its literal name, or BakeFolder's constants of one.
BAKE_CONSTANTS = ("BakeFolder.WORLD", "BakeFolder.HEIGHTS", "BakeFolder.LEDGES", "BakeFolder.MASSIFS", "BakeFolder.SEA_MASK",
                  "read_world(", "read_heights(", "heights_of(")


def _names_twinned(text: str, tokens=()) -> list:
    hits = [name for name in godot_variant.TWINNED if '"%s"' % name in text or '/%s"' % name in text]
    return hits + [c for c in BAKE_CONSTANTS + tuple(tokens) if c in text]


CONST = re.compile(r"^\s*const\s+(\w+)\b[^=]*=\s*(.*)$")
CLASS = re.compile(r"^class_name\s+(\w+)", re.M)
# src/ files that name a twinned file and keep other JSON reads, each counted (a ratchet: only down, never a new file): the line
# counts of PARSE in the file and what they read.
ALLOWED = {
    "bake/edges/edge_ways.gd": (1, "data/doors.json's door models (_door_model()), shipped data, no bake output"),
    "bake/layout/found_layer.gd": (2, "found.json (the found layer, an input in git) and found_land.json (the found tool's, not twinned)"),
}


def _sources(root: str) -> dict:
    out = {}
    for folder, _dirs, files in os.walk(os.path.join(root, "src")):
        for name in sorted(files):
            if name.endswith(".gd") and name not in ("world_pack.gd", "json_file.gd"):
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    out[os.path.relpath(path, root).replace(os.sep, "/")] = [line.split("#", 1)[0] for line in handle.read().split("\n")]
    return out


def offenders(root: str = ROOT) -> list:
    """src/ files that name a twinned file (its name, a BakeFolder constant or reader of one, a constant holding one's name, here or
    as Class.CONST elsewhere) and parse JSON (PARSE) on more lines than ALLOWED: 'path: lines'. Such a file reads the bake's file
    through WorldPack."""
    sources = _sources(root)
    tokens = []
    grown = True
    while grown:
        grown = False
        for code in sources.values():
            whole = "\n".join(code)
            names = CLASS.findall(whole)
            for match in map(CONST.match, code):
                if match and _names_twinned(match.group(2), tokens):
                    for token in ["%s.%s" % (cls, match.group(1)) for cls in names]:
                        if token not in tokens:
                            tokens.append(token)
                            grown = True
    found = []
    for rel, code in sorted(sources.items()):
        whole = "\n".join(code)
        if not _names_twinned(whole, tokens):
            continue
        lines = [number for number, line in enumerate(code, 1) if PARSE.search(line)]
        if len(lines) > ALLOWED.get(rel, (0, ""))[0]:
            found.append("%s: JSON read on lines %s" % (rel, lines))
    return found


def _decompress_gcpf(data: bytes) -> bytes:
    assert data[:4] == b"GCPF"
    mode, block, total = struct.unpack("<III", data[4:16])
    assert mode == godot_variant.MODE_DEFLATE
    count = total // block + 1
    sizes = struct.unpack("<%dI" % count, data[16:16 + 4 * count])
    at, out = 16 + 4 * count, b""
    for size in sizes:
        out += zlib.decompress(data[at:at + size])
        at += size
    assert len(out) == total
    return out


class WorldPackTwins(unittest.TestCase):
    def test_encoder_matches_godot(self):
        """The fixture's encoding is the bytes Godot's var_to_bytes() gave for the same JSON (JSON.parse: every number a float)."""
        value = godot_variant.json_value(os.path.join(FIXTURE, "variant_fixture.json"))
        with open(os.path.join(FIXTURE, "variant_fixture.bin"), "rb") as handle:
            self.assertEqual(godot_variant.encode(value), handle.read())

    def test_twin_file_is_store_var_in_a_compressed_file(self):
        value = {"b": [1, 2.5, None, True, "é"], "a": {"x": -0.0}}
        payload = _decompress_gcpf(godot_variant.file_bytes(value))
        (length,) = struct.unpack("<I", payload[:4])
        self.assertEqual(payload[4:], godot_variant.encode(value))
        self.assertEqual(length, len(payload) - 4)

    def test_blocks_past_one(self):
        """A payload of several blocks, and one of exactly a block: the reader's count is whole blocks plus one."""
        for size in (godot_variant.BLOCK * 2 + 7, godot_variant.BLOCK - 8):
            value = "x" * size
            payload = _decompress_gcpf(godot_variant.file_bytes(value))
            self.assertEqual(payload[4:], godot_variant.encode(value))

    def test_deterministic_and_keeps_order(self):
        value = {"z": 1, "a": [3.25, {"k": "v", "b": 0.1}]}
        self.assertEqual(godot_variant.file_bytes(value), godot_variant.file_bytes(json.loads(json.dumps(value))))
        self.assertNotEqual(godot_variant.encode({"z": 1, "a": 2}), godot_variant.encode({"a": 2, "z": 1}))

    def test_numbers_as_godot_json_gives_them(self):
        """Every number a FLOAT; 32 bits where a float holds it exactly, else 64 (marshalls.cpp)."""
        self.assertEqual(godot_variant.encode(3), struct.pack("<If", 3, 3.0))
        self.assertEqual(godot_variant.encode(0.1), struct.pack("<Id", 3 | 1 << 16, 0.1))
        self.assertEqual(godot_variant.encode(2 ** 40 + 1), struct.pack("<Id", 3 | 1 << 16, float(2 ** 40 + 1)))
        self.assertEqual(godot_variant.encode(True), struct.pack("<Ii", 1, 1))

    def test_native_kinds_are_godots_bytes(self):
        import array
        value = {
            "vec3i": godot_variant.Vec3i(1, -2, 3), "vec3": godot_variant.Vec3(0.5, -1.25, 3.0), "vec2": godot_variant.Vec2(0.5, 2.0),
            "vec2i": godot_variant.Vec2i(4, -5), "vec4": godot_variant.Vec4(1.0, 2.0, 3.0, 4.0), "rect": godot_variant.Rect(1.0, 2.0, 3.0, 4.0),
            "colour": godot_variant.Colour(0.5, 0.25, 1.0, 1.0),
            "transform": godot_variant.Transform(1.0, 4.0, 7.0, 2.0, 5.0, 8.0, 3.0, 6.0, 9.0, 10.0, 11.0, 12.0),
            "name": godot_variant.Name("space:inn"), "strings": godot_variant.Strings(["", "abc", "\u00e9", "abcd"]),
            "vec2s": godot_variant.Vec2s([1.0, 2.0, 3.0, 4.0]), "vec3s": godot_variant.Vec3s([1.0, 2.0, 3.0]),
            "colours": godot_variant.Colours([0.5, 0.25, 1.0, 1.0]),
            "cells": {godot_variant.Vec3i(1, 2, 3): ["7"], godot_variant.Vec2i(4, 5): 2},
            "ints": array.array("q", [1, -2]), "doubles": array.array("d", [0.1, 2.0]), "count": 7,
        }
        with open(os.path.join(FIXTURE, "native_fixture.bin"), "rb") as handle:
            godots = handle.read()
        self.assertEqual(godot_variant.encode(value, native=True), godots)
        decoded = godot_variant.decode(godots)
        self.assertEqual(decoded, value)
        self.assertEqual([type(decoded[name]) for name in value], [type(item) for item in value.values()])

    def test_a_native_value_is_no_list_of_its_numbers(self):
        self.assertFalse(godot_variant.same(godot_variant.Vec2(0.0, 0.0), [0.0, 0.0]))
        self.assertFalse(godot_variant.same(godot_variant.Vec3(1.0, 2.0, 3.0), godot_variant.Vec3s([1.0, 2.0, 3.0])))
        self.assertTrue(godot_variant.same(godot_variant.Colour(0.0, 0.0, 0.0, 1.0), godot_variant.Colour(0.0, 0.0, 0.0, 1.0)))
        self.assertEqual(godot_variant.encode({godot_variant.Int(7): True}, native=True), struct.pack("<IIIiIi", 27, 1, 2, 7, 1, 1))

    def test_native_values(self):
        import array
        self.assertEqual(godot_variant.encode(3, native=True), struct.pack("<Ii", 2, 3))
        self.assertEqual(godot_variant.encode(2 ** 40, native=True), struct.pack("<Iq", 2 | 1 << 16, 2 ** 40))
        self.assertEqual(godot_variant.encode(1.5, native=True), struct.pack("<If", 3, 1.5))
        self.assertEqual(godot_variant.encode(b"abcde", native=True), struct.pack("<II", 29, 5) + b"abcde\0\0\0")
        self.assertEqual(godot_variant.encode(array.array("q", [1, -2]), native=True), struct.pack("<IIqq", 31, 2, 1, -2))
        self.assertEqual(godot_variant.encode(array.array("f", [0.5]), native=True), struct.pack("<IIf", 32, 1, 0.5))

    def test_rows_file_drops_what_the_defaults_say(self):
        defaults = {"room": {"indoor": False, "depth": 0.0, "exits": {}, "tint": [1.0, 1.0]}, "exit": {"visible": False, "target": ""}}
        rows = [{"indoor": False, "depth": 0.0, "exits": {}, "tint": [1.0, 1.0]},
                {"indoor": 0.0, "depth": False, "exits": {"north": {"visible": True, "target": ""}}, "tint": [1.0, 2.0], "more": None}]
        table = {"rows": rows, "keys": {"1": 0, "2": 1}, "defaults": "room", "nested": {"exits": "exit"}}
        payload = _decompress_gcpf(godot_variant.rows_file({"n": 2}, defaults, {"rooms": table}))[4:]
        sparse = [{}, {"indoor": 0.0, "depth": False, "exits": {"north": {"visible": True}}, "tint": [1.0, 2.0], "more": None}]
        encoded = [godot_variant.encode(row, native=True) for row in sparse]
        import array
        starts = array.array("q", [0, len(encoded[0]), len(encoded[0]) + len(encoded[1])])
        self.assertEqual(payload, godot_variant.encode({"format": "rows", "version": 1, "head": {"n": 2}, "defaults": defaults, "tables": {
            "rooms": {"index": {"1": 0, "2": 1}, "starts": starts, "bytes": b"".join(encoded), "defaults": "room", "nested": {"exits": "exit"}, "packed": ""}}},
            native=True))
        packed = _decompress_gcpf(godot_variant.rows_file({"n": 2}, defaults, {"rooms": dict(table, packed="deflate")}))[4:]
        at = packed.index(struct.pack("<II", 29, 0)[:4], packed.index(b"bytes")) + 8
        (size,) = struct.unpack("<I", packed[at:at + 4])
        self.assertEqual(zlib.decompressobj().decompress(packed[at + 4:])[:size], encoded[0])
        with self.assertRaises(ValueError):
            godot_variant.rows_file({}, defaults, {"rooms": dict(table, keys={"9": 2})})

    def test_rows_fixture_is_current(self):
        with open(os.path.join(FIXTURE, "rows_fixture.var"), "rb") as handle:
            held = _decompress_gcpf(handle.read())
        doc = godot_variant.json_value(os.path.join(FIXTURE, "rows_fixture.json"))
        self.assertEqual(held, _decompress_gcpf(godot_variant.rows_document_file(doc)))

    def test_twin_names(self):
        self.assertEqual(godot_variant.twin_name("edges.json.gz"), "edges.var")
        self.assertEqual(godot_variant.twin_name("data/world/world.json"), "world.var")

    def test_write_and_check(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "ways.json.gz")
            with gzip.open(path, "wt", encoding="utf-8") as handle:
                json.dump({"schema": 1, "ends": {}}, handle)
            self.assertEqual(godot_variant.main(["check", path]), 1)
            self.assertEqual(godot_variant.twin_all(folder), [os.path.join(folder, "ways.var")])
            self.assertEqual(godot_variant.main(["check", path]), 0)

    def test_manifest_names_the_twins(self):
        for name in godot_variant.TWINNED:
            twin = godot_variant.twin_name(name)
            self.assertIn(name, manifest.OUTPUTS, name)
            self.assertEqual(manifest.OUTPUTS.get(twin), ("world", True), "%s's twin %s is a world-pack output the client loads" % (name, twin))

    def test_the_smoke_compares_every_twinned_file(self):
        with open(os.path.join(ROOT, "tests", "world_pack_twins_smoke.gd"), encoding="utf-8") as handle:
            text = handle.read()
        listed = re.search(r"const TWINNED: Array\[String\] = \[(.*?)\]", text, re.S).group(1)
        self.assertEqual(re.findall(r'"([^"]+)"', listed), list(godot_variant.TWINNED))

    def test_no_twin_written_in_gdscript(self):
        """Ratchet 0: a twin is written by bake/godot_variant.py alone (a test's fixture through BakedFixture.twin()); store_var()
        stays with the files that are no twin (the compiled overlay, the space rules cache, the GPU readback, the layout the producer
        hands to bake/transform_layout.py)."""
        allowed = {"bake/layout/overlay_bake.gd", "bake/layout/space_rules_load.gd", "src/runtime/core/gpu_readback.gd", "bake/layout/layout_emit.gd"}
        found = []
        for top in ("tests", "tools", "src", "bake"):
            for folder, _dirs, files in os.walk(os.path.join(ROOT, top)):
                for name in files:
                    rel = os.path.relpath(os.path.join(folder, name), ROOT).replace(os.sep, "/")
                    if name.endswith(".gd") and rel not in allowed:
                        with open(os.path.join(folder, name), encoding="utf-8") as handle:
                            if "store_var(" in handle.read():
                                found.append(rel)
        self.assertEqual(found, [])

    def test_no_json_parse_of_twinned_files_in_src(self):
        """Ratchet 0: src/ reads a twinned file through WorldPack alone."""
        self.assertEqual(offenders(), [])

    def test_forbid_catches_the_old_way(self):
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "src"))
            with open(os.path.join(root, "src", "old.gd"), "w", encoding="utf-8") as handle:
                handle.write('const FILE: String = "play_zones.json"\nfunc f() -> Variant:\n\treturn JsonFile.cached(BakeFolder.named(FILE))\n'
                             'func g() -> Variant:\n\treturn JsonFile.read(BakeFolder.named("world.json"))\n')
            self.assertEqual(len(offenders(root)), 1)


if __name__ == "__main__":
    unittest.main()
