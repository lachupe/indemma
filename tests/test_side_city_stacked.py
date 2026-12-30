"""A side is not a town's outer edge where town rooms stand across it at another storey, or over its own cell (a bridge over a street)."""
import unittest

from bake.side_pieces import side_city


def world(rooms, stands=None):
    return {"rooms": {rid: {"x": x, "y": y, "z": z, "terrain": "CITY"} for rid, (x, y, z) in rooms.items()}, "plates": {}, "stands": stands or {}}


class StackedTown(unittest.TestCase):
    def test_town_over_the_cell_across_or_the_own_cell_is_no_outer_side(self):
        w = world({"street": (0, 0, -1), "bridge": (0, 1, 0), "roof": (0, 0, 1), "far": (5, 5, 0)})
        cols = side_city.town_columns(w)
        self.assertTrue(side_city.stacked_town("street", "north", cols))
        self.assertTrue(side_city.stacked_town("street", "south", cols))
        self.assertFalse(side_city.stacked_town("far", "north", cols))
        self.assertFalse(side_city.stacked_town("roof", "east", cols))

    def test_a_frame_bridge_two_cells_long_stands_over_the_street_below(self):
        stands = {"street": (-0.5, -0.5, 0.5, 0.5, -1), "bridge": (-0.5, -1.5, 0.5, 0.5, 0), "lane": (-0.5, 0.5, 0.5, 1.5, 0)}
        cols = side_city.town_columns(world({k: (0, 0, 0) for k in stands}, stands))
        self.assertTrue(side_city.stacked_town("street", "north", cols))
        self.assertTrue(side_city.stacked_town("street", "east", cols))
        self.assertFalse(side_city.stacked_town("lane", "east", cols))

    def test_adjacent_half_rooms_share_a_cell_but_only_the_facing_side_is_stacked(self):
        stands = {"lane": (-0.5, -0.5, 0, 0.5, 0), "walk": (0, -0.5, 0.5, 0.5, 1)}
        w = world({rid: (0, 0, 0) for rid in stands}, stands)
        edges = [{"key": side, "a": "lane", "dir_a": side} for side in ("north", "south", "east", "west")]
        self.assertEqual(set(side_city.outer_faces(w, edges)), {"north", "south", "west"})
        self.assertTrue(side_city.stacked_town("walk", "west", side_city.town_columns(w)))

    def test_lower_half_room_ends_where_the_upper_rooms_probe_begins(self):
        stands = {"lane": (-0.5, -0.5, 0.5, 0, 0), "walk": (-0.5, -0.5, 0.5, 0, 1)}
        cols = side_city.town_columns(world({rid: (0, 0, 0) for rid in stands}, stands))
        self.assertFalse(side_city.stacked_town("walk", "north", cols))
        self.assertTrue(side_city.stacked_town("lane", "north", cols))

    def test_same_storey_neighbour_is_not_stacking(self):
        cols = side_city.town_columns(world({"a": (0, 0, 0), "b": (0, 1, 0)}))
        self.assertFalse(side_city.stacked_town("a", "north", cols))


if __name__ == "__main__":
    unittest.main()
