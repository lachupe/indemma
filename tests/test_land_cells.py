"""The cell facts (bake/land_cells.py, FEAT.586): a cell is sea when the mean blue of its classes texels reaches the sea's cut, land when
the drawn land at its middle is over 0.5; a cell outside the box is neither. The edge step's bank, land and sea questions are answered
from the land folder (bake/edge_land/answers.py).

    python3 -m unittest tests.test_land_cells
"""
import os
import sys
import tempfile
import unittest

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from land_folder import write_land  # noqa: E402
from bake import land_codecs  # noqa: E402
from bake.edge_land import answers  # noqa: E402
from bake.land_cells import LandCells, NoLand  # noqa: E402

BOX = (0, 4, -1, 1)


class Cells(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def land(self, **kw):
        return LandCells(write_land(os.path.join(self.tmp.name, "land"), BOX, **kw))

    def test_sea_is_the_mean_of_the_cells_texels_at_the_cut(self):
        sea = round(land_codecs.READ_SEA * 255)
        cells = self.land(water={(0, 0): 255, (1, 0): [255, 255, 255, 0], (2, 0): [sea + 1] * 4, (3, 0): [sea - 2] * 4, (4, 1): 200})
        said = cells.sea(np.array([0, 1, 2, 3, 4, 0]), np.array([0, 0, 0, 0, 1, 1]))
        self.assertEqual(said.tolist(), [True, False, True, False, False, False])

    def test_land_is_the_drawn_land_over_half(self):
        cells = self.land(heights={(1, 0): 3.0, (2, 0): 0.25, (3, 1): 0.75})
        self.assertEqual(cells.land(np.array([1, 2, 3, 0]), np.array([0, 0, 1, -1])).tolist(), [True, False, True, False])

    def test_outside_the_box_is_neither(self):
        cells = self.land(heights={(4, 1): 9.0}, water={(4, 1): 255})
        self.assertEqual(cells.land(np.array([5, -1]), np.array([1, 0])).tolist(), [False, False])
        self.assertEqual(cells.sea(np.array([5, 0]), np.array([1, 2])).tolist(), [False, False])

    def test_a_folder_without_fine_land_is_refused(self):
        folder = os.path.join(self.tmp.name, "bare")
        os.makedirs(folder)
        with open(os.path.join(folder, "world.json"), "w") as handle:
            handle.write('{"box": {"west": 0, "east": 1, "south": 0, "north": 1}}')
        with self.assertRaises(NoLand):
            LandCells(folder)


class Answers(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.folder = write_land(os.path.join(self.tmp.name, "land"), BOX, heights={(2, 0): 2.0}, water={(3, 0): 255},
                                 banks={"7": {"e": "cut"}, "9": {"w": "bar"}})

    def test_a_bank_is_the_rooms_own_row_else_a_neighbours_back_row(self):
        said = answers.of_land(["bank|7|2|9", "bank|8|2|9,7", "bank|8|0|9", "bank|8|1|"], self.folder)
        self.assertEqual(said, {"bank|7|2|9": "cut", "bank|8|2|9,7": "bar", "bank|8|0|9": "", "bank|8|1|": ""})

    def test_land_and_sea_name_their_cell(self):
        said = answers.of_land(["land|1|2|2,0", "land|1|2|3,0", "sea|1|2|3,0", "sea|1|2|2,0"], self.folder)
        self.assertEqual(said, {"land|1|2|2,0": True, "land|1|2|3,0": False, "sea|1|2|3,0": True, "sea|1|2|2,0": False})

    def test_a_face_or_an_unknown_question_is_not_the_lands(self):
        for question in ("face|1|2|0", "ford|1|2|0,0", "sea|1|2|3", "bank|1|x|"):
            with self.assertRaises(answers.NotAQuestion, msg=question):
                answers.of_land([question], self.folder)


if __name__ == "__main__":
    unittest.main()
