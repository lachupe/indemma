"""A side carries ice only where the words put ice there (FIX.1914), on made-up rooms.

    python3 -m unittest tests.test_side_word_kinds
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_pieces import side_compose as sc  # noqa: E402

NO_ICE = (
    "Through an opening low down in the eastern wall the icy black water flows turbulently.",
    "You feel an icy wind from the east.",
    "To the east a pool of water lies, ice cold and clear.",
    "To the east can be seen a mountain whose icy peak feeds this brook.",
    "Ice covered peaks dominate to the east.",
    "Ice covered\npeaks dominate to the east.",
    "To the east a pool lies, ice\ncold and clear.",
    "The eastern wall has many crevices, the strong stone shattered by ice and wind.",
    "Two frozen mummies stand by the eastern wall.",
    "The men to the east look as if frozen in torment.",
    "Glaciers have formed in places hidden from the sun.",
    "A flat ridge overlooks a massive glacier to the east.",
    "Far down the valley the glacier's retreat left the rocks bare.",
    "The floor is strikingly devoid of ice.",
    "Lumps of snow and ice float in the dark water like small islands.",
    "It almost sounds like someone singing but it is ice in the voice.",
    "The face to the east is far too sheer to climb, even ignoring the added difficulty of snow and ice.",
)
ICE = (
    "The cleft to the east is coated in ice.",
    "A wall of ice rises to the east.",
    "Great blocks of ice surround the peak.",
    "The world is split asunder, one half a wall of ice, the other an endless sky.",
    "Ice creeps along the edges of the alcove.",
    "To the east the icy walls of the gorge close in.",
    "A frozen waterfall hangs on the eastern side.",
    "A massive glacier lies to the east.",
    "You are standing on a glacier.",
    "Snow and ice makes it difficult to go further.",
    "The floor, covered by ice, is treacherous.",
    "You are standing on the glacier and look for routes that will take you across it.",
    "The world is encased in a permanent blanket of snow and ice.",
    "The rocks are covered in a thin casing of ice.",
    "This ice-covered ledge is buffeted by high winds.",
    "Ice has formed along the ridge.",
    "Sheer rock faces, marbled with ice-filled cracks, form towering edifices.",
)


def said(text):
    world = {"rooms": {"1": {"text": text}}}
    return sc.words_of(world, {"a": "1", "dir_a": "east", "b": "", "dir_b": ""})[0]


class Ice(unittest.TestCase):
    def test_a_word_about_water_wind_cold_or_far_things_puts_no_ice_at_a_side(self):
        for text in NO_ICE:
            with self.subTest(text=text):
                self.assertNotIn("ice", said(text))

    def test_ice_the_words_put_at_the_side_or_all_round_stands_there(self):
        for text in ICE:
            with self.subTest(text=text):
                self.assertIn("ice", said(text))

    def test_a_sentence_running_on_into_the_room_across_is_read_whole(self):
        rooms = {"1": {"text": "Far down the valley lie the peaks;"}, "2": {"text": "the rocks are covered in a thin casing of ice."}}
        edge = {"a": "1", "dir_a": "east", "b": "2", "dir_b": "west"}
        self.assertNotIn("ice", sc.words_of({"rooms": rooms}, edge)[0])
        rooms["1"]["text"] = "Far down the valley lie the peaks."
        self.assertIn("ice", sc.words_of({"rooms": rooms}, edge)[0])


if __name__ == "__main__":
    unittest.main()
