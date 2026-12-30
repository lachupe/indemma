"""FEAT.287 step 1: a socket's bed, one rule (bake/sockets/socket_bed.py). Rules on made-up rooms, no map:
  - the bed's level is the median of the floors the ways in give (a way up stands over the room it leaves); a group of one whole-cell room
    keeps its own floor; ways from the socket's own rooms (or another group's) do not count;
  - surface_io.land_rooms_of() keeps FEAT.118's answer through the moved rule;
  - the bed is the gem and a border; it fits the whole cell on open land, 80% of it in the mountains, and a gem too big is not laid;
  - on a made-up surface (surface_bake.synthetic(), quick mode): the bed is flat at its level, the land eases over its rim (no step at its
    edge), a room outside the rim keeps its floor; a room ATOP the gem stands over the bed by the gem's floor less its sink; a bed in a
    cell with no room of its own (an instance front AWAY from the room it is entered from) is flat at that room's floor;
  - FEAT.349: an AWAY gem's bed is a plate of its own at the lowest walked way in, the entering rooms' plates as without it; one corridor per
    entering room ends at its door point at the bed's level, a higher one gets a stair or a climb; a side in the exit table is no portal's;
    unlay() leaves no bed plate, record or pair;
  - an enclosure's ring (a palisade) has its gate on the side toward each room it is entered from, decided once by the bake, off the corners;
  - a gem that draws its sides takes every side of a room on it and every side along its footprint (bake/side_city.gem_keys()): no side piece
    there; a gem not drawn takes none.

    python3 -m unittest tests.test_socket_bed
"""
import copy
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import numpy as np  # noqa: E402

from bake.sockets import socket_bed as sbed, waterway  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.surface.surface_io import land_rooms_of  # noqa: E402

WALK_STEP = 0.6         # walk_step.WALK_STEP: the most a walker steps up at once


def exits(*pairs):
    return [(d, [t], ["EXIT"]) for d, t in pairs]


def socket(rooms, size=(14.0, 14.0), share="auto", floor=2.36, sink=1.9, cells=None, span=(1, 1), turn=0.0):
    return {"id": "gem.t", "gem": "room_model", "piece": "p", "space": None, "rooms": rooms, "cells": cells, "span": span, "turn": turn,
            "cells_given": cells, "replaces": [], "doors": None, "gate": None, "base": "sunk", "share": share, "size": size, "floor": floor, "sink": sink if sink else 0.0}


class Level(unittest.TestCase):
    def test_median_of_the_ways_in(self):
        rooms = {"1": {"exits": exits(("east", "2"), ("west", "3"), ("north", "4"))}, "2": {"exits": exits(("west", "1"))},
                 "3": {"exits": exits(("east", "1"))}, "4": {"exits": exits(("up", "1"))}}
        floors = {"1": 50.0, "2": 10.0, "3": 12.0, "4": 9.0}
        ways = sbed.ways_in(["1"], rooms, floors)
        self.assertEqual(sorted(w[1] for w in ways), ["2", "2", "3", "3", "4", "4"])        # each way seen from both ends
        self.assertIn(11.0, [w[0] for w in ways if w[1] == "4"], "a way up into the room stands UP_WAY over the room it leaves")
        self.assertAlmostEqual(sbed.bed_level([w[0] for w in ways], [50.0]), float(np.median([10, 10, 12, 12, 11, 9])))

    def test_own_floor_kept_and_inside_skipped(self):
        self.assertEqual(sbed.bed_level([3.0, 5.0], [17.0], keep_own=True), 17.0)
        self.assertEqual(sbed.bed_level([], [17.0, 19.0]), 18.0)
        rooms = {"1": {"exits": exits(("east", "2"))}, "2": {"exits": exits(("west", "1"))}}
        self.assertEqual(sbed.ways_in(["1"], rooms, {"1": 5.0, "2": 6.0}, inside={"2"}), [])

    def test_land_rooms_keep_the_feat118_answer(self):
        specs = [{"id": i, "f": f} for i, f in (("1", 30.0), ("2", 31.0), ("3", 10.0), ("4", 14.0))]
        realised = {"1": (0, 0, 0.5, 0.5, 0), "2": (0.5, 0, 0.5, 0.5, 0)}
        given = {"1": {"space": "space:a", "lift": 0.0}, "2": {"space": "space:a", "lift": 1.0}}
        rooms = {"1": {"exits": exits(("west", "3")), "terrain": "FIELD"}, "2": {"exits": exits(("east", "4")), "terrain": "FIELD"},
                 "3": {"exits": exits(("east", "1")), "terrain": "FIELD"}, "4": {"exits": exits(("west", "2")), "terrain": "FIELD"}}
        out = land_rooms_of(specs, realised, given, rooms)
        base = float(np.median([10.0, 10.0, 14.0 - 1.0, 14.0 - 1.0]))
        self.assertAlmostEqual(out["1"]["f"], base, places=2)
        self.assertAlmostEqual(out["2"]["f"], base + 1.0, places=2)


