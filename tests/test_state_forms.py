import unittest
from types import SimpleNamespace

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear, words


class StateWords(unittest.TestCase):
    def test_words_of_damage_to_walls_boards_or_the_building_show_on_the_walls(self):
        for said in ("Cracked walls, shaded windows.", "The house shows a lack of upkeep.", "Weathered timber walls close in.",
                     "Time has taken its toll on the house.", "The planks in the walls are largely warped.",
                     "The dilapidated rounded ceiling is low.", "This is a small, shabby place.", "You stand in the ruins of an old tower.",
                     "Cracks run along the walls."):
            with self.subTest(said=said):
                self.assertTrue(words.damage_said("A Room", said))

    def test_a_room_named_ruined_shows_it(self):
        self.assertTrue(words.damage_said("Ruined Watchtower", "A cold wind blows."))

    def test_an_old_or_damaged_thing_in_the_room_is_no_damaged_wall(self):
        for said in ("Long-forgotten creatures lived here.", "Dark, stained wood lines the wall.", "Old timbers which seem sturdy.",
                     "Dusty, cobweb-covered paintings hang here.", "A decaying rope lies here.", "Small and cracked cobblestones pave the way.",
                     "A shabby grass pallet lies here.", "The door is rotten.", "The bedding is rotting.",
                     "Broken vessels lie scattered about."):
            with self.subTest(said=said):
                self.assertFalse(words.damage_said("A Room", said))

    def test_walls_the_words_call_sound_or_uncracked_are_whole(self):
        for said in ("The walls and rafters still seem sound.", "Although the room is old, there is not a crack to be seen on the walls."):
            with self.subTest(said=said):
                self.assertFalse(words.damage_said("A Room", said))

    def test_ruins_seen_elsewhere_damage_no_walls_here(self):
        self.assertFalse(words.damage_said("A Street", "Behind the houses falling in ruins to the north, the road goes on."))

    def test_damage_to_something_outside_the_walls_is_none(self):
        for said in ("Obviously, these termites live from eating and destroying the decaying log wall to the west.",
                     "A dangerous looking hut lies to the east, its walls rotten and murky.",
                     "Small stone walls split the grassland here.",
                     "The walls are made of closely fitted split logs.",
                     "Some of the larger stones have broken, and blades of grass spring up in the cracks."):
            with self.subTest(said=said):
                self.assertFalse(words.damage_said("A Room", said))
        for said in ("Some of the beams in the ceiling have started to split open.",
                     "This is a dark crawlspace under the ruined and rotted floorboards of the inn."):
            with self.subTest(said=said):
                self.assertTrue(words.damage_said("A Room", said))

    def test_a_state_without_words_of_damage_is_no_state_of_the_walls(self):
        def told(description, state):
            return SimpleNamespace(resolve=lambda room: {"materials": {"state": state}},
                                   catalogue=SimpleNamespace(name=lambda room: "A Room", field=lambda room, key, fallback: description))

        for state in ["ruined", *wall_kits.part("retired")["aged"]]:
            with self.subTest(state=state):
                self.assertEqual(wear.state_of(told("Dust and cobwebs cover everything.", state), "1"), "")
                self.assertEqual(wear.state_of(told("The walls are cracked and crumbling.", state), "1"), state)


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

    def test_dwarven_work_stays_dwarven_and_only_a_ruined_hall_shows_it(self):
        dwarven = [kit for kit, row in wall_kits.kits().items() if row.get("people") == "dwarven"]
        self.assertTrue(dwarven)
        for kit in dwarven:
            for state in ["", "ruined", *wall_kits.part("retired")["aged"]]:
                with self.subTest(kit=kit, state=state):
                    broken = kit == "dwarven_hall" and state == "ruined"
                    self.assertEqual(wall_kits.state_form(kit, state), "dwarven_hall_ruined" if broken else kit)

    def test_a_worn_board_wall_and_a_ruined_stone_wall_show_it(self):
        self.assertEqual(wall_kits.state_form("bree_board_blind", "neglected"), "finish_grimy_board")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "worn"), "old_stone_blind")
        self.assertEqual(wall_kits.state_form("bree_stone_blind", "ruined"), "old_stone_ruined")


class StatedWindows(unittest.TestCase):
    def test_an_unnamed_window_keeps_a_plain_wall_where_two_or_more_could_take_one(self):
        walls = ["north", "east", "south", "west"]
        for count in range(5):
            free = walls[:count]
            self.assertEqual(words.windows_chosen({"one"}, free), free[:1])
            many = words.windows_chosen({"many"}, free)
            self.assertEqual(len(many), max(count - 1, min(count, 1)))
            self.assertEqual(words.windows_chosen({"each"}, free), free)
        self.assertEqual(words.windows_chosen({"east", "west"}, ["north", "east"]), ["east"])
        self.assertEqual(words.windows_chosen({"south"}, ["north", "east"]), [])

    def test_a_window_the_words_state_names_its_wall(self):
        for text, sides in (("A small window in the southern wall overlooks the yard.", {"south"}),
                            ("Narrow windows pierce the walls.", {"many"}),
                            ("A squarish hole in the wall serves as the only window.", {"one"}),
                            ("There is only one window, and to either side of it there's a narrow bed.", {"one"}),
                            ("An old, heavy armchair stands beside the only window in this room.", {"one"}),
                            ("The door has a window on each side, not offering a view.", {"one"}),
                            ("Several small window frames are left open.", {"many"}),
                            ("There is a window in every wall.", {"each"}),
                            ("In the eastern wall, a small window looks out. Some chairs set beside the window.", {"east"}),
                            ("A wooden table stands by the eastern wall, just beneath a small window.", {"east"}),
                            ("A poem was written on the eastern wall, above a window.", {"east"}),
                            ("This bedroom's windows face west, towards the house, and north.", {"west", "north"}),
                            ("There are windows in all but the north wall.", {"east", "south", "west"})):
            self.assertEqual(set(words.windows_said(text)), sides, text)

    def test_a_denied_window_or_one_outside_the_wall_is_none(self):
        for text in ("No arrow slits or windows adorn the walls.", "There are no windows here.",
                     "A round window is set in the ceiling.", "The room has neither door nor window."):
            self.assertEqual(set(words.windows_said(text)), set(), text)


if __name__ == "__main__":
    unittest.main()
