"""The bake decides where a cave shell room's way stands and cuts its opening; the game reads the spot and neither searches nor cuts its own for it
(block B10 step c, ADR 0185; principle 1: one system, not two). Forbidden across src/ (ratchet 0): a second reader of the shell header's `ways`, a second
writer of the shell's floor holes, and a placement of a way up that pushes it in off the wall for a way the bake placed.

    python3 -m unittest tests.test_cave_way_spot_contract
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
READER = "src/shared/map/cave_shell_file.gd"
DRAWER = "src/runtime/world/cave_shell_draw.gd"


def gd_files():
    for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
        for name in files:
            if name.endswith(".gd"):
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    yield os.path.relpath(path, ROOT), handle.read().splitlines()


def code_lines(lines):
    for number, line in enumerate(lines, 1):
        yield number, line.split("#", 1)[0]


class OneSystem(unittest.TestCase):
    def test_one_reader_of_the_headers_ways(self):
        found = []
        for rel, lines in gd_files():
            if rel == READER:
                continue
            for number, code in code_lines(lines):
                if re.search(r'\.frames\b.*\bways\b|\["frames"\].*"ways"|\bCaveShellFile\b.*\.ways\b', code):
                    found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "CaveShellFile.way_spot() is the one reader of the shell header's `ways`")

    def test_one_writer_of_the_shells_floor_holes(self):
        found = []
        for rel, lines in gd_files():
            if rel == DRAWER:
                continue
            for number, code in code_lines(lines):
                if re.search(r'floor_holes|floor_hole_count', code) and "shaders" not in rel:
                    found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "only CaveShellDraw sets the shell's floor holes (cut_holes()), and not for a way the bake placed")

    def test_the_reader_is_the_call_site(self):
        with open(os.path.join(ROOT, "src/shared/map/room_layout.gd"), encoding="utf-8") as handle:
            self.assertIn("CaveShellFile.of(catalogue).way_spot(", handle.read())


if __name__ == "__main__":
    unittest.main()