class Size(unittest.TestCase):
    def test_share_by_class(self):
        self.assertEqual(sbed.share_of("auto", ["hills"]), 1.0)
        self.assertEqual(sbed.share_of("auto", ["hills", "mountains"]), sbed.MOUNTAIN_SHARE)
        self.assertEqual(sbed.share_of(0.9, ["mountains"]), 0.9)

    def test_fits_the_cell_but_not_the_mountains_share(self):
        _half, box = sbed.bed_half((14.3, 14.0), 0)
        self.assertTrue(sbed.fits(box, (1, 1), 1.0)[0], "a gem of 14.3 and its border fit a whole cell")
        ok, why = sbed.fits(box, (1, 1), sbed.MOUNTAIN_SHARE)
        self.assertFalse(ok)
        self.assertIn("allow", why)

    def test_a_turned_gem_takes_its_turned_box(self):
        _half, box = sbed.bed_half((10.0, 4.0), 90)
        self.assertAlmostEqual(box[0], 2.0 + sbed.BORDER, places=6)
        self.assertAlmostEqual(box[1], 5.0 + sbed.BORDER, places=6)

    def test_too_big_is_not_laid(self):
        rooms = {"1": {"f": 20.0, "cx": 5.0, "cy": 5.0, "rect": (4.5, 4.5, 1.0, 1.0), "cls": "mountains", "exits": []}}
        plates = {"1": {"kind": "blob", "f": 20.0, "tilt": (0.1, 0.0), "rects": [], "clip": (7.1,) * 4, "reach": 17.0}}
        row = sbed.lay(rooms, plates, [socket({"1": "on"})])[0]
        self.assertFalse(row["laid"])
        self.assertIn("allow", row["reason"])
        self.assertEqual([f["rule"] for f in row["fails"]], ["R2"], "the fit check names the rule")
        self.assertEqual(plates["1"]["kind"], "blob", "a gem that does not fit leaves its room's plate as it was")


