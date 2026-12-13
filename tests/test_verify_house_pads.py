"""A house the map gives a model has its pad in the baked surface (bake/tools/verify.py house_pad_faults())."""
import json
import os
import tempfile
import unittest

from bake.surface import house_pads
from bake.tools import verify


def doc_of(pads):
    return {"house_pads": {"list": pads}}


class Expect:
    def __init__(self):
        self.calls = []

    def __call__(self, ok, msg, key=None, n=0):
        self.calls.append((ok, key))


class HousePads(unittest.TestCase):
    def test_a_laid_pad_passes(self):
        pads = [{"rooms": ["1"], "model": "m.glb", "laid": True, "centre": [0.0, 0.0], "half": [1.0, 1.0]}]
        self.assertEqual(verify.house_pad_faults(doc_of(pads)), [])

    def test_the_producers_terrace_row_passes(self):
        rooms = {"2": {"rect": (0, 0, 1, 1), "cx": 0.5, "cy": 0.5}}
        rows = house_pads.lay(rooms, {"2": {"kind": "built"}}, [{"rooms": ["2"], "model": "m.glb"}], {"2": 0.0}, lambda path: (1.0, 1.0, 1.0))
        self.assertEqual([r["laid"] for r in rows], [False])
        self.assertEqual(verify.house_pad_faults(doc_of(rows)), [])

    def test_a_house_with_no_pad_fails_and_names_its_rooms(self):
        pads = [{"rooms": ["1"], "model": "m.glb", "laid": True}, {"rooms": ["3", "4"], "model": "m.glb", "laid": False, "why": "the model's size is unknown"}]
        self.assertEqual(verify.house_pad_faults(doc_of(pads)), [(["3", "4"], "the model's size is unknown")])

    def test_a_missing_or_null_report_fails(self):
        for doc in ({}, {"house_pads": None}, {"house_pads": {}}, {"house_pads": {"list": None}}, None):
            self.assertEqual(len(verify.house_pad_faults(doc)), 1, doc)

    def test_an_empty_list_is_a_present_report(self):
        self.assertEqual(verify.house_pad_faults(doc_of([])), [])

    def test_a_missing_surface_file_fails(self):
        with tempfile.TemporaryDirectory() as folder, self.assertRaises(FileNotFoundError):
            verify.verify_house_pads(folder, Expect())

    def test_a_surface_file_without_the_list_reports_a_failure(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "surface.json"), "w") as handle:
                json.dump({}, handle)
            expect = Expect()
            verify.verify_house_pads(folder, expect)
        self.assertEqual(expect.calls, [(False, "house_pads")])


if __name__ == "__main__":
    unittest.main()
