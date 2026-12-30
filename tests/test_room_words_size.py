import os
import sys
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]

from test_layout_spaces import joined, layout_of

from bake import bake_inputs
from bake.layout_py import godot_math as gm
from bake.layout_py import layout_seat, map_layout, rect_index, room_words_size
from bake.layout_py.godot_values import Vector2


def built(cells, ways=(), words=None, terrain="INDOORS", area=None, names=None):
    rooms = joined(cells, ways, names)
    for rid, entry in rooms.items():
        entry["fields"] = {"terrain": [terrain], "description": [(words or {}).get(rid, "")]}
        if area:
            entry["fields"]["area"] = [area]
    return layout_of(rooms)


def dims(layout, rid):
    size = map_layout.dims_of(layout, rid)
    return (size[0], size[1])


HALL = "You are standing in a large hall."


class Words(unittest.TestCase):
    def claim(self, words, name="A Room"):
        said = room_words_size.claim_of(name, words)
        return said[0] if said else None

    def test_the_rooms_own_words_state_its_size(self):
        self.assertEqual(self.claim("This vast hall is bare."), "huge")
        self.assertEqual(self.claim("You are in a large kitchen."), "large")
        self.assertEqual(self.claim("This long, dusty hall is silent."), "long")
        self.assertEqual(self.claim("This room is very small."), "small")
        self.assertEqual(self.claim("", "The Great Hall"), "huge")
        for words in ("It is fairly large, with a hearth.", "This house is just one large square room.",
                      "You see a large room, with an ancient table.", "This place is spacious.",
                      "Inside these large stables there are many stalls.", "These works are contained in a spacious room.",
                      "Moving further into the spacious meeting hall, you pause.", "The inside of the farmhouse is spacious.",
                      "The walls of this large but low-roofed building are divided into pens."):
            self.assertEqual(self.claim(words), "large", words)

    def test_words_about_something_else_do_not_count(self):
        for words in ("A large table stands here.", "To the north you see a huge hall.", "This is a large rocking chair.",
                      "You are in one corner of a huge hall.", "This room is not very large.", "This is a small part of a great hall.",
                      "This is the northwestern part of a large hall.", "You have reached the westernmost part of a large room.",
                      "Though not large, this room holds five cells.", "This house is not very large, but it is by no means cramped.",
                      "You are standing on the ruins of a once great wooden building.",
                      "The enormous pillars in this room hint at the grandeur of the main hall.",
                      "The walls of this small structure are thick. The building has only one large room."):
            self.assertIsNone(self.claim(words), words)

    def test_words_that_disagree_state_nothing(self):
        self.assertIsNone(self.claim("This is a large room. This room is small."))


