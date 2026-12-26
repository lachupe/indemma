"""MAPEDIT.1528: Tom Bombadil's house, the Pony Stall and the flower garden are one instance of 12 rooms; the ways inside it meet
(the stair from the Threshold arrives over the Threshold) and five ways lead in from the surrounding zone."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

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
        space = self.layer["spaces"][SPACE]
        portals = space["portals"]
        self.assertEqual(space["front"], self.rooms["3268"].key + " south")
        self.assertEqual(len(portals), 5, sorted(portals))
        self.assertIn(space["front"], portals)
        for key, portal in portals.items():
            if key != space["front"]:
                self.assertEqual(portal.get("look"), "none", key)
        found = {(room.id, direction, to) for room in self.rooms.values() if room.id not in ROOMS
                 for direction, targets in room.exits for to in targets if to in ROOMS}
        wanted = set()
        ids = {room.key: room.id for room in self.rooms.values()}
        for key in portals:
            key_of, direction = key.rsplit(" ", 1)
            wanted.add((ids[key_of], direction))
        self.assertEqual({(a, d) for a, d, _ in found}, wanted, sorted(found))

    def test_front_keeps_its_house_and_states_the_fence_door_look(self):
        space = self.layer["spaces"][SPACE]
        self.assertTrue(space.get("model"))
        front = space["portals"][space["front"]]
        self.assertEqual(front["size"], [2.0, 3.0])
        self.assertEqual(front["at"], [200.5, -92.0])
        self.assertEqual(self.layer["rooms"][self.rooms["3268"].key]["door_looks"], {"south": "fence"})

    def test_the_fence_runs_along_the_whole_front_line_of_the_lot(self):
        with open(os.path.join(ROOT, "data", "overlays", "sides_hand.json"), encoding="utf-8") as handle:
            line = json.load(handle)["lines"]["tom-garden-fence-1528"]
        self.assertEqual(line["kind"], "fence")
        self.assertEqual(sorted(line["sides"]), ["3267 south", "3268 south"])
        lot = self.layer["spaces"][SPACE]["portals"][self.layer["spaces"][SPACE]["front"]]
        left, right = lot["at"][0] - lot["size"][0] / 2, lot["at"][0] + lot["size"][0] / 2
        east, west = self.footprint(self.rooms["3268"])[1], self.footprint(self.rooms["3267"])[1]
        self.assertEqual((west.x - 0.5, east.x + 0.5), (left, right))

    def footprint(self, room):
        entry = self.layer["rooms"].get(room.key)
        here = meet.spot(room, entry, {})
        if here is not None:
            return here.frames, here.held or here.moved
        width, height = (entry.get("size") or {}).get("cells") or [1.0, 1.0]
        return {meet.WORLD}, meet.Box(float(room.x), float(room.y), float(width), float(height), float(room.z))

    def test_no_outside_room_stands_in_the_lot(self):
        space = self.layer["spaces"][SPACE]
        front = space["portals"][space["front"]]
        west, east = front["at"][0] - front["size"][0] / 2, front["at"][0] + front["size"][0] / 2
        south, north = front["at"][1] - front["size"][1] / 2, front["at"][1] + front["size"][1] / 2
        inside, seen = [], 0
        for room in self.rooms.values():
            if room.id in ROOMS:
                continue
            frames, box = self.footprint(room)
            seen += 1
            if frames == {meet.WORLD} and box.west() < east and box.east() > west and box.south() < north and box.north() > south:
                inside.append(room.id)
        self.assertEqual(seen, len(self.rooms) - len(ROOMS))
        self.assertEqual(inside, [])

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
