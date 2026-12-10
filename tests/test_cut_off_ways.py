"""A room the spaces cut off from the land (bake/inputs/spaces.py cut_off_ways()): every exit of it leads into a space the land leaves out, so the
height solve and the story heard no room for it and it stood on the bare prior (The Rock Top 14719 over the Crevice in the Rock 14720, a cave
instance since FEAT.212 step 2: a ringed stand 8.9 deep at package s1126a's verify, 2026-11-26). Its ways are heard through each space's
front room. Rules on made-up rooms, no map, through the bake's own solve (story_begin(), room_heights(), story_enforce()):
  - a room whose one way is down into a space stands over the space's front room, as its way down asks, not on a pit of the prior;
  - a way along the ground into the space is a walk to the front room: within the walk's limit of it;
  - a room any exit joins to the land, or one whose space's front stands farther than WAY_IN_REACH, hears nothing new.

    python3 -m unittest tests.test_cut_off_ways
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.land import story
from bake.inputs import spaces as spaces_mod  # noqa: E402
from bake.land.room_heights import room_heights  # noqa: E402


def settings():
    with open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8") as handle:
        return json.load(handle)["heights"]


def field(way, at=(2, 1), front="4"):
    """A row of FIELD rooms 1..7 along y 0 (x 0..6); a cave 50 drawn at (3, 1) entered from `front` north, a space of its own; and room 30 at
    `at` whose one exit `way` leads into the cave."""
    rooms = {}

    def add(i, x, y, exits, terrain="FIELD"):
        rooms[i] = {"name": "A Field", "desc": "", "server": i, "terrain": terrain, "x": x, "y": y, "z": 0, "area": "", "exits": exits}

    for k in range(7):
        add(str(k + 1), k, 0, [(d, [str(k + 1 + dk)], ["EXIT"]) for d, dk in (("east", 1), ("west", -1)) if 0 <= k + dk < 7])
    add("50", 3, 1, [("south", [front], ["EXIT"]), (story_reverse(way), ["30"], ["EXIT"])], terrain="TUNNEL")
    rooms[front]["exits"].append(("north", ["50"], ["EXIT"]))
    add("30", at[0], at[1], [(way, ["50"], ["EXIT"])], terrain="HILLS")
    spaces = {"space:cave": {"front": front, "rooms": {"50"}, "portals": [{"room": front, "dir": "north", "to": "50"}]}}
    return rooms, spaces


def story_reverse(way):
    return {"up": "down", "down": "up", "east": "west", "west": "east", "north": "south", "south": "north"}[way]


def pit(x, y):
    """The prior: level land at 10, a pit at 2 under room 30's cell (2, 1)."""
    return 2.0 if (x, y) == (2, 1) else 10.0


def solve(rooms, spaces, way_in=True):
    left_out = set().union(*(s["rooms"] for s in spaces.values()))
    body = set(rooms)
    links = spaces_mod.way_in_of(spaces) if way_in else None
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "heights_hand.json")
        with open(path, "w") as handle:
            json.dump({"statements": []}, handle)
        tale = story.story_begin(rooms, body, left_out, path, way_in=links)
    height, neighbours, _report, solved = room_heights(rooms, settings(), pit, body - left_out, frozenset(), None, None, None, None, links)
    story.story_enforce(tale, rooms, height, neighbours, solved, {}, body, left_out)
    return height


class CutOff(unittest.TestCase):
    def test_a_way_down_into_a_space_stands_the_room_over_the_front(self):
        rooms, spaces = field("down")
        self.assertLess(solve(*field("down"), way_in=False)["30"], 5.0, "unheard, the room stands on the pit of the prior")
        height = solve(rooms, spaces)
        self.assertGreaterEqual(height["30"] - height["4"], story.STORY_UPDOWN_LEAST - story.STORY_UPDOWN_GIVE,
                                "its way down is a way down to the front room's level: the room a storey over it")

    def test_a_walk_into_a_space_is_a_walk_to_the_front(self):
        height = solve(*field("east", at=(2, 1)))
        self.assertLessEqual(abs(height["30"] - height["4"]), settings()["step_max"] + 0.01, "within a walk of the front room")

    def test_a_room_joined_to_the_land_or_far_from_the_front_hears_nothing_new(self):
        rooms, spaces = field("down")
        rooms["30"]["exits"].append(("south", ["3"], ["EXIT"]))
        way_in = spaces_mod.way_in_of(spaces)
        self.assertEqual(spaces_mod.cut_off_ways(rooms, set(rooms) - {"50"}, way_in), {}, "an exit to the land: the room is heard already")
        rooms, spaces = field("down", at=(3, 1 + spaces_mod.WAY_IN_REACH + 1))
        self.assertEqual(spaces_mod.cut_off_ways(rooms, set(rooms) - {"50"}, spaces_mod.way_in_of(spaces)), {}, "a front too far away")
        rooms, spaces = field("down")
        self.assertEqual(spaces_mod.cut_off_ways(rooms, set(rooms) - {"50"}, spaces_mod.way_in_of(spaces)), {"30": [("down", "4", ["EXIT"])]})


if __name__ == "__main__":
    unittest.main()
