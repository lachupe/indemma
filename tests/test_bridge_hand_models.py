"""ADR 0332: a model a hand named for a bridge room (data/props/bridges.json `model`) is never swapped out by a fix, a verifier's picture or a
rule. Only the user's words drop it: a row that carries `model_swapped_out` must also carry `dropped_by_user`, quoting them; a row that
records a `model_origin` keeps its `model`."""
from __future__ import annotations

import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class BridgeHandModels(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(ROOT, "data/props/bridges.json"), encoding="utf-8") as handle:
            cls.rows = {k: v for k, v in json.load(handle)["rooms"].items() if isinstance(v, dict)}

    def test_no_model_swapped_out_without_the_users_words(self):
        bad = [k for k, v in self.rows.items() if v.get("model_swapped_out") and not str(v.get("dropped_by_user", "")).strip()]
        self.assertEqual(bad, [], "a hand-chosen bridge model was swapped out with no user words in dropped_by_user: ask the user first")

    def test_a_row_with_a_model_origin_keeps_its_model(self):
        bad = [k for k, v in self.rows.items() if v.get("model_origin") and not v.get("model") and not v.get("dropped_by_user")]
        self.assertEqual(bad, [], "a bridge row records a model_origin but has no model")

    def test_the_ornate_elven_bridge_stands_in_three_rooms_and_the_white_bridge_in_none(self):
        rooms = lambda model: {v["map_id"] for v in self.rows.values() if v.get("model") == model}
        self.assertEqual(rooms("br1219_elven_ornate"), {21954, 21966, 105228})
        self.assertEqual(rooms("lorien_stone_bridge"), set())

    def test_the_words_of_a_row_say_whether_it_arches_and_no_flag_beside_them(self):
        self.assertEqual([k for k, v in self.rows.items() if "arch_span" in v], [])

    def test_a_model_said_to_arch_meets_both_banks_and_rises_between(self):
        with open(os.path.join(ROOT, "data/props/imported_pieces.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        for key, row in self.rows.items():
            if row.get("model") == "br1219_elven_ornate":
                profile = pieces[row["model"]]["walk"]["profile"]
                self.assertAlmostEqual(profile[0], profile[-1], delta=0.03, msg=key)
                self.assertGreater(max(profile), profile[0] + 0.3, key)


if __name__ == "__main__":
    unittest.main()
