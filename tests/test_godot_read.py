"""bake/shared/godot_read.py reads back what Godot's store_var() wrote (the fixture's bytes are Godot's own var_to_bytes()) and what the
bake's twin writer writes; bake/props/released.py gives the release's rooms by their overlay keys."""
import json
import os
import shutil
import struct
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.props import released  # noqa: E402
from bake.props.pieces import NoProps  # noqa: E402
from bake.shared import godot_bytes, godot_read, godot_variant, keys  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "world_pack")


def floats(value):
    if isinstance(value, bool) or value is None or isinstance(value, str):
        return value
    if isinstance(value, (int, float)):
        return float(value)
    if isinstance(value, dict):
        return {name: floats(item) for name, item in value.items()}
    return [floats(item) for item in value]


class GodotRead(unittest.TestCase):
    def test_godot_s_own_bytes(self):
        with open(os.path.join(FIXTURE, "variant_fixture.bin"), "rb") as handle:
            got = godot_read.decode(handle.read())
        want = godot_variant.json_value(os.path.join(FIXTURE, "variant_fixture.json"))
        self.assertEqual(got, floats(want))

    def test_the_twin_writer_s_files(self):
        value = {"b": [1, 2.5, None, True, "é", "x" * 5], "a": {"x": -0.0, "y": [[], {}]}}
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        path = os.path.join(folder, "v.var")
        godot_bytes.write_file(path, godot_variant.file_bytes(value))
        self.assertEqual(godot_read.read_file(path), floats(value))

    def test_blocks_past_one(self):
        value = "y" * (godot_bytes.BLOCK * 2 + 5)
        self.assertEqual(godot_read.decode(godot_read.unpacked(godot_variant.file_bytes(value))[4:]), value)

    def test_native_kinds(self):
        data = (struct.pack("<I", 28 | 1 << 16) + struct.pack("<II", 2, 3)
                + struct.pack("<Iq", 2 | 1 << 16, 2 ** 40) + struct.pack("<Ifff", 9, 1.0, 2.0, 3.0) + struct.pack("<II", 30, 2)
                + struct.pack("<ii", -1, 7))
        self.assertEqual(godot_read.decode(data), [2 ** 40, [1.0, 2.0, 3.0], [-1, 7]])

    def test_an_unknown_kind_is_an_error(self):
        with self.assertRaises(godot_read.NotReadable):
            godot_read.decode(struct.pack("<I", 24))
        with self.assertRaises(godot_read.NotReadable):
            godot_read.unpacked(b"NOPE" + bytes(12))


class Released(unittest.TestCase):
    def world(self, rooms):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        with open(os.path.join(folder, released.OVERLAY), "wb") as handle:
            handle.write(godot_variant.file_bytes({"data": {"rooms": rooms}}))
        return folder

    def test_rooms_by_their_overlay_keys(self):
        props = [{"prop": "table@north", "origin": "words"}]
        got = released.rooms(self.world({"12": {"server_id": "900", "baked_props": props, "variant": 2, "note": "x"},
                                          "13": {"note": "no props"}}))
        self.assertEqual(got, {keys.SERVER_PREFIX + "900": {"baked_props": props, "variant": 2.0},
                               keys.unserved_key("13"): {"baked_props": []}})

    def test_no_rooms_is_an_error(self):
        with self.assertRaises(NoProps):
            released.rooms(self.world({}))

    def test_no_release_is_an_error(self):
        with self.assertRaises(FileNotFoundError):
            released.rooms(tempfile.gettempdir() + "/no-such-world")


if __name__ == "__main__":
    unittest.main()
