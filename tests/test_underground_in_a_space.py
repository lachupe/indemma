"""A cave is an instance: a room under rock with natural walls, whose way up leads out under the open sky, lies below the open land and stands in a space. A room of no space is drawn on the open land, with the sky and the horizon round it.

    python3 -m unittest tests.test_underground_in_a_space
"""
# reads: world
import gzip
import json
import os
import unittest

from bake.inputs.space_records import load_spaces
from bake.shared import keys, mapxml, paths

ROOMS = os.path.join(paths.ROOT, "data", "world", "rooms.json.gz")


def below_the_open_land(room, facts):
    said = facts.get(room.id, {})
    if not (said.get("sky") == "underground" and said.get("masonry") == "natural" and said.get("under_rock")):
        return False
    return any(facts.get(str(to), {}).get("sky") == "open" for exit in room.exits if exit.dir == "up" for to in exit.to)


def members():
    return {key for space in load_spaces().values() for key in list(space.get("rooms") or []) + list(space.get("add") or [])
            if key not in (space.get("remove") or [])}


class UndergroundStandsInASpace(unittest.TestCase):
    def test_a_natural_room_below_the_open_land_stands_in_a_space(self):
        if not os.path.exists(ROOMS):
            self.skipTest("no baked world")
        with gzip.open(ROOMS, "rt", encoding="utf-8") as handle:
            facts = json.load(handle)["rooms"]
        held = members()
        below = [room for room in mapxml.rooms_of(paths.map_path()) if below_the_open_land(room, facts)]
        self.assertTrue(below)
        self.assertEqual([room.id for room in below if keys.room_key(room.id, room.server) not in held], [])


if __name__ == "__main__":
    unittest.main()
