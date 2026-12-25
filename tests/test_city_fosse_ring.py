"""MAPEDIT.1526: a city that stands inside its own ring of rooms (Caras Galadhon in its fosse) has a bed no room stands on, and the rooms of the
ring lie round that bed and still meet across every shown way. The rules are read from the hand layer and the map, no place is pinned."""
import os
import sys
import unittest
from typing import ClassVar

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.layout_py import map_layout  # noqa: E402
from tools import hand_exits_meet as meet  # noqa: E402

CITY = "space:lorien"
RING_NAME = "A Deep Fosse"
EPS = 1e-6


def bed_of(layer):
    space = layer["spaces"][CITY]
    said = space["portals"][space["front"]]
    return meet.Box(float(said["at"][0]), float(said["at"][1]), float(said["size"][0]), float(said["size"][1]), 0.0)


def shared(a, b):
    return max(0.0, meet.overlap(a.west(), a.east(), b.west(), b.east())) * max(0.0, meet.overlap(a.south(), a.north(), b.south(), b.north()))


def ring_faults(boxes, bed):
    faults = ["%s stands on the bed" % id for id, box in sorted(boxes.items()) if shared(box, bed) > EPS]
    ids = sorted(boxes)
    faults += ["%s and %s stand on one ground" % (a, b) for n, a in enumerate(ids) for b in ids[n + 1:] if shared(boxes[a], boxes[b]) > EPS]
    low = min(box.west() for box in boxes.values()), min(box.south() for box in boxes.values())
    high = max(box.east() for box in boxes.values()), max(box.north() for box in boxes.values())
    around = {"west": bed.west() - low[0], "south": bed.south() - low[1], "east": high[0] - bed.east(), "north": high[1] - bed.north()}
    faults += ["nothing of the ring lies %s of the bed" % side for side, wide in sorted(around.items()) if wide <= EPS]
    whole = (high[0] - low[0]) * (high[1] - low[1])
    if abs(sum(box.w * box.h for box in boxes.values()) + bed.w * bed.h - whole) > 1e-4 and not faults:
        faults.append("the ring has a gap")
    return faults


class FosseRing(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.layer = meet.load_layer()
        cls.rooms = meet.map_rooms()
        cls.members = meet.space_members()
        cls.bed = bed_of(cls.layer)
        front = cls.layer["spaces"][CITY]["front"].rsplit(" ", 1)[0]
        cls.front = next(room for room in cls.rooms.values() if room.key == front)
        near = {room.id: room for room in cls.rooms.values() if room.key not in cls.members and abs(room.x - cls.front.x) <= 3
                and abs(room.y - cls.front.y) <= 3 and abs(room.z) <= 1}
        cls.near = near
        cls.boxes = {id: cls.box(room) for id, room in near.items()}
        from bake.shared import map_seed, paths
        names = {str(room.id): room.first("name") for room in map_seed.read_cached(paths.map_path()).rooms if str(room.id) in near}
        cls.ring = sorted(id for id, name in names.items() if name.startswith(RING_NAME))

    @classmethod
    def box(cls, room):
        spot = meet.spot(room, cls.layer["rooms"].get(room.key), cls.members)
        return spot.held or spot.moved

    def test_the_ring_lies_round_the_bed_and_none_of_it_on_the_bed(self):
        self.assertGreaterEqual(len(self.ring), 4)
        self.assertEqual(ring_faults({id: self.boxes[id] for id in self.ring}, self.bed), [])

    def test_no_room_of_the_world_stands_on_the_bed(self):
        self.assertEqual([id for id, box in sorted(self.boxes.items()) if shared(box, self.bed) > EPS], [])

    def test_every_strip_is_wide_enough_to_be_a_room(self):
        self.assertEqual([id for id in self.ring if min(self.boxes[id].w, self.boxes[id].h) < map_layout.ROOM_SIZE_MIN - EPS], [])

    def test_every_way_of_the_ring_meets_its_neighbour(self):
        apart = []
        for id in self.ring:
            for direction, targets in self.rooms[id].exits:
                for target in targets:
                    self.assertIn(target, self.boxes, "%s %s leads out of the block" % (id, direction))
                    here, there = self.boxes[id], self.boxes[target]
                    if direction in meet.LEVEL and not meet.beside(here, there, direction):
                        apart.append((id, direction, target))
        self.assertEqual(apart, [])

    def test_the_way_in_crosses_one_strip_of_the_ring_straight_ahead(self):
        front = self.boxes[self.front.id]
        shared_front = min(front.east(), self.bed.east()) - max(front.west(), self.bed.west())
        self.assertGreater(shared_front, 0.25)
        gap = self.bed.south() - front.north()
        crossed = [id for id in self.ring if meet.beside(front, self.boxes[id], "north") and meet.overlap(
            self.boxes[id].west(), self.boxes[id].east(), max(front.west(), self.bed.west()), min(front.east(), self.bed.east())) > 0.25]
        self.assertEqual(len(crossed), 1)
        self.assertAlmostEqual(self.boxes[crossed[0]].h, gap, places=6)


class RingRule(unittest.TestCase):
    BED = meet.Box(0.0, 0.0, 1.0, 1.0, 0.0)
    WHOLE: ClassVar[dict[str, meet.Box]] = {"n": meet.Box(-0.125, 0.625, 1.25, 0.25, 0.0), "e": meet.Box(0.625, 0.125, 0.25, 1.25, 0.0),
             "s": meet.Box(0.125, -0.625, 1.25, 0.25, 0.0), "w": meet.Box(-0.625, -0.125, 0.25, 1.25, 0.0)}

    def test_a_whole_ring_has_no_fault(self):
        self.assertEqual(ring_faults(self.WHOLE, self.BED), [])

    def test_a_missing_side_a_gap_and_a_room_on_the_bed_are_faults(self):
        self.assertEqual(ring_faults({id: box for id, box in self.WHOLE.items() if id != "e"}, self.BED), ["the ring has a gap"])
        self.assertEqual(ring_faults({"w": self.WHOLE["w"]}, self.BED), ["nothing of the ring lies %s of the bed" % side
                                                                             for side in ("east", "north")])
        self.assertEqual(ring_faults(dict(self.WHOLE, n=meet.Box(-0.25, 0.625, 1.0, 0.25, 0.0)), self.BED), ["the ring has a gap"])
        self.assertIn("w stands on the bed", ring_faults(dict(self.WHOLE, w=meet.Box(-0.5, -0.125, 0.5, 1.25, 0.0)), self.BED))


if __name__ == "__main__":
    unittest.main()
