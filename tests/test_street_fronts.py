import unittest

from tools.street_fronts import OFFSETS, UNIT, Town


def town(rows, houses, exits, profiles, fixed=None):
    cells = {room: (x, y) for y, row in enumerate(reversed(rows)) for x, room in enumerate(row) if room}
    taken = {cell: [room] for room, cell in cells.items()}
    return Town(cells, taken, set(cells) - houses, houses, set(), houses, {room: exits.get(room, []) for room in cells},
                {room: (fixed or {}).get(room, {}) for room in cells}, profiles)


LANE = town([["1", "2", "3"]], {"1", "3"}, {"2": ["west"], "1": ["east"]}, {"2": {"axis": "ns", "centre": 5.0}})


class Fronts(unittest.TestCase):
    def test_both_fronts_stand_up_to_the_lane_and_fill_the_ground_it_gives(self):
        trims = LANE.solved()
        self.assertEqual({side for _, side in trims}, {"west", "east"})
        boxes = LANE.rects(trims)
        self.assertEqual((boxes["1"][2], boxes["3"][0]), (boxes["2"][0], boxes["2"][2]))
        self.assertLess(boxes["2"][2] - boxes["2"][0], UNIT)
        self.assertEqual(LANE.faults(trims), [])

    def test_a_corner_that_only_one_street_gives_up_is_a_fault(self):
        crossing = town([["1", "2"], ["3", "4"]], {"2"}, {}, {})
        kinds = {fault[0] for fault in crossing.faults({("1", "east"): 2, ("4", "north"): 2})}
        self.assertEqual(kinds, {"over"})

    def test_a_door_off_the_middle_of_either_room_is_a_fault(self):
        row = town([["5", "6"], ["1", "2"]], {"1", "5"}, {"1": ["east"], "2": ["west"]}, {})
        self.assertEqual({fault[0] for fault in row.faults({("2", "north"): 2})}, {"door"})

    def test_a_way_to_a_room_that_does_not_move_keeps_its_doorway(self):
        held = town([["1", "2", "3"]], {"1", "3"}, {}, {}, {"2": {"north": (8, 10)}})
        self.assertIn(("side", "2", "north"), held.faults({("2", "west"): 2}))

    def test_sides_are_opposed(self):
        self.assertEqual([sum(step) for step in zip(*OFFSETS.values(), strict=False)], [0, 0])


if __name__ == "__main__":
    unittest.main()
