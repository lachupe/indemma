import unittest

from bake.room_rules import wall_kits


def current_kits():
    held = wall_kits.part("retired")
    replaced = set(held["kits"]) | set(held["carved_ruins"]["kits"])
    return [kit for kit in wall_kits.kits() if kit not in replaced]


class StateForms(unittest.TestCase):
    def test_every_kit_in_use_states_a_worn_and_a_ruined_form(self):
        forms = wall_kits.part("forms")
        for kit in current_kits():
            with self.subTest(kit=kit):
                self.assertIn(kit, forms)
                for state in ("worn", "ruined"):
                    self.assertIn(forms[kit][state], current_kits())

    def test_a_form_is_its_own_form(self):
        states = ["ruined", *wall_kits.part("retired")["aged"]]
        for kit in current_kits():
            for state in states:
                with self.subTest(kit=kit, state=state):
                    form = wall_kits.state_form(kit, state)
                    self.assertEqual(wall_kits.state_form(form, state), form)

    def test_a_whole_room_and_no_kit_are_left_alone(self):
        for kit in current_kits():
            self.assertEqual(wall_kits.state_form(kit, ""), kit)
        self.assertEqual(wall_kits.state_form("", "ruined"), "")

    def test_a_worn_board_wall_and_a_ruined_stone_wall_show_it(self):
        self.assertEqual(wall_kits.state_form("bree_board_blind", "neglected"), "finish_grimy_board")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "worn"), "old_stone_blind")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "ruined"), "old_stone_ruined")


if __name__ == "__main__":
    unittest.main()
