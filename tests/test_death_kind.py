import unittest

from bake.layout.fall_cells import mark_falls
from bake.layout.map_state import MapState
from bake.room_rules.room_facts.death_kind import death_kind, is_fall
from bake.tools.room_facts_fixture import catalogue_of


def room(name, description, deathtrap=True):
    fields = {"description": [description]}
    if deathtrap:
        fields["loadflag"] = ["DEATHTRAP"]
    return {"name": name, "map_position_enu": [0, 0, 0], "fields": fields}


class DeathKind(unittest.TestCase):
    def test_a_step_off_an_edge_is_a_fall(self):
        self.assertEqual(death_kind("you plummet to the rocks far below"), "fall")

    def test_fire_is_read_before_a_fall(self):
        self.assertEqual(death_kind("you fall into the molten rock"), "fire")

    def test_water_is_read_before_a_fall(self):
        self.assertEqual(death_kind("you fall into the rapids and drown"), "water")

    def test_words_of_no_kind_are_other(self):
        self.assertEqual(death_kind("a dark and quiet room"), "other")

    def test_the_words_are_read_with_their_spaces_collapsed(self):
        self.assertTrue(is_fall("The Edge", "The rocks lie FAR\n   below."))

    def test_the_name_and_the_description_are_read_apart(self):
        self.assertFalse(is_fall("The Bottom", "of the pit is quiet."))


class MarkFalls(unittest.TestCase):
    def test_only_a_deathtrap_whose_words_say_fall_is_a_fall(self):
        rooms = {"1": room("A Chasm", "You plummet."), "2": room("A Ledge", "You plummet.", deathtrap=False),
                 "3": room("A Pit", "Flames burn you."), "4": room("A Room", "Nothing here.")}
        self.assertEqual(mark_falls(MapState(catalogue_of({"rooms": rooms}), {}, {})), {"1"})


if __name__ == "__main__":
    unittest.main()