class Surface(unittest.TestCase):
    """A made-up hill top with a gem ATOP it and four neighbours, solved by the surface (quick)."""

    @classmethod
    def setUpClass(cls):
        from bake.surface import surface_bake as sb
        cls.box = {"west": 0, "east": 8, "south": 0, "north": 8}

        def room(i, x, y, f, ex, terrain="HILLS"):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": exits(*ex)}
        rooms = [room("1", 4, 4, 17.0, (("north", "2"), ("south", "3"), ("west", "4"), ("east", "5"))),
                 room("2", 4, 5, 14.0, (("south", "1"),)), room("3", 4, 3, 15.0, (("north", "1"),)),
                 room("4", 3, 4, 15.5, (("east", "1"),)), room("5", 5, 4, 14.5, (("west", "1"),)),
                 room("6", 1, 2, 9.0, (), "FIELD"), room("7", 7, 7, 11.0, (), "FIELD")]
        inputs = sb.synthetic(cls.box, rooms, land=12.0)
        # the hill top's gem, and an instance front in the roomless cell south of room 6, entered from it (AWAY)
        front = dict(socket({"6": "away"}, size=(10.0, 10.0), floor=0.0, sink=0.0, cells=[(1, 1)]), id="gem.front", gem="instance_front")
        inputs["sockets"] = [socket({"1": "atop"}, size=(12.0, 12.0)), front]
        cls.result = sb.build(inputs, "quick", 2, lambda m: None)
        cls.doc = cls.result["document"]
        cls.row, cls.front = cls.doc["sockets"]["list"]

    def at(self, x, y):
        i = (x - self.box["west"] + 0.5) * FINE - 0.5
        j = (self.box["north"] + 0.5 - y) * FINE - 0.5
        b = self.result["fine"][int(j):int(j) + 2, int(i):int(i) + 2].astype(np.float64)
        tx, ty = i - int(i), j - int(j)
        return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)

    def test_laid_and_flat(self):
        self.assertTrue(self.row["laid"], self.row.get("reason"))
        level = self.row["level"]
        inner = (self.row["half"][0] - sbed.ROUND - 1.0) / 16.0
        for k in range(16):
            a = 2.0 * math.pi * k / 16
            for r in (0.0, inner * 0.5, inner):
                self.assertAlmostEqual(self.at(4.0 + r * math.cos(a), 4.0 + r * math.sin(a)), level, delta=0.05)

    def test_atop_room_stands_on_the_gem(self):
        self.assertAlmostEqual(self.row["floors"]["1"], self.row["level"] + 2.36 - 1.9, delta=0.02)

    def test_rim_eases(self):
        level = self.row["level"]
        edge = (self.row["half"][0] + 0.25) / 16.0
        for k in range(16):
            a = 2.0 * math.pi * k / 16
            self.assertLess(abs(self.at(4.0 + edge * math.cos(a), 4.0 + edge * math.sin(a)) - level), WALK_STEP,
                            "no step or wall at the bed's rim (bearing %d)" % k)

    def test_away_bed_in_a_roomless_cell(self):
        self.assertTrue(self.front["laid"], self.front.get("reason"))
        self.assertEqual(self.front["level"], 9.0, "the bed meets the room it is entered from at its floor")
        inner = (self.front["half"][0] - 1.0) / 16.0
        for x, y in ((1.0, 1.0), (1.0 - inner, 1.0 - inner), (1.0 + inner, 1.0 - inner)):
            self.assertAlmostEqual(self.at(x, y), 9.0, delta=0.05)

    def test_room_outside_keeps_its_floor(self):
        self.assertAlmostEqual(self.at(7.0, 7.0), 11.0, delta=0.05)
        self.assertAlmostEqual(self.doc["plates"]["7"]["f"], 11.0, delta=0.05)
        for i in ("2", "3", "4", "5", "7"):
            self.assertNotEqual(self.doc["plates"][i].get("kind"), "socket")


