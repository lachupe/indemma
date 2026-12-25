"""FEAT.287 step 1: the fit check of a gem in its socket (bake/sockets/socket_fit.py). Rules on made-up rooms, no map:
  - a gem failing each rule (R1-R5, R7) is not laid, not drawn, and its row names the room, the rule and the numbers;
  - a way in too steep for its walk gets a stair on that way (the corridor laid again at the stair's grade); one too steep for the stair is
    climbed (the map's way up a face) and holds no walk rule on the final land; one past a climb's grade fails R6 and the gem is not drawn; on a made-up surface the stair's corridor is the surface's own (surface_bake.synthetic(), quick);
  - on the final land: the bed meets its level within 0.05, else the gem is not drawn; a way in left over the walk rule fails R6;
  - the side land lays its built steps on a socket's stair (a made way whose climb is the stair);
  - an AWAY gem's bed is the gem's on the final land (bed_mask(), hold_beds(): landing 4b17906d8, three beds notched 1.15-1.64 under their
    level): every point inside its turned rectangle at its level, the land round it as it was, a gem with a room on it untouched.

    python3 -m unittest tests.test_socket_fit
"""
import os
import sys
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.side_pieces import side_land as sl  # noqa: E402
from bake.sockets import socket_bed as sbed  # noqa: E402
from bake.sockets import socket_fit as fit  # noqa: E402


def exits(*pairs, flags=("EXIT",)):
    return [(d, [t], list(flags)) for d, t in pairs]


def room(x, y, f=10.0, ex=(), cls="hills", w=1.0, h=1.0, realised=False, terrain="HILLS"):
    return {"f": f, "cx": float(x), "cy": float(y), "rect": (x - 0.5, y - 0.5, w, h), "cls": cls, "exits": exits(*ex), "realised": realised,
            "terrain": terrain}


def socket(rooms, size=(12.0, 12.0), cells=None, span=(1, 1), turn=0.0, replaces=(), doors=None, gate=None, floor=2.36, gem="room_model"):
    listed = [tuple(c) for c in cells] if cells else None
    return {"id": "gem.t", "gem": gem, "piece": "p", "space": None, "rooms": rooms, "cells": listed, "cells_given": listed, "span": span,
            "turn": turn, "base": "sunk", "share": "auto", "size": size, "floor": floor, "sink": 1.9, "replaces": list(replaces), "doors": doors,
            "gate": gate}


def hill():
    """A hill top (1) with a way in from each side."""
    return {"1": room(0, 0, 17.0, (("north", "2"), ("south", "3"), ("west", "4"), ("east", "5"))),
            "2": room(0, 1, 14.0, (("south", "1"),)), "3": room(0, -1, 15.0, (("north", "1"),)),
            "4": room(-1, 0, 15.5, (("east", "1"),)), "5": room(1, 0, 14.5, (("west", "1"),))}


