"""FEAT.939: verify refuses a model named as the floor of a room whose ground the land draws (checks.verify_model_floors)."""
import unittest
from unittest import mock

from bake.verification import checks


class ModelFloors(unittest.TestCase):
    def said(self, rows, land):
        world = mock.Mock(**{"world.return_value": {"surface": {"document": "d"}}, "surface.return_value": {"sockets": {"floor": rows}},
                             "layout_grounds.return_value": ([], set(land))})
        out = []
        with mock.patch.object(checks, "_as_world", return_value=world):
            checks.verify_model_floors(world, lambda good, text, *_rest: out.append((bool(good), text)))
        return out[0]

    def test_a_room_the_land_draws_is_named(self):
        good, text = self.said([{"id": "gem.stair", "drawn": True, "floor_of": ["7", "8"]}], ["8"])
        self.assertFalse(good)
        self.assertIn("gem.stair 8", text)

    def test_a_room_with_its_own_floor_a_model_not_drawn_and_a_row_without_floors_pass(self):
        for row in ({"drawn": True, "floor_of": ["7"]}, {"drawn": False, "floor_of": ["8"]}, {"drawn": True}):
            self.assertTrue(self.said([{"id": "gem.stair", **row}], ["8"])[0])


if __name__ == "__main__":
    unittest.main()