class Enclosure(unittest.TestCase):
    """The ring's gates (socket_bed.gates_of()) and the sides a gem owns (side_city.gem_keys()), on made-up rooms."""

    def test_gate_faces_the_room_it_is_entered_from(self):
        rooms = {"6": {"cx": 1.0, "cy": 2.0}, "8": {"cx": 3.0, "cy": 1.2}}
        s = dict(socket({"6": "away"}, size=(14.0, 14.0)), turn=0.0)
        self.assertEqual([(g["side"], g["offset"]) for g in sbed.gates_of(s, rooms, (1.0, 1.0), ["6"])], [("north", 0.0)])
        east = sbed.gates_of(s, rooms, (1.0, 1.0), ["8"])[0]
        self.assertEqual(east["side"], "east")
        self.assertLessEqual(abs(east["offset"]), max(0.0, 7.0 - sbed.GATE_KEEP_OFF), "a gate is kept off the ring's corners")
        wide = sbed.gates_of(dict(s, size=(30.0, 30.0)), {"9": {"cx": 3.0, "cy": 1.4}}, (1.0, 1.0), ["9"])[0]
        self.assertAlmostEqual(wide["offset"], 6.4, places=3, msg="on a wide ring the gate stands toward its room")
        turned = sbed.gates_of(dict(s, turn=90.0), rooms, (1.0, 1.0), ["6"])
        self.assertEqual(turned[0]["side"], "east", "in the gem's own frame: a gem turned a quarter has the north room on its east side")

    def test_gem_owns_its_sides_only_when_drawn(self):
        from bake.side_pieces import side_city
        world = {"rooms": {"12": {"x": 1, "y": 2}, "20": {"x": 5, "y": 5}, "21": {"x": 6, "y": 5}, "30": {"x": 8, "y": 8}},
                 "gem_sides": [({(1, 1)}, set()), (set(), {"20"})]}
        edges = [{"key": "k12s", "a": "12", "dir_a": "south"}, {"key": "k12n", "a": "12", "dir_a": "north"},
                 {"key": "k20e", "a": "20", "dir_a": "east", "b": "21"}, {"key": "k30w", "a": "30", "dir_a": "west"}]
        self.assertEqual(side_city.gem_keys(world, edges), {"k12s", "k20e"})
        self.assertEqual(side_city.gem_keys(dict(world, gem_sides=[]), edges), set())
        first = edges[0]
        opening = {"laid": True, "drawn": True, "waterway": {"openings": [{"side": waterway.OPPOSITE[first["dir_a"]], "portal": first["a"]}]}}
        self.assertEqual(waterway.portal_sides([dict(opening, drawn=False)]), set())
        self.assertEqual(side_city.gem_keys(dict(world, gem_sides=[], gem_openings=waterway.portal_sides([opening])), edges), {first["key"]},
                         "a side a waterway's opening leads through is the gem's own")

    def test_a_buildings_room_on_the_outline_keeps_its_wall(self):
        from bake.side_pieces import side_city
        world = {"rooms": {"12": {"x": 1, "y": 2}, "13": {"x": 2, "y": 2}}, "gem_sides": [({(1, 1), (2, 1)}, set())]}
        edges = [{"key": "k12s", "a": "12", "dir_a": "south", "kit_a": {"built": True, "cause": "building"}},
                 {"key": "k13s", "a": "13", "dir_a": "south"}]
        self.assertEqual(side_city.gem_keys(world, edges), {"k13s"}, "a building's own wall stays its own (93651 south); the land's side is the gem's")

    def test_a_gems_closed_side_is_held_by_the_gem_only_over_its_spans(self):
        # FIX.775 (117986 north by gem.bree): a side the gem draws gets no piece, so the header holds it "gem"; left out of every list, the
        # client found no record for it. FEAT.271 plot (Fable's houses review, 2026-12-02): the gem holds the line only where it stands
        # something on it (bake/side_pieces/side_takers.py gem_boxes(): its model, ring or parts, never its socket's rectangle); a line it covers is held
        # "gem" with no piece, one it does not cover is the land's course. The class, not the room: never a line held for a gem that stands
        # on part of it or on none (MAPEDIT.1322).
        import numpy as np
        from bake.coarse_plan import plan_world as pw
        from bake.side_pieces import side_compose as sc
        from bake.side_pieces import side_kits as sk
        from bake.side_pieces import side_pieces as sp
        from tests import test_side_kits as tk
        results = {}
        for name, takers in (("covered", [((-8.0, 8.0, 8.0, 14.0), "gem.test")]), ("bare", [])):
            sk.use({"edges": [], "kit_table": tk.KIT_TABLE})
            try:
                world = pw.make_world({"g": tk.room(0, 0), "f": tk.room(1, 0)})
                world["plates"], world["gem_sides"], world["takers"] = {}, [(set(), {"g"})], takers
                edges = [tk.closed("g", "north", closure_a={"kind": "none"}), tk.closed("f", "north", closure_a={"kind": "none"})]
                composed = sc.compose(world, edges)
                results[name] = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
            finally:
                sk.use({"edges": []})
        result = results["covered"]
        self.assertEqual(result["held"].get("g:north|"), sp.GEM_HELD)
        self.assertFalse(result["pieces"].get("g:north|"), "the gem draws it: no piece")
        self.assertNotIn("f:north|", result["held"], "a side off the gem is the land's as before")
        bare = results["bare"]
        self.assertNotIn("g:north|", bare["held"], "a gem standing on none of the line holds none of it")
        self.assertTrue(bare["pieces"].get("g:north|"), "the land's course closes it")

    def test_gem_sides_read_only_drawn_rows(self):
        from bake.side_pieces import side_city
        rows = [{"laid": True, "drawn": True, "replaces": ["sides"], "cells": [[1, 1]], "rooms": {"6": "away"}},
                {"laid": True, "drawn": False, "replaces": ["sides"], "rooms": {"9": "atop"}},
                {"laid": True, "drawn": True, "replaces": ["props"], "rooms": {"7": "on"}}]
        self.assertEqual(side_city.gem_sides(rows), [({(1, 1)}, set())])

    def test_a_gem_wall_curtain_reaches_the_surface_row(self):
        inputs = camp()
        inputs["sockets"][0]["curtain"] = {"kit": "numenorean-ashlar", "height": 4.5, "tower_height": 6.5, "gate": True, "gate_scale": 1.0}
        row = constraints(inputs)["rows"][0]
        self.assertEqual(row["curtain"]["kit"], "numenorean-ashlar")
        self.assertEqual(row["curtain"]["height"], 4.5)

    def test_resolve_carries_a_gems_curtain_into_its_row(self):
        curtain = {"kit": "numenorean-ashlar", "height": 4.5, "tower_height": 6.5, "gate": True}
        row = {"id": "gem.t", "socket": "land", "gem": "room_model", "space": "space:t", "rooms": {"mm:1": "away"},
               "cells": [[1, 1]], "turn": 0, "size": [4.0, 4.0], "curtain": curtain}
        rows, refused = sbed.resolve([row], {"mm:1": "1"}, {}, works={})
        self.assertEqual(refused, [])
        self.assertEqual(rows[0]["curtain"], curtain)
        self.assertIsNot(rows[0]["curtain"], curtain)
        rows, refused = sbed.resolve([dict(row, curtain=None)], {"mm:1": "1"}, {}, works={})
        self.assertEqual(refused, [])
        self.assertNotIn("curtain", rows[0])


