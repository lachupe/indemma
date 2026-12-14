"""The found land of step 8 in Python (bake/layout_py/found_tool.py land, run by bake/layout/transform_layout.py): the placement answers
searched on the step's land are kept only when the map laid out again from them, read back from the stored form, gives every fit to the
bit; otherwise the step stops before it writes found_land.json or overlay.var and never lays out the game's load.

    python3 -m unittest tests.test_land_switch_found
"""
import os
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

from bake.layout_py import found_tool

STORED = {"spaces": {"space:a": {}}}


def state(placed):
    return SimpleNamespace(catalogue=None, overlay=SimpleNamespace(props={"data": {}}), extra={"placed": placed})


def laid(fits):
    return SimpleNamespace(layout=SimpleNamespace(fit_answers=fits))


class FoundLand(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.out = os.path.join(self.tmp.name, "out")
        os.makedirs(self.out)
        self.loaded = []
        self.overlays = []

    def run_land(self, searched, checked, placed):
        states = iter([state({"state": "searched"}), state(placed)])
        fits = iter([searched, checked])
        with mock.patch.object(found_tool.layout_found, "read", return_value=STORED), \
                mock.patch.object(found_tool.found_layer, "load", return_value={"rules": "", "layers": {}, "bake": ""}), \
                mock.patch.object(found_tool, "tool_state", side_effect=lambda *a, **k: next(states)), \
                mock.patch.object(found_tool, "land_file", return_value={"fits": dict(searched)}), \
                mock.patch.object(found_tool, "game_state", side_effect=lambda *a: state({"state": "stored"})), \
                mock.patch.object(found_tool.overlay_bake, "write", side_effect=lambda *a: self.overlays.append(a)):
            return found_tool.land("map", "project", {}, "found.json", "land", self.out, lambda _s: laid(next(fits)),
                                   lambda s: self.loaded.append(s) or s)

    def written(self):
        return sorted(os.listdir(self.out))

    def test_a_fit_that_moves_on_reading_back_stops_the_step_before_it_writes(self):
        with self.assertRaises(found_tool.PlacementCheckFailed) as caught:
            self.run_land({"space:a": [1.0, 2.0]}, {"space:a": [1.0, 2.5]}, {"state": "stored"})
        self.assertIn("space:a", "\n".join(caught.exception.differences))
        self.assertEqual((self.written(), self.loaded, self.overlays), ([], [], []))

    def test_answers_not_read_back_from_the_stored_form_stop_the_step(self):
        with self.assertRaises(found_tool.PlacementCheckFailed):
            self.run_land({"space:a": [1.0, 2.0]}, {"space:a": [1.0, 2.0]}, {"state": "computed", "why": "found_land.json not read"})
        self.assertEqual((self.written(), self.loaded, self.overlays), ([], [], []))

    def test_answers_that_hold_are_written_and_the_games_load_laid_out_on_them(self):
        self.run_land({"space:a": [1.0, 2.0]}, {"space:a": [1.0, 2.0]}, {"state": "stored"})
        self.assertIn("found_land.json", self.written())
        self.assertEqual((len(self.loaded), len(self.overlays)), (1, 1))

    def test_no_found_layer_is_refused(self):
        with mock.patch.object(found_tool.layout_found, "read", return_value={}):
            with self.assertRaises(found_tool.layout_found.NotAFoundLayer):
                found_tool.land("map", "project", {}, "found.json", "land", self.out, None, None)


if __name__ == "__main__":
    unittest.main()
