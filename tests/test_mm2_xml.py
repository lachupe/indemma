"""tools/mm2_xml.py: an MMapper .mm2 save read without MMapper and written as its XML export.

A two-room save is encoded here the way MMapper's MapStorage::saveRoom() writes one (schema 42), then read back.

    python3 -m unittest tests.test_mm2_xml
"""
from __future__ import annotations

import os
import struct
import sys
import tempfile
import unittest
import zlib

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import mm2_xml  # noqa: E402
from bake.shared import mapxml  # noqa: E402


def qstring(text):
    data = text.encode("utf-16-be")
    return struct.pack(">I", len(data)) + data


def room_bytes(rid, server, name, desc, terrain, coord, exits):
    out = qstring("the Shire") + qstring(name) + qstring(desc) + qstring("") + struct.pack(">II", rid, server)
    out += qstring("") + bytes([terrain, 2, 0, 0, 0, 0]) + struct.pack(">II", 0b10, 0)  # LIT; mob flag SHOP
    out += struct.pack(">iii", *coord)
    for d in mm2_xml.DIRS:
        exit_bits, door_bits, door_name, to = exits.get(d, (0, 0, "", []))
        out += struct.pack(">HH", exit_bits, door_bits) + qstring(door_name)
        out += b"".join(struct.pack(">I", t) for t in to) + struct.pack(">I", mm2_xml.NONE)
    return out


def save_bytes():
    rooms = room_bytes(0, 12345, "Bag End", 'A "round" door.\n', 2, (1, 2, 0),
                       {"east": (0b11, 0b1, "door", [1])})  # EXIT|DOOR, HIDDEN
    rooms += room_bytes(1, 0, "Lane", "A lane.\n", 11, (2, 2, 0), {"west": (0b1, 0, "", [0])})
    mark = qstring("Hobbiton") + bytes([0, 3]) + struct.pack(">i", 0) + struct.pack(">iiiiii", 5, 6, 0, 5, 6, 0)
    body = struct.pack(">II", 2, 1) + struct.pack(">iii", 1, 2, 0) + rooms + mark
    return struct.pack(">iI", mm2_xml.MAGIC, mm2_xml.SCHEMA) + struct.pack(">I", len(body)) + zlib.compress(body)


class Mm2XmlTest(unittest.TestCase):
    def test_save_reads_back(self):
        save = mm2_xml.read_mm2(save_bytes())
        first = save["rooms"][0]
        self.assertEqual((first["name"], first["server"], first["terrain"], first["light"]), ("Bag End", 12345, "CITY", "LIT"))
        self.assertEqual(first["mob"], ["SHOP"])
        self.assertEqual(first["exits"][2], ("east", 0b11, 0b1, "door", [1]))
        self.assertEqual(save["marks"][0]["cls"], "PLACE")

    def test_xml_is_what_mmapper_writes(self):
        lines = list(mm2_xml.xml_lines(mm2_xml.read_mm2(save_bytes())))
        self.assertIn('    <room id="0" server_id="12345" name="Bag End">', lines)
        self.assertIn('    <room id="1" name="Lane">', lines)
        self.assertIn('        <exit dir="east" doorname="door">', lines)
        exit_at = lines.index('        <exit dir="east" doorname="door">')
        self.assertEqual(lines[exit_at + 1:exit_at + 4],
                         ["            <to>1</to>", "            <doorflag>HIDDEN</doorflag>",
                          "            <exitflag>DOOR</exitflag>"])
        self.assertIn("        <description>A &quot;round&quot; door.\n</description>", lines)

    def test_the_bake_reads_the_export_imported(self):
        lines = mm2_xml.xml_lines(mm2_xml.read_mm2(save_bytes()))
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "map.xml")
            with open(path, "w", encoding="utf-8") as out:
                out.write("\n".join(lines) + "\n")
            import map_import
            rooms = {r.id: r for r in mapxml.rooms_of(map_import.fresh_seed(path))}
        self.assertEqual(rooms["0"].server, "12345")
        self.assertEqual(rooms["0"].area, "the Shire")
        self.assertEqual(rooms["1"].terrain, "ROAD")

    def test_other_schema_refused(self):
        raw = bytearray(save_bytes())
        raw[4:8] = struct.pack(">I", 41)
        with self.assertRaises(ValueError):
            mm2_xml.read_mm2(bytes(raw))


if __name__ == "__main__":
    unittest.main()
