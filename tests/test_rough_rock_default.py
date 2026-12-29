from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.room_rules import wall_kits  # noqa: E402


class RoughRockIsTheDefault(unittest.TestCase):
    def test_a_natural_face_is_rough_unless_the_words_say_worked(self):
        for words in ("", "A Small Foxhole. A narrow den under roots.", "Narrow Passage A pass between two peaks.",
                      "The Underground Beach The corridor ends where a swift stream has hollowed out the hill.",
                      "Muddy Excavation Smells of earth and decay. The walls look to have been hastily dug."):
            self.assertEqual("dwarven_cavern", wall_kits.natural_face("", words), words)

    def test_words_that_say_worked_give_cut_rock(self):
        for words in ("The walls are hewn.", "A tunnel dug into the hill.", "An old mine.", "Smooth walls.", "cut from the rock"):
            self.assertEqual("cut_rock", wall_kits.natural_face("", words), words)

    def test_a_dwarven_room_keeps_its_hewn_rock_and_its_natural_cave(self):
        self.assertEqual("dwarven_hewn", wall_kits.natural_face("dwarven", "A long passage."))
        self.assertEqual("dwarven_cavern", wall_kits.natural_face("dwarven", "Gabil Felak Rough natural walls of a cave."))

    def test_earth_braced_by_steel_is_no_dressed_stone(self):
        words = "Small Earthchamber You have entered a small chamber with walls of earth. Steel constructions keep it up."
        for people in ("", "dwarven"):
            self.assertEqual("dwarven_cavern", wall_kits.natural_face(people, words), people)

    def rock(self, name, description, kit="dwarven_hall"):
        return wall_kits.dwarven_room_rock(kit, name, description)

    def test_a_cave_in_a_dwarven_house_is_rough_cavern(self):
        for name, description in (
                ("A Small Bedchamber", "This small room looks more like a tiny cave. There are no distinctive walls."),
                ("Rocky Excavation", "Stalactites hang from the roof of the natural portions of the cavern."),
                ("Escape Route", "Judging by the rough and natural walls full of long cracks.")):
            self.assertEqual("dwarven_cavern", self.rock(name, description), name)

    def test_coarse_or_rock_cut_walls_are_hewn(self):
        for name, description in (
                ("Crude Hallway", "This hallway was cut straight from solid rock. The walls are coarse."),
                ("Long Winding Stairwell", "Stairs carved directly into the rockface provide passage."),
                ("Malachite Bedroom", "The walls of this bedroom are rough cut granite.")):
            self.assertEqual("dwarven_hewn", self.rock(name, description), name)

    def test_a_dressed_hall_stays_and_other_peoples_kits_are_not_reached(self):
        self.assertEqual("", self.rock("Entrance Hall", "Far from a damp and dreary cave, this is a mansion."))
        self.assertEqual("", self.rock("A Cave", "A cave.", "rivendell_house"))


if __name__ == "__main__":
    unittest.main()
