"""A thing the words of a room deny gets no prop (FIX.1902), on made-up rooms.

    python3 -m unittest tests.test_denied_props
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.props import decide, word_rules  # noqa: E402
from bake.room_rules.room_facts import words  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402

DENIED = (
    ("torch", "No torches light it, and no furnishings can be found on the floor."),
    ("torch", "Elaborate moulds hold carved statues, but no torches remain."),
    ("torch", "A sconce is on the wall although it contains no torch."),
    ("torch", "The hall is without torches."),
    ("torch", "The torches are long gone."),
    ("ferns", "None of the ferns seen elsewhere in the forest has been able to grow here."),
    ("torch", "There is not a single torch here."),
    ("torch", "There isn't a torch in sight."),
    ("bones", "You don't see any evil spirits or skeletons in the grave."),
    ("torch", "There are no windows, braziers or torches."),
    ("torch", "Gone are the torches of old."),
    ("flowers", "There are no shrubs or flowers."),
    ("flowers", "Neither flowers nor grass can grow here."),
    ("flowers", "The hills are devoid of any trees or flowers."),
    ("flowers", "There do not seem to be any flowers though."),
    ("rubble", "The floor is surprisingly free of rubble."),
    ("trees", "The hills are devoid of any trees."),
    ("shelf", "This one does not contain any books."),
)
SAID = (
    ("torch", "There is no light but the torches on the wall."),
    ("torch", "No fewer than three torches burn here."),
    ("torch", "There is nothing here except a torch."),
    ("torch", "Not even the bright torches can lift the gloom."),
    ("torch", "There are no windows here and several torches have been set on the wall."),
    ("torch", "It is not far from the torch by the gate."),
    ("torch", "No wind stirs the flames of the torches."),
    ("torch", "When the torches are gone the hall will be dark."),
    ("torch", "None of the torches are lit."),
    ("flowers", "Not barren of small flowers, the meadow hums."),
    ("flowers", "No trouble growing where other flowers would have a hard time."),
    ("rubble", "The walls are bare of dirt and rubble, except for one corner."),
    ("mushrooms", "No bark is visible in the rare gaps devoid of fungi."),
    ("stumps", "There is no trace except the rare stump."),
    ("columns", "Not a few sturdy log columns are placed about."),
    ("trees", "No golden trees grow here."),
    ("trees", "There is a lack of young trees or grass."),
    ("mushrooms", "There are no large fungi here."),
)
MENTION = {"torch": "torch", "flowers": "flower", "rubble": "rubble", "shelf": "book", "mushrooms": "fung", "stumps": "stump",
           "columns": "column", "trees": "tree", "ferns": "fern", "bones": "skeleton"}


def mention(kind, text):
    at = text.index(MENTION[kind])
    end = at
    while end < len(text) and text[end].isalpha():
        end += 1
    return at, end


def room(description, terrain="CAVERN", name="A Chamber"):
    fields = {"terrain": [terrain], "description": [description], "contents": [""]}
    return Catalogue({"1": {"room_id": "1", "server_id": "1", "name": name, "key": "mume:1", "coord": (0, 0, 0), "exits": {},
                            "fields": fields}})


def drawn(description, terrain="CAVERN"):
    return [made["kind"] for made in word_rules.derive(room(description, terrain), "1")]


class Denial(unittest.TestCase):
    def test_a_denied_thing_is_read_as_absent(self):
        for kind, text in DENIED:
            with self.subTest(text=text):
                lower = words.normalize(text)
                self.assertTrue(words.denied(lower, *mention(kind, lower)))

    def test_a_negative_word_about_something_else_denies_nothing(self):
        for kind, text in SAID:
            with self.subTest(text=text):
                lower = words.normalize(text)
                self.assertFalse(words.denied(lower, *mention(kind, lower)))


class Props(unittest.TestCase):
    def test_the_word_rules_draw_no_denied_torch(self):
        self.assertNotIn("torch", drawn("No torches light it, and no furnishings can be found on the floor."))

    def test_a_later_mention_that_stands_still_draws(self):
        self.assertIn("torch", drawn("No torches hang by the door. A torch burns on the far wall."))

    def test_the_word_rules_keep_a_thing_beside_a_negative_word(self):
        self.assertIn("torch", drawn("There is no light but the torches on the wall."))

    def test_a_reading_quote_that_denies_its_thing_is_no_prop(self):
        text = words.normalize("The chamber is barren. No torches light it.")
        self.assertTrue(decide.quote_denies(text, "No torches light it", "torch"))
        self.assertTrue(decide.quote_denies(text, "torches light it", "torch"))
        self.assertFalse(decide.quote_denies("there is no light but the torches.", "the torches", "torch"))


if __name__ == "__main__":
    unittest.main()