def camp(north=12.0, table=True, portal=False):
    """A made-up field (rooms 2..8 along y 1..3, floors 9) round an empty cell (5, 2): an instance front AWAY from three rooms, 4 (west), 6
    (east) and 5_3 = "53" (north, at `north`). Their ways into the instance are its exit table's (`table`); `portal`: the north room's way in is
    also a portal's door (world_bake.surface_entrances())."""
    from bake.surface import surface_bake as sb
    box = {"west": 0, "east": 10, "south": 0, "north": 5}
    rooms = []
    for x in range(2, 9):
        for y in (1, 2, 3):
            if (x, y) == (5, 2):
                continue
            ex = [(d, [str(x + dx) + str(y + dy)], []) for d, dx, dy in (("east", 1, 0), ("west", -1, 0), ("north", 0, 1), ("south", 0, -1))
                  if 2 <= x + dx <= 8 and 1 <= y + dy <= 3 and (x + dx, y + dy) != (5, 2)]
            rooms.append({"id": str(x) + str(y), "x": x, "y": y, "terrain": "FIELD", "f": north if (x, y) == (5, 3) else 9.0, "name": "A Field",
                          "sides": "FFFF", "exits": ex})
    entering = {"42": ("east", "W"), "62": ("west", "E"), "53": ("south", "N")}
    for r in rooms:
        if r["id"] in entering:
            r["exits"].append((entering[r["id"]][0], ["999"], ["EXIT"]))
    inputs = sb.synthetic(box, rooms, land=9.0)
    s = dict(socket({i: "away" for i in entering}, size=(10.0, 10.0), floor=0.0, sink=0.0, cells=[(5, 2)]), id="gem.camp", gem="instance_front")
    if table:
        s["exits"] = [{"key": "%s %s" % (i, d), "room": i, "direction": d, "side": side, "way": "gate", "size": "large", "leaf": "double",
                       "main": i == "62"} for i, (d, side) in sorted(entering.items())]
    inputs["sockets"] = [s]
    if portal:
        inputs["entrances"] = [{"room": "53", "side": "south", "display": "portal"}]
    return inputs


def constraints(inputs):
    """The surface's constraints for `inputs` (quick, one worker): what the tests read of them, copied (the context is the process's one)."""
    from bake.surface import surface_bake as sb
    C = sb.build_constraints(inputs, 1, lambda m: None)
    return {"beds": dict(C.beds), "plates": dict(C.plate_by_id), "rows": list(C.sockets), "recs": list(C.corridor_records),
            "portal_sides": dict(C.portal_sides), "rooms": dict(C.rooms)}


