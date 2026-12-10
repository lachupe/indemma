# reads: world
import gzip
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOST = 4.0
HALF = 8.0


def ends():
    world = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
    path = os.path.join(world, "ways.json.gz")
    if not os.path.exists(path):
        return None
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle).get("ends") or {}


def box(end, key):
    off = end.get(key)
    return None if not off else tuple(float(end["at"][i % 2]) + float(off[i]) for i in range(4))


def inside(found, point):
    return found is not None and found[0] < point[0] < found[2] and found[1] < point[1] < found[3]


class AWayUpOrDownSaysWhereItsTravellerArrives(unittest.TestCase):
    def test_the_arriving_spot_is_on_the_floor_beside_the_ways_end_and_off_every_way(self):
        rooms = ends()
        if rooms is None:
            self.skipTest("no baked world")
        shaped = [(room, direction, end) for room, held in rooms.items() for direction, end in held.items()
                  if isinstance(end, dict) and end.get("arrow_off") is not None]
        told = [row for row in shaped if row[2].get("arrive_off") is not None]
        if shaped and not told:
            self.skipTest("the world was baked before the ends carried arrive_off (NEEDS BAKE)")
        far, sunk, off_floor = [], [], []
        for room, direction, end in told:
            spot = tuple(float(end["at"][i]) + float(end["arrive_off"][i]) for i in (0, 1))
            mouth = tuple(float(end["at"][i]) + float(end["arrow_off"][i]) for i in (0, 1))
            if ((spot[0] - mouth[0]) ** 2 + (spot[1] - mouth[1]) ** 2) ** 0.5 > MOST + 0.02:
                far.append("%s %s" % (room, direction))
            if max(abs(spot[0]), abs(spot[1])) > HALF + 0.02:
                off_floor.append("%s %s" % (room, direction))
            for other_direction, other in rooms[room].items():
                if not isinstance(other, dict) or other.get("seated_by") == "shell" or end.get("seated_by") == "shell":
                    continue
                keys = ("footprint_off", "opening_off") if other_direction == "down" else ("footprint_off",)
                if any(inside(box(other, key), spot) for key in keys):
                    sunk.append("%s %s in %s" % (room, direction, other_direction))
        self.assertEqual(far, [], "an arriving spot lies beside its way's mouth")
        self.assertEqual(off_floor, [], "an arriving spot lies on its room's floor")
        self.assertEqual(sunk, [], "an arriving spot lies off every way's floor and opening of its room")
        self.assertEqual(len(told), len(shaped), "every way with a shape says where its traveller arrives")


if __name__ == "__main__":
    unittest.main()
