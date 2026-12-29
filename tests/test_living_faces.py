import unittest

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear
from tests.test_wall_wear import World


class LivingFacesTest(unittest.TestCase):
    def check_faces(self, base, roots, other):
        fields = {"wall_kits_by_side": dict.fromkeys(roots, "elven_living_wood")}
        patch = {**base, **fields}
        world = World({"1": patch}, hand={"1": fields})
        for side in ("north", "east", "south", "west"):
            with self.subTest(side=side):
                face = wear.of(world, "1", patch, "worked", side=side)
                kit, look, _ = wear.renewal(world, "1", face["from"], "worked", face["kit"], face["look"], face["culture"])
                self.assertEqual(kit, "elven_living_wood" if side in roots else other)
                if side in roots:
                    self.assertFalse(look)
                    self.assertTrue(wall_kits.path_of(kit, "wall_detail").endswith("/house_parts/elven/living-wall.glb"))

    def test_root_walls_leave_the_west_door_in_timber(self):
        self.check_faces({"materials": {"walls": "timber"}}, {"north", "east", "south"}, "bree_board_blind")

    def test_one_bark_wall_keeps_the_other_window_bays(self):
        self.check_faces({"wall_kit": "rivendell_house"}, {"east"}, "rivendell_house")


if __name__ == "__main__":
    unittest.main()
