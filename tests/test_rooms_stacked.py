"""One rule for "these two rooms are one over the other" (fact room.stacked, FIX.793 r8c): coarse_bodies.stacked()/drawn_apart()/
storey_apart()/above() on made rooms, and every pass that asks (decks_of(), side_stretches.drawn_together(), side_small.storey_apart(),
same_place(), below()) answering as the rule does. Rules any correct map satisfies; no room of the real map.

    python3 -m unittest tests.test_rooms_stacked
"""
import unittest

from bake.coarse_plan import plan_world as pw
from bake.shared import grid
from bake.side_pieces import side_small as sm
from bake.side_pieces import side_stretches as st

STOREY = grid.LEVEL_HEIGHT


def at(rect, floor, **more):
    return dict({"rect": rect, "x": int(rect[0]), "y": int(rect[1]), "z": 0, "floor": floor}, **more)


def lone(room, side):
    return {"key": "%s:%s|" % (room, side), "a": room, "dir_a": side}


CASES = {   # name: (lower, upper, stacked (two storeys, own decks), drawn apart (each its own walls))
    "one over the other": (at((0, 0, 1, 1), 0.0), at((0, 0, 1, 1), STOREY), True, True),
    "side by side a storey apart": (at((0, 0, 1, 1), 0.0), at((1, 0, 2, 1), STOREY), False, False),
    "overlapping rectangles a storey apart": (at((0, 0, 1, 1), 0.0), at((0.5, 0.5, 1.5, 1.5), STOREY), True, True),
    "touching corners a storey apart": (at((0, 0, 1, 1), 0.0), at((1, 1, 2, 2), STOREY), False, False),
    "same floor": (at((0, 0, 1, 1), 0.0), at((0, 0, 1, 1), 0.2), False, False),
    "half a storey at full scale": (at((0, 0, 1, 1), 0.0), at((0, 0, 1, 1), STOREY / 2), False, True),
    "half a storey at half scale": (at((0, 0, 0.5, 0.5), 0.0, scale=0.5), at((0, 0, 0.5, 0.5), 2.3, scale=0.5), True, True),
    "a floor at the top of the walls under it": (at((0, 0, 0.5, 0.5), 0.0, scale=0.5), at((0, 0, 0.5, 0.5), 2.0, scale=0.5), True, True),
    "floor unknown": (at((0, 0, 1, 1), None), at((0, 0, 1, 1), STOREY), False, False),
}


class TheRule(unittest.TestCase):
    def test_cases(self):
        for name, (low, high, stacked, apart) in CASES.items():
            for r, q in ((low, high), (high, low)):          # either order
                self.assertEqual(pw.stacked(r, q), stacked, name)
                self.assertEqual(pw.drawn_apart(r, q), apart, name)

    def test_a_storey_is_a_wall_of_the_lower_room(self):
        self.assertTrue(pw.storey_apart({"floor": 0.0}, {"floor": pw.DECK_APART}))
        self.assertFalse(pw.storey_apart({"floor": 0.0}, {"floor": pw.DECK_APART - 0.1}))
        self.assertTrue(pw.storey_apart({"floor": 0.0, "scale": 0.5}, {"floor": pw.DECK_APART / 2}))   # the lower room's scale

    def test_a_way_storey(self):
        self.assertTrue(pw.way_apart({"floor": 0.0}, {"floor": pw.WAY_APART}))
        self.assertTrue(pw.way_apart({"floor": pw.WAY_APART}, {"floor": 0.0}))
        self.assertFalse(pw.way_apart({"floor": 0.0}, {"floor": pw.WAY_APART - 0.1}))
        self.assertFalse(pw.way_apart({"floor": None}, {"floor": 9.0}))

    def test_a_cell_is_the_rectangle_of_a_room_without_one(self):
        self.assertEqual(pw.drawn_rect({"x": 3, "y": 4}), (3, 4, 4, 5))
        self.assertIsNone(pw.drawn_rect(None))
        self.assertTrue(pw.stacked({"x": 3, "y": 4, "floor": 0.0}, {"rect": (3.2, 4.2, 3.8, 4.8), "floor": STOREY}))


