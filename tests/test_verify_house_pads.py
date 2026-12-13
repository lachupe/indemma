"""A house the map gives a model has its pad in the baked surface (bake/tools/verify.py house_pad_faults())."""
import unittest

from bake.tools import verify


class HousePads(unittest.TestCase):
    def test_a_laid_pad_passes(self):
        pads = [{"rooms": ["1"], "model": "m.glb", "laid": True, "centre": [0.0, 0.0], "half": [1.0, 1.0]}]
        self.assertEqual(verify.house_pad_faults(pads), [])

    def test_a_miniatures_terrace_passes(self):
        self.assertEqual(verify.house_pad_faults([{"rooms": ["2"], "model": "m.glb", "laid": False, "why": verify.TERRACE_WHY}]), [])

    def test_a_house_with_no_pad_fails_and_names_its_rooms(self):
        pads = [{"rooms": ["1"], "model": "m.glb", "laid": True}, {"rooms": ["3", "4"], "model": "m.glb", "laid": False, "why": "the model's size is unknown"}]
        self.assertEqual(verify.house_pad_faults(pads), [(["3", "4"], "the model's size is unknown")])


if __name__ == "__main__":
    unittest.main()
