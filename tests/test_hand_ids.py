"""tools/hand_ids.py: every hand id of data/overlays once (a rule: two branches that took the same HS number stop the bake)."""
import unittest

from tools import hand_ids


class HandIds(unittest.TestCase):
    def test_every_hand_id_once(self):
        twice = sorted(i for i, n in hand_ids.local_ids().items() if n > 1)
        self.assertEqual(twice, [], "reserve new ids with tools/hand_ids.py new <PREFIX>")

    def test_a_reference_is_no_id(self):
        doc = {"summits": [{"id": "LH.3"}], "landmarks": [{"facts": [{"kind": "uses", "id": "LH.3"}]}]}
        self.assertEqual(hand_ids.ids_of(doc), ["LH.3"])


if __name__ == "__main__":
    unittest.main()