class Inputs(unittest.TestCase):
    """The surface's inputs are what the planes tiles are keyed by: laying the beds leaves them as they were handed over."""

    def test_the_constraints_leave_the_sockets_they_are_given_alone(self):
        inputs = camp()
        gem = dict(inputs["sockets"][0], turn_auto=True, scale_auto=True, told=8.0)
        inputs["sockets"] = [gem]
        given = copy.deepcopy(gem)
        row = constraints(inputs)["rows"][0]
        self.assertTrue(row["laid"], row)
        self.assertNotEqual((row["scale"], row["turn"]), (given.get("scale"), given["turn"]))
        self.assertEqual(gem, given)

    def test_the_planes_stage_pairs_the_rooms_the_active_bridges_and_the_gems_beds(self):
        from bake.planes import land_features
        from bake.surface import surface_bake as sb
        inputs = camp()
        ways = [("east", ["999"], []), ("west", ["82"], [])]
        inputs["map"]["92"] = {"name": "A Bridge", "terrain": "ROAD", "exits": ways, "x": 9, "y": 2, "z": 0, "rect": (8.5, 1.75, 1.0, 0.5)}
        inputs["fixed"]["92"] = {"kind": "bridge", "floor": 12.0}
        C = sb.build_constraints(inputs, 1, lambda m: None)
        (bed, laid), = C.beds.items()
        rooms, bridges = land_features.paired_rooms(C)
        self.assertEqual((sorted(rooms), bridges), (sorted([*C.rooms, "92", bed]), ["92"]))
        self.assertEqual(rooms["92"], {"rect": (8.5, 1.75, 1.0, 0.5), "exits": ways})
        self.assertEqual(rooms[bed], {"rect": laid["rect"], "exits": laid.get("exits")})
        self.assertEqual(rooms["42"], {"rect": C.rooms["42"]["rect"], "exits": inputs["map"]["42"]["exits"]})
        del C.plate_by_id["92"], C.plate_by_id[bed]
        self.assertEqual(sorted(land_features.paired_rooms(C)[0]), sorted(C.rooms))


class SeenOnly(unittest.TestCase):
    """A gem that is only seen: in view of its AWAY room, with no way to it."""

    def test_it_lays_no_way_and_no_arrow(self):
        inputs = camp(table=False)
        s = dict(inputs["sockets"][0], rooms={"42": "away"}, seen_only=True, level=-5.0)
        C = constraints(dict(inputs, sockets=[s]))
        row = C["rows"][0]
        self.assertTrue(row["laid"] and row["drawn"], row.get("reason"))
        self.assertEqual((row["approaches"], row["ways_in"], row["climbs"]), ([], [], []))
        self.assertEqual(row["carrier"], "42", "the room it is seen from draws it")
        self.assertEqual(row["level"], -5.0)
        self.assertEqual(C["beds"][row["bed"]]["exits"], [])


class OwnPlate(unittest.TestCase):
    """An AWAY gem's bed is a plate of its own (FEAT.349), at the lowest walked way in; the entering rooms keep their plates and floors."""

    @classmethod
    def setUpClass(cls):
        cls.C = constraints(camp())
        cls.row = cls.C["rows"][0]
        cls.bid = sbed.bed_id("gem.camp")

    def test_away_bed_is_its_own_plate(self):
        self.assertTrue(self.row["laid"] and self.row["drawn"], self.row.get("reason"))
        self.assertTrue(int(self.bid) < 0)
        self.assertEqual(self.bid, sbed.bed_id("gem.camp"), "a stable id")
        self.assertEqual(self.row["bed"], self.bid)
        self.assertIn(self.bid, self.C["beds"])
        p = self.C["plates"][self.bid]
        self.assertEqual((p["kind"], p["socket"], p["tilt"]), ("socket", "gem.camp", (0.0, 0.0)))
        alone = constraints(dict(camp(), sockets=[]))
        for i in ("42", "62", "53"):
            self.assertNotEqual(self.C["plates"][i].get("kind"), "socket")
            self.assertIsNone(self.C["plates"][i].get("socket"))
            self.assertEqual(self.C["plates"][i]["f"], alone["plates"][i]["f"], "an entering room's plate is as without the gem")
            self.assertEqual(self.C["plates"][i]["clip"], alone["plates"][i]["clip"])
        self.assertEqual(self.row["carrier"], "62", "the main exit's room draws the gem")

    def test_level_is_the_lowest_walked_way_in(self):
        self.assertEqual(self.row["level"], 9.0, "floors 9, 9 and 12: the bed at 9")
        self.assertEqual(self.C["plates"][self.bid]["f"], 9.0)

    def test_bed_never_above_its_lowest_way(self):
        for north in (7.5, 12.0, 15.0):
            row = constraints(camp(north=north))["rows"][0]
            if row["laid"]:
                self.assertLessEqual(row["level"], min(9.0, north) + 1e-3)

    def test_bed_plane_held(self):
        from bake.planes import room_planes as rp
        inputs = camp()
        planes = rp.solve(inputs, {}, set(), {}, say=lambda m: None)
        self.assertEqual(planes[self.bid], (float(np.float16(9.0)), 0.0, 0.0), "the bed stands flat at its level in the planes")


