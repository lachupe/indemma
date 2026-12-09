import gzip
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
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
    rects = {room: row for frame in (found["edges.json.gz"].get("frames") or {}).values() for room, row in (frame.get("rooms") or {}).items()}
    return found["ways.json.gz"].get("ends") or {}, rects


def plan(rect, at):
    return (float(rect[0]) * UNITS + float(at[0]) * float(rect[2]), float(rect[1]) * UNITS + float(at[1]) * float(rect[3]))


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
        self.assertEqual(lone, [], "a linked way down names a room whose way up it shares")
        self.assertEqual(apart, [], "a way down linked to the way up under it stands in that way's column")


if __name__ == "__main__":
    unittest.main()
