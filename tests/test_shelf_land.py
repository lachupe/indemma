"""107789 On a Flat Shelf of Rock (the user, 2026-10-25: "Something is off with this room too. Floor is flat, this is not even a
miniature"): a room set off the cells by half a cell (MAPEDIT.64's hand position) stood on a plinth of its own beside the land, because
the bake owned one of the two cells its rect straddles and the client rounded it into the other (GroundHeight.land_holds()).

- bake/surface_outputs.rect_cells(): every cell a rect lies over, both of a half-cell straddle; a rect of whole cells its own cells;
- bake/surface_plates.class_of(): a hill room named a shelf is rock ("Nothing grows on the windswept rock");
- side_facts.SAYS_DOWN: a plateau's "steep edges" fall away (way down).

    python3 -m unittest tests.test_shelf_land
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.inputs.rect_points import rect_cells  # noqa: E402
from bake.surface.surface_plates import class_of  # noqa: E402
from bake.side_plan import side_facts  # noqa: E402


class ShelfLand(unittest.TestCase):
    def test_rect_cells(self):
        self.assertEqual(rect_cells((544.5, -76.5, 1.0, 1.0)), ([545], [-76]))            # a whole cell
        self.assertEqual(rect_cells((543.5, -76.5, 2.0, 1.0)), ([544, 545], [-76]))       # two whole cells
        self.assertEqual(rect_cells((544.5, -76.0, 1.0, 1.0)), ([545], [-76, -75]))       # 107789: half a cell off, both cells
        self.assertEqual(rect_cells((544.0, -75.25, 1.0, 0.5)), ([544, 545], [-75]))      # 107788's half-deep strip

    def test_shelf_is_rock(self):
        self.assertEqual(class_of({"terrain": "HILLS", "name": "On a Flat Shelf of Rock"}, {}), "rock")
        self.assertEqual(class_of({"terrain": "HILLS", "name": "Windswept Hills"}, {}), "hills")

    def test_a_built_room_carved_from_the_rock_is_rock(self):
        # FIX.627: Durin's Tower 38004 on Zirakzigil's summit seat, between the falls either side: its drop is the mountain's face
        self.assertEqual(class_of({"terrain": "INDOORS", "name": "Durin's Tower",
                                   "desc": "Carved from the living rock of Zirakzigil, this small tower has stood"}, {}), "rock")
        self.assertEqual(class_of({"terrain": "INDOORS", "name": "A Small Tower", "desc": "A stone stair winds up the wall."}, {}), "city")
        self.assertEqual(class_of({"terrain": "INDOORS", "name": "A Hall"}, {}), "city", "no words: built")

    def test_edges_fall_away(self):
        self.assertEqual(side_facts.way_of("This plateau is encircled by steep edges on three sides.", "", None, None), "down")


if __name__ == "__main__":
    unittest.main()
