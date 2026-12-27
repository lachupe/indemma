"""Which words of a room's name call it a place one is in (masonry_rule.ROOM_PLACE and the lists MasonryRule.room_place() reads beside it) and which
call it only by such a place (masonry_rule.PLACE_ELSEWHERE), on made-up names. What the rule makes of them is tests/masonry_rule_smoke.gd's."""
import re
import unittest

from bake.room_rules.room_facts import words

RULE = "tools/found_gd/rooms/masonry_rule.gd"


def lists():
    with open(RULE, encoding="utf-8") as handle:
        block = re.search(r"const ROOM_PLACES: Array\[String\] = \[(.*?)\]\n", handle.read(), re.S).group(1)
    return re.findall(r'"([\w.]+)"', block)


def places(name):
    """For each place word of the name, whether the name says the room is that place, not one by it."""
    said = name.lower()
    return [words.rx("masonry_rule.PLACE_ELSEWHERE").search(said[:found.start()]) is None for key in lists() for found in words.rx(key).finditer(said)]


class ChamberWords(unittest.TestCase):
    def test_a_place_one_is_in_is_named(self):
        for name in ("Sombre Infirmary", "The Old Crematory", "Bat Kennels", "Quarters of the Guard", "Damp Cell", "In the Cold Cellar", "Hidden Tomb",
                     "Still Lake", "Pool of Tar", "Cook's Chambers", "Crypt beneath the Hill", "Kitchen"):
            self.assertTrue(any(places(name)), name)

    def test_a_place_it_is_only_by_is_not(self):
        for name in ("Above the Vault", "Threshold of the Crypt", "Entrance to the Old Barracks", "Way to the Kennels", "Deep under the Cold Cellar"):
            self.assertTrue(places(name), name)
            self.assertFalse(any(places(name)), name)

    def test_a_way_or_a_river_names_no_place(self):
        for name in ("Muddy Ramp", "Buried River", "Steep Stairwell", "Dead End", "Slanting Burrow", "Rocky Ledge"):
            self.assertEqual(places(name), [], name)


if __name__ == "__main__":
    unittest.main()
