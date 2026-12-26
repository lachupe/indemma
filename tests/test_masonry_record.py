"""bake/cave_shell/masonry.py (FIX.816 steps 2-3): the found layer's record of MasonryRule's answer, read by the Python bake; the shell's form of it and
whether it hollows a room as a chamber."""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import masonry  # noqa: E402
from bake.inputs import masonry as masonry_record  # noqa: E402


def room(server, name="A Room", terrain="TUNNEL"):
    return {"server": server, "name": name, "desc": "", "terrain": terrain, "exs": {}, "xf": {}}


class Record(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.found = os.path.join(self.dir.name, "found.json")
        with open(self.found, "w", encoding="utf-8") as handle:
            json.dump({"facts": {"masonry": {
                "mume:35": {"drawer": "shell", "masonry": "natural", "hewn": True, "cut_kit": "dwarven_cut", "finish": "finished"},
                "mume:118903": {"drawer": "shell", "masonry": "worked", "hewn": True, "cut_kit": "orcish_hewn", "finish": "rough"},
                "mume:12546": {"drawer": "shell", "masonry": "natural", "hewn": False, "cut_kit": "", "finish": "natural"}},
                "chamber": ["mume:12546"]}}, handle)
        self.mm = {35: room("35"), 118903: room("118903"), 12546: room("12546", terrain="CAVERN"), 7: room("7", "Inn", "INDOORS")}

    def tearDown(self):
        self.dir.cleanup()

    def test_the_form_is_the_owners_finish(self):
        m = masonry.Masonries.for_map(self.mm, self.found)
        self.assertEqual(m.form(35), "finished")       # the dwarves' cut rock: straight (the user: "very straight lines")
        self.assertEqual(m.form(118903), "rough")      # the orcs' cut rock is a cave (the user, 2026-11-25)
        self.assertEqual(m.form(12546), "natural")     # rock nobody cut

    def test_a_room_the_record_does_not_list_is_its_builders(self):
        m = masonry.Masonries.for_map(self.mm, self.found)
        self.assertEqual(m.of(7)["drawer"], masonry_record.BUILDER)
        self.assertEqual(m.form(7), masonry.BUILT)

    def test_an_answer_with_a_builder_is_never_the_shells(self):
        self.assertEqual(masonry.shell_form({"drawer": "builder", "masonry": "natural", "hewn": True}), masonry.BUILT)

    def test_a_chamber_is_the_owners(self):
        # FIX.816 step 3: chamber or passage is MasonryRule.chamber()'s, recorded; the shell has no words of its own for it.
        m = masonry.Masonries.for_map(self.mm, self.found)
        self.assertTrue(m.chamber(12546))
        self.assertFalse(m.chamber(35))
        self.assertFalse(m.chamber(7))

    def test_no_chamber_record_stops_the_bake(self):
        with open(self.found, "w", encoding="utf-8") as handle:
            json.dump({"facts": {"masonry": {}}}, handle)
        with self.assertRaises(masonry_record.NoRecord):
            masonry.Masonries.for_map(self.mm, self.found)

    def test_no_record_stops_the_bake(self):
        with open(self.found, "w", encoding="utf-8") as handle:
            json.dump({"facts": {}}, handle)
        with self.assertRaises(masonry_record.NoRecord):
            masonry.Masonries.for_map(self.mm, self.found)


if __name__ == "__main__":
    unittest.main()
