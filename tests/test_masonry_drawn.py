"""The rule of the verify's check `masonry` (step 7ky), the drawn check of room.masonry (FIX.816): a room of the baked cave shell wears its owner's form
(bake/cave_shell/masonry.py) or the hand's (data/cave_shell_pilot.json `finish`)."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.verification import world_rules  # noqa: E402


class Drawn(unittest.TestCase):
    def faults(self, frames, hand=None):
        return world_rules.masonry_faults(frames, hand or {}, {"1": "hewn", "2": "natural"}.get)

    def test_every_drawn_room_wears_the_owners_form(self):
        self.assertEqual(self.faults({"space:a": {"forms": {"1": "hewn", "2": "natural"}}}), [])
        self.assertEqual(self.faults({"space:a": {"forms": {"1": "natural"}}}), ["space:a 1: drawn natural, the owner hewn"])

    def test_the_hands_form_wins(self):
        self.assertEqual(self.faults({"space:a": {"forms": {"1": "worked"}}}, {"1": "worked"}), [])
        self.assertEqual(len(self.faults({"space:a": {"forms": {"1": "hewn"}}}, {"1": "worked"})), 1)

    def test_a_shell_without_forms(self):
        self.assertEqual(self.faults({"space:a": {}}), ["space:a: no forms"])
        self.assertEqual(len(self.faults({})), 1)


if __name__ == "__main__":
    unittest.main()
