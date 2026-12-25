"""A road room in rock or under a roof whose words name bare rock or no floor, and no track, is drawn as a trail without ruts (facts.json way.style);
under the open sky, over earth, or where the words name a cart track or a rut, the road keeps its ruts.

    python3 -m unittest tests.test_road_ruts
"""
import unittest

from bake.room_rules.room_facts import presentation
from tests.test_way_style import pair_records


def style_of(patch, words):
    room = {"terrain": "ROAD", "patch": patch, "description": words}
    west, _east = pair_records({"west_room": room, "east_room": room})
    return west["exits"]["east"]["road"]["style"]


ROCK = {"sky": "underground", "materials": {"floor": "rock"}}
NO_FLOOR = {"sky": "underground"}


class BareRockRoad(unittest.TestCase):
    def test_rock_floor_without_a_track_has_no_ruts(self):
        self.assertEqual(style_of(ROCK, "A broad hall. The rock floor is bare."), "trail")

    def test_no_floor_in_a_tunnel_without_a_track_has_no_ruts(self):
        self.assertEqual(style_of(NO_FLOOR, "A tunnel leads on into the dark."), "trail")

    def test_words_that_name_a_cart_track_keep_the_ruts(self):
        for words in ("There are cart tracks in the stone floor.", "Deep ruts mark the way.", "The tracks of the mining carts run on.",
                      "The floor is worn by the wheels of wagons, leaving a track."):
            with self.subTest(words):
                self.assertEqual(style_of(ROCK, words), "dirt")
                self.assertEqual(style_of(NO_FLOOR, words), "dirt")

    def test_the_open_sky_keeps_its_ruts_with_or_without_floor_words(self):
        self.assertEqual(style_of({"sky": "open"}, "A road."), "dirt")
        self.assertEqual(style_of({"sky": "open", "materials": {"floor": "rock"}}, "A road."), "dirt")

    def test_an_earth_floor_keeps_its_ruts(self):
        self.assertEqual(style_of({"sky": "underground", "materials": {"floor": "earth"}}, "A tunnel."), "dirt")

    def test_a_laid_stone_floor_stays_paved(self):
        for floor in presentation.LAID_STONE:
            with self.subTest(floor):
                self.assertEqual(style_of({"sky": "underground", "materials": {"floor": floor}}, "A hall."), "paved")


if __name__ == "__main__":
    unittest.main()
