from __future__ import annotations

import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.shared import mapxml  # noqa: E402
import map_import  # noqa: E402

PARSE = re.compile(r"\b(?:iterparse|ET\.parse|ElementTree\.parse|etree\.parse|fromstring)\(")
PATTERN = re.compile(r"""\bre\.(?:finditer|search|findall|compile|match)\(\s*r?['"]\s*<room\b""")
CEILING = 0
READERS = ("bake/shared/mapxml.py", "tools/map_import.py")


def python_files():
    for top in ("bake", "tools", "tests"):
        for folder, _, names in os.walk(os.path.join(ROOT, top)):
            for name in names:
                if name.endswith(".py"):
                    yield os.path.join(folder, name)


def seed_of(xml, folder):
    path = os.path.join(folder, "map.xml")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(xml)
    seed = os.path.join(folder, "seed")
    map_import.run(path, seed, say=lambda *_: None)
    return seed


class MapReader(unittest.TestCase):
    def test_no_tool_parses_a_map_itself(self):
        readers = {os.path.abspath(os.path.join(ROOT, r)) for r in READERS} | {os.path.abspath(__file__)}
        found = []
        for path in python_files():
            if os.path.abspath(path) in readers:
                continue
            for number, line in enumerate(open(path, encoding="utf-8"), 1):
                code = line.split("#")[0]
                if PARSE.search(code) or PATTERN.search(line):
                    found.append("%s:%d" % (os.path.relpath(path, ROOT), number))
        self.assertLessEqual(len(found), CEILING, "read the map with bake.shared.mapxml (the seed): " + ", ".join(found))

    def test_rooms_are_read_once_and_exits_kept(self):
        xml = ('<map type="mmapper2xml" version="1.0.0"><room id="1" name="A" server_id="9"><terrain>CITY</terrain><coord x="1" y="2" z="3"/>'
               '<exit dir="north"><to>2</to><exitflag>DOOR</exitflag><doorflag>HIDDEN</doorflag></exit></room>'
               '<room id="2" name="B"><coord x="1" y="3" z="3"/></room></map>')
        with tempfile.TemporaryDirectory() as folder:
            seed = seed_of(xml, folder)
            rooms = mapxml.rooms_of(seed)
            self.assertIs(rooms, mapxml.rooms_of(seed))
            a, b = list(rooms)
            self.assertEqual((a.id, a.server, a.terrain, a.x, a.y, a.z), ("1", "9", "CITY", 1, 2, 3))
            self.assertEqual((a.exits[0].dir, a.exits[0].to, a.exits[0].flags, a.exits[0].doorflags),
                             ("north", ("2",), ("DOOR",), ("HIDDEN",)))
            self.assertEqual((b.exits, b.server), ((), ""))
            self.assertEqual(mapxml.read_map(seed)["1"]["exits"], [("north", ["2"], ["DOOR"])])


if __name__ == "__main__":
    unittest.main()
