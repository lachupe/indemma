"""A roofed room whose side another room's way holds shows its own inner face there (bake/side_pieces/inner_lining.py), on synthetic maps:
rules any correct map satisfies.

    python3 -m unittest tests.test_inner_lining
"""
import json
import math
import os
import unittest

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.side_pieces import inner_lining
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_small as sm
from tests import test_side_kits as tk

GATE = "dungeonkit/gate"
FLOOR = 10.0


def gate_map(leads_in=False, terrain="INDOORS", roofed=True, below=0.0, over_way=0.0):
    """Two rooms side by side, g with a one-way door through its east side into nothing h can use (h has no exit there; `leads_in` has the way lead to h)."""
    house = dict(tk.dressed("dwarven"), roofed=roofed)
    rooms = {"g": tk.room(0, 0, "INDOORS", FLOOR + over_way), "h": tk.room(1, 0, terrain), "n": tk.room(1, -1, "INDOORS", FLOOR - below)}
    way = tk.closed("g", "east", kit_a=dict(tk.dressed("dwarven"), roofed=True), side_kit="dwarven")
    way.update(kind="opening", way_kind="door", doorway={"piece": "gate", "file": GATE, "family": "worked", "opening": dict(tk.OPENING)},
               discovery={"secret": False}, door={"family": "", "flags": [], "secret": False, "size": 1.0, "leaf": "kit"},
               exit_a=True, exit_b=False)
    if leads_in:
        way["far"] = "h"
    lined = tk.closed("h", "west", kit_a=house, side_kit="dwarven", beside="n" if below else "g")
    return rooms, [way, lined]


def twin_map():
    """gate_map() with the door a third room's, drawn on h's own rectangle: a way of the place the wall stands in."""
    rooms, (way, lined) = gate_map()
    rooms["t"] = tk.room(1, 0, "INDOORS")
    twin = dict(tk.closed("t", "west", side_kit="dwarven"), **{k: way[k] for k in ("kind", "way_kind", "doorway", "discovery", "door", "exit_a", "exit_b")})
    return rooms, [twin, lined]


def housed_map():
    """gate_map() with a room whose kit has an outside face: its own candidate faces the room with a lining, its wall faces out."""
    rooms, (way, lined) = gate_map()
    kit = dict(tk.dressed("finish_mahogany_inside"), roofed=True)
    return rooms, [way, tk.closed("h", "west", kit_a=kit, side_kit="finish_mahogany", outside_kit="finish_mahogany", outside_bare=False, beside="g")]


def laid(rooms, edges, over=None, shell=(), leaf=True):
    world = pw.make_world(rooms)
    world["plates"] = {}
    if over:
        world["over"] = over
    world["shell_rooms"] = frozenset(shell)
    composed = sc.compose(world, edges)
    world["way_sides"] = {edges[0]["key"]: {"drawer": "way_object", "leaf": {"kind": "door"}}} if leaf else {}
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    ground = tk.ground_of(lambda x, y: tk.np.full(x.shape, FLOOR))
    return sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


def span_across(piece):
    """(west, east) world x of piece's drawn box on a south-north side."""
    flat = sk.LINING_DEPTH / sk.depth_of(piece.mesh[4:].split(":")[0]) if piece.mesh.endswith(":" + sk.LINED) else 1.0
    lo, hi = sk.across_box(piece.mesh[4:].split(":")[0])
    ends = [piece.x + z * flat * piece.deep * math.sin(piece.yaw) for z in (lo, hi)]
    return min(ends), max(ends)


