"""The one pick of a building's model (FIX.797 step 3c, bake/room_rules/model_pool.py): one hash, the game's, inside a pool the words or the hand chose.
Rules any catalogue satisfies; no map state."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.room_rules import model_pool  # noqa: E402


class PoolPick(unittest.TestCase):
    def test_the_pick_is_the_place_s_own_whatever_the_pool_s_order(self):
        pool = ["c_house", "a_house", "b_house"]
        for key in ("space:a", "12:north|13:south", "9575"):
            self.assertEqual(model_pool.pool_pick(pool, key), model_pool.pool_pick(sorted(pool, reverse=True), key))
            self.assertIn(model_pool.pool_pick(pool, key), pool)

    def test_it_is_the_game_s_string_hash(self):
        # GDScript: pool[absi(key.hash()) % pool.size()] over the sorted pool (DoorLook.in_place_model(), EntranceModels)
        pool = sorted(["x", "y", "z"])
        self.assertEqual(model_pool.pool_pick(pool, "238"), pool[model_pool.godot_hash("238") % 3])

    def test_every_model_of_a_pool_is_used(self):
        pool = ["a", "b", "c", "d"]
        self.assertEqual({model_pool.pool_pick(pool, str(n)) for n in range(200)}, set(pool))

    def test_an_empty_pool_or_no_look_picks_nothing(self):
        self.assertEqual(model_pool.pool_pick([], "k"), "")
        self.assertEqual(model_pool.pick("", "k"), "")


if __name__ == "__main__":
    unittest.main()
