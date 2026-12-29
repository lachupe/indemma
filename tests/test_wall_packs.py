import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits, wall_packs  # noqa: E402

TABLE = {
    "pack_stand_ins": {"natural": "rock", "worked": "hall"},
    "kits": {
        "rock": {"files": {"wall": "../parts/rough", "gate_rock": "../parts/mouth"}},
        "hall": {"files": {"wall": "../parts/cut", "gate": "../parts/arch"}},
    },
}


class Available(unittest.TestCase):
    def asked(self, family, files, piece="wall"):
        with mock.patch.object(wall_kits, "table", return_value=TABLE), \
                mock.patch.object(wall_packs.door_models, "exists", side_effect=lambda path: path in files):
            return wall_packs.available(family) if piece == "wall" else wall_packs.has(family, piece)

    def test_a_family_needs_its_own_stand_ins_wall(self):
        files = {"res://assets/parts/cut.glb"}
        self.assertTrue(self.asked("worked", files))
        self.assertFalse(self.asked("natural", files))

    def test_an_unknown_family_uses_the_default_stand_in(self):
        self.assertTrue(self.asked("living_wood", {"res://assets/parts/rough.glb"}))
        self.assertFalse(self.asked("living_wood", set()))

    def test_a_mouth_needs_a_rock_gate_of_its_own(self):
        files = {"res://assets/parts/mouth.glb", "res://assets/parts/arch.glb"}
        self.assertTrue(self.asked("natural", files, "gate_rock"))
        self.assertFalse(self.asked("worked", files, "gate_rock"))
        self.assertFalse(self.asked("natural", set(), "gate_rock"))


if __name__ == "__main__":
    unittest.main()
