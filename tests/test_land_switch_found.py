"""Step 8's two layouts (bake/layout_py/found_tool.py land, run by bake/layout/transform_layout.py): the placement answers the first searches
for the spaces found.json holds are the ones the game's load is laid out on, and without a found layer nothing is laid out or written.

    python3 -m unittest tests.test_land_switch_found
"""
import os
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock

from bake.layout_py import found_tool


class FoundLand(unittest.TestCase):
    def test_the_games_load_is_laid_out_on_the_answers_of_the_spaces_found_json_holds(self):
        search = SimpleNamespace(catalogue="the map")
        game = SimpleNamespace(catalogue="the map", overlay="the overlay")
        order = []

        def load(*_args, **handed):
            order.append(handed)
            return game if "fits" in handed else search

        def relayout(state):
            self.assertIs(state, search)
            return SimpleNamespace(layout="searched")

        def lay(state):
            order.append("laid")
            return state
        answers = {"space:a": {"by": "fit", "fit": [0, 1, 2, 3]}, "space:unheld": {"by": "fit", "fit": []}}
        with mock.patch.object(found_tool.layout_found, "read", return_value={"spaces": {"space:a": {}}}), \
                mock.patch.object(found_tool.found_layer, "load", return_value={}), \
                mock.patch.object(found_tool.found_match, "placements", return_value=answers), \
                mock.patch("bake.layout_py.layout_load.load", side_effect=load), \
                mock.patch.object(found_tool.overlay_bake, "write", side_effect=lambda *a: order.append(a)):
            laid = found_tool.land("map", "project", {}, "found.json", "out", relayout, lay, inputs="the land")
        self.assertIs(laid, game)
        self.assertEqual(sorted(order[0]), ["found", "found_stamps"])
        self.assertEqual(order[1:], [{"land": "the land", "fits": {"space:a": answers["space:a"]}}, "laid", ("the overlay", "the map", "out", "")])

    def test_no_found_layer_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(found_tool.layout_found.NotAFoundLayer):
                found_tool.land("map", "project", {}, os.path.join(folder, "found.json"), folder, None, None)
            self.assertEqual(os.listdir(folder), [])


if __name__ == "__main__":
    unittest.main()
