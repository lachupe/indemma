"""Which doors the check of the land leaves out for a cave mouth's own land (checks.mouth_doors())."""

import unittest

from bake.verification import checks


class MouthDoorsTest(unittest.TestCase):
    def test_only_a_mouth_frees_its_door(self):
        seats = {
            "laid": {"1:north": "5:1-2", "2:east": "6:1-2", "3:south": "7:1-2"},
            "buildings": {"2:east": {}},
            "markers": {"3:south": {"piece": "waymark"}, "4:west": {"piece": "knob"}},
        }
        self.assertEqual(checks.mouth_doors(seats), {"1:north"})

    def test_no_seats_free_no_door(self):
        self.assertEqual(checks.mouth_doors({}), set())


if __name__ == "__main__":
    unittest.main()
