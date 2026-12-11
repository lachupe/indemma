# reads: world
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]

from bake.shared import mapxml  # noqa: E402
UNITS = 16.0
NEAR = 0.1


def world():
    folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
    found = {}
    for name in ("ways.json.gz", "edges.json.gz"):
        path = os.path.join(folder, name)
        if not os.path.exists(path):
            return None
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            found[name] = json.load(handle)
    ends = found["ways.json.gz"].get("ends") or {}
    rects = {room: list(row[:4]) + [1.0] for frame in (found["edges.json.gz"].get("frames") or {}).values()
             for room, row in (frame.get("rooms") or {}).items()}
    moved = found["edges.json.gz"].get("world") or {}
    rooms = mapxml.read_map(mapxml.default_map())
    for room in ends:
        if room in rects or room not in rooms:
            continue
        row = moved.get(room) or [rooms[room]["x"] - 0.5, rooms[room]["y"] - 0.5, 1.0, 1.0]
        rects[room] = list(row[:4]) + [float(row[5]) if len(row) > 5 and float(row[2]) == 1.0 == float(row[3]) else 1.0]
    return ends, rects


def plan(rect, at):
    return ((float(rect[0]) + float(rect[2]) / 2.0) * UNITS + float(at[0]) * float(rect[2]) * float(rect[4]),
            (float(rect[1]) + float(rect[3]) / 2.0) * UNITS + float(at[1]) * float(rect[3]) * float(rect[4]))


class AWayDownLinkedToTheWayUpUnderItStandsInItsColumn(unittest.TestCase):
    def test_both_ends_of_a_linked_way_stand_at_one_point_of_the_plan(self):
        made = world()
        if made is None:
            self.skipTest("no baked world")
        ends, rects = made
        linked = [(room, end) for room, held in ends.items() for direction, end in held.items()
                  if direction == "down" and isinstance(end, dict) and end.get("column")]
        if not linked:
            self.skipTest("the world was baked before a linked end named its column (NEEDS BAKE)")
        apart, lone = [], []
        for room, end in linked:
            under = str(end["column"])
            partner = (ends.get(under) or {}).get("up")
            if not isinstance(partner, dict) or room not in rects or under not in rects:
                lone.append("%s down, column of %s" % (room, under))
                continue
            if end.get("spiral") or partner.get("spiral") or end.get("seated_by") == "shell" or partner.get("seated_by") == "shell":
                continue
            here, there = plan(rects[room], end["at"]), plan(rects[under], partner["at"])
            if max(abs(here[0] - there[0]), abs(here[1] - there[1])) > NEAR:
                apart.append("%s down %s / %s up %s" % (room, end["at"][:2], under, partner["at"][:2]))
        outside = ["%s %s %s" % (room, direction, end["at"][:2]) for room, held in ends.items() for direction, end in held.items()
                   if isinstance(end, dict) and end.get("column") and max(abs(float(end["at"][0])), abs(float(end["at"][1]))) > UNITS / 2.0 + NEAR]
        self.assertEqual(lone, [], "a linked way down names a room whose way up it shares")
        self.assertEqual(outside, [], "a way down in the column of the way under it stands on its own room's floor")
        self.assertEqual(apart, [], "a way down linked to the way up under it stands in that way's column")


if __name__ == "__main__":
    unittest.main()
