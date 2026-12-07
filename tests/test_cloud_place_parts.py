"""tools/readings_cloud/make_parts.py: a large place cut by connection (the fallback of that task's
TASK.md). Synthetic: no map. Two halls of rooms all joined to each other and one passage between them are cut at the
passage, each part holds the room across its seam, and nothing is cut that fits."""
# reads: world
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "readings_cloud"))
import make_parts as mp  # noqa: E402

BACK = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}


def place(halls, joins):
    """Halls of rooms in a ring (east to the next, west back), and joins (a, exit, b) between rooms."""
    rooms = {}
    for hall, size in enumerate(halls):
        for n in range(size):
            key, nxt = "h%d:%d" % (hall, n), "h%d:%d" % (hall, (n + 1) % size)
            rooms.setdefault(key, {})["east"] = {"to": nxt}
            rooms.setdefault(nxt, {})["west"] = {"to": key}
    for a, d, b in joins:
        rooms[a][d] = {"to": b}
        rooms[b][BACK[d]] = {"to": a}
    return {"place": "test", "space": "patch:test", "rooms": [{"key": k, "name": k.split(":")[0], "exits": e} for k, e in rooms.items()]}


class Cut(unittest.TestCase):
    def test_a_place_that_fits_is_one_part(self):
        out = mp.cut(place([8], []), 10)
        self.assertEqual([len(p["rooms"]) for p in out["parts"]], [8])
        self.assertEqual(out["seams"], [])

    def test_two_halls_are_cut_at_the_passage(self):
        out = mp.cut(place([12, 9], [("h0:3", "down", "h1:5")]), 14)
        self.assertEqual(sorted(len(p["rooms"]) for p in out["parts"]), [9, 12])
        for part in out["parts"]:
            self.assertEqual(len({k.split(":")[0] for k in part["rooms"]}), 1)
        self.assertEqual({(s["from"], s["exit"], s["to"]) for s in out["seams"]}, {("h0:3", "down", "h1:5"), ("h1:5", "up", "h0:3")})
        across = {part["rooms"][0].split(":")[0]: part["across"] for part in out["parts"]}
        self.assertEqual(across, {"h0": ["h1:5"], "h1": ["h0:3"]})

    def test_every_room_is_in_one_part_and_none_is_too_large(self):
        data = place([20, 17, 11], [("h0:0", "up", "h1:0"), ("h1:8", "north", "h2:2")])
        out = mp.cut(data, 20, overlap=2)
        rooms = [k for p in out["parts"] for k in p["rooms"]]
        self.assertEqual(sorted(rooms), sorted(r["key"] for r in data["rooms"]))
        self.assertTrue(all(len(p["rooms"]) <= 20 for p in out["parts"]))
        self.assertEqual(len(out["seams"]), 4)
        self.assertTrue(all(len(p["across"]) >= 2 for p in out["parts"]))


if __name__ == "__main__":
    unittest.main()
