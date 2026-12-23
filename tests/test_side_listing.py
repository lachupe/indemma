"""T0's listing (FEAT.67 S4 K2): no closed side drops silently. The rule (bake/side_pieces/side_listing.py listing()) on synthetic keys; the check
`side_rows` of release step 7sy reports what the shipped side_pieces.bin's header lists.

    python3 -m unittest tests.test_side_listing
"""
import unittest

from bake.side_pieces import side_listing


class Rule(unittest.TestCase):
    def test_each_closed_side_has_its_first_reason_or_is_unlisted(self):
        named = [("pieces", {"a"}), ("land", {"a", "b"}), ("plate", {"c"})]
        self.assertEqual(side_listing.listing(["a", "b", "c", "d"], named), {"a": "pieces", "b": "land", "c": "plate", "d": "unlisted"})

    def test_an_unlisted_twin_has_its_twins_reason(self):
        named = [("pieces", {"a"}), ("plate", {"c"})]
        self.assertEqual(side_listing.listing(["b", "d", "e"], named, {"b": "c", "d": "a", "e": "z"}), {"b": "plate", "d": "pieces", "e": "unlisted"})


if __name__ == "__main__":
    unittest.main()
