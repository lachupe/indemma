import unittest

from tools import variant_census as vc


class VariantCensusTest(unittest.TestCase):
    def test_dead_means_nothing_draws_it(self):
        self.assertTrue(vc.is_dead({"status": "unused"}))
        self.assertTrue(vc.is_dead({"status": "named", "named_by": ["model_doors:models"]}))
        self.assertFalse(vc.is_dead({"status": "named", "named_by": ["model_doors:models", "gems_hand:gems"]}))
        self.assertFalse(vc.is_dead({"status": "may", "named_by": []}))

    def test_shares_count_a_repeated_model_twice(self):
        out = vc.side_shares({"fence": ["a", "a", "a", "b"], "post": ["c"]}, {"fence": 8})
        self.assertEqual(out["fence"]["shares"], {"a": 0.75, "b": 0.25})
        self.assertNotIn("post", out)

    def test_unreached_lists_pieces_no_side_draws(self):
        pieces = {"x_fence_a": {}, "x_fence_b": {}, "y": {}}
        self.assertEqual(vc.unreached("fence", {"fence": ["x_fence_a"]}, pieces), ["x_fence_b"])


if __name__ == "__main__":
    unittest.main()