class Sizes(unittest.TestCase):
    def test_a_room_with_free_ground_takes_its_size_and_keeps_its_ways(self):
        layout = built({"901": (0, 0, 0), "902": (0, 1, 0)}, [("901", "north", "902")], {"901": HALL})
        told = room_words_size.apply(layout, world=True)
        self.assertEqual(told["901"][2], "")
        wide = dims(layout, "901")
        self.assertGreaterEqual(wide[0] * wide[1], room_words_size.table()["cells"]["large"]["area"])
        self.assertTrue(rect_index.adjacent(layout, "901", "902", 0) or rect_index.adjacent(layout, "901", "902", 1))
        self.assertFalse(rect_index.rects_overlap(map_layout.rect_of(layout, "901"), map_layout.rect_of(layout, "902")))

    def test_a_room_with_no_free_ground_stays_and_says_why(self):
        cells = {str(910 + 3 * (x + 1) + y + 1): (x, y, 0) for x in (-1, 0, 1) for y in (-1, 0, 1)}
        layout = built(cells, words={"914": HALL})
        told = room_words_size.apply(layout, world=True)
        self.assertEqual(dims(layout, "914"), (1.0, 1.0))
        self.assertTrue(told["914"][2])

    def test_a_hand_size_wins(self):
        layout = built({"901": (0, 0, 0)}, words={"901": HALL})
        layout.places.hand["901"] = {"size": {"cells": [1.0, 1.0]}}
        self.assertTrue(room_words_size.apply(layout, world=True)["901"][2])
        self.assertEqual(dims(layout, "901"), (1.0, 1.0))

    def test_only_built_rooms_indoors_outside_the_places_left_out(self):
        left = room_words_size.table()["left_out"]["areas"][0]
        for given in ({"terrain": "FIELD"}, {"terrain": "CAVERN"}, {"area": left}):
            layout = built({"901": (0, 0, 0)}, words={"901": HALL}, **given)
            self.assertEqual(room_words_size.apply(layout, world=True), {}, given)

    def test_a_long_room_grows_along_its_ways(self):
        words = {"901": "This long, dusty hall is silent."}
        layout = built({"901": (0, 0, 0), "902": (0, 1, 0)}, [("901", "north", "902")], words)
        self.assertEqual(room_words_size.apply(layout, world=True)["901"][2], "")
        self.assertGreater(dims(layout, "901")[1], dims(layout, "901")[0])
        layout = built({"901": (0, 0, 0)}, words=words)
        self.assertTrue(room_words_size.apply(layout, world=True)["901"][2])

    def test_a_room_a_hand_roof_is_fitted_to_keeps_its_size(self):
        rid = sorted(room_words_size.hand_kitted())[0]
        layout = built({rid: (0, 0, 0)}, words={rid: HALL})
        self.assertTrue(room_words_size.apply(layout, world=True)[rid][2])
        self.assertEqual(dims(layout, rid), (1.0, 1.0))

    def test_the_storeys_of_a_building_take_a_size_together(self):
        layout = built({"901": (0, 0, 0), "902": (0, 0, 1)}, [("901", "up", "902")], {"901": HALL})
        room_words_size.apply(layout, world=True)
        self.assertGreater(dims(layout, "901"), (1.0, 1.0))
        self.assertTrue(room_words_size.same(map_layout.rect_of(layout, "901"), map_layout.rect_of(layout, "902")))
        cells = {str(910 + 3 * (x + 1) + y + 1): (x, y, 1) for x in (-1, 0, 1) for y in (-1, 0, 1)}
        cells["901"] = (0, 0, 0)
        layout = built(cells, [("901", "up", "914")], {"901": HALL})
        self.assertTrue(room_words_size.apply(layout, world=True)["901"][2])
        self.assertEqual(dims(layout, "901"), (1.0, 1.0))

    def test_a_storey_its_own_words_keep_short_does_not_share(self):
        for words in ("This room is very small.", "The loft does not seem nearly so long as the room below."):
            layout = built({"901": (0, 0, 0), "902": (0, 0, 1)}, [("901", "up", "902")], {"901": HALL, "902": words})
            room_words_size.apply(layout, world=True)
            self.assertGreater(dims(layout, "901"), (1.0, 1.0), words)
            self.assertEqual(dims(layout, "902"), (1.0, 1.0), words)

    def test_a_room_that_would_be_drawn_over_another_is_put_back_with_its_storeys(self):
        layout = built({"901": (0, 0, 0), "902": (0, 0, 1)}, [("901", "up", "902")], {"901": HALL})
        told = room_words_size.apply(layout, world=True)
        with mock.patch.object(layout_seat, "realise"), mock.patch.object(layout_seat, "unrealise"), \
                mock.patch.object(map_layout, "realised", return_value=True), \
                mock.patch.object(room_words_size, "lies_over", side_effect=lambda _, rid: rid == "901"):
            room_words_size.keep_clear(layout, told)
        for rid in ("901", "902"):
            self.assertTrue(told[rid][2], rid)
            self.assertEqual(dims(layout, rid), (1.0, 1.0), rid)

    def test_one_of_several_rooms_that_make_a_hall_keeps_its_size(self):
        words = {"901": HALL, "902": HALL}
        layout = built({"901": (0, 0, 0), "902": (0, 1, 0)}, [("901", "north", "902")], words)
        told = room_words_size.apply(layout, world=True)
        self.assertTrue(told["901"][2] and told["902"][2])

    def test_no_room_grows_over_a_way_that_runs_past_it(self):
        layout = built({"901": (0, 0, 0), "902": (-1, 2, 0), "903": (2, -1, 0)})
        wide = gm.rect2(Vector2(-0.5, -0.5), Vector2(1.5, 1.5))
        lines = {(map_layout.WORLD, 0): [("902", "903")]}
        self.assertEqual(room_words_size.why_not(layout, "901", wide, [], {}, {}), "")
        self.assertEqual(room_words_size.why_not(layout, "901", wide, [], lines, {}), "a way runs there")

    def test_a_small_room_drawn_large_is_brought_back_to_one_cell(self):
        layout = built({"901": (0, 0, 0)}, words={"901": "This room is very small."})
        room_words_size.take(layout, "901", gm.rect2(Vector2(-1.0, -1.0), Vector2(2.0, 2.0)))
        self.assertEqual(room_words_size.apply(layout, world=True)["901"][2], "")
        self.assertEqual(dims(layout, "901"), (1.0, 1.0))

    def test_the_ground_before_a_house_inside_a_house_is_left_to_it(self):
        layout = built({"901": (0, 0, 0)})
        box = {"low": (0, 0, 0), "high": (1, 1, 0)}
        layout.frames.spaces["space:inner"] = {"id": "space:inner", "parent": "space:outer", "box": box}
        layout.doors.front_ways["space:inner"] = {"room": "901", "dir": "east"}
        ground = room_words_size.house_ground(layout, "space:outer")
        self.assertIn((1, 0, 0), {tuple(cell) for cell in ground})
        self.assertNotIn((-1, 0, 0), {tuple(cell) for cell in ground})

    def test_every_table_it_reads_is_a_bake_input(self):
        read = ["data/vocab/room_sizes.json"] + list(room_words_size.table()["hand_kits"])
        self.assertEqual([path for path in read if path not in bake_inputs.INPUTS], [])


if __name__ == "__main__":
    unittest.main()
