"""The rule of the verify's check `frame_water` (step 7sy): every frame of frame_land.bin keeps the river rules (bake/side_pieces/frame_land.py
water_faults(), itself held by tests/test_frame_land.py); the drawn check of the fact `frame.water_body`."""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import frame_land as fl  # noqa: E402
from bake.verification import world_rules  # noqa: E402


class FrameWaterBaked(unittest.TestCase):
    ROWS: ClassVar = {"1": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "WATER", "lake", ""]}

    def faults(self, head=None, frames=None, dry=False):
        land = fl.make(self.ROWS)
        if dry:
            land.water[:] = 0
        frames = {"space:a": {"rooms": self.ROWS}} if frames is None else frames
        return world_rules.frame_water_faults({"water_rules": fl.WATER_RULES} if head is None else head, {"space:a": land}, frames)

    def test_a_pool_on_its_own_body(self):
        self.assertEqual(self.faults(), [])

    def test_a_room_of_water_drawn_dry(self):
        self.assertEqual(self.faults(dry=True), ["space:a: {'dry': ['1']}"])
        self.assertEqual(self.faults(dry=True, frames={}), [], "a frame the edge table does not hold has no rooms to ask")

    def test_a_file_older_than_the_rules(self):
        self.assertEqual(len(self.faults(head={})), 1)


if __name__ == "__main__":
    unittest.main()
