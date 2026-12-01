"""The MMapper map XML has one reader (ARCH.11): bake/mapxml.py. No other tool or test parses a map's XML itself.

    python3 -m unittest tests.test_mapxml
"""
from __future__ import annotations

import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TOOLS = os.path.join(ROOT, "tools")
sys.path.insert(0, os.path.dirname(TOOLS))

from bake import mapxml  # noqa: E402

PARSE = re.compile(r"\b(?:iterparse|ET\.parse|ElementTree\.parse|etree\.parse|fromstring)\(")
CEILING = 0   # parses outside mapxml.py; ratchet to 0, never up


def python_files():
    for top in ("bake", "tools", "tests"):
        for folder, _, names in os.walk(os.path.join(ROOT, top)):
            for name in names:
                if name.endswith(".py"):
                    yield os.path.join(folder, name)


class MapReader(unittest.TestCase):
    def test_no_tool_parses_a_map_itself(self):
        reader = os.path.abspath(mapxml.__file__.replace(".pyc", ".py"))
        me = os.path.abspath(__file__)
        found = []
        for path in python_files():
            if os.path.abspath(path) in (reader, me):
                continue
            for number, line in enumerate(open(path, encoding="utf-8"), 1):
                if PARSE.search(line.split("#")[0]):
                    found.append("%s:%d" % (os.path.relpath(path, ROOT), number))
        self.assertLessEqual(len(found), CEILING, "parse the map with bake.mapxml.rooms_of(): " + ", ".join(found))

    def test_rooms_are_read_once_and_exits_kept(self):
        import tempfile
        xml = ('<map><room id="1" name="A" server_id="9"><terrain>CITY</terrain><coord x="1" y="2" z="3"/>'
               '<exit dir="north"><to>2</to><exitflag>DOOR</exitflag><doorflag>HIDDEN</doorflag></exit></room>'
               '<room id="2" name="B"><coord x="1" y="3" z="3"/></room></map>')
        with tempfile.NamedTemporaryFile("w", suffix=".xml", delete=False) as f:
            f.write(xml)
        try:
            rooms = mapxml.rooms_of(f.name)
            self.assertIs(rooms, mapxml.rooms_of(f.name))
            a, b = list(rooms)
            self.assertEqual((a.id, a.server, a.terrain, a.x, a.y, a.z), ("1", "9", "CITY", 1, 2, 3))
            self.assertEqual((a.exits[0].dir, a.exits[0].to, a.exits[0].flags, a.exits[0].doorflags),
                             ("north", ("2",), ("DOOR",), ("HIDDEN",)))
            self.assertEqual((b.exits, b.server), ((), ""))
            self.assertEqual(mapxml.read_map(f.name)["1"]["exits"], [("north", ["2"], ["DOOR"])])
        finally:
            os.unlink(f.name)


if __name__ == "__main__":
    unittest.main()
