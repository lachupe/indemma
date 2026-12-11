"""FIX.833 hole 2c, the side stage's exit windows on made maps (bake/side_pieces/side_pieces.py prepare(), flagged_ways(), exit_way(), verify()'s T3): every
flagged exit's window is kept clear by the stage that lays the pieces, and the one rule names a way drawn as another room's face's marker.

- a flagged face of a way to no room of the map (`unmapped`, a void) stays unclosed: held `open`, nothing in its window;
- a twin's or a neighbour's piece is kept out of the window of another room's way;
- a bent way whose line holds another room's closed face is that face's marker (`over_wall`, Fable's call A): the wall stands;
- a bent way that lays nothing yields to another room's way the stage frames on its line (call A widened, the owner rule).

    python3 -m unittest tests.test_exit_window_stage
"""
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import way_clear
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests import way_windows  # noqa: F401  (FIX.793 S3: the fixtures state their windows)
from tests import test_side_kits as tk


def flat():
    return tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))


def stage(rooms, edges, scales=None):
    world = pw.make_world(rooms)
    world["plates"], world["scales"] = {}, scales or {}
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    ground = flat()
    return world, sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


def in_way(result, w):
    """The keys of the pieces standing in corridor `w` (T3's test over every piece laid, whatever its key)."""
    ps = [p for v in result["pieces"].values() for p in v if p.role not in sp.NONBLOCK_ROLES and p.lift <= 0]
    keys = [k for k, v in result["pieces"].items() for p in v if p.role not in sp.NONBLOCK_ROLES and p.lift <= 0]
    if not ps:
        return set()
    hits = way_clear.corridor_hits(*[np.array([getattr(p, f) for p in ps]) for f in ("x", "y", "wr", "h", "z")], flat().at, w["cx"], w["cy"], w["ax"], w["ay"],
                             w["hw"], w["hl"], w.get("h", way_clear.CLEAR_H))
    return {keys[i] for i in hits}


def rock(a, side):
    return tk.closed(a, side, closure_a={"kind": "rock"}, coarse="")


class Windows(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_a_flagged_void_face_stays_unclosed(self):
        # a way to no room of the map (`unmapped`, the table's one VOID with an exit) is a way of its face (side_compose.void_way()): its window
        # clear, its side's closure either side of it, never run whole over it nor the whole side given up
        rooms = {"a": tk.room(0, 0), "b": tk.room(1, 0)}
        void = {"a": "a", "dir_a": "north", "kind": "void", "unmapped": True, "exit_a": True, "key": "a:north|", "closure_a": {"kind": "rock"}}
        _world, result = stage(rooms, [sc.void_way(void), rock("a", "south"), rock("b", "north")])
        w = result["ways"].get("a:north|")
        self.assertIsNotNone(w)
        self.assertLess(w["hw"] * 2.0, CELL / 2.0)                  # the window, not the side
        self.assertTrue(result["pieces"].get("a:north|"))               # its closure stands either side of it
        self.assertEqual(in_way(result, w), set())
        self.assertTrue(result["pieces"].get("b:north|"))               # the room beside it keeps its own wall
        self.assertEqual(result["failures"]["T3"], [])
        self.assertEqual(sc.void_way(dict(void, exit_a=False))["kind"], "void")      # a void with no exit stays its face's closure

    def test_a_twins_or_a_neighbours_piece_keeps_out_of_the_window(self):
        for drawn in ([-0.25, 0.0, 0.5, 0.5, 0, 0.5], [0.25, 0.0, 0.5, 0.5, 0, 0.5]):       # b drawn on a's rectangle (a twin), or beside it on its line
            rooms = {"a": tk.room(0, 0), "n": tk.room(0, 1), "b": tk.room(0, 0)}
            pw.drawn_at(rooms["a"], [-0.25, 0.0, 0.5, 0.5, 0, 0.5])
            pw.drawn_at(rooms["b"], drawn)
            way = {"a": "a", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "open", "key": "a:north|n:south", "exit_a": True, "exit_b": True}
            _world, result = stage(rooms, [way, rock("b", "north")], {"a": 0.5, "b": 0.5})
            w = result["ways"].get("a:north|n:south")
            self.assertIsNotNone(w, drawn)
            self.assertNotIn("b:north|", in_way(result, w), drawn)
            self.assertEqual(result["failures"]["T3"], [], drawn)

    def test_a_bent_way_under_another_rooms_wall_is_its_marker(self):
        rooms = {"a": tk.room(0, 0), "c": tk.room(1, 0)}
        bent = {"a": "a", "dir_a": "east", "kind": "open", "bent": True, "far": "z", "one_way": True, "exit_a": True, "key": "a:east|"}
        _world, result = stage(rooms, [bent, rock("c", "west")])
        self.assertEqual(result["over_wall"].get("a:east|"), "c:west|")
        self.assertNotIn("a:east|", result["ways"])
        self.assertTrue(result["pieces"].get("c:west|"))                # the wall stands whole
        self.assertEqual(result["failures"]["T3"], [])

    def test_a_bent_way_yields_to_another_rooms_way_run(self):
        # 16000 north under 78758 south's framed cleft (2026-12-04): two bent one-ways on one line; the one that frames nothing is the other's marker
        rooms = {"a": tk.room(0, 0), "c": tk.room(1, 0)}
        bent = {"a": "a", "dir_a": "east", "kind": "open", "bent": True, "far": "z", "one_way": True, "exit_a": True, "key": "a:east|"}
        run = {"a": "c", "dir_a": "west", "kind": "opening", "bent": True, "far": "y", "one_way": True, "exit_a": True, "key": "c:west|",
               "closure_a": {"kind": "rock", "door": True}, "way_kind": "cleft"}
        _world, result = stage(rooms, [bent, run])
        self.assertIn("c:west|", result["ways"])                        # the framed way keeps its window
        self.assertEqual(result["over_wall"].get("a:east|"), "c:west|")
        self.assertNotIn("a:east|", result["ways"])
        self.assertEqual(result["failures"]["T3"], [])

    def test_a_ways_own_treads_stand_in_its_window(self):
        # a small room's way is cleared to its scale (exit_way()), lower than the treads of its own flight may be (side_bodies.STEP_TOP): the
        # way is walked on them, so T3 lets them stand (bake1204, 8466:west|8467:east); the census reads the same row (way_checks' lets)
        rooms = {"a": tk.room(0, 0), "n": tk.room(0, 1)}
        way = {"a": "a", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "open", "key": "a:north|n:south", "exit_a": True, "exit_b": True}
        world, result = stage(rooms, [way], {"a": 0.8, "n": 0.8})
        w = result["ways"]["a:north|n:south"]
        self.assertLess(w["h"], 0.39)

        class At:
            dir = 0.0

            def xy(self, _u, _v):
                return w["cx"], w["cy"]
        tread = sp.Piece(At(), "stone", "small", 0.0, 0.0, 0.5, 0.5, w["h"] + 0.01, 0.0, 0x857f74, 0.3, 0.7, "steps", wr=0.5)
        tread.z = 10.0
        result["pieces"]["steps:a:north|n:south"] = [tread]
        result["failures"]["T3"] = []
        sp.verify(result, world, [way], {"sides": {}, "runs": {}}, flat())
        self.assertEqual(result["failures"]["T3"], [])
        self.assertTrue(sp.own_treads("steps:a:north|n:south", "a:north|n:south"))
        self.assertFalse(sp.own_treads("steps:b:east|c:west", "a:north|n:south"))


if __name__ == "__main__":
    unittest.main()