def plates(rooms):
    return {i: {"kind": "blob", "f": r["f"], "tilt": (0.0, 0.0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}


def lay(rooms, s, rivers=()):
    return sbed.lay(rooms, plates(rooms), [s], rivers)[0]


class Settlement(unittest.TestCase):
    """MAPEDIT.1477: a town drawn small stands inside its hedge, so its row's own parts belong to a gate; its hedge's line is the one the ring is laid on."""
    RECORDS: ClassVar[dict] = {"gate": {"width": 4.0, "depth": 2.0}}

    def row(self, *at, **more):
        row = dict({"id": "gem.t", "centre": [0.0, 0.0], "turn": 0.0, "scale": 1.0, "size": [15.0, 15.0], "half": [8.0, 8.0],
                    "enclosure": {"kind": "hedge", "inset": 1.5, "gates": [{"side": "west", "offset": 0.0, "room": "1"}]},
                    "parts": [{"piece": "gate", "at": list(at), "turn": 90}]}, **more)
        row["enclosure"] = dict(row["enclosure"], **fit.hedge_line(row))
        return row

    def test_the_game_is_told_the_line_the_hedge_is_laid_on(self):
        for more in ({}, {"ditch": {"side": ["west"], "width": 2.0, "depth": 1.0}}):
            row = self.row(-6.0, 0.0, **more)
            for side, at in fit.ring_lines(row, 1.5).items():
                self.assertAlmostEqual(row["enclosure"]["lines"][side], at, places=3)

    def test_a_lower_hedge_is_no_thicker(self):
        tall = self.row(-6.0, 0.0)
        low = fit.hedge_line(dict(tall, enclosure=dict(tall["enclosure"], height=0.8)))
        self.assertLess(low["thick"], tall["enclosure"]["thick"])

    def test_a_part_on_the_line_at_its_gate_stands(self):
        self.assertEqual(fit.settlement_faults(self.row(-6.0, 0.0), self.RECORDS), [])

    def test_a_part_inside_the_hedge_or_away_from_every_gate_is_told(self):
        for at in ((0.0, 0.0), (-6.0, 4.0), (6.0, 0.0), (-11.0, 0.0)):
            told = fit.settlement_faults(self.row(*at), self.RECORDS)
            self.assertEqual([f["rule"] for f in told], ["R12"], at)


class Geometry(unittest.TestCase):
    def assertFails(self, row, rule, room=None):
        self.assertFalse(row["laid"])
        self.assertFalse(row["drawn"], "a gem failing the fit check is not drawn")
        self.assertIn(rule, [f["rule"] for f in row["fails"]], row["fails"])
        if room is not None:
            self.assertIn(room, [f["room"] for f in row["fails"] if f["rule"] == rule])
        self.assertTrue(all(f["detail"] for f in row["fails"]), "each fault says why")
        self.assertIn(rule, fit.line(row), "the report line names the rule")

    def test_a_gem_that_fits_is_laid_and_drawn(self):
        row = lay(hill(), socket({"1": "atop"}, replaces=("sides",), doors=[0, 90, 180, 270]))
        self.assertTrue(row["laid"] and row["drawn"], row["fails"])
        self.assertEqual(row["ways_in"], [["2", "1"], ["3", "1"], ["4", "1"], ["5", "1"]])

    def test_r1_drawn_in_place(self):
        rooms = hill()
        rooms["1"]["rect"] = (-0.5, -0.5, 0.6, 1.0)
        self.assertFails(lay(rooms, socket({"1": "atop"}, size=(6.0, 6.0))), "R1", "1")
        rooms = hill()
        rooms["1"]["realised"] = True
        self.assertFails(lay(rooms, socket({"1": "on"})), "R1", "1")

    def test_r2_big_enough(self):
        rooms = hill()
        rooms["1"]["cls"] = "mountains"
        self.assertFails(lay(rooms, socket({"1": "atop"}, size=(14.0, 14.0))), "R2")

    def test_r3_no_water_in_the_bed(self):
        rooms = hill()
        rooms["1"]["cls"] = "water"
        self.assertFails(lay(rooms, socket({"1": "on"})), "R3", "1")
        self.assertFails(lay(hill(), socket({"1": "on"}), rivers=[[(-2.0, 0.1), (2.0, 0.1)]]), "R3")

    def test_r4_fits_the_grid(self):
        rooms = hill()
        rooms["6"] = room(1, 1, 15.0)
        # a footprint of two cells corner to corner: the bed between them reaches the two cells not listed
        self.assertFails(lay(rooms, socket({"1": "on"}, cells=[(0, 0), (1, 1)], span=(2, 2), size=(14.0, 14.0))), "R4")
        # a size of two cells centred on its room takes in a neighbour that the gem does not name
        self.assertFails(lay(rooms, socket({"1": "on"}, span=(2, 1), size=(20.0, 12.0))), "R4")
        row = lay(hill(), dict(socket({"1": "on"}, cells=[(0, 0)]), cells_given=[(0.5, 0.0)]))
        self.assertFails(row, "R4")

    def test_r5_doors_meet_the_ways(self):
        # gateways east and north only: the ways in from the west and the south meet none
        self.assertFails(lay(hill(), socket({"1": "atop"}, replaces=("sides",), doors=[0, 90])), "R5", "4")
        rooms = hill()
        rooms["1"]["exits"] = exits(("north", "2"), ("south", "3"))
        # four gateways, two ways: a gateway looks onto a side with no way
        self.assertFails(lay(rooms, socket({"1": "atop"}, replaces=("sides",), doors=[0, 90, 180, 270])), "R5")
        # a turned gem's doors turn with it
        self.assertTrue(lay(rooms, socket({"1": "atop"}, replaces=("sides",), doors=[0, 180], turn=90))["laid"])
        # without drawing its sides a gem's doors are not checked
        self.assertTrue(lay(rooms, socket({"1": "atop"}, doors=[0]))["laid"])

    def test_r5_an_enclosure_gate_faces_the_room_it_is_entered_from(self):
        rooms = {"6": room(0, 1, 9.0, (), cls="field")}
        good = socket({"6": "away"}, size=(10.0, 10.0), cells=[(0, 0)], replaces=("sides",), gate="north", gem="instance_front", floor=0.0)
        self.assertTrue(lay(rooms, good)["laid"])
        self.assertFails(lay(rooms, dict(good, gate="south")), "R5", "6")

    def test_r7_places_known(self):
        self.assertFails(lay(hill(), socket({"1": "under"})), "R7", "1")
        self.assertFails(lay(hill(), socket({"1": "atop"}, floor=0.0)), "R7", "1")

    def test_a_climbed_way_is_no_walk(self):
        rooms = hill()
        rooms["2"]["exits"] = exits(("south", "1"), flags=("EXIT", "CLIMB"))
        rooms["1"]["exits"] = exits(("north", "2"), ("south", "3"), flags=("EXIT", "CLIMB")) + exits(("west", "4"), ("east", "5"))
        row = lay(rooms, socket({"1": "atop"}))
        self.assertNotIn(["2", "1"], row["ways_in"])
        self.assertNotIn(["3", "1"], row["ways_in"])
        self.assertIn(["4", "1"], row["ways_in"])


def entry(room, direction, side, way="door"):
    return {"key": "%s %s" % (room, direction), "room": room, "direction": direction, "side": side, "way": way, "size": "small", "leaf": "single"}


def with_table(rooms, *entries):
    s = socket({"1": "atop"}, replaces=("sides",))
    s["exits"] = list(entries)
    return s


class ExitTable(unittest.TestCase):
    """R8 (FEAT.348): a row's exit table is true to the map; a row without one is not checked."""
    # hill(): gem room 1, ways in from 2 (its south), 3 (north), 4 (east), 5 (west)
    full = (entry("2", "south", "N"), entry("3", "north", "S"), entry("4", "east", "W"), entry("5", "west", "E"))

    def rules(self, s):
        return [(f["rule"], f["room"], f["detail"]) for f in fit.table(s, hill())]

    def test_a_row_without_a_table_is_not_checked(self):
        self.assertEqual(fit.table(socket({"1": "atop"}), hill()), [])

    def test_table_holds_every_crossing_exit_once(self):
        self.assertEqual(self.rules(with_table(hill(), *self.full)), [])
        short = self.rules(with_table(hill(), *self.full[:3]))
        self.assertEqual([r[:2] for r in short], [("R8", "1")])
        self.assertIn("not in the exit table", short[0][2])
        # a way named by both its exits (2's south and 1's north) stands twice
        twice = self.rules(with_table(hill(), *self.full, entry("1", "north", "N")))
        self.assertEqual([r[0] for r in twice], ["R8"])
        self.assertIn("2 times", twice[0][2])
        # the same refusal stops the gem laying: not laid, not drawn, the reason in its row
        row = lay(hill(), with_table(hill(), *self.full[:3]))
        self.assertFalse(row["laid"] or row["drawn"])
        self.assertIn("R8", [f["rule"] for f in row["fails"]])
        self.assertTrue(lay(hill(), with_table(hill(), *self.full))["laid"])

    def test_table_key_is_a_real_exit(self):
        for bad in (entry("2", "north", "S"), entry("9", "south", "N"), entry("1", "up", "top")):
            found = self.rules(with_table(hill(), *self.full, bad))
            self.assertTrue(any("not an exit of the map" in f[2] for f in found), (bad, found))
        gone = hill()
        gone["2"]["exits"] = exits(("south", "1"), flags=("NO_EXIT",))
        self.assertTrue(any("not an exit" in f["detail"] for f in fit.table(with_table(gone, *self.full), gone)))

    def test_side_is_the_arriving_side(self):
        for direction, side in (("west", "E"), ("east", "W"), ("north", "S"), ("south", "N"), ("up", "bottom"), ("down", "top")):
            self.assertEqual(fit.arriving_side(direction, False), side)
        for direction, side in (("west", "W"), ("east", "E"), ("north", "N"), ("south", "S"), ("up", "top"), ("down", "bottom")):
            self.assertEqual(fit.arriving_side(direction, True), side)
        wrong = self.rules(with_table(hill(), entry("2", "south", "S"), *self.full[1:]))
        self.assertEqual(len(wrong), 1)
        self.assertIn("arrives at the N side", wrong[0][2])
        # a key on the gem's own room names the side it leaves by
        own = with_table(hill(), self.full[0], self.full[1], self.full[3], entry("1", "west", "W"))
        self.assertEqual(self.rules(own), [])


class Stairs(unittest.TestCase):
    def setUp(self):
        self.row = lay(hill(), socket({"1": "atop"}))
        self.pairs = {(t, u): {"climb": False, "flow": None, "kind": "walk"} for t, u in (("1", "2"), ("1", "3"), ("1", "4"), ("1", "5"), ("6", "7"))}

    def rec(self, a, b, steep):
        return {"a": a, "b": b, "steep": steep, "d": 9.0, "run": 6.0 if steep else 16.0, "g_walk": 0.7}

    def test_a_too_steep_way_in_gets_a_stair(self):
        laid = []

        def again(key, info):
            laid.append((key, info))
            return dict(self.rec(*key, steep=True), run=10.8, stair=True, g_walk=1.0)       # (bent to its need: at its grade)
        recs = [self.rec("1", "2", True), self.rec("1", "3", False), self.rec("6", "7", True)]
        out = fit.stairs([self.row], self.pairs, recs, again)
        self.assertEqual([k for k, _ in laid], [("1", "2")], "only the socket's steep way in is laid again; another steep way is not a socket's")
        self.assertTrue(laid[0][1]["stair"])
        self.assertTrue(out[0]["stair"])
        self.assertEqual(self.row["stairs"], [["2", "1"]])
        self.assertTrue(self.pairs[("1", "2")]["stair"])
        self.assertTrue(self.row["drawn"])

    def test_a_way_too_steep_for_a_stair_is_climbed(self):
        out = fit.stairs([self.row], self.pairs, [self.rec("1", "2", True)],
                         lambda key, info: dict(self.rec(*key, steep=True), stair=True, g_walk=1.0))      # (grade 1.8: over 45 degrees, under a climb's)
        self.assertTrue(self.row["drawn"], self.row["fails"])
        self.assertEqual(self.row["stairs"], [["2", "1"]], "its stair stays laid")
        self.assertEqual(self.row["climbs"], [["2", "1"]])
        self.assertTrue(out[0]["stair"])
        self.assertIn("climbed", fit.line(self.row))

    def test_past_a_climb_and_the_gem_is_not_drawn(self):
        from bake.shared.surface_recipe import G_CLIMB
        run = 1.2 * 9.0 / G_CLIMB * 0.8                                                  # (a grade past the climb's)
        out = fit.stairs([self.row], self.pairs, [self.rec("1", "2", True)],
                         lambda key, info: dict(self.rec(*key, steep=True), run=run, g_walk=1.0))
        self.assertFalse(self.row["drawn"])
        self.assertEqual([(f["rule"], f["room"]) for f in self.row["fails"]], [("R6", "2")])
        self.assertFalse(out[0].get("stair"))
        self.assertIn("R6", fit.line(self.row))


class Surface(unittest.TestCase):
    """A made-up hill top with a gem ATOP it, a way in from far below on the north (a stair) and one from further below on the south (too
    steep for a stair: climbed)."""
    NORTH = 9.5         # a rise the hills' walk cannot take between the bed and its plate, a stair can
    SOUTH = -8.0        # a rise no stair takes, a climb does

    @classmethod
    def build(cls, south):
        from bake.surface import surface_bake as sb
        box = {"west": 0, "east": 8, "south": 0, "north": 8}

        def r(i, x, y, f, ex, terrain="HILLS"):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": exits(*ex)}
        rooms = [r("1", 4, 4, 17.0, (("north", "2"), ("south", "3"), ("west", "4"), ("east", "5"))),
                 r("2", 4, 5, cls.NORTH, (("south", "1"),)), r("3", 4, 3, south, (("north", "1"),)),
                 r("4", 3, 4, 16.0, (("east", "1"),)), r("5", 5, 4, 16.0, (("west", "1"),))]
        inputs = sb.synthetic(box, rooms, land=12.0)
        inputs["sockets"] = [socket({"1": "atop"}, size=(12.0, 12.0))]
        doc = sb.build(inputs, "quick", 2, lambda m: None)["document"]
        return doc, doc["sockets"]["list"][0]

    @classmethod
    def setUpClass(cls):
        cls.doc, cls.row = cls.build(cls.SOUTH)

    def test_the_north_way_is_a_stair_and_the_south_climbed(self):
        self.assertTrue(self.row["laid"] and self.row["drawn"], self.row.get("fails"))
        self.assertIn(["2", "1"], self.row["stairs"], self.row)
        self.assertNotIn(["4", "1"], self.row["stairs"])
        self.assertEqual(self.row["climbs"], [["3", "1"]])
        self.assertNotIn(("2", "1"), {(w["a"], w["b"]) for w in self.doc["steep_walks"]}, "the stair's corridor is within its grade")


class SurfacePastAClimb(unittest.TestCase):
    """The same hill with its south way in further down than a climb takes: R6 fails; where a failed gem keeps the old drawing the bed is
    out again (the hill top's own plate and floor), its stairs too."""

    def test_the_south_way_fails_and_the_bed_is_out(self):
        doc, row = Surface.build(-20.0)
        self.assertFalse(row["drawn"])
        self.assertIn(("R6", "3"), [(f["rule"], f["room"]) for f in row["fails"]])
        if not fit.FAILED_KEEPS_OLD:
            self.assertTrue(row["laid"])
            return
        self.assertFalse(row["laid"], "no bed")
        self.assertEqual(row["stairs"], [])
        self.assertAlmostEqual(doc["plates"]["1"]["f"], 17.0, delta=0.01, msg="the hill top keeps its own floor")
        self.assertIn(("1", "2"), {(w["a"], w["b"]) for w in doc["steep_walks"]}, "its north way a walk again, no stair")


class FinalLand(unittest.TestCase):
    def row(self):
        row = lay(hill(), socket({"1": "atop"}))
        self.assertTrue(row["drawn"])
        return row

    def test_the_bed_meets_its_level(self):
        row = self.row()
        self.assertEqual(fit.post([row], lambda x, y: row["level"] + 0.04, [], []), [])
        self.assertTrue(row["drawn"])
        found = fit.post([row], lambda x, y: row["level"] + (0.3 if x > 0 else 0.0), [], [])
        self.assertFalse(row["drawn"])
        self.assertEqual([f["rule"] for _g, f in found], ["R6"])

    def test_a_way_left_steep_fails(self):
        row = self.row()
        found = fit.post([row], lambda x, y: row["level"], [["3", "1"]], [])
        self.assertFalse(row["drawn"])
        self.assertEqual([f["room"] for _g, f in found], ["3"])
        row = self.row()
        fit.post([row], lambda x, y: row["level"], [["7", "8"]], [{"a": "1", "b": "5", "grade": 0.7, "limit": 0.7}])
        self.assertTrue(row["drawn"], "a corridor bent to its limit is walkable")
        fit.post([row], lambda x, y: row["level"], [["7", "8"]], [{"a": "1", "b": "5", "grade": 0.9, "limit": 0.7}])
        self.assertFalse(row["drawn"], "a way the surface left steep fails too")

    def test_a_climbed_way_holds_no_walk_rule(self):
        row = dict(self.row(), climbs=[["3", "1"]])
        found = fit.post([row], lambda x, y: row["level"], [["3", "1"]], [{"a": "1", "b": "3", "grade": 1.8, "limit": 1.0}])
        self.assertEqual(found, [])
        self.assertTrue(row["drawn"], "a climbed way (steeper than a stair) is no walk on the final land")


class SideLand(unittest.TestCase):
    def test_a_socket_stair_is_a_made_climb(self):
        edge = {"a": "1", "b": "2", "dir_a": "north", "dir_b": "south", "key": "1:north|2:south", "kind": "open", "class_pair": "land>land/level"}
        plates = {"1": {"c": [0, 0], "class": "hills"}, "2": {"c": [0, 1], "class": "hills"}}
        names = {"1": ("Crown", "HILLS", "Grass."), "2": ("Slope", "HILLS", "Grass.")}
        plain, _ = sl.walked_ways([edge], {}, plates, names)
        self.assertFalse(plain[0]["made"] or plain[0]["climb"])
        stair, _ = sl.walked_ways([edge], {}, plates, names, stairs=[["2", "1"]])
        self.assertTrue(stair[0]["made"] and stair[0]["climb"] and stair[0]["built"])


class HiddenWays(unittest.TestCase):
    """A HIDDEN way into a closed model: the wall stays plain wall (socket_fit.stays_wall(), the stage's R5 and the model check's one rule)."""

    def rooms(self):
        return {"1": room(0, 0, ex=(("north", "2"), ("south", "3"))), "2": room(0, 1), "3": room(0, -1)}

    def closed(self, hidden):
        s = socket({"1": "on"}, replaces=("sides",), doors=[270])     # one door, south: the north way has none
        fit.give_hidden([s], {"1": {"hidden": hidden}})
        return s

    def test_a_hidden_way_needs_no_door(self):
        (row,) = sbed.lay(self.rooms(), {i: {"reach": 0.0} for i in self.rooms()}, [self.closed(["north"])], undo={}, beds={})
        self.assertEqual([f for f in row["fails"] if f["rule"] == "R5"], [])

    def test_a_plain_way_still_needs_its_door(self):
        (row,) = sbed.lay(self.rooms(), {i: {"reach": 0.0} for i in self.rooms()}, [self.closed([])], undo={}, beds={})
        self.assertTrue(any(f["rule"] == "R5" and f["room"] == "2" for f in row["fails"]), row["fails"])

    def test_the_model_check_reads_the_same_rule(self):
        import gem_spec
        row = {"id": "g", "size": [10.0, 10.0], "exits": [{"key": "1 north", "side": "S", "way": "door", "leaf": "single", "size": "small"}]}
        self.assertTrue(gem_spec.spec_of(row, hidden=[["1", "north"]])["walls"]["front"][0]["hidden"])
        self.assertIn("unbroken", gem_spec.prompt_lines(gem_spec.spec_of(row, hidden=[["1", "north"]]))[1])
        self.assertNotIn("hidden", gem_spec.spec_of(row)["walls"]["front"][0])

    def test_either_face_of_a_way_is_hidden(self):
        from bake.shared import mapxml
        def r(i, *ex):
            return mapxml.MapRoom(i, "", "", "", 0, 0, 0, "", "", "", "", "", "", "", "", "", (), (), tuple(ex))
        rooms = [r("1", mapxml.MapExit("north", ("2",), ("DOOR",), ("HIDDEN",), None)), r("2", mapxml.MapExit("south", ("1",), ("DOOR",), (), None))]
        self.assertEqual(mapxml.hidden_ways(rooms), {("1", "north"), ("2", "south")})


class FloorSocket(unittest.TestCase):
    """A model on a room's own floor (socket_bed.floor_row()): rules on a made-up room."""
    id_of = {"mume:7": "7", "mume:8": "8"}
    map_rooms = {"7": {"exits": [("west", ["8"], []), ("up", ["8"], [])], "hidden": []}, "8": {"exits": [], "hidden": []}}

    def row(self, **kw):
        return dict({"id": "gem.f", "socket": "floor", "gem": "object_model", "piece": "p", "rooms": {"mume:7": "on"}, "cells": [1, 1],
                     "at": [4.0, 0.0], "turn": 0}, **kw)

    def lay(self, row, gem=None, rooms=None):
        return sbed.floor_row(row, self.id_of, {"p": dict({"size": [2.0, 1.0]}, **(gem or {}))}, rooms or self.map_rooms)

    def rules(self, got):
        return [f["rule"] for f in got["fails"]]

    def test_a_model_clear_of_the_way_stands(self):
        got = self.lay(self.row())
        self.assertTrue(got["laid"] and got["drawn"], got)
        self.assertEqual((got["at"], got["scale"]), ([4.0, 0.0], 1.0))

    def test_a_model_on_the_ways_line_is_refused(self):
        self.assertEqual(self.rules(self.lay(self.row(at=[-3.0, 0.0]))), ["R5"])

    def test_a_door_on_that_side_lets_the_way_in(self):
        self.assertTrue(self.lay(self.row(at=[-3.0, 0.0]), {"doors": [180]})["laid"])

    def test_a_hidden_way_needs_neither(self):
        rooms = dict(self.map_rooms, **{"7": dict(self.map_rooms["7"], hidden=["west"])})
        self.assertTrue(self.lay(self.row(at=[-3.0, 0.0]), rooms=rooms)["laid"])

    def test_a_model_past_its_cell_is_refused(self):
        self.assertIn("R2", self.rules(self.lay(self.row(at=[7.5, 0.0]))))

    def test_one_room_on_it(self):
        self.assertIn("R7", self.rules(self.lay(self.row(rooms={"mume:7": "on", "mume:8": "on"}))))
        self.assertIn("R7", self.rules(self.lay(self.row(rooms={"mume:7": "atop"}))))
        self.assertIn("R7", self.rules(self.lay(self.row(rooms={"mume:9": "on"}))))

    def test_no_land_row_comes_of_it(self):
        sockets, refused = sbed.resolve([self.row()], self.id_of, {"p": {"size": [2.0, 1.0]}})
        self.assertEqual((sockets, refused), ([], []))


class NoPlate(unittest.TestCase):
    def test_a_member_with_no_plate_is_refused_by_name(self):
        rooms = {"1": room(0, 0)}
        s = socket({"1": "on", "22": "on"})
        (row,) = sbed.lay(rooms, {"1": {"reach": 0.0}}, [s], undo={}, beds={})
        self.assertFalse(row["laid"])
        self.assertEqual([(f["rule"], f["room"]) for f in row["fails"]], [("R7", "22")])
        self.assertIn("space", row["fails"][0]["detail"])

    def test_the_stage_before_the_plates_passes_it_over(self):
        s = socket({"1": "on", "22": "on"})
        s["exits"] = [{"key": "1 north", "room": "1", "direction": "north", "side": "N"}]
        self.assertEqual(sbed.entered_sides([s], {"1": room(0, 0)}), set())


if __name__ == "__main__":
    unittest.main()


class BedHold(unittest.TestCase):
    """bed_mask() and hold_beds() on a made-up fine grid: 4 x 4 cells (west 0, north 0), 8 points a cell."""

    def row(self, **more):
        r = {"id": "gem.t", "laid": True, "drawn": True, "rooms": {"5": "away"}, "centre": [1.5, -1.5], "half": [6.0, 4.0], "turn": 0.0,
             "level": 12.0}
        r.update(more)
        return r

    def grid(self):
        import numpy as np
        return np.full((32, 32), 10.0)

    def test_the_bed_is_held_at_its_level_and_nothing_else_moves(self):
        import numpy as np
        fine = self.grid()
        fine[12:20, 4:12] = 8.5                     # a notch cut into the bed's west part
        got = fit.hold_beds([self.row()], fine, 0, 0, 8)
        self.assertGreater(got["gem.t"], 0)
        land = sl.Fine(fine, 0, 0, per=8)
        for dx, dy in ((0, 0), (-5.0, 3.0), (5.0, -3.0), (-5.0, -3.0)):
            self.assertAlmostEqual(float(land.at(24.0 + dx, -24.0 + dy)), 12.0, places=6, msg="inside the bed at %s" % ((dx, dy),))
        self.assertEqual(float(fine[0, 0]), 10.0, "outside the bed the land is as it was")
        self.assertEqual(int((fine == 12.0).sum()), got["gem.t"])
        self.assertTrue(np.array_equal(fit.bed_mask([self.row()], fine.shape, 0, 0, 8), fine == 12.0))

    def test_an_open_water_strip_is_never_the_beds(self):
        # a river leaving a room through an open-water side runs on under a bed beside it (s1129o: the Rapids 6969 east, a corner 4.2 over)
        import numpy as np
        fine = self.grid()
        fine[12:20, 4:8] = 8.5                      # the water's strip across the bed's west edge
        water = np.zeros(fine.shape, bool)
        water[12:20, 4:8] = True
        got = fit.hold_beds([self.row()], fine, 0, 0, 8, None, water)
        self.assertTrue((fine[12:20, 4:8] == 8.5).all(), "the strip keeps its land")
        self.assertEqual(int((fine == 12.0).sum()), got["gem.t"], "the rest of the bed is held")
        self.assertFalse((fit.bed_mask([self.row()], fine.shape, 0, 0, 8, water) & water).any())

    def test_a_turned_bed_holds_its_turned_rectangle(self):
        fine = self.grid()
        fit.hold_beds([self.row(turn=90.0)], fine, 0, 0, 8)
        land = sl.Fine(fine, 0, 0, per=8)
        self.assertAlmostEqual(float(land.at(24.0, -24.0 + 5.0)), 12.0, places=6, msg="its long side runs north after the turn")
        self.assertEqual(float(land.at(24.0 + 5.0, -24.0)), 10.0)

    def test_a_gem_with_a_room_on_it_or_not_drawn_is_left_alone(self):
        for row in (self.row(rooms={"5": "atop"}), self.row(drawn=False), self.row(laid=False)):
            fine = self.grid()
            self.assertEqual(fit.hold_beds([row], fine, 0, 0, 8), {})
            self.assertEqual(float(fine.min()), 10.0)
            self.assertFalse(fit.bed_mask([row], fine.shape, 0, 0, 8).any())

    def test_a_ditch_is_held_under_the_level_along_its_side_and_post_reads_past_it(self):
        # the dike before the Old Castle of Fornost's gate (ADR 0155): the outer `width` of the held bed on its side, `depth` under the level
        fine = self.grid()
        row = self.row(ditch={"side": "north", "width": 2.0, "depth": 2.5})
        fit.hold_beds([row], fine, 0, 0, 8)
        land = sl.Fine(fine, 0, 0, per=8)
        self.assertAlmostEqual(float(land.at(24.0, -24.0 + 3.0)), 9.5, places=6, msg="in the ditch, along the north side")
        self.assertAlmostEqual(float(land.at(24.0 + 4.0, -24.0 + 3.0)), 9.5, places=6, msg="the ditch runs the whole side")
        self.assertAlmostEqual(float(land.at(24.0, -24.0)), 12.0, places=6, msg="the bed's middle at its level")
        self.assertEqual(fit.post([row], land.at, [], []), [], "post() reads the bed where the gem stands, not the ditch")
        import numpy as np
        self.assertTrue(np.array_equal(fit.bed_mask([row], fine.shape, 0, 0, 8), fine != 10.0), "the ditch is the bed's: no pass moves it")
        for bad in ({"side": "up", "width": 1, "depth": 1}, {"side": "north", "width": 0, "depth": 1}, {"side": "north", "width": 1}, []):
            self.assertTrue(fit.ditch_fault(bad), bad)

    def test_a_ditch_on_several_sides_leaves_its_gaps_whole(self):
        # Bree's dike (the user, 2026-11-29): west and south, left whole where the road crosses it
        import numpy as np
        row = self.row(ditch={"side": ["west", "south"], "width": 2.0, "depth": 2.5, "gaps": [["west", -2.0, 2.0]]})
        self.assertEqual(fit.ditch_fault(row["ditch"]), "")
        hx, hy = float(row["half"][0]) - fit.BED_HOLD_MARGIN, float(row["half"][1]) - fit.BED_HOLD_MARGIN
        ex = np.array([-hx + 0.5, -hx + 0.5, 0.0, 0.0, hx - 0.5])
        ey = np.array([hy - 1.0, 0.0, -hy + 0.5, hy - 0.5, 0.0])
        self.assertEqual(fit.ditch_part(row, ex, ey).tolist(), [True, False, True, False, False],
                         "the west side's dike but where the road crosses, the south side's whole, nothing on the north or east")
        box = fit.held_box(row)
        self.assertEqual((box[0][0], box[1][0]), (-(hx - 2.0), -(hy - 2.0)), "post() reads the bed inside both dikes")
        for bad in ({"side": ["west", "up"], "width": 1, "depth": 1}, {"side": [], "width": 1, "depth": 1},
                    {"side": "west", "width": 1, "depth": 1, "gaps": [["west", 1]]}):
            self.assertTrue(fit.ditch_fault(bad), bad)

    def test_post_passes_once_held(self):
        fine = self.grid()
        row = self.row()
        fit.hold_beds([row], fine, 0, 0, 8)
        land = sl.Fine(fine, 0, 0, per=8)
        self.assertEqual(fit.post([row], land.at, [], []), [])



class SillAndSetIn(unittest.TestCase):
    """A door's sill puts the threshold on the way's floor (R14, one check for stage and verify); a `set_in` base brings the land up round the
    model's closed walls and never onto a door's side, a room or a way."""

    def away(self, sills=(0.0,), base="pad", **more):
        doors = [{"bearing": 0.0, "at": 0.0, "width": 2.0, "height": 3.0, "sill": v} for v in sills]
        s = {"id": "gem.t", "gem": "instance_front", "piece": "p", "space": None, "rooms": {"5": "away"}, "cells": [(0, 0)], "cells_given": [(0, 0)],
             "span": (1, 1), "turn": 0.0, "replaces": [], "doors": doors, "gate": None, "base": base, "share": 1.0, "size": (20.0, 20.0), "floor": 0.0,
             "sink": 0.0, "scale": 0.5, "model_height": 8.0, "solved_level": 7.0,
             "exits": [{"key": "5 west", "room": "5", "direction": "west", "side": "E", "main": True}]}
        s.update(more)
        return s

    def rooms(self):
        return {"5": {"id": "5", "f": 10.0, "cx": 1.0, "cy": 0.0, "rect": (0.5, -0.5, 1.0, 1.0), "cls": "mountains", "terrain": "MOUNTAINS",
                      "realised": False, "exits": [("west", ["900"], ["EXIT"])]}}

    def lay(self, s):
        from bake.sockets import socket_bed
        rooms = self.rooms()
        return socket_bed.lay(rooms, {i: {"reach": 0.0} for i in rooms}, [s], beds={}, undo={})[0]

    def test_no_sill_leaves_the_bed_and_its_record_alone(self):
        row = self.lay(self.away())
        self.assertEqual((row["level"], row["level_source"]), (7.0, "solve"))
        self.assertFalse({"sill", "threshold", "sill_way", "set_in"} & set(row))

    def test_the_bed_stands_the_sill_under_the_way(self):
        row = self.lay(self.away(sills=(2.0,)))
        self.assertTrue(row["laid"], row["reason"])
        self.assertAlmostEqual(row["level"], 10.0 - 2.0 * 0.5, places=1)
        self.assertEqual(fit.threshold_faults(row, {"5": 10.0}), [])
        self.assertEqual([f["rule"] for f in fit.threshold_faults(row, {"5": 11.0})], ["R14"], "the verify's reading of a moved floor")

    def test_the_planes_hold_the_floor_a_threshold_stands_on(self):
        row = self.lay(self.away(sills=(2.0,)))
        self.assertEqual(fit.threshold_rooms([row]), {"5"})
        self.assertEqual(fit.threshold_rooms([dict(row, drawn=False)]), set(), "a gem not drawn holds no room")
        self.assertEqual(fit.threshold_rooms([dict(row, laid=False)]), set(), "nor one not laid")
        self.assertEqual(fit.threshold_rooms([self.lay(self.away())]), set(), "a row with no sill holds nothing")

    def test_doors_that_disagree_refuse(self):
        row = self.lay(self.away(sills=(1.0, 2.0)))
        self.assertFalse(row["laid"])
        self.assertEqual(row["fails"][0]["rule"], "R14")
        self.assertIn("disagree", row["fails"][0]["detail"])

    def test_a_hand_level_that_misses_the_threshold_refuses(self):
        row = self.lay(self.away(sills=(2.0,), level=3.0))
        self.assertFalse(row["laid"])
        self.assertEqual(row["fails"][0]["rule"], "R14")

    def test_a_room_on_the_gem_keeps_its_floor_over_the_lowered_bed(self):
        from bake.sockets import socket_bed
        rooms = {"5": dict(self.rooms()["5"], cx=0.0, rect=(-0.5, -0.5, 1.0, 1.0), exits=[])}
        s = self.away(sills=(2.0,), rooms={"5": "on"}, exits=[], doors=[{"bearing": 0.0, "sill": 2.0}])
        plates = {"5": {"reach": 0.0}}
        row = socket_bed.lay(rooms, plates, [s], beds={}, undo={})[0]
        self.assertTrue(row["laid"], row["reason"])
        self.assertAlmostEqual(row["level"], 9.0, places=1)
        self.assertAlmostEqual(rooms["5"]["f"], 10.0, places=1)

    def test_set_in_needs_a_height_and_a_closed_side(self):
        self.assertEqual(self.lay(self.away(base="set_in", model_height=0.0))["fails"][0]["rule"], "R14")
        doors = [{"bearing": b} for b in (0.0, 90.0, 180.0, 270.0)]
        self.assertEqual(self.lay(self.away(base="set_in", doors=doors))["fails"][0]["rule"], "R14")

    def test_set_in_land_rises_on_closed_walls_only(self):
        import numpy as np
        row = self.lay(self.away(base="set_in"))
        self.assertTrue(row["laid"], row["reason"])
        self.assertEqual(row["set_in"]["open"], ["east"])
        self.assertNotIn([1, 0], row["set_in"]["cells"], "the room's cell is not the land's to raise")
        west, north, per = -3, 3, 8
        fine = np.full((7 * per, 7 * per), 0.0, np.float32)
        before = fine.copy()
        fit.hold_beds([row], fine, west, north, per)
        at = lambda x, y: fine[int((north + 0.5 - y / 16.0) * per), int((x / 16.0 - (west - 0.5)) * per)]
        self.assertGreater(float(at(-7.5, 0.0)), row["level"] + row["set_in"]["top"] - 3.0, "up against the back wall")
        self.assertAlmostEqual(float(at(0.0, 0.0)), row["level"], places=3)
        room = (fine != before)[int((north + 0.5 - 0.5) * per):int((north + 0.5 + 0.5) * per), int((0.5 - (west - 0.5)) * per):int((1.5 - (west - 0.5)) * per)]
        self.assertFalse(room.any(), "nothing raised in the cell of the room it is entered from")
        self.assertTrue((fine >= before).all(), "the land only rises")

    def test_set_in_land_leaves_the_water(self):
        import numpy as np
        row = self.lay(self.away(base="set_in"))
        west, north, per = -3, 3, 8
        fine = np.full((7 * per, 7 * per), 0.0, np.float32)
        wet = np.zeros(fine.shape, bool)
        wet[:, int((-0.45 - (west - 0.5)) * per)] = True          # a river down the land just behind the back wall
        before = fine.copy()
        fit.hold_beds([row], fine, west, north, per, wet)
        self.assertTrue((fine[wet] == before[wet]).all(), "no water raised")
        self.assertTrue((fine != before).any(), "the rest still rises")

    def test_set_in_land_buries_the_model_behind_its_hung_door(self):
        import numpy as np
        s = self.away(base="set_in")
        s["leaves"] = [{"room": "1", "direction": "west", "nodes": [{"hinge": [0.0, 0.0, 1.0]}, {"hinge": [0.0, 0.0, -1.0]}]}]     # door east: plane at x 0 (-x)
        row = self.lay(s)
        self.assertTrue(row["laid"], row["reason"])
        cover = row["set_in"]["cover"]
        self.assertAlmostEqual(cover, -fit.SET_IN_DOOR_BACK - fit.point_reach(row["turn"]), places=3)
        west, north, per = -3, 3, 8
        fine = np.full((7 * per, 7 * per), 0.0, np.float32)
        fit.hold_beds([row], fine, west, north, per)
        at = lambda x, y: float(fine[int((north + 0.5 - y / 16.0) * per), int((x / 16.0 - (west - 0.5)) * per)])
        self.assertGreaterEqual(at(-5.0, 0.0), row["level"] + row["set_in"]["top"], "behind the door the land stands over the model's top")
        from bake.side_pieces import side_land
        land = side_land.Fine(fine, west, north, per)
        for x in np.arange(0.0, row["half"][0] - 1.0, 0.25):       # the land as the game draws it (its triangles), from the door's plane out
            for y in (-1.0, 0.0, 1.0):
                self.assertAlmostEqual(float(land.at(x, y)), row["level"], places=3, msg="before the door the bed stays flat at %.2f" % x)
        self.assertEqual(fit.post([row], land.at, [], []), [], "the buried part is no bed to hold")

    def test_set_in_land_buries_an_open_mouth_behind_its_end(self):
        s = self.away(base="set_in")
        s["doors"] = [dict(d, end=[-2.0, 0.0, 0.0]) for d in s["doors"]]        # door east: its recess ends 2 m east of the middle (-x)
        row = self.lay(s)
        self.assertTrue(row["laid"], row["reason"])
        self.assertAlmostEqual(row["set_in"]["cover"], 2.0 * s["scale"] - fit.SET_IN_DOOR_BACK - fit.point_reach(row["turn"]), places=3,
                               msg="a leafless mouth (the Troll Caves) dips in behind where its recess ends, as a hung door does")


class SettlementFormMeetsItsLand(unittest.TestCase):
    """A settlement form's ditch is a dike at the form's scale and never a pit between its hedge and the land beside it: on made-up land
    that rises like a hill from every side in turn, hold_beds() leaves the ground no lower than a dike under the land or the level."""

    DIKE = 0.2
    SLOPE = 0.6

    def rows(self):
        from bake.inputs import hand_layers
        return [r for r in hand_layers.gems() if r.get("settlement") and r.get("ditch")]

    def held(self, gem, rise_side):
        import numpy as np
        level = 5.0
        cx, cy = 20.0, -20.0
        row = {"id": gem["id"], "laid": True, "drawn": True, "rooms": {"1": "away"}, "centre": [cx, cy], "turn": 0.0, "level": level,
               "half": [gem["size"][0] / 2 + 0.5, gem["size"][1] / 2 + 0.5], "ditch": gem["ditch"]}
        per = 8
        fine = np.zeros((per * 40, per * 40))
        jj, ii = np.mgrid[0:fine.shape[0], 0:fine.shape[1]]
        wx = ((ii + 0.5) / per - 0.5) * fit.CELL
        wy = (0.5 - (jj + 0.5) / per) * fit.CELL
        ex, ey = wx - cx * fit.CELL, wy - cy * fit.CELL
        out = {"north": ey, "south": -ey, "east": ex, "west": -ex}[rise_side] - row["half"][1] + fit.BED_HOLD_MARGIN
        natural = level + self.SLOPE * np.maximum(out, 0.0)
        fine[:] = natural
        fit.hold_beds([row], fine, 0, 0, per)
        return fine, natural, out

    def test_no_pit_where_the_land_rises_from_any_side(self):
        import numpy as np
        for gem in self.rows():
            for side in ("north", "south", "east", "west"):
                fine, natural, out = self.held(gem, side)
                near = (out > -3.0) & (out < 10.0)
                low = float((fine - np.minimum(natural, 5.0))[near].min())
                self.assertGreaterEqual(low, -self.DIKE, "%s: the land under the hill's %s foot is %.2f under it" % (gem["id"], side, -low))

    def test_the_ditch_is_a_dike_at_the_forms_scale(self):
        for gem in self.rows():
            self.assertLessEqual(float(gem["ditch"]["depth"]), self.DIKE, gem["id"])

    def test_the_forms_sides_are_its_towns_dike_less_the_north_it_leaves_to_the_hill(self):
        from bake.inputs import ditch_spec, earthworks_spec

        stated = earthworks_spec.dikes()
        left_to_the_hill = {"gem.bree": {"north"}}
        for gem in self.rows():
            works = stated.get(gem["space"])
            if works is None:
                continue
            sides = set(ditch_spec.ditch_sides(gem["ditch"]))
            self.assertEqual(sides, set(earthworks_spec.dike_sides(works)) - left_to_the_hill.get(gem["id"], set()), gem["id"])

    def test_on_the_baked_land_every_side_and_corner_ends_on_the_ground(self):
        import json

        import numpy as np

        from bake.shared import fineio
        from bake.sockets import socket_fit
        world = os.path.join(ROOT, "data", "world")
        try:
            with open(os.path.join(world, "world.json")) as handle:
                meta = json.load(handle)
            with open(os.path.join(world, "surface.json")) as handle:
                sockets = json.load(handle)["sockets"]["list"]
            hf = meta["height_fine"]
            flat = fineio.read_fine(os.path.join(world, hf["file"]), hf["codec"], hf["bytes"])
        except (OSError, KeyError):
            self.skipTest("no baked land here")
        box = meta["box"]
        per = 8
        for gem in self.rows():
            baked = [r for r in sockets if r["id"] == gem["id"]]
            if not baked:
                continue
            row = dict(baked[0], ditch=gem["ditch"])
            fine = flat.reshape(hf["height"], hf["width"]).astype(np.float32)
            before = fine.copy()
            socket_fit.hold_beds([row], fine, box["west"], box["north"], per)
            got = socket_fit.bed_points(row, fine.shape, box["west"], box["north"], per)
            j0, i0, inside, ditch = got
            window = fine[j0:j0 + inside.shape[0], i0:i0 + inside.shape[1]]
            level = float(row["level"])
            self.assertGreaterEqual(float(window[inside].min()), level - self.DIKE, gem["id"] + ": a pit in the bed")
            grown = inside.copy()
            for _ in range(2):
                step = grown.copy()
                step[1:, :] |= grown[:-1, :]
                step[:-1, :] |= grown[1:, :]
                step[:, 1:] |= grown[:, :-1]
                step[:, :-1] |= grown[:, 1:]
                grown = step
            ring = grown & ~inside
            floor = level - float(gem["ditch"]["depth"])
            self.assertGreaterEqual(float(window[ring].min()), floor - self.DIKE, gem["id"] + ": the land beside the ditch falls away from it")
            self.assertTrue(np.array_equal(before[j0:j0 + inside.shape[0], i0:i0 + inside.shape[1]][ring], window[ring]))
