"""FIX.442: a room moved into a local space (an instance) leaves ordinary land behind, never a hollow nor a side with no pieces.

The one rule (bake/inputs/spaces.py vacated_cells()) on a made-up map, and what each pass reads of it: the land lays a vacated cell at its
neighbours' level (vacated_levels(), world_bake laid()), the planes stage holds it so no neighbour's drop digs into it (cells_mask(),
bake/planes/planes_region.py), and the side pass lays a course facing it on that land rather than leaving the side `emptied` (bake/side_pieces/side_pieces.py).

    python3 -m unittest tests.test_vacated_cells
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake.layout_py import map_layout as ml
from bake.inputs.spaces import vacated_cells, vacated_levels, cells_mask  # noqa: E402


def room(x, y, z=0):
    return {"x": x, "y": y, "z": z}


def space(rooms, footprint=()):
    return {"rooms": set(rooms), "footprint": list(footprint)}


class Rule(unittest.TestCase):
    def test_a_street_rising_to_a_neighbour_needs_its_headroom(self):
        layout = mock.Mock()
        cell = ml.Vector3i(2, 1, 0)
        layout.frames.cells = {"town": {ml.Vector3i(2, 1, -1): ["foot"], ml.Vector3i(2, 0, 0): ["top"]}}
        layout.rooms = {"foot": {"fields": {"terrain": ["CITY"]}, "exits": {"up": {"flags": ["EXIT"], "outgoing": ["top"]}}},
                        "top": {"fields": {"terrain": ["ROAD"]}}}
        self.assertTrue(ml.street_ascent(layout, "town", cell))
        self.assertFalse(ml.street_ascent(layout, "other", cell))
        layout.rooms["top"]["fields"]["terrain"] = ["INDOORS"]
        self.assertFalse(ml.street_ascent(layout, "town", cell))
        layout.rooms["top"]["fields"]["terrain"] = ["CITY"]
        layout.rooms["foot"]["exits"].clear()
        self.assertFalse(ml.street_ascent(layout, "town", cell))

    """A 3 x 3 block of the land's rooms; the middle one ("m") moved into an instance."""

    def world(self):
        rooms = {"r%d%d" % (x, y): room(x, y) for x in range(3) for y in range(3) if (x, y) != (1, 1)}
        rooms["m"] = room(1, 1)
        return rooms

    def test_a_room_moved_into_a_space_vacates_its_cell(self):
        self.assertEqual(vacated_cells(self.world(), {"s": space({"m"})}), {(1, 1): ["m"]})

    def test_a_cell_a_room_of_the_land_takes_is_not_vacated_a_footprint_one_is(self):
        rooms = self.world()
        rooms["w"] = dict(room(1, 1))                 # a room of the land drawn on the cell (a hand's position)
        self.assertEqual(vacated_cells(rooms, {"s": space({"m"})}), {})
        # the entrance model's footprint over the cell: still the cell's plain land (its level the footprint's, laid first)
        self.assertEqual(vacated_cells(self.world(), {"s": space({"m"}, [(1, 1, 0)])}), {(1, 1): ["m"]})

    def test_a_realised_room_or_one_off_storey_0_or_away_from_the_land_vacates_nothing(self):
        self.assertEqual(vacated_cells(self.world(), {"s": space({"m"})}, {"m": (0.5, 0.5, 1.0, 1.0, 0)}), {})
        rooms = self.world()
        rooms["m"]["z"] = -1
        self.assertEqual(vacated_cells(rooms, {"s": space({"m"})}), {})
        far = {"a": room(0, 0), "m": room(9, 9)}      # a dungeon MMapper draws in empty land: the land there is its own
        self.assertEqual(vacated_cells(far, {"s": space({"m"})}), {})

    def test_the_land_lays_a_vacated_cell_at_its_neighbours_level_not_in_a_hollow(self):
        floors = {(x, y): [6.0 if y == 0 else 8.0] for x in range(3) for y in range(3) if (x, y) != (1, 1)}
        floors[(1, 1)] = []
        levels = vacated_levels({(1, 1)}, floors, lambda cell: [7.5], 4.6)
        lowest = min(v for vs in floors.values() for v in vs)
        self.assertGreaterEqual(levels[(1, 1)], lowest)
        self.assertAlmostEqual(levels[(1, 1)], (3 * 6.0 + 5 * 8.0) / 8)
        # far off the land the rooms shape there (more than a storey): seated on that land, as a footprint is
        self.assertEqual(vacated_levels({(1, 1)}, floors, lambda cell: [-20.0], 4.6), {(1, 1): -20.0})
        self.assertEqual(vacated_levels({(5, 5)}, floors, lambda cell: [0.0], 4.6), {})

    def test_the_planes_hold_the_vacated_points_no_stand_owns(self):
        xs = np.arange(-0.4375, 2.5, 0.125)
        ex, ny = np.meshgrid(xs, xs)
        owner = np.full(ex.shape, -1)
        owner[np.floor(ex + 0.5) == 2] = 7          # a neighbour's stand reaching over the cell's east edge keeps its points
        mask = cells_mask({(1, 1)}, ex, ny, owner)
        cell = (np.floor(ex + 0.5) == 1) & (np.floor(ny + 0.5) == 1)
        self.assertTrue((mask == cell).all())
        self.assertFalse(cells_mask(set(), ex, ny, owner).any())


