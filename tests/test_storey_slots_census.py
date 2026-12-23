import unittest

from bake.shared.grid import LEVEL_HEIGHT
from bake.tools import storey_slots_census as census

HOUSE = {"encloses": True, "built": True}
WALL = 4.15


def row(x, storey, floor, sky="roofed"):
    return [float(x), 0.0, 1.0, 1.0, storey, floor, 1.0, "kkkk", sky]


def slots(rows, tops, facts=None):
    return census.slots({"space:t": {"rooms": rows}}, facts or {room: HOUSE for room in rows}, tops)


class StoreySlots(unittest.TestCase):
    def test_a_storey_over_shorter_walls_leaves_a_slot(self):
        found = slots({"1": row(0, 0, 0.0), "2": row(0, 1, 0.0)}, {"1": [(0.0, WALL)]})
        self.assertEqual(list(found), [("space:t", "2")])
        self.assertAlmostEqual(found[("space:t", "2")][0], LEVEL_HEIGHT - WALL)

    def test_a_storey_lifted_by_its_floor_leaves_the_same_slot(self):
        self.assertEqual(list(slots({"1": row(0, 0, 0.0), "2": row(0, 0, LEVEL_HEIGHT)}, {"1": [(0.0, WALL)]})), [("space:t", "2")])

    def test_walls_up_to_the_floor_leave_none(self):
        self.assertEqual(slots({"1": row(0, 0, 0.0), "2": row(0, 1, 0.0)}, {"1": [(0.0, LEVEL_HEIGHT)]}), {})

    def test_rooms_beside_each_other_open_rooms_and_streets_leave_none(self):
        self.assertEqual(slots({"1": row(0, 0, 0.0), "2": row(1, 1, 0.0)}, {"1": [(0.0, WALL)]}), {})
        self.assertEqual(slots({"1": row(0, 0, 0.0), "2": row(0, 1, 0.0, "open")}, {"1": [(0.0, WALL)]}), {})
        rows = {"1": row(0, 0, 0.0), "2": row(0, 1, 0.0)}
        self.assertEqual(slots(rows, {"1": [(0.0, WALL)]}, {"1": {}, "2": HOUSE}), {})

    def test_a_missing_storey_is_no_slot(self):
        self.assertEqual(slots({"1": row(0, 0, 0.0), "2": row(0, 1, LEVEL_HEIGHT)}, {"1": [(0.0, WALL)]}), {})


if __name__ == "__main__":
    unittest.main()
