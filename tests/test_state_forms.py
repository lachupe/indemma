import unittest

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import words


class StateWords(unittest.TestCase):
    def test_words_of_damage_to_the_building_show_on_the_walls(self):
        for said in ("Cracked walls, shaded windows", "lack of upkeep", "the dilapidated rounded ceiling is", "weathered timber walls",
                     "this is a small, shabby place", "time has taken its toll"):
            with self.subTest(said=said):
                self.assertTrue(words.rx("material_rule.STATE_ON_WALLS").search(said))

    def test_an_old_or_dirty_thing_in_the_room_is_no_worn_wall(self):
        for said in ("long-forgotten creatures", "Wagon tracks are in the mud", "Dark, stained wood lines the wall", "old timbers which seem sturdy",
                     "dusty, cobweb-covered paintings", "decaying rope", "Small and cracked cobblestones", "shabby grass pallet"):
            with self.subTest(said=said):
                self.assertFalse(words.rx("material_rule.STATE_ON_WALLS").search(said))


def current_kits():
    replaced = set(wall_kits.part("retired")["kits"])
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

    def test_dwarven_work_is_left_as_it_is(self):
        dwarven = [kit for kit, row in wall_kits.kits().items() if row.get("people") == "dwarven"]
        self.assertTrue(dwarven)
        for kit in dwarven:
            for state in ["", "ruined", *wall_kits.part("retired")["aged"]]:
                with self.subTest(kit=kit, state=state):
                    self.assertEqual(wall_kits.state_form(kit, state), kit)

    def test_a_worn_board_wall_and_a_ruined_stone_wall_show_it(self):
        self.assertEqual(wall_kits.state_form("bree_board_blind", "neglected"), "finish_grimy_board")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "worn"), "old_stone_blind")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "ruined"), "old_stone_ruined")


if __name__ == "__main__":
    unittest.main()