class Approach(unittest.TestCase):
    """Each entering room walks to its door point on the bed's edge (FEAT.349)."""

    @classmethod
    def setUpClass(cls):
        cls.C = constraints(camp())
        cls.row = cls.C["rows"][0]
        cls.bid = cls.row["bed"]

    def recs(self):
        return [r for r in self.C["recs"] if self.bid in (r["a"], r["b"])]

    def test_one_corridor_per_entering_room(self):
        self.assertEqual(sorted(r["b"] if r["a"] == self.bid else r["a"] for r in self.recs()), ["42", "53", "62"])

    def test_corridor_ends_at_the_door_point(self):
        from bake.shared import ctx
        from bake.shared.grid import UNIT
        ctx.fork_context().box = camp()["box"]          # (the points of the made-up box: the context the constraints filled)
        doors = {w["room"]: w for w in self.row["approaches"]}
        self.assertEqual({w["side"] for w in doors.values()}, {"west", "east", "north"})
        for r in self.recs():
            room = r["b"] if r["a"] == self.bid else r["a"]
            self.assertFalse(r.get("touching"))
            i, j = ctx.pt_of(*doors[room]["at"])
            end = r["seg"][0] if r["a"] == self.bid else r["seg"][-1]
            self.assertLessEqual(float(np.hypot(end[0] - i, end[1] - j)) * UNIT, 1.0, "room %s: the corridor ends at its door point" % room)
            level = r["ha"] if r["a"] == self.bid else r["hb"]
            self.assertAlmostEqual(level, self.row["level"], places=4)

    def test_higher_room_gets_stair_or_climb(self):
        # (7 over the bed: too steep for a field's walk even bent; a rise a bend can walk, 4 here, needs none)
        high = constraints(camp(north=16.0))["rows"][0]
        self.assertTrue(high["laid"], high.get("reason"))
        self.assertIn(["53", high["bed"]], high["stairs"] + high.get("climbs", []))
        self.assertTrue(high["drawn"], "the gem is still drawn")

    def test_entered_side_has_no_portal_face(self):
        with_table = constraints(camp(portal=True))
        self.assertNotIn(("53", "s"), with_table["portal_sides"], "a side named in the exit table is the gem's way in")
        without = constraints(camp(portal=True, table=False))
        self.assertIn(("53", "s"), without["portal_sides"], "without a table the portal's side stays")


