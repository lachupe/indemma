import unittest

from tools import variant_census as vc


class VariantCensusTest(unittest.TestCase):
    def test_dead_means_nothing_draws_it(self):
        self.assertTrue(vc.is_dead({"status": "unused"}))
        self.assertTrue(vc.is_dead({"status": "named", "named_by": ["model_doors:models"]}))
        self.assertFalse(vc.is_dead({"status": "named", "named_by": ["model_doors:models", "gems_hand:gems"]}))
        self.assertFalse(vc.is_dead({"status": "may", "named_by": []}))

    def test_shares_come_from_the_baked_variant(self):
        families = {"fence": {"models": ["a", "b", "c"]}, "post": {"models": ["d"]}}
        out = vc.side_shares(families, {("fence", 0): 6, ("fence", 1): 2})
        self.assertEqual(out["fence"]["shares"], {"a": 0.75, "b": 0.25})
        self.assertNotIn("post", out)

    def test_one_model_over_the_share_of_three_is_lopsided_unless_a_rule_names_why(self):
        placed = {("fence", 0): 7, ("fence", 1): 2, ("fence", 2): 1}
        self.assertTrue(vc.side_shares({"fence": {"models": ["a", "b", "c"]}}, placed)["fence"]["lopsided"])
        self.assertFalse(vc.side_shares({"fence": {"models": ["a", "b", "c"], "why": "x"}}, placed)["fence"]["lopsided"])
        self.assertFalse(vc.side_shares({"fence": {"models": ["a", "b"]}}, {("fence", 0): 9})["fence"]["lopsided"])

    def test_unreached_lists_pieces_no_side_draws(self):
        pieces = {"x_fence_a": {}, "x_fence_b": {}, "y": {}}
        self.assertEqual(vc.unreached("fence", {"fence": ["x_fence_a"]}, pieces), ["x_fence_b"])


if __name__ == "__main__":
    unittest.main()
