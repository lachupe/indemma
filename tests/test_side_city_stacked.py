"""A side is not a town's outer edge where town rooms stand across it at another storey, or over its own cell (a bridge over a street)."""
import unittest

from bake.side_pieces import side_city


def world(rooms, stands=None):
    return {"rooms": {rid: {"x": x, "y": y, "z": z, "terrain": "CITY"} for rid, (x, y, z) in rooms.items()}, "plates": {}, "stands": stands or {}}


class StackedTown(unittest.TestCase):
    def test_town_over_the_cell_across_or_the_own_cell_is_no_outer_side(self):
        w = world({"street": (0, 0, -1), "bridge": (0, 1, 0), "roof": (0, 0, 1), "far": (5, 5, 0)})
        cols = side_city.town_columns(w)
        self.assertTrue(side_city.stacked_town("street", "north", cols))   # a bridge on the cell across, a storey up
        self.assertTrue(side_city.stacked_town("street", "south", cols))   # a room over its own cell
        self.assertFalse(side_city.stacked_town("far", "north", cols))
        self.assertFalse(side_city.stacked_town("roof", "east", cols))     # nothing over or beside the top room

    def test_a_frame_bridge_two_cells_long_stands_over_the_street_below(self):
        # rows as the edge table's frames: (west, south, east, north, storey), cell c spanning [c - 0.5, c + 0.5)
        stands = {"street": (-0.5, -0.5, 0.5, 0.5, -1), "bridge": (-0.5, -1.5, 0.5, 0.5, 0), "lane": (-0.5, 0.5, 0.5, 1.5, 0)}
        cols = side_city.town_columns(world({k: (0, 0, 0) for k in stands}, stands))
        self.assertTrue(side_city.stacked_town("street", "north", cols))   # the lane across, a storey up
        self.assertTrue(side_city.stacked_town("street", "east", cols))    # the bridge over its own cell
        self.assertFalse(side_city.stacked_town("lane", "east", cols))

    def test_same_storey_neighbour_is_not_stacking(self):
        cols = side_city.town_columns(world({"a": (0, 0, 0), "b": (0, 1, 0)}))
        self.assertFalse(side_city.stacked_town("a", "north", cols))       # beside() decides that one


if __name__ == "__main__":
    unittest.main()
