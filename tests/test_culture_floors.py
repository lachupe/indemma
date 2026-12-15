"""FEAT.313: a people's paved floor is one table (CultureFloors.LOOKS), read through look_of(); no per-culture floor branch elsewhere."""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD = re.compile(r"elven_floor\b|dress_elven")


def sources():
    for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
        for name in files:
            if name.endswith((".gd", ".gdshader", ".gdshaderinc")):
                yield os.path.join(base, name)


class CultureFloorsContract(unittest.TestCase):
    def test_no_elven_only_floor_path(self):
        found = [p for p in sources() if OLD.search(open(p, encoding="utf-8").read())]
        self.assertEqual(found, [], "the elven-only floor path is gone: one table, CultureFloors")

    def test_no_culture_branch_in_room_materials(self):
        text = open(os.path.join(ROOT, "src/runtime/rooms/room_materials.gd"), encoding="utf-8").read()
        self.assertIsNone(re.search(r"view\.culture\s*(==|!=)", text), "a floor look by culture is CultureFloors.look_of()")

    def test_border_uniform_set_only_in_culture_floor_path(self):
        setters = [p for p in sources() if '"floor_walls"' in open(p, encoding="utf-8").read()]
        self.assertEqual([os.path.basename(p) for p in setters], ["room_materials.gd"])


if __name__ == "__main__":
    unittest.main()
