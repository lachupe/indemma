"""FIX.800 step 6 (ADR 0212): a hand row's validity is one rule on both sides. The bake's and the tools' Python copies of
GemSchema and OverlaySchema (bake/inputs/hand_layers.py, bake/sockets/curtain_walls.py, bake/sockets/socket_fit.py, tools/place_envelopes.py)
answer the shared rows of tests/fixtures/parity/hand_rows.json as the game does; tests/hand_parity_smoke.gd holds the game
to the same rows. An answer that differs is red here or there, never a row the tool accepts and the game drops."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.inputs import curtain_spec, ditch_spec, waterway_spec
from bake.inputs import hand_layers  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
import place_envelopes  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "hand_rows.json")

# fixture name -> the Python copy: (function, answers a fault text (True) or only yes/no (False))
COPIES = {
    "hedge_open_ok": (hand_layers.hedge_open_ok, False),
    "part_ok": (hand_layers.part_ok, False),
    "curtain_fault": (curtain_spec.fault, True),
    "ditch_fault": (ditch_spec.ditch_fault, True),
    "waterway_fault": (waterway_spec.fault, True),
    "exact_hand_error": (overlay_check.exact_hand_error, True),
    "water_dry": (lambda value: overlay_check.valid_value("water_dry", value), False),
    "envelope": (lambda value: place_envelopes.valid_envelope(value) == "", False),
    "envelope_side": (lambda value: place_envelopes.valid_side("east", value) == "", False),
}


class HandParity(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(FIXTURE, encoding="utf-8") as handle:
            cls.rows = json.load(handle)

    def test_every_copy_has_rows_and_every_row_a_copy(self):
        self.assertEqual(set(COPIES), {key for key in self.rows if not key.startswith("_")})

    def test_the_python_copies_answer_as_the_game(self):
        for name, (copy, faults) in COPIES.items():
            for row in self.rows[name]:
                with self.subTest(copy=name, value=row["value"]):
                    if faults:
                        self.assertEqual(copy(row["value"]), row["fault"])
                    else:
                        self.assertEqual(bool(copy(row["value"])), row["ok"])


if __name__ == "__main__":
    unittest.main()
