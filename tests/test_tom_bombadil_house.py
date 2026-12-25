"""MAPEDIT.1528: Tom Bombadil's house, the Pony Stall and the flower garden are one instance of 12 rooms; the ways inside it meet
(the stair from the Threshold arrives over the Threshold) and five ways lead in from the surrounding zone."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from tools import hand_exits_meet as meet  # noqa: E402

SPACE = "space:tom-bombadils-house"
ROOMS = {"3273", "3274", "17336", "3275", "17334", "3304", "17333", "17338", "17337", "17339", "17340", "17341"}


def instance():
    rooms = meet.map_rooms()
    layer = meet.load_layer()
    members = {room.id: {SPACE} for room in rooms.values() if room.key in layer.get("spaces", {}).get(SPACE, {}).get("rooms", [])}
    return rooms, layer, members


class House(unittest.TestCase):
    def setUp(self):
        try:
            self.rooms, self.layer, self.members = instance()
        except (OSError, ImportError) as error:
            self.skipTest("no map: %s" % error)

    def test_one_instance_of_twelve_rooms(self):
        self.assertIn(SPACE, self.layer["spaces"])
        self.assertEqual(set(self.members), ROOMS)

    def test_five_ways_lead_in(self):
        found = {(room.id, to) for room in self.rooms.values() if room.id not in ROOMS
                 for _, targets in room.exits for to in targets if to in ROOMS}
        self.assertEqual(len(found), 5, sorted(found))

    def test_every_way_inside_meets(self):
        apart = []
        for id in sorted(ROOMS, key=int):
            room = self.rooms[id]
            here = meet.spot(room, self.layer["rooms"].get(room.key), {room.key: {SPACE}})
            for direction, targets in room.exits:
                for to in targets:
                    if to not in ROOMS:
                        continue
                    other = self.rooms[to]
                    there = meet.spot(other, self.layer["rooms"].get(other.key), {other.key: {SPACE}})
                    drawn = meet.boxes(here, there) if here and there else None
                    if drawn is None or not meet.meets(drawn[0], drawn[1], direction):
                        apart.append((id, direction, to))
        self.assertEqual(apart, [])


if __name__ == "__main__":
    unittest.main()