class InnerLining(unittest.TestCase):

    def test_a_room_with_no_exit_shows_its_own_wall_over_the_other_rooms_door(self):
        result = laid(*gate_map())
        way, lined = "g:east|", "h:west|"
        self.assertEqual(result["held"].get(lined), "stretch")
        ps = result["pieces"].get(lined) or []
        self.assertTrue(ps)
        self.assertEqual({p.role for p in ps}, {sk.LINING})
        self.assertTrue(all(p.mesh.endswith(":" + sk.LINED) for p in ps))
        line = 0.5 * tk.CELL
        holder = [p for p in result["pieces"][way] if p.role in (sk.KIT, sk.LINING, "kit_door", "kit_mouth", "kit_seam")]
        reach = max(line, max(span_across(p)[1] for p in holder))
        for p in ps:
            self.assertGreaterEqual(span_across(p)[0], line - 1e-3)
            self.assertLessEqual(span_across(p)[0], reach + 1e-3)
        ground = [p for p in ps if p.z < FLOOR + 0.5]
        self.assertGreater(sum(2.0 * p.ar for p in ground), 0.9 * tk.CELL)
        for tag in ("T0", "T1", "T3", "T9", "T10"):
            self.assertEqual([f for f in result["failures"].get(tag, []) if f[0] in (way, lined)], [], tag)

    def test_a_doorway_with_no_leaf_is_shut_out_as_a_door_is(self):
        result = laid(*gate_map(), leaf=False)
        self.assertEqual({p.role for p in result["pieces"].get("h:west|") or []}, {sk.LINING})

    def test_a_wall_laid_as_an_inward_lining_is_shown_over_the_other_rooms_door(self):
        with open(os.path.join(tk.HERE, "data", "props", "wall_kits.json"), encoding="utf-8") as handle:
            kits = json.load(handle)["kits"]
        rows = {kit: {"base": "worked", "files": kits[kit]["files"], "variants": {}, "share": 1.0, "own": [1.0, 1.0, 1.0]}
                for kit in ("finish_mahogany", "finish_mahogany_inside")}
        sk.use({"edges": [], "kit_table": dict(tk.KIT_TABLE, **rows)})
        self.addCleanup(sk.use, {"edges": []})
        ps = laid(*housed_map())["pieces"].get("h:west|") or []
        self.assertTrue(ps)
        self.assertEqual({p.role for p in ps}, {sk.LINING})

    def test_a_lining_hangs_no_window(self):
        hung = {wall_kits.kit_file(own) for own in wall_kits.windows()}
        for name in sorted(wall_kits.kits()):
            row = wall_kits.row(name)
            details = [row.get("files", {}).get("wall_detail"), *row.get("variants", {}).get("wall_detail", [])]
            for own in (d for d in details if d in wall_kits.windows()):
                self.assertNotIn(inner_lining.windowless(wall_kits.kit_file(own)), hung, name)
        self.assertEqual(inner_lining.windowless(GATE), GATE)

    def test_a_room_the_cave_shell_draws_keeps_its_side(self):
        self.assertFalse(laid(*gate_map(), shell={"h"})["counts"]["inner_linings"])

    def test_half_size_rooms_side_by_side_are_not_one_place(self):
        rooms = {"a": tk.room(391.0, -30), "b": tk.room(390.5, -30), "c": tk.room(391.0, -30)}
        world = pw.make_world(rooms)
        world["plates"], world["scales"] = {}, {rid: 0.5 for rid in rooms}
        side = tk.closed("a", "west")
        self.assertFalse(sm.same_place(world, side, tk.closed("b", "west")))
        self.assertTrue(sm.same_place(world, side, tk.closed("c", "west")))

    def test_a_one_way_into_the_room_keeps_the_doorway(self):
        result = laid(*gate_map(leads_in=True))
        self.assertFalse(result["counts"]["inner_linings"])

    def test_a_twin_drawn_on_the_same_spot_keeps_the_doorway(self):
        self.assertFalse(laid(*twin_map())["counts"]["inner_linings"])

    def test_a_room_the_frame_draws_as_a_shell_keeps_its_side(self):
        self.assertFalse(laid(*gate_map(), over={"h": sm.SHELL})["counts"]["inner_linings"])

    def test_an_open_air_room_gets_no_lining(self):
        result = laid(*gate_map(terrain="FIELD", roofed=False))
        self.assertFalse(result["counts"]["inner_linings"])

    def test_a_room_standing_a_face_step_over_the_room_beside_it_looks_down(self):
        result = laid(*gate_map(below=4.0))
        self.assertFalse(result["counts"]["inner_linings"])

    def test_a_way_a_storey_over_the_room_is_not_in_its_wall(self):
        rooms, edges = gate_map(over_way=6.0)
        rooms["g"]["terrain"] = "CAVERN"
        result = laid(rooms, edges)
        self.assertEqual(result["held"].get("h:west|"), "stretch")
        self.assertFalse(result["counts"]["inner_linings"])


if __name__ == "__main__":
    unittest.main()
