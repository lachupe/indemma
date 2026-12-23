import unittest

from tools.street_fronts import LONGEST, OFFSETS, UNIT, Town, spec_of, undo


def town(rows, houses, exits, profiles, fixed=None, held=frozenset()):
    cells = {room: (x, y) for y, row in enumerate(reversed(rows)) for x, room in enumerate(row) if room}
    taken = {cell: [room] for room, cell in cells.items()}
    return Town(cells, taken, set(cells) - houses, houses, set(), {room: exits.get(room, []) for room in cells},
                {room: (fixed or {}).get(room, {}) for room in cells}, profiles, held)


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

    def test_a_way_needs_the_two_rooms_to_share_a_doorway(self):
        row = town([["5", "6"], ["1", "2"], ["7", "8"]], {"5", "6", "7", "8"}, {"1": ["east"], "2": ["west"]}, {})
        self.assertEqual(row.faults({("2", "north"): 4}), [])
        self.assertEqual(row.faults({("2", "north"): 4, ("1", "south"): 4}), [("side", "1", "east"), ("side", "2", "west")])

    def test_a_way_to_a_room_that_does_not_move_keeps_its_doorway(self):
        held = town([["1", "2", "3"]], {"1", "3"}, {}, {}, {"2": {"north": (8, 10)}})
        self.assertIn(("side", "2", "north"), held.faults({("2", "west"): 2}))

    def test_a_side_that_carries_a_fence_stays_where_it_is(self):
        fenced = town([["1", "2", "3"]], {"1", "3"}, {}, {"2": {"axis": "ns", "centre": 5.0}}, held=frozenset({("2", "west")}))
        self.assertEqual({side for _, side in fenced.solved()}, {"east"})

    def test_no_house_grows_longer_than_the_longest(self):
        row = town([["1", "2", "3", "4", "5"]], {"1", "3", "5"}, {}, {room: {"axis": "ns", "centre": 5.0} for room in "24"})
        self.assertLessEqual(max(box[2] - box[0] for box in row.rects(row.solved()).values()), LONGEST)

    def test_only_a_house_front_narrows_a_lane(self):
        beside = town([["1", "2", "3"]], {"1"}, {}, {"2": {"axis": "ns", "centre": 5.0}})
        width = {side: beside.widths(trims, beside.rects(trims))[0][2] for side in ("west", "east") for trims in [{("2", side): 2}]}
        self.assertEqual(width, {"west": UNIT - 2, "east": UNIT})

    def test_a_lane_is_no_narrower_than_asked(self):
        self.assertLess(LANE.cost({("2", "west"): 4}), LANE.cost({("2", "west"): 4, ("2", "east"): 2}))
        box = LANE.rects(LANE.solved())["2"]
        self.assertEqual(box[2] - box[0], UNIT // 2)

    def test_no_edge_moves_that_narrows_nothing(self):
        self.assertEqual(sum(LANE.settled({("2", "west"): 4, ("2", "east"): 3}).values()), UNIT // 2)
        self.assertEqual(town([["1", "2", "3"]], set(), {}, {}).settled({("2", "west"): 2}), {})

    def test_undoing_a_row_names_the_older_ticket_that_put_the_room_there(self):
        older = {("1", "space:x", 0.0, 0.0): "FIX.52"}
        self.assertIn("set `at` back to [0, 0], where FIX.52 put this room", undo(LANE, older, "space:x", "1"))
        self.assertEqual(undo(LANE, older, "space:x", "3"), "Undo: drop this line and its size")
        rows = spec_of(LANE, {("2", "west"): 2}, "space:x", "x", older)["rooms"]
        self.assertEqual(["FIX.52" in row["evidence"] for row in rows], [True, False])

    def test_sides_are_opposed(self):
        self.assertEqual([sum(step) for step in zip(*OFFSETS.values(), strict=False)], [0, 0])


if __name__ == "__main__":
    unittest.main()