class EveryPassAsksIt(unittest.TestCase):
    def test_decks(self):
        for name, (low, high, stacked, _apart) in CASES.items():
            if low["floor"] is None:
                continue
            rooms = {"1": dict(low, x=0, y=0), "2": dict(high, x=0, y=0)}
            pw.decks_of(rooms)
            self.assertEqual(rooms["2"]["deck"] - rooms["1"]["deck"], int(stacked or pw.storey_apart(low, high, full=True)), name)   # one cell

    def test_decks_over_a_wider_room_of_the_next_cell(self):
        rooms = {"hall": at((0, 0, 2, 1), 0.0, x=1), "over": at((0, 0, 1, 1), STOREY), "beside": at((2, 0, 3, 1), STOREY)}
        pw.decks_of(rooms)
        self.assertEqual({k: r["deck"] for k, r in rooms.items()}, {"hall": 0, "over": 1, "beside": 0})

    def test_drawn_together(self):
        for name, (low, high, _stacked, apart) in CASES.items():
            together = st.drawn_together({"rooms": {"1": low, "2": high}})
            self.assertEqual(together(lone("1", "north"), lone("2", "north")), not apart, name)
            self.assertTrue(together(lone("1", "north"), lone("2", "south")), name)    # back to back: one line on one ground, one owner

    def test_a_way_on_another_storey(self):
        for name, (low, high, _stacked, _apart) in CASES.items():
            world = {"rooms": {"1": low, "2": high}}
            self.assertEqual(sm.storey_apart(world, lone("1", "north"), lone("2", "south")), pw.way_apart(low, high), name)

    def test_one_place(self):
        for name, (low, high, _stacked, _apart) in CASES.items():
            world = {"rooms": {"1": low, "2": high}, "stands": {}}
            share = pw.rects_share(sm.stand_of(world, "1"), sm.stand_of(world, "2"), sm.STAND_TOUCH)
            self.assertEqual(sm.same_place(world, lone("1", "north"), lone("2", "south")), share and not pw.way_apart(low, high), name)

    def test_below(self):
        for name, (low, high, _stacked, _apart) in CASES.items():
            rooms = {"1": low, "2": high}
            self.assertEqual(sm.below(rooms, lone("2", "north"), lone("1", "north")), pw.above(high, low), name)
            self.assertFalse(sm.below(rooms, lone("1", "north"), lone("2", "north")), name)


class TwinsByTheRule(unittest.TestCase):
    """Two rooms in one cell whose rectangles only touch, a storey apart, the higher in the open air, beside a full-cell neighbour on a
    shared line (FIX.793 r8c: miniature 113193 beside 112956, one deck since decks_of() asks stacked()): both keep their own side."""

    def world(self, high_floor):
        rooms = {"L": dict(at((0, 0, 0.5, 1), 0.0, scale=0.5), terrain="CAVERN"),
                 "H": dict(at((0.5, 0, 1, 1), high_floor, scale=0.5), terrain="FIELD"),
                 "N": dict(at((1, 0, 2, 1), 0.0), x=1, terrain="FIELD")}
        pw.decks_of(rooms)
        edges = [dict(lone("N", "west"), kind="closed"), dict(lone("H", "east"), kind="closed")]
        return rooms, edges

    def test_a_storey_apart_keeps_its_own_side(self):
        from bake.side_pieces import side_compose
        rooms, edges = self.world(STOREY)
        self.assertEqual((rooms["L"]["deck"], rooms["H"]["deck"]), (0, 1))     # one cell a storey apart: two decks, touching or not
        segs = pw.segments({"rooms": rooms}, edges)
        self.assertEqual({s["key"] for s in segs}, {"N:west|", "H:east|"})          # H's side is a segment of its own deck, composed as its own
        self.assertEqual(side_compose.twin_of(rooms, edges[1], segs), ("N:west|", True))    # and were it on N's segment, the rule frees it
        rooms["H"]["deck"] = 0                                                       # one deck (as rooms of two cells would be): the same answer
        segs = pw.segments({"rooms": rooms}, edges)
        self.assertEqual(side_compose.twin_of(rooms, edges[1], segs), ("N:west|", True))

    def test_at_one_floor_it_is_a_twin(self):
        from bake.side_pieces import side_compose
        rooms, edges = self.world(0.2)
        segs = pw.segments({"rooms": rooms}, edges)
        self.assertEqual(side_compose.twin_of(rooms, edges[1], segs), ("N:west|", False))
        self.assertTrue(st.drawn_together({"rooms": rooms})(edges[0], edges[1]))


if __name__ == "__main__":
    unittest.main()
