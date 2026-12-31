from __future__ import annotations

import json
import unittest

from tools.house_lab import plain_lids, room_roofs


class RoomRoofs(unittest.TestCase):
    def test_the_stored_roofs_are_what_the_generator_builds(self) -> None:
        stored = json.loads(room_roofs.OUT.read_text(encoding="utf-8"))["crowns"]
        for room, plan in json.loads(json.dumps(room_roofs.build())).items():
            with self.subTest(room):
                self.assertEqual(stored[room], plan)

    def test_the_dome_closes_over_its_room_and_rests_on_its_walls(self) -> None:
        spans = [plain_lids.extent(row) for row in room_roofs.dome()]
        low, high = ([end(span[side][i] for span in spans) for i in range(3)] for side, end in ((0, min), (1, max)))
        self.assertAlmostEqual(low[1], room_roofs.WALL_TOP)
        self.assertGreater(high[1], room_roofs.WALL_TOP + room_roofs.RISE)
        self.assertGreaterEqual(high[0] - low[0], 2 * room_roofs.HALF)
        self.assertLess(high[0] - low[0], 2 * room_roofs.HALF + 1.0)

    def test_a_room_asked_for_alone_has_its_own_lid(self) -> None:
        roofs = json.loads((room_roofs.ROOT / plain_lids.OUT).read_text(encoding="utf-8"))["roofs"]
        for room in plain_lids.ALONE:
            self.assertEqual(list(roofs[room]["at"]), [room])


if __name__ == "__main__":
    unittest.main()
