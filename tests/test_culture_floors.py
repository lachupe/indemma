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

    def test_dwarven_has_both_floors(self):
        text = open(os.path.join(ROOT, "src/runtime/rooms/culture_floors.gd"), encoding="utf-8").read()
        self.assertIn('"grand"', text)
        self.assertIn('"common"', text)

    def test_table_has_both_peoples(self):
        text = open(os.path.join(ROOT, "src/runtime/rooms/culture_floors.gd"), encoding="utf-8").read()
        for culture in ("elven", "dwarven"):
            self.assertIn('"%s": {' % culture, text)

    # FEAT.317: the grand floor's border course runs along the room's exit-less sides, set only through the culture-floor path.
    def _materials(self):
        return open(os.path.join(ROOT, "src/runtime/rooms/room_materials.gd"), encoding="utf-8").read()

    def test_border_uniform_set_only_in_culture_floor_path(self):
        setters = [p for p in sources() if '"floor_walls"' in open(p, encoding="utf-8").read()]
        self.assertEqual([os.path.basename(p) for p in setters], ["room_materials.gd"])
        text = self._materials()
        body = text[text.index("static func dress_culture_floor"):]
        body = body[:body.index("\nstatic func ", 10)]
        self.assertEqual(text.count('"floor_walls"'), 1)
        self.assertIn('"floor_walls"', body)
        # a room with no look of its own (common, elven, anything else) returns before the uniform is set
        self.assertLess(body.index("look == 0"), body.index('"floor_walls"'))

    def test_border_sides_are_the_exitless_sides(self):
        text = self._materials()
        body = text[text.index("static func closed_sides"):]
        body = body[:body.index("\nstatic func ", 10)]
        self.assertIn("exits_of(id)", body)
        self.assertIn("exits.has(Grid.SIDES[side])", body)
        self.assertNotIn("RoomSides.walled", text, "one rule: the border follows the exits, not who draws the wall")
        self.assertNotIn("walled_sides", text)


if __name__ == "__main__":
    unittest.main()
