"""Sockets S3 (docs/tasks/sockets/design.md 4.2, 3.3, section 8 "Hints"): the scale, the turn and the kit layout, rules on made-up rooms.
  - a solved scale is inside its band round the told size, or the gem fails R10; a hand number wins;
  - a composed gem's `size: auto` fills its cells at the share less the border, its frame the told size;
  - `turn: auto` picks the quarter turn that puts each exit table side on a door, the main exit breaking a tie; an enclosure turns 0;
  - the kit layout keeps every part inside the ring, off the gates' lanes and clear of the others, the same for the same row;
  - each hint (part at / corner / near / turn; row keep_clear / lane_width / drop / add / offset) is followed and held to the same rules;
  - the level: an on/atop gem keeps its members' solved floors; an away gem stands at its lowest way in (the fallback until the
    height solve places its bed); a hand `level` wins;
  - tools/gem_draft.py --kit gives a row that is sound and lays on made-up rooms.

    python3 -m unittest tests.test_gem_layout
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.sockets import gem_layout as gl  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402
from bake.shared import keys  # noqa: E402
from bake.sockets import socket_bed as sbed  # noqa: E402

RECORDS = {"tent": {"width": 3.6, "depth": 3.6}, "fire": {"width": 1.0, "depth": 1.0, "fire": {"kind": "campfire"}},
           "pot": {"width": 1.0, "depth": 1.0}, "rack": {"width": 1.0, "depth": 0.2}, "tree": {"width": 2.2, "depth": 1.8}}
GATES = [{"side": "west", "offset": 0.0}, {"side": "east", "offset": 0.0}, {"side": "south", "offset": 0.0}]
PARTS = [{"piece": "tent"}, {"piece": "tent"}, {"piece": "tent"}, {"piece": "fire"}, {"piece": "pot"}, {"piece": "rack"}, {"piece": "tree"}]


def room(x, y, f=10.0, ex=(), cls="field"):
    return {"f": f, "cx": float(x), "cy": float(y), "rect": (x - 0.5, y - 0.5, 1.0, 1.0), "cls": cls, "terrain": "FIELD", "realised": False,
            "exits": [(d, [t], ["EXIT"]) for d, t in ex]}


def piece_socket(rooms, size, told=None, turn=0.0, doors=None, exits=(), scale_auto=True, replaces=("sides",)):
    s = {"id": "gem.t", "gem": "room_model", "piece": "p", "space": None, "rooms": rooms, "cells": None, "span": (1, 1), "turn": turn,
         "cells_given": None, "replaces": list(replaces), "doors": doors, "gate": None, "base": "pad", "share": "auto", "size": size,
         "floor": 0.0, "sink": 0.0, "scale": 1.0, "told": told, "exits": list(exits), "offset": (0.0, 0.0)}
    if scale_auto:
        s["scale_auto"] = True
    return s


def layout(parts=PARTS, gates=GATES, hints=None, ident="gem.t", size=(11.6, 11.6)):
    return gl.lay_parts(ident, size, gates, "west", [dict(p) for p in parts], hints or {}, RECORDS)


def boxes(result):
    out = []
    for p in result["parts"]:
        hx, hy = gl.footprint(RECORDS[p["piece"]], p.get("scale", 1.0), p["turn"])
        out.append((p["at"][0] - hx, p["at"][1] - hy, p["at"][0] + hx, p["at"][1] + hy))
    return out


class Scale(unittest.TestCase):
    rooms = {"1": room(0, 0, ex=(("east", "2"),)), "2": room(1, 0)}

    def test_scale_inside_the_band(self):
        s = piece_socket({"1": "on"}, (10.0, 10.0))
        self.assertEqual(sbed.solve(s, self.rooms, 1.0), [])
        self.assertAlmostEqual(s["scale"], sbed.BAND[1], places=3, msg="room to spare: up to 1.3 of its told size")
        s = piece_socket({"1": "on"}, (14.0, 14.0))
        sbed.solve(s, self.rooms, sbed.MOUNTAIN_SHARE)
        self.assertGreaterEqual(s["scale"], sbed.BAND[0])
        self.assertLessEqual(s["size"][0] * s["scale"] + 2 * sbed.BORDER, sbed.MOUNTAIN_SHARE * sbed.CELL + 1e-6)

    def test_under_the_band_is_r10(self):
        s = piece_socket({"1": "on"}, (24.0, 24.0))
        self.assertEqual([f["rule"] for f in sbed.solve(s, self.rooms, 1.0)], ["R10"])
        row = sbed.lay({i: dict(r) for i, r in self.rooms.items()}, {i: {"kind": "blob", "f": 10.0, "tilt": (0, 0), "rects": [],
                                                                       "clip": (7.0,) * 4, "reach": 9.0} for i in self.rooms}, [s])[0]
        self.assertFalse(row["laid"])
        self.assertIn("R10", [f["rule"] for f in row["fails"]])

    def test_walked_side_not_owned_keeps_clear(self):
        owned = piece_socket({"1": "on"}, (10.0, 10.0), told=13.0)
        free = piece_socket({"1": "on"}, (10.0, 10.0), told=13.0, replaces=())
        sbed.solve(owned, self.rooms, 1.0)
        sbed.solve(free, self.rooms, 1.0)
        self.assertLess(free["scale"] * 10.0, owned["scale"] * 10.0)
        self.assertLessEqual(free["scale"] * 10.0, sbed.CELL - 2 * sbed.BORDER - 2 * sbed.WAY_CLEAR + 1e-6)

    def test_hand_number_wins(self):
        s = piece_socket({"1": "on"}, (10.0, 10.0), scale_auto=False)
        s["scale"] = 0.9
        self.assertEqual(sbed.solve(s, self.rooms, 1.0), [])
        self.assertEqual(s["scale"], 0.9)

    def test_composed_size_fills_its_cells(self):
        for share, told in ((1.0, 11.6), (sbed.MOUNTAIN_SHARE, 11.6), (1.0, 14.4)):
            s = dict(piece_socket({"2": "away"}, (0.0, 0.0), told=told), size_auto=True, enclosure={"kind": "palisade"})
            self.assertEqual(sbed.solve(s, self.rooms, share), [])
            world = s["size"][0] * s["scale"]
            self.assertLessEqual(world, share * sbed.CELL - 2 * sbed.BORDER + 1e-6, "the bed fits share x 16 less the border")
            self.assertGreater(world, share * sbed.CELL - 2 * sbed.BORDER - 0.01, "and takes all of it")
            self.assertAlmostEqual(s["size"][0], told, delta=0.01, msg="the frame is the told size, scaled as a whole")
        s = dict(piece_socket({"2": "away"}, (0.0, 0.0), told=20.0), size_auto=True)
        self.assertEqual([f["rule"] for f in sbed.solve(s, self.rooms, sbed.MOUNTAIN_SHARE)], ["R10"])


class Turn(unittest.TestCase):
    def test_turn_puts_the_doors_on_the_table_sides(self):
        # a model with doors at its front (north, 90) and its back (south, 270): exits arriving at E and W need a quarter turn
        s = piece_socket({}, (8, 8), doors=[90, 270], exits=[{"side": "E"}, {"side": "W", "main": True}])
        t = sbed.solve_turn(s)
        self.assertIn(t, (90.0, 270.0))
        # one door only (its front): the main exit's side wins
        s = piece_socket({}, (8, 8), doors=[90], exits=[{"side": "E", "main": True}])
        self.assertEqual(sbed.solve_turn(s), 270.0)
        s = piece_socket({}, (8, 8), doors=[90], exits=[{"side": "S", "main": True}])
        self.assertEqual(sbed.solve_turn(s), 180.0)

    def test_main_exit_breaks_the_tie(self):
        s = piece_socket({}, (8, 8), doors=[0, 90, 180, 270], exits=[{"side": "N"}, {"side": "W", "main": True}])
        self.assertEqual(sbed.solve_turn(s), 90.0, "four doors meet any turn: the front door faces the main exit (west)")

    def test_an_enclosure_turns_zero(self):
        s = dict(piece_socket({}, (8, 8), doors=[90], exits=[{"side": "E", "main": True}]), enclosure={"kind": "palisade"})
        self.assertEqual(sbed.solve_turn(s), 0.0)


class Layout(unittest.TestCase):
    def assertSound(self, result, size=(11.6, 11.6), gates=GATES, lane=gl.LANE_WIDTH, zones=()):
        inner = (size[0] / 2 - gl.EDGE, size[1] / 2 - gl.EDGE)
        bs = boxes(result)
        for k, b in enumerate(bs):
            self.assertTrue(-inner[0] - 1e-6 <= b[0] and b[2] <= inner[0] + 1e-6 and -inner[1] - 1e-6 <= b[1] and b[3] <= inner[1] + 1e-6,
                            "inside the ring")
            for g in gates:
                self.assertGreaterEqual(gl.seg_box(gl.gate_point(g, (size[0] / 2, size[1] / 2)), (0.0, 0.0), b), lane / 2 - 1e-6, "off the lanes")
            for o in bs[k + 1:]:
                self.assertFalse(b[0] < o[2] and o[0] < b[2] and b[1] < o[3] and o[1] < b[3], "no overlap")
            for z in zones:
                self.assertFalse(b[0] < z[2] and z[0] < b[2] and b[1] < z[3] and z[1] < b[3], "clear of a keep_clear box")

    def test_inside_off_lanes_no_overlap(self):
        r = layout()
        self.assertEqual((r["faults"], r["dropped"]), ([], []))
        self.assertEqual(len(r["parts"]), len(PARTS))
        self.assertSound(r)

    def test_stable_for_the_same_row(self):
        self.assertEqual(layout(), layout())

    def test_fire_in_the_middle_and_big_parts_at_the_back(self):
        r = layout()
        fire = next(p for p in r["parts"] if p["piece"] == "fire")
        self.assertLess(abs(fire["at"][0]) + abs(fire["at"][1]), 3.0, "the central feature near the middle")
        tents = [p["at"] for p in r["parts"] if p["piece"] == "tent"]
        self.assertGreaterEqual(sum(1 for t in tents if t[0] > 0), 2, "the main gate west: the big ones first at the east corners")

    def test_too_many_are_left_out_not_faulted(self):
        r = layout(parts=[{"piece": "tent"}] * 12)
        self.assertTrue(r["dropped"])
        self.assertEqual(r["faults"], [])
        self.assertSound(r)

    def test_hint_at_wins_and_is_checked(self):
        r = layout(parts=[{"piece": "pot", "at": [4.0, 4.0], "turn": 0}] + PARTS)
        self.assertIn({"piece": "pot", "at": [4.0, 4.0], "turn": 0.0}, r["parts"])
        bad = layout(parts=[{"piece": "pot", "at": [0.0, -3.0]}])
        self.assertEqual([f["hint"] for f in bad["faults"]], ["at"], "a hand place on a lane is a fault naming the hint")

    def test_hint_corner(self):
        r = layout(parts=[{"piece": "tree", "corner": "sw"}] + PARTS)
        tree = next(p for p in r["parts"] if p["piece"] == "tree")
        self.assertTrue(tree["at"][0] < 0 and tree["at"][1] < 0)
        self.assertSound(r)

    def test_hint_near(self):
        r = layout(parts=[{"piece": "rack", "near": "east"}])
        rack = r["parts"][0]
        self.assertGreater(rack["at"][0], 2.0, "near the east gate")
        self.assertSound(r)
        full = layout(parts=[{"piece": "tent", "near": "south"}] * 6)
        self.assertEqual({f["hint"] for f in full["faults"]}, {"near"}, "a hinted part with no place is a fault, not left out")

    def test_hint_turn(self):
        r = layout(parts=[{"piece": "rack", "turn": 45}])
        self.assertEqual(r["parts"][0]["turn"], 45.0)

    def test_hint_keep_clear(self):
        zone = [-5.0, 1.0, 5.0, 5.0]
        r = layout(hints={"keep_clear": [zone]})
        self.assertSound(r, zones=[zone])

    def test_hint_lane_width(self):
        r = layout(parts=PARTS[3:], hints={"lane_width": 3.0})
        self.assertSound(r, lane=3.0)

    def test_hint_drop_and_add(self):
        parts, faults = gl.expand([{"piece": "tent", "count": 3}, {"piece": "fire"}], drop=["tent"], add=[{"piece": "pot", "corner": "ne"}])
        self.assertEqual([p["piece"] for p in parts], ["tent", "tent", "fire", "pot"])
        self.assertEqual(faults, [])
        _parts, faults = gl.expand([{"piece": "fire"}], drop=["tent"])
        self.assertEqual([f["hint"] for f in faults], ["drop"])

    def test_hint_offset_moves_the_bed(self):
        rooms = {"1": room(0, 0, ex=(("east", "2"),)), "2": room(1, 0)}
        s = dict(piece_socket({"2": "away"}, (0.0, 0.0), told=10.0), size_auto=True, cells=[(0, 1)], cells_given=[(0, 1)], offset=(1.0, -0.5))
        put = sbed.placement(s, rooms, rooms)
        self.assertEqual(put[2], (1.0 / sbed.CELL, 1.0 - 0.5 / sbed.CELL))
        self.assertLessEqual(s["size"][0] * s["scale"], sbed.CELL - 2 * sbed.BORDER - 2.0 + 1e-6, "the room for it shrinks by the offset")

    def test_hand_layout_kept(self):
        self.assertFalse(gl.wanted([{"piece": "a", "at": [0, 0]}], {}))
        self.assertTrue(gl.wanted([{"piece": "a"}], {}))
        self.assertTrue(gl.wanted([{"piece": "a", "at": [0, 0]}], {"drop": ["b"]}))

    def test_kit_names_one_list(self):
        self.assertEqual(sorted(gl.KITS), sorted(hand_layers.KIT_NAMES))
        records = gl.pieces()
        for kit in gl.KITS.values():
            for p in kit["parts"]:
                self.assertIn(p["piece"], records, "a kit names installed pieces")


class Level(unittest.TestCase):
    """The bed's level (the user, 2026-11-22: readings win; a hilltop place is never dropped to the ways at its foot)."""

    def test_hilltop_on_gem_keeps_its_solved_floor(self):
        rooms = {"1": room(0, 0, 20.0, (("east", "4"), ("west", "3"))), "4": room(1, 0, 21.0, (("east", "2"), ("west", "1"))),
                 "2": room(2, 0, 12.0, (("west", "4"),)), "3": room(-1, 0, 15.0, (("east", "1"),))}
        plates = {i: {"kind": "blob", "f": r["f"], "tilt": (0, 0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}
        s = dict(piece_socket({"1": "on", "4": "on"}, (6.0, 6.0), scale_auto=False), span=(2, 1))
        row = sbed.lay(rooms, plates, [s])[0]
        self.assertTrue(row["laid"], row["reason"])
        self.assertEqual(row["level"], 20.5, "the members' solved floors (their median), above the ways at its foot")
        self.assertEqual(row["level_source"], "rooms")

    def away(self, level=None):
        rows = [{"id": "gem.c", "socket": "land", "gem": "instance_front", "space": "space:c", "rooms": {"mume:1": "away", "mume:2": "away"},
                 "cells": [[5, 0]], "size": [8.0, 8.0], "turn": 0, "base": "pad", "share": "auto",
                 "exits": [{"key": "1 east", "side": "W", "way": "opening", "size": "large", "leaf": "none", "main": True},
                           {"key": "2 west", "side": "E", "way": "opening", "size": "large", "leaf": "none"}]}]
        if level is not None:
            rows[0]["level"] = level
        rooms = {"1": room(4, 0, 10.0, (("east", "9"),)), "2": room(6, 0, 13.0, (("west", "9"),))}
        sockets, refused = sbed.resolve(rows, {"mume:1": "1", "mume:2": "2"}, {})
        self.assertEqual(refused, [])
        plates = {i: {"kind": "blob", "f": r["f"], "tilt": (0, 0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}
        row = sbed.lay(rooms, plates, sockets)[0]
        self.assertTrue(row["laid"], row["reason"])
        return row

    def test_away_fallback_at_the_lowest_way(self):
        row = self.away()
        self.assertEqual((row["level"], row["level_source"]), (10.0, "fallback"))

    def test_hand_level_wins(self):
        self.assertEqual(self.away(level=11.5)["level"], 11.5)
        self.assertEqual(self.away(level="lowest")["level"], 10.0)
        row = self.away(level="highest")
        self.assertEqual((row["level"], row["level_source"]), (13.0, "hand"))

    def test_a_level_of_way_stands_at_the_main_way_and_is_no_node_of_the_solve(self):
        row = self.away(level="way")
        self.assertEqual((row["level"], row["level_source"]), (10.0, "way"))        # the `main` way's floor, whichever way is lower or higher
        from bake.sockets import gem_nodes
        self.assertEqual(gem_nodes.away_rows([{"space": "space:c", "rooms": {"1": "away"}, "level": "way"}]), [])

    def test_a_way_pad_paints_no_walk(self):
        from types import SimpleNamespace
        from bake.paint import surface_paint
        walks = [{"a": "-7", "b": "1"}, {"a": "1", "b": "2"}, {"a": "-8", "b": "3"}]
        context = SimpleNamespace(corridor_records=walks, beds={"-7": {"by_way": True}, "-8": {}}, site_roads={})
        self.assertEqual(surface_paint.painted_walks(context), walks[1:])

    def test_a_way_pad_takes_its_rooms_solved_floor_and_does_not_hold_it(self):
        from bake.sockets import socket_fit
        row = {"id": "gem.c", "laid": True, "drawn": True, "by_way": True, "way_room": "1", "sill": 0.5, "sill_way": "1", "scale": 2.0, "level": 9.0,
               "threshold": 10.0, "bed": "-7"}
        socket, plates, planes = {"id": "gem.c"}, {"-7": {"f": 9.0}}, {"1": (12.0, 0.1, 0.0), "-7": (9.0, 0.0, 0.0)}
        self.assertEqual(socket_fit.threshold_rooms([row]), set())
        self.assertEqual(socket_fit.pads_follow_ways([socket], [row], plates, planes), {"gem.c": 11.0})
        self.assertEqual((row["level"], row["threshold"], plates["-7"]["f"], planes["-7"][0], socket["way_floor"]), (11.0, 12.0, 11.0, 11.0, 12.0))
        self.assertEqual(socket_fit.threshold_faults(row, {"1": 12.0}), [])


class Draft(unittest.TestCase):
    def test_kit_row_resolves_and_fits(self):
        import gem_draft
        view = {"1": [("east", ["9"], ("EXIT", "DOOR"), (), None)], "2": [("west", ["9"], ("EXIT",), (), None)], "9": []}
        row = gem_draft.draft(view, ["1", "2"], place="away", cells=[[5, 0]], gem="instance_front", ways_into={"1 east", "2 west"},
                              kit="orc-camp", front="1 east", space="space:t")
        self.assertEqual(row["turn"], "auto")
        self.assertEqual(row["size"], "auto")
        table = {e["key"]: e for e in row["exits"]}
        self.assertEqual((table["1 east"]["way"], table["1 east"]["leaf"], table["1 east"].get("main")), ("gate", "double", True))
        self.assertEqual((table["2 west"]["way"], table["2 west"]["leaf"]), ("opening", "none"))
        row.update(reason="r", author="a", made="2026-11-21")
        self.assertEqual(hand_layers.gem_fault(row), "")
        rooms = {"1": room(4, 0, 10.0, (("east", "9"),), cls="mountains"), "2": room(6, 0, 11.0, (("west", "9"),), cls="mountains")}
        sockets, refused = sbed.resolve([row], keys.room_index({"1": {}, "2": {}}, own=True), {})
        self.assertEqual(refused, [])
        plates = {i: {"kind": "blob", "f": r["f"], "tilt": (0, 0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}
        out = sbed.lay(rooms, plates, sockets)[0]
        self.assertTrue(out["laid"], out["reason"])
        self.assertEqual(out["dropped"], [])
        self.assertEqual(len(out["parts"]), sum(p.get("count", 1) for p in gl.KITS["orc-camp"]["parts"]))
        self.assertTrue(all("at" in p for p in out["parts"]), "the bake writes every part's place")
        self.assertTrue(sbed.BAND[0] <= out["scale"] <= sbed.BAND[1])


if __name__ == "__main__":
    unittest.main()
