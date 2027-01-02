import json
import tempfile
import unittest
from pathlib import Path

from bake.planes import face_kinds
from bake.shared.world_io import as_folder
from bake.side_pieces import mouth_opening
from bake.side_pieces import side_small as sm

SEATS = {
    "laid": {"1:west": "5:2-4", "2:north": "7:1-3", "3:south": "9:1-3", "4:east": "9:5-6"},
    "markers": {"1:west": {"piece": "knob", "inside": True, "back": 0.25}, "3:south": {"piece": "waymark"}, "4:east": {"piece": "free_rock"}},
}


class Footprints(unittest.TestCase):
    def test_the_cut_before_a_knob_of_rock_is_no_mouth_footprint(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "mouth_seats.json").write_text(json.dumps(SEATS))
            every, kept = sm.mouth_laid_of(folder), mouth_opening.footprints_of(folder)
        self.assertEqual(set(every), {("1", "w"), ("2", "n"), ("3", "s"), ("4", "e")})
        self.assertEqual(kept, {("2", "n"): {(7, 1), (7, 2)}, ("3", "s"): {(9, 1), (9, 2)}})

    def test_the_face_beside_a_knob_of_rock_takes_no_mouths_colour(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "mouth_seats.json").write_text(json.dumps(SEATS))
            self.assertEqual(face_kinds.mouth_sides(as_folder(folder)), {("2", "n"), ("3", "s")})

    def test_a_knob_side_keeps_its_wall(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "mouth_seats.json").write_text(json.dumps(SEATS))
            every, kept = sm.mouth_laid_of(folder), mouth_opening.footprints_of(folder)
        side = {"kind": "drawn", "key": "1:west|"}
        self.assertTrue(sm.under_mouth(side, every, None, 0, 0))
        self.assertFalse(sm.under_mouth(side, kept, None, 0, 0))

    def test_a_folder_without_mouths(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(mouth_opening.footprints_of(folder), {})


if __name__ == "__main__":
    unittest.main()
