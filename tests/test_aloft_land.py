import unittest
from unittest import mock

import numpy as np

from bake.land import fine, fine_stage, land_lay
from bake.shared.grid import fine_points

BOX = {"west": 0, "east": 5, "south": 0, "north": 5}

ROOMS = {
    "garden": {"x": 2, "y": 2, "z": 0, "terrain": "FIELD", "name": "Garden", "desc": "", "exits": [("up", ["branch"], [])]},
    "branch": {"x": 2, "y": 3, "z": 0, "terrain": "FOREST", "name": "On a Branch", "desc": "", "exits": [("down", ["garden"], [])]},
}


def cell(x, y):
    return (x - 0.5, y - 0.5, 1.0, 1.0)


def spec(key, rect, f, aloft=False, exits=None):
    return {"id": key, "rect": rect, "f": f, "words": False, "exits": exits or {}, "aloft": aloft}


def stamp(specs, coarse):
    grid, info, _ = fine.fine_field(BOX, coarse, 2, None, specs, 0.0)
    return grid.astype(np.float32), info


def under(grid, rect):
    i0, i1, j0, j1 = fine_points(rect, BOX)
    return grid[j0:j1, i0:i1]


def hill_to_the_north():
    coarse = np.zeros((12, 12), np.float32)
    for row in range(12):
        coarse[row, :] = 2.0 * (11 - row) / 11.0
    return coarse


class TheLandUnderADeck(unittest.TestCase):
    def test_the_garden_ground_stands_under_the_deck(self):
        flat = np.zeros((12, 12), np.float32)
        specs = [spec("garden", cell(2, 2), 0.0), spec("branch", cell(2, 3), 5.0, aloft=True)]
        grid, info = stamp(specs, flat)
        self.assertTrue(np.all(under(grid, cell(2, 3)) == 0.0))
        self.assertEqual(info["branch"]["floor"], 5.0)
        self.assertEqual(info["garden"]["sides"], "FFFF")

    def test_a_room_that_is_not_aloft_still_raises_its_cell(self):
        flat = np.zeros((12, 12), np.float32)
        grid, _ = stamp([spec("garden", cell(2, 2), 0.0), spec("branch", cell(2, 3), 5.0)], flat)
        self.assertGreater(under(grid, cell(2, 3)).max(), 4.9)

    def test_the_deck_keeps_its_row_and_core(self):
        flat = np.zeros((12, 12), np.float32)
        _, info = stamp([spec("branch", cell(2, 3), 5.02, aloft=True)], flat)
        i0, i1, j0, j1 = fine_points(cell(2, 3), BOX)
        self.assertAlmostEqual(info["branch"]["floor"], 5.02, places=5)
        self.assertEqual((info["branch"]["sides"], info["branch"]["core"], info["branch"]["inset"]), ("FFFF", [i0, i1, j0, j1], [0, 0, 0, 0]))

    def test_on_a_slope_the_ground_is_the_land_round_it_not_zero(self):
        coarse = hill_to_the_north()
        specs = [spec("garden", cell(2, 2), float(coarse[7:9, 4:6].mean())), spec("branch", cell(2, 3), 7.0, aloft=True)]
        grid, _ = stamp(specs, coarse)
        ground = under(grid, cell(2, 3))
        self.assertGreater(ground.min(), 0.5)
        self.assertLess(ground.max(), 2.0)

    def test_a_tree_room_with_no_ground_neighbour_stands_on_the_land_that_is_there(self):
        coarse = np.full((12, 12), 3.0, np.float32)
        grid, info = stamp([spec("lone", cell(4, 4), 9.0, aloft=True)], coarse)
        self.assertTrue(np.all(under(grid, cell(4, 4)) == 3.0))
        self.assertEqual(info["lone"]["floor"], 9.0)

    def test_no_band_of_the_garden_climbs_to_the_deck(self):
        flat = np.zeros((12, 12), np.float32)
        with_deck, _ = stamp([spec("garden", cell(2, 2), 0.0), spec("branch", cell(2, 3), 5.0, aloft=True)], flat)
        alone, _ = stamp([spec("garden", cell(2, 2), 0.0)], flat)
        self.assertTrue(np.array_equal(with_deck, alone))

    def test_the_ways_still_meet_both_ends(self):
        flat = np.zeros((12, 12), np.float32)
        exits = {"north": {"branch": False}}
        specs = [spec("garden", cell(2, 2), 0.0, exits=exits), spec("branch", cell(2, 3), 5.0, aloft=True, exits={"south": {"garden": False}})]
        grid, info = stamp(specs, flat)
        self.assertEqual((info["garden"]["floor"], info["branch"]["floor"]), (0.0, 5.0))
        core = info["garden"]["core"]
        self.assertTrue(np.all(grid[core[2]:core[3], core[0]:core[1]] == 0.0))


class TheFloorOfARoomUpATree(unittest.TestCase):
    def stamped(self, aloft):
        rows = width = 12
        surface = np.full(rows * width, 0.0, np.float32)
        height = {"garden": 0.0, "branch": 5.0}
        laid = {j * width + i: 0.0 for j in range(rows) for i in range(width)}
        solved = {"hand": False, "floors_only": False, "aloft": aloft}
        with mock.patch("bake.shared.common.log", return_value=None):
            return fine_stage.fine_stamp(ROOMS, height, laid, surface, np.zeros((rows, width), np.float32), set(), {}, BOX, 2, width, rows, 0.0, None, None, solved)

    def test_a_room_up_a_tree_keeps_its_solved_floor_and_owns_no_land(self):
        state = self.stamped(["branch"])
        floors = {s["id"]: s["f"] for s in state["specs"]}
        self.assertEqual(floors["branch"], 5.0)
        self.assertEqual(floors["garden"], 0.0)
        self.assertTrue(np.all(under(np.asarray(state["fine"], np.float32), cell(2, 3)) == 0.0))

    def test_without_the_mark_the_room_is_land_at_its_floor(self):
        state = self.stamped([])
        self.assertGreater(under(np.asarray(state["fine"], np.float32), cell(2, 3)).max(), 4.9)


class TheCoarseLand(unittest.TestCase):
    def laid(self, aloft):
        from tests.test_land_lay import Grid, Small
        rooms = {
            "1": {"x": 3, "y": 3, "z": 0, "terrain": "FIELD", "name": "Garden", "exits": []},
            "2": {"x": 3, "y": 4, "z": 0, "terrain": "FIELD", "name": "On a Branch", "exits": []},
        }
        side, texels = 8, 2
        inputs = land_lay.LandInputs(
            rooms=rooms, body={"1", "2"}, left_out=set(), spaces={}, spaces_source={}, paths=[], shaping={"FIELD"},
            box={"west": 0, "east": side - 1, "south": 0, "north": side - 1}, texels=texels, width=side * texels, rows=side * texels,
            prior=[1.0] * (side * side * texels * texels), blend_rooms=4, follow_rooms=1, follow_share=0.97, grid=Grid(), small=Small(),
            sea=16, curve=[[0, 0], [40, 14], [90, 54], [240, 294]], aloft=frozenset(aloft))
        return land_lay.laid(inputs, {"1": 0.0, "2": 5.0}, {})[0]

    def test_a_room_up_a_tree_lays_no_height_on_the_coarse_land(self):
        self.assertEqual(max(self.laid(["2"]).values()), 0.0)
        self.assertEqual(max(self.laid([]).values()), 5.0)


if __name__ == "__main__":
    unittest.main()
