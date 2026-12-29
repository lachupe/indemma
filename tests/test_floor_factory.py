# tier: fast
# guards: src/runtime/rooms/room_attach.gd src/*.gd tests/*.gd tools/*.gd
"""No script but RoomAttach makes a floor material: the floors' two shaders are drawn from RoomAttach.ground_material, which fits
their slots and binds their picture, and no script makes a material of the water floor shaders that no longer exist.

    python3 -m unittest tests.test_floor_factory
"""
import os
import re
import subprocess
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FACTORY = "src/runtime/rooms/room_attach.gd"
FLOOR_SHADERS = ("src/runtime/world/shaders/terrain_floor.gdshader", "src/runtime/world/shaders/terrain_floor_cut.gdshader",
                 "src/runtime/world/shaders/terrain_floor_over.gdshader")


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


class FloorMaterials(unittest.TestCase):
    def test_no_script_but_the_factory_makes_a_floor_material(self):
        names = [re.escape("res://" + path) for path in FLOOR_SHADERS]
        names += [re.escape(read(path + ".uid").strip()) for path in FLOOR_SHADERS]
        loads = re.compile(r'load\(\s*"(%s)"' % "|".join(names))
        made = re.compile(r"(\.shader\s*=(?!=)|set_shader\(|of_shader\(|shaded(_with)?\()\s*(RoomAttach\.)?(LAND(_CUT|_OVER)?_FLOOR\b|floor(_over)?_shader\()")
        listed = subprocess.run(["git", "ls-files", "-z", "--", "src/*.gd", "tests/*.gd", "tools/*.gd"], cwd=ROOT, capture_output=True,
                                check=True).stdout.decode().split("\0")
        found = []
        for rel in filter(None, listed):
            if rel == FACTORY or not os.path.exists(os.path.join(ROOT, rel)):
                continue
            for number, line in enumerate(read(rel).splitlines(), 1):
                if loads.search(line) or made.search(line):
                    found.append("%s:%d: %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "make floor materials with RoomAttach.ground_material")


if __name__ == "__main__":
    unittest.main()
