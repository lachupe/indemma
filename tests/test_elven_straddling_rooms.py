import types
import unittest
from typing import ClassVar

from tools.house_lab import elven_roofs

WHOLE, ASTRIDE, HALL = [0.0, 0.0, 1.0, 1.0], [1.5, 0.0, 1.0, 1.0], [4.0, 0.0, 2.0, 1.0]


def stood(rect: list) -> list:
    return [*rect, 0, 0.0, 1.0, "wwww", "roofed", "city"]


def world(rooms: list[str], text: str = "a house"):
    cluster = {"rooms": rooms, "capped": [False] * len(rooms), "roof": {"culture_around": "elven", "elven_roof": ""}}
    return types.SimpleNamespace(clusters={rooms[0]: cluster}, rooms={}, words=lambda room: (text, ""))


class ElvenStraddlingRooms(unittest.TestCase):
    ROWS: ClassVar[dict] = {"1": stood(WHOLE), "2": stood(ASTRIDE), "3": stood(HALL)}

    def test_a_room_over_two_map_cells_still_gets_its_roof(self):
        buildings = elven_roofs.roofed_rooms(world(["1", "2", "2"]), self.ROWS)
        self.assertEqual(set(buildings), {"1", "2"})
        self.assertEqual(set(elven_roofs.held_in(buildings, self.ROWS, {}, {}, elven_roofs.Names())), {"1", "2"})

    def test_a_hall_larger_than_a_cell_is_left_to_its_own_roof(self):
        self.assertEqual(set(elven_roofs.roofed_rooms(world(["1", "3", "3"]), self.ROWS)), {"1"})


    def test_a_covered_bridge_and_an_outhouse_of_boards_get_no_elven_roof(self):
        rows = {"1": stood(WHOLE), "111186": stood(ASTRIDE), "3": stood(WHOLE)}
        held = world(["1", "111186", "3"])
        held.rooms["3"] = {"kit": "bree_board_blind"}
        self.assertEqual(set(elven_roofs.roofed_rooms(held, rows)), {"1"})


if __name__ == "__main__":
    unittest.main()
