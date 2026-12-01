"""tools/cavern_space.py: a cavern grown to its proper size moves its cave's rooms out of the way, and no room's direction from another
changes (the rule, not a map's numbers)."""
from __future__ import annotations

import itertools
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))

import cavern_space as C  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402


def room(k, x, y, storey=0):
    return R.Room(str(k), "Cavern", "CAVERN", x - 0.5, y - 0.5, 1.0, 1.0, storey, 0.0, "", "natural", True)


def rects(place, moved):
    """Every room's rectangle (x0, y0, x1, y1, storey) after the plan."""
    out = {k: (r.west, r.south, r.west + r.width, r.south + r.height, r.storey) for k, r in place.rooms.items()}
    for k, (cx, cy, storey), (w, h) in moved:
        out[k] = (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, storey)
    return out


class CavernSpace(unittest.TestCase):
    def grid(self):
        rooms = [room("%d%d" % (x, y), x, y) for x in range(4) for y in range(3)] + [room("up", 1, 1, 1)]
        return R.Place("test", {r.id: r for r in rooms})

    def test_no_two_rooms_overlap_and_every_direction_holds(self):
        p = self.grid()
        after = rects(p, C.plan(p, "11", 3, 2))
        for a, b in itertools.combinations(after, 2):
            ra, rb = after[a], after[b]
            if ra[4] == rb[4]:
                self.assertFalse(ra[0] < rb[2] - 1e-6 and rb[0] < ra[2] - 1e-6 and ra[1] < rb[3] - 1e-6 and rb[1] < ra[3] - 1e-6, (a, b))
            before_a, before_b = p.rooms[a], p.rooms[b]
            if before_a.west + 1 <= before_b.west:          # b lay east of a: it still does
                self.assertLessEqual(ra[2], rb[0] + 1e-6, (a, b))
            if before_a.south + 1 <= before_b.south:
                self.assertLessEqual(ra[3], rb[1] + 1e-6, (a, b))

    def test_the_cavern_still_meets_its_neighbours(self):
        p = self.grid()
        after = rects(p, C.plan(p, "11", 3, 2))
        me = after["11"]
        for k in ("01", "21", "10", "12"):
            o = after[k]
            touch_x = abs(o[2] - me[0]) < 1e-6 or abs(o[0] - me[2]) < 1e-6
            touch_y = abs(o[3] - me[1]) < 1e-6 or abs(o[1] - me[3]) < 1e-6
            self.assertTrue(touch_x or touch_y, k)

    def test_a_block_grown_as_one_stays_a_block(self):
        rooms = [room("%d%d" % (x, y), x, y) for x in range(5) for y in range(5)]
        p = R.Place("test", {r.id: r for r in rooms})
        block = ["11", "21", "12", "22"]
        C.chain(p, [(block, 2, 2)])
        xs = sorted({p.rooms[k].west for k in block})
        ys = sorted({p.rooms[k].south for k in block})
        self.assertEqual((xs[1] - xs[0], ys[1] - ys[0]), (2.0, 2.0))       # each 2 x 2, side by side: one 4 x 4 block
        self.assertTrue(all((p.rooms[k].width, p.rooms[k].height) == (2.0, 2.0) for k in block))

    def test_a_way_the_new_columns_cross_is_mended(self):
        rooms = [room("%d%d" % (x, y), x, y) for x in range(4) for y in range(3)]
        p = R.Place("test", {r.id: r for r in rooms})
        before = {k: (r.west, r.south, r.width, r.height) for k, r in p.rooms.items()}
        moved = C.chain(p, [("11", 3, 1)], (1, 1))           # columns go in east of 11, across rows 0 and 2 too
        left = C.mend(p, before, [("10", "20"), ("12", "22")], moved, {"11"})
        self.assertEqual(left, [])
        rect = lambda r: (r.west, r.south, r.width, r.height)  # noqa: E731
        for a, b in (("10", "20"), ("12", "22")):
            self.assertEqual(C.touching(rect(p.rooms[a]), rect(p.rooms[b])), "x", (a, b))

    def test_size_follows_the_words(self):
        self.assertEqual(C.proposed(C.weight("Vast Cavern", "an immense cavern whose ceiling is lost in darkness")), 3)
        self.assertEqual(C.proposed(C.weight("A Tunnel", "a narrow tunnel")), 1)


if __name__ == "__main__":
    unittest.main()