class Unlay(unittest.TestCase):
    """A gem the surface fails after its bed was laid gives its rooms back as it found them (socket_fit.FAILED_KEEPS_OLD): no bed."""

    def test_unlay_puts_the_plates_and_floors_back(self):
        from bake.sockets import socket_fit
        rooms = {"1": {"f": 17.0, "cx": 0.0, "cy": 0.0, "rect": (-0.5, -0.5, 1.0, 1.0), "cls": "hills", "realised": False, "terrain": "HILLS",
                       "exits": exits(("north", "2"))},
                 "2": {"f": 8.0, "cx": 0.0, "cy": 1.0, "rect": (-0.5, 0.5, 1.0, 1.0), "cls": "hills", "realised": False, "terrain": "HILLS",
                       "exits": exits(("south", "1"))}}
        plates = {i: {"kind": "blob", "f": r["f"], "tilt": (0.1, 0.0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}
        before = {i: dict(p) for i, p in plates.items()}
        undo = {}
        row = sbed.lay(rooms, plates, [socket({"1": "atop"}, size=(12.0, 12.0))], (), undo)[0]
        self.assertEqual(plates["1"]["kind"], "socket")
        row["drawn"] = False
        row["fails"].append(socket_fit.fault("R6", "2", "a made-up fail"))
        self.assertEqual(row["fallback"], socket_fit.fallback())
        back = sbed.unlay([row], rooms, plates, undo)
        if not socket_fit.FAILED_KEEPS_OLD:
            self.assertEqual(back, set())
            return
        self.assertEqual(back, {"1"})
        self.assertEqual(plates, before, "the plates as lay() found them: no bed")
        self.assertEqual(rooms["1"]["f"], 17.0)
        self.assertFalse(row["laid"] or row["drawn"])
        self.assertEqual(row["fallback"], "old")
        self.assertIn("R6", socket_fit.line(row))


    def test_unlay_removes_bed_plate_and_pairs(self):
        from bake.sockets import socket_fit
        from bake.surface.surface_corridors import walked_pairs
        rooms = {"4": {"f": 9.0, "cx": 4.0, "cy": 2.0, "rect": (3.5, 1.5, 1.0, 1.0), "cls": "field", "realised": False, "terrain": "FIELD",
                       "exits": exits(("east", "999"))},
                 "6": {"f": 9.0, "cx": 6.0, "cy": 2.0, "rect": (5.5, 1.5, 1.0, 1.0), "cls": "field", "realised": False, "terrain": "FIELD",
                       "exits": exits(("west", "999"))}}
        plates = {i: {"kind": "blob", "f": r["f"], "tilt": (0.1, 0.0), "rects": [], "clip": (7.0,) * 4, "reach": 9.0} for i, r in rooms.items()}
        before = {i: dict(p) for i, p in plates.items()}
        undo, beds = {}, {}
        s = dict(socket({"4": "away", "6": "away"}, size=(10.0, 10.0), floor=0.0, sink=0.0, cells=[(5, 2)]), id="gem.camp")
        row = sbed.lay(rooms, plates, [s], (), undo, beds)[0]
        bid = row["bed"]
        self.assertIn(bid, plates)
        pairs = walked_pairs(rooms, beds)
        self.assertEqual(sorted(k for k in pairs if bid in k), [(bid, "4"), (bid, "6")])
        row["drawn"] = False
        row["fails"].append(socket_fit.fault("R6", "4", "a made-up fail"))
        sbed.unlay([row], rooms, plates, undo, beds, pairs)
        if not socket_fit.FAILED_KEEPS_OLD:
            return
        self.assertEqual(plates, before, "no bed plate left, the entering rooms' plates as they were")
        self.assertEqual(beds, {}, "no bed record left")
        self.assertFalse(any(bid in k for k in pairs), "no pair of the bed left")
        self.assertFalse(row["laid"])


class Plugs(unittest.TestCase):
    """A row's `plug` (plug_openings(), open_doors(), plug_parts()): a measured opening no way of the place uses is closed for the fit and the
    turn, and the game stands a piece in it on its side, along it, at least the opening's width and the plug's height (never squeezed)."""
    DOORS = [{"bearing": 90, "at": -0.02, "width": 2.2, "name": "front gate"}, {"bearing": 270, "at": 0.06, "width": 2.1, "name": "back gate"},
             {"bearing": 0, "at": -0.13, "width": 1.74, "name": "left gap"}, {"bearing": 180, "at": 0.09, "width": 1.62, "name": "right gap"}]
    PIECES = {"logs": {"width": 1.6, "height": 3.0}}

    def test_a_plugged_opening_is_closed(self):
        plugs = sbed.plug_openings(self.DOORS, [{"door": "left gap", "piece": "logs"}])
        left = [d["name"] for d in sbed.open_doors(self.DOORS, plugs)]
        self.assertEqual(left, ["front gate", "back gate", "right gap"])
        self.assertEqual(sbed.open_doors(self.DOORS, []), self.DOORS, "no plug: every door open")
        self.assertEqual(len(sbed.open_doors([0, 90], sbed.plug_openings([], [{"bearing": 0, "width": 2.0}]))), 1, "a bearing-only door on the side")

    def test_the_plug_stands_in_its_opening(self):
        plugs = sbed.plug_openings(self.DOORS, [{"door": "left gap", "piece": "logs"}])
        part = sbed.plug_parts(plugs, (12.0, 12.0), self.PIECES)[0]
        self.assertEqual(part["at"], [6.0 - sbed.PLUG_INSET, -0.13], "on the east side (the model's -X at turn 0), at the gap's offset")
        self.assertEqual(part["turn"], 90.0, "along the side")
        self.assertGreaterEqual(part["scale"] * 1.6, 1.74 - 1e-6, "as wide as the opening at least")
        self.assertGreaterEqual(part["scale"] * 3.0, sbed.PLUG_HEIGHT - 1e-6, "as tall as the plug")
        self.assertEqual(part["plug"], "left gap")


if __name__ == "__main__":
    unittest.main()
