# tier: fast
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.room_rules.room_facts import words  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402


def sides(text):
    found = words.compile_pattern(words.BUILT_IN["gap_words"]).search(text)
    return boundary.clause_sides(text, found)


class OpeningWords(unittest.TestCase):
    def test_an_opening_some_way_off_is_not_on_this_rooms_side(self):
        for off in ("a bit to the east", "a little to the east", "a short way to the east", "some distance off to the east", "further to the east"):
            self.assertEqual(sides("an opening in the wall can be seen %s." % off), [], off)

    def test_an_opening_in_a_named_side_is_on_it(self):
        for text in ("an opening in the wall leads to the east.", "an opening in the eastern wall can be seen.", "to the east is a gap in the wall."):
            self.assertEqual(sides(text), ["east"], text)


if __name__ == "__main__":
    unittest.main()
