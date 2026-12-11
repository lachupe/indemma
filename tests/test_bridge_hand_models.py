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
        with open(os.path.join(ROOT, "data/props/bridges.json")) as handle:
            cls.rows = {k: v for k, v in json.load(handle)["rooms"].items() if isinstance(v, dict)}

    def rows_of(self):
        return self.rows

    def test_no_model_swapped_out_without_the_users_words(self):
        bad = [k for k, v in self.rows_of().items() if v.get("model_swapped_out") and not str(v.get("dropped_by_user", "")).strip()]
        self.assertEqual(bad, [], "a hand-chosen bridge model was swapped out with no user words in dropped_by_user: ask the user first")

    def test_a_row_with_a_model_origin_keeps_its_model(self):
        bad = [k for k, v in self.rows_of().items() if v.get("model_origin") and not v.get("model") and not v.get("dropped_by_user")]
        self.assertEqual(bad, [], "a bridge row records a model_origin but has no model")


if __name__ == "__main__":
    unittest.main()
