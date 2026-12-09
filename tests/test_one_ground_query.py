# guards: src/shared/map/height/ground_height.gd, src/runtime/ground/cave_room_field.gd
"""One ground under a point of a room (FIX.792): GroundHeight.in_room() reads a cave shell's own floor itself. A second query beside it
(CaveRoomField.height_in(), removed 2026-12-02) let placement stand things on the shell floor while tests read the flat grid: three
reds in one night (a lamp, a stair's foot, 30 mobs). Nothing in the tree may call it again."""
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent


class OneGroundQuery(unittest.TestCase):
    def test_no_second_ground_query(self):
        found = []
        for folder in ("src", "tests", "tools", "scenes"):
            for path in (ROOT / folder).rglob("*.gd"):
                for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                    if "CaveRoomField.height_in(" in line or "static func height_in(room" in line:
                        found.append(f"{path.relative_to(ROOT)}:{number}")
        self.assertEqual(found, [], "read the ground through GroundHeight.in_room(), the one query")


if __name__ == "__main__":
    unittest.main()