class Pits(unittest.TestCase):
    """A neighbour's drop dug beside a held vacated cell, its way out closed by a later pass (the banks, the side land), leaves no unsaid
    hollow: the planes join fills pits again after those passes (bake/land/pits.py fill() with the passes' held points, tools/planes_join.py)."""

    def test_a_drop_beside_a_held_cell_leaves_no_unsaid_hollow(self):
        from bake.land import pits
        per, box = 8, {"west": 0, "east": 6, "south": 0, "north": 6}
        n = 7 * per
        xs = (np.arange(n) + 0.5) / per - 0.5
        X, Y = np.meshgrid(xs, 6.5 - (np.arange(n) + 0.5) / per)
        land = np.full((n, n), 10.0, np.float32)
        held = (np.abs(X - 3.0) <= 0.5) & (np.abs(Y - 3.0) <= 0.5)             # the vacated cell (3, 3), held at its land
        drop = (np.abs(Y - 3.0) < 0.15) & (X < 2.45)                            # a drop's tail dug 5 deep up to it, draining west
        land[drop] -= 5.0
        plates = {k: {"c": list(c), "f": 10.0, "tilt": [0.0, 0.0], "rim": [3.0] * 32} for k, c in
                  {"s": (3, 2), "n": (3, 4), "e": (4, 3)}.items()}
        cells = {(3, 2), (3, 4), (3, 3), (4, 3)}
        mask = lambda: pits.held_mask(land.shape, box, plates, ()) | held
        self.assertEqual(pits.hollows(land, box, cells, mask()), [])            # open: the drop runs out
        land[drop & (X > 1.2) & (X < 1.6)] = 10.0                              # a later pass closes its west rim
        self.assertTrue(pits.hollows(land, box, cells, mask()))                 # a closed pit no room asked for
        before = land.copy()
        pits.fill(land, box, plates, (), None, (), per, keep=held)
        self.assertEqual(pits.hollows(land, box, cells, mask()), [])
        self.assertTrue((land[held] == before[held]).all())                     # the held cell stays as laid


class Sides(unittest.TestCase):
    """A room's closed side facing a vacated cell whose pieces all fell on its own half (water, footing) is laid on the cell's land."""

    def lay(self, vacated):
        from test_side_pieces import ditched, pw, closed, flat_ground, room as side_room, sc, sp
        rooms = {"h": side_room(0, 0)}
        edges = [closed("h", "north")]
        world = pw.make_world(rooms)
        world["plates"], world["vacated"] = {}, vacated
        with ditched():
            composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        line = 0.5 * sp.CELL

        def stand(ground, ps, on_cut=False, fell=None, steep=False, side=None):         # nothing stands on the side's own band: only the land well past the line holds a piece
            kept = [p for p in ps if p.y >= line + 3.0]
            if fell is not None:
                fell.extend(p for p in ps if p.y < line + 3.0)
            return kept, len(ps) - len(kept)
        with mock.patch.object(sp, "stand", stand), mock.patch.object(sp, "close_side", lambda g, rng, main, ps, *a: (ps, 0.0)):
            return sp.run(world, edges, doc, flat_ground(), (), ())

    def test_a_side_facing_a_vacated_cell_is_laid_never_emptied(self):
        result = self.lay({(0, 1)})
        self.assertNotIn("h:north|", result["why"])
        self.assertTrue(result["pieces"]["h:north|"])
        self.assertTrue(all(p.y >= 0.5 * 16.0 + 1.0 - 1e-6 for p in result["pieces"]["h:north|"]))

    def test_elsewhere_a_side_whose_pieces_all_fell_is_still_named(self):
        self.assertEqual(self.lay({(0, -1)})["why"].get("h:north|"), "emptied")


if __name__ == "__main__":
    unittest.main()
