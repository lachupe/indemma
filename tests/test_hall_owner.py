"""bake/cave_shell/hall_owner.py (FIX.1701): a hall of the readings has one drawer, the cave shell or its builder, over the whole map."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import hall_owner, masonry, rooms  # noqa: E402
from bake.shared import world_io  # noqa: E402

ORDER = ("natural", "rough", "finished")
HALL = {"h": ["a", "b", "c"]}


class Rule(unittest.TestCase):
    def test_rock_named_is_the_shells(self):
        out = hall_owner.settled(HALL, {"a": "built", "b": "built", "c": "rough"}, {"c"}, {"a": "living_rock"}, ORDER)
        self.assertEqual(out, {"a": ("rough", True), "b": ("rough", True)})

    def test_laid_stone_named_is_the_builders(self):
        out = hall_owner.settled(HALL, {"a": "natural", "b": "natural", "c": "built"}, {"a"}, {"c": "dressed_stone"}, ORDER)
        self.assertEqual(out, {"a": ("built", False), "b": ("built", False)})

    def test_silent_words_take_the_most_rooms_drawer(self):
        out = hall_owner.settled(HALL, {"a": "natural", "b": "built", "c": "built"}, set(), {}, ORDER)
        self.assertEqual(out, {"a": ("built", False)})

    def test_a_hall_with_one_drawer_is_left_alone(self):
        self.assertEqual(hall_owner.settled(HALL, dict.fromkeys("abc", "built"), set(), {"a": "earth"}, ORDER), {})

    def test_a_room_with_no_kit_cannot_be_built(self):
        out = hall_owner.settled(HALL, {"a": "natural", "b": "built", "c": "built"}, set(), {}, ORDER, bare={"a"})
        self.assertEqual(out, {"b": ("natural", False), "c": ("natural", False)})

    def test_a_floor_the_words_name_keeps_its_room_out_of_the_shell(self):
        out = hall_owner.settled(HALL, {"a": "natural", "b": "built", "c": "built"}, set(), {"a": "living_rock"}, ORDER, floored={"b"})
        self.assertEqual(out, {"a": ("built", False)})

    def test_a_hall_neither_drawer_can_have_keeps_both(self):
        out = hall_owner.settled(HALL, {"a": "natural", "b": "built", "c": "built"}, set(), {}, ORDER, bare={"a"}, floored={"b"})
        self.assertEqual(out, {})


class WholeMap(unittest.TestCase):
    def test_every_hall_of_the_readings_has_one_drawer(self):
        with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
            pilot = json.load(handle)
        table = world_io.edge_table(os.path.join(ROOT, "data", "world", "edges.json.gz"))
        owned = rooms.owners(table, rooms.read_map(rooms.default_map()), pilot)
        keys = {key: i for i, key in masonry.of_map().keys.items()}
        halls = hall_owner.halls_of(frozenset(keys))
        ids = {str(i): key for key, i in keys.items()}
        drawers = {}
        for room, (_frame, held) in owned.items():
            drawers.setdefault(ids.get(str(room)), set()).add(held.owner == "built")
        split = [hall for hall, members in halls.items() if len(set().union(*(drawers.get(key, set()) for key in members))) > 1]
        bare = {key for key, i in keys.items() if str(i) not in hall_owner.kitted(table)}
        floored = set(hall_owner.own_words("floor"))
        unexplained = [hall for hall in split if not (bare.intersection(halls[hall]) and floored.intersection(halls[hall]))]
        self.assertGreater(len(halls), 100)
        self.assertEqual(unexplained, [])


if __name__ == "__main__":
    unittest.main()
