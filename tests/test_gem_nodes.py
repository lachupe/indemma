"""An AWAY gem's bed as a node of the height solve (bake/sockets/gem_nodes.py; the sockets design note 2.1 step 3; the user, 2026-11-22: "the gem
should stand where the reading says it is"). Rules on made-up rooms, no map, through the bake's own solve (story_begin(), room_heights(),
story_enforce()) as bake.land.solve_stage() runs it:
  - a gem entered by an `up` way stands a storey over the room it is entered from;
  - plain walks from rooms at different heights put it between them, within each walk's limit;
  - a hand statement naming a room of the gem's space moves the bed;
  - the hand `level` wins over the solve's place, which wins over the fallback (socket_bed.lay());
  - a gem resolve() refuses, or one with a room on it, adds no node; strip() leaves no node in the solve's state;
  - a river into the gem's space (a FLOW way from water, under a bridge: MAPEDIT.562, landing s1122e) is no way to the bed: the node
    takes no FLOW exit, joins no river (`flows`, `flagged`), and every river pair the land stage walks names rooms the solve still has.

    python3 -m unittest tests.test_gem_nodes
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tests"))

from bake.land import story
from bake.sockets import gem_nodes, socket_bed  # noqa: E402
from bake.land.room_heights import room_heights  # noqa: E402

SPACE = "space:camp"
GEM = "gem.camp"
BID = socket_bed.bed_id(GEM)


def settings():
    with open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8") as handle:
        return json.load(handle)["heights"]


def field(ways):
    """A row of FIELD rooms 1..7 along y 0 (x 0..6), a second row 11..17 along y 2, joined at both ends (1-11 through 0,1 and 7-17 through
    6,1), and a space of two rooms (50, 51) drawn at the empty cell (3, 1). `ways` [(room, direction)]: the ways into the space (to 50)."""
    rooms = {}

    def add(i, x, y, exits):
        rooms[i] = {"name": "A Field", "desc": "", "server": i, "terrain": "FIELD", "x": x, "y": y, "z": 0, "area": "", "exits": exits}

    for k in range(7):
        ex = [(d, [str(k + 1 + dk)], ["EXIT"]) for d, dk in (("east", 1), ("west", -1)) if 0 <= k + dk < 7]
        add(str(k + 1), k, 0, ex)
        ex2 = [(d, [str(k + 11 + dk)], ["EXIT"]) for d, dk in (("east", 1), ("west", -1)) if 0 <= k + dk < 7]
        add(str(k + 11), k, 2, ex2)
    for a, b, x in (("1", "11", 0), ("7", "17", 6)):
        add("6%s" % x, x, 1, [("south", [a], ["EXIT"]), ("north", [b], ["EXIT"])])
        rooms[a]["exits"].append(("north", ["6%s" % x], ["EXIT"]))
        rooms[b]["exits"].append(("south", ["6%s" % x], ["EXIT"]))
    add("50", 3, 1, [("east", ["51"], ["EXIT"])])
    add("51", 4, 1, [("west", ["50"], ["EXIT"])])
    for room, direction in ways:
        rooms[room]["exits"].append((direction, ["50"], ["EXIT"]))
    spaces = {SPACE: {"rooms": {"50", "51"}, "portals": [{"room": r, "dir": d, "to": "50"} for r, d in ways]}}
    return rooms, spaces


def gem_row(entered, **more):
    row = {"id": GEM, "gem": "instance_front", "piece": None, "space": SPACE, "rooms": {i: "away" for i in entered}, "cells": [(3, 1)]}
    row.update(more)
    return row


def solve(rooms, spaces, rows, prior=lambda x, y: 10.0, statements=None, keep=None):
    """bake.land.solve_stage()'s order on the made-up map: the nodes in, the story begun, the first solve, the story's solve, the nodes out.
    Returns (heights of the map's rooms, the beds' rows, the story)."""
    left_out = set().union(*(s["rooms"] for s in spaces.values()))
    body = set(rooms)
    nodes, stand_in = gem_nodes.nodes(rows, spaces, {i: r for i, r in rooms.items() if i not in left_out})
    rooms.update(nodes)
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "heights_hand.json")
        with open(path, "w") as handle:
            json.dump({"statements": statements or []}, handle)
        tale = story.story_begin(rooms, body | set(nodes), left_out, path, stand_in=stand_in)
    height, neighbours, _report, solved = room_heights(rooms, settings(), prior, (body | set(nodes)) - left_out, frozenset(), None, None, None,
                                                       gem_nodes.seen_table(rooms, [i for i in rooms if i not in left_out], stand_in))
    story.story_enforce(tale, rooms, height, neighbours, solved, {}, body, left_out)
    if keep is not None:
        keep["nodes"] = {b: dict(r) for b, r in nodes.items()}
        keep["flows_before"] = list(solved.get("flows") or ())
    beds = gem_nodes.strip(nodes, rooms, height, neighbours, solved, tale)
    if keep is not None:
        keep["solved"] = solved
    for b in nodes:
        self_check = (b in rooms, b in height, b in neighbours, any(b in (lk["upper"], lk["lower"]) for lk in tale["links"]),
                      any(n[0] == b for ns in neighbours.values() for n in ns))
        assert self_check == (False,) * 5, self_check
    return height, beds, tale


class Node(unittest.TestCase):
    def test_an_up_way_puts_the_bed_a_storey_over_its_room(self):
        rooms, spaces = field([("4", "up")])
        height, beds, _ = solve(rooms, spaces, [gem_row(["4"])])
        self.assertEqual(set(beds), {BID})
        self.assertEqual(beds[BID]["bed"], GEM)
        self.assertGreaterEqual(beds[BID]["floor"] - height["4"], story.STORY_UPDOWN_LEAST - story.STORY_UPDOWN_GIVE,
                                "a way up into the place: the bed a storey over the room it leaves")

    def test_a_down_way_puts_it_under(self):
        rooms, spaces = field([("4", "down")])
        height, beds, _ = solve(rooms, spaces, [gem_row(["4"])])
        self.assertLessEqual(beds[BID]["floor"] - height["4"], -(story.STORY_UPDOWN_LEAST - story.STORY_UPDOWN_GIVE))

    def test_walks_from_rooms_at_different_heights_stand_it_within_their_limits(self):
        rooms, spaces = field([("4", "north"), ("14", "south")])
        rise = lambda x, y: 10.0 + 1.8 * y          # the north row 3.6 over the south one, the bed's cell between
        height, beds, _ = solve(rooms, spaces, [gem_row(["4", "14"])], prior=rise)
        bed, limit = beds[BID]["floor"], settings()["step_max"]
        self.assertLess(height["4"] + 1.0, height["14"], "the two rooms it is entered from stand apart")
        for i in ("4", "14"):
            self.assertLessEqual(abs(bed - height[i]), limit + 0.01, "a walk from %s within its limit" % i)
        self.assertTrue(height["4"] < bed < height["14"], "between them, not at the lowest way in")

    def test_a_statement_naming_the_place_moves_it(self):
        rooms, spaces = field([("4", "north")])
        _h, plain, _ = solve(rooms, spaces, [gem_row(["4"])])
        rooms, spaces = field([("4", "north")])
        said = {"id": "HS.900", "kind": "above", "rooms": ["51", "4"], "by_at_least": 5.0, "reason": "the camp stands on a knoll over the road",
                "author": "a test", "made": "2026-11-22"}
        height, beds, tale = solve(rooms, spaces, [gem_row(["4"])], statements=[said])
        self.assertGreater(beds[BID]["floor"], plain[BID]["floor"] + 2.0)
        self.assertGreater(beds[BID]["floor"] - height["4"], settings()["step_max"], "the statement wins over the walk's own pull")
        row = next(r for r in tale["statements"] if r["id"] == "HS.900")
        self.assertEqual((row["rooms"], row["named"]), ([BID, "4"], ["51", "4"]))
        self.assertIsNotNone(row["held"], "judged on the solved heights")

    def test_a_statement_inside_the_space_names_no_relation(self):
        entry = {"id": "HS.1", "kind": "level", "rooms": ["50", "51"], "storey": False}
        self.assertIsNone(gem_nodes.rekey_statement(entry, {"50": BID, "51": BID}))
        outside = dict(entry, rooms=["1", "2"])
        self.assertIs(gem_nodes.rekey_statement(outside, {"50": BID}), outside, "a statement naming no room of a space is as it was")

    def test_the_readings_of_the_ways_name_the_node(self):
        readings = {"facts": [{"id": "r1", "a": "4", "b": "50"}, {"id": "r2", "a": "50", "b": "51"}, {"id": "r3", "a": "1", "b": "2"}]}
        stand_in = gem_nodes.StandIn({})
        stand_in.update({"50": BID, "51": BID})
        stand_in.gems[BID] = {"cells": [(0, 0)]}
        self.assertIs(gem_nodes.rekey_facts(readings, stand_in), readings)
        self.assertEqual([(f["a"], f["b"]) for f in readings["facts"]], [("4", BID), (BID, BID), ("1", "2")])

    def test_a_refused_gem_or_one_with_a_room_on_it_adds_no_node(self):
        rooms, spaces = field([("4", "north")])
        raw = {"id": GEM, "socket": "land", "gem": "instance_front", "space": SPACE, "rooms": {"mume:4": "away"}, "cells": [[3, 1]],
               "size": [10.0, 10.0]}
        good, refused = socket_bed.resolve([raw], {"mume:4": "4"}, {})
        self.assertEqual((len(good), refused), (1, []))
        self.assertEqual(set(gem_nodes.nodes(good, spaces, rooms)[0]), {BID})
        bad, refused = socket_bed.resolve([dict(raw, piece="no_such_piece")], {"mume:4": "4"}, {})
        self.assertEqual((bad, len(refused)), ([], 1))
        self.assertEqual(gem_nodes.nodes(bad, spaces, rooms), ({}, {}))
        self.assertEqual(gem_nodes.nodes([gem_row(["4"], rooms={"4": "on"})], spaces, rooms), ({}, {}))


class River(unittest.TestCase):
    def river_field(self):
        """field() with the way north from 4 into the space, and a river into the space too: water rooms 81 (1, 1) -> 80 (2, 1) -> the space's
        50 (3, 1), FLOW on both exits, 80's way a portal of the space (the river under the castle's bridge)."""
        rooms, spaces = field([("4", "north")])
        for i, x, target in (("81", 1, "80"), ("80", 2, "50")):
            rooms[i] = {"name": "A Rapid River", "desc": "", "server": i, "terrain": "WATER", "x": x, "y": 1, "z": 0, "area": "",
                        "exits": [("east", [target], ["FLOW"])]}
        rooms["80"]["exits"].append(("west", ["81"], ["EXIT"]))
        spaces[SPACE]["portals"].append({"room": "80", "dir": "east", "to": "50"})
        return rooms, spaces

    def test_a_river_into_the_space_is_no_way_to_the_bed(self):
        rooms, spaces = self.river_field()
        found, _ = gem_nodes.nodes([gem_row(["4"])], spaces, rooms)
        exits = found[BID]["exits"]
        self.assertEqual([e[1] for e in exits], [["4"]], "only the walked way from 4: %s" % exits)
        self.assertFalse(any("FLOW" in e[2] for e in exits))
        self.assertEqual(gem_nodes.dropped_ways(gem_row(["4"]), spaces[SPACE], rooms), [("80", "east")])

    def test_the_rivers_the_land_stage_walks_name_only_rooms_it_has(self):
        rooms, spaces = self.river_field()
        keep = {}
        solve(rooms, spaces, [gem_row(["4"])], keep=keep)
        self.assertFalse(any(BID in pair for pair in keep["flows_before"]), "the node joined a river: %s" % keep["flows_before"])
        for key in ("flows", "flagged"):
            for up, down in keep["solved"].get(key) or ():
                self.assertIn(up, rooms, "%s names %s, gone from the rooms (bake.land.land_stage(): KeyError)" % (key, up))
                self.assertIn(down, rooms, "%s names %s, gone from the rooms" % (key, down))

    def test_strip_takes_a_node_out_of_the_rivers(self):
        solved = {"flows": [("80", BID), ("81", "80")], "flagged": [("80", BID)], "limits": []}
        gem_nodes.strip({BID: {"bed": GEM}}, {BID: {}}, {BID: 1.0}, {BID: []}, solved, None)
        self.assertEqual((solved["flows"], solved["flagged"]), ([("81", "80")], []))


class Level(unittest.TestCase):
    """socket_bed.lay(): the hand `level` wins, then the solve's place (`solved_level`), then the fallback (the lowest walked way in)."""

    def lay(self, **more):
        from test_socket_bed import camp, constraints
        inputs = camp()
        inputs["sockets"][0].update(more)
        return constraints(inputs)["rows"][0]

    def test_the_solve_places_the_bed(self):
        row = self.lay(solved_level=11.0)
        self.assertEqual((row["level"], row["level_source"]), (11.0, "solve"))
        self.assertEqual(self.lay()["level_source"], "fallback")

    def test_the_hand_level_wins(self):
        self.assertEqual((lambda r: (r["level"], r["level_source"]))(self.lay(solved_level=11.0, level=10.5)), (10.5, "hand"))
        self.assertEqual(socket_bed.away_level({"level": "lowest", "solved_level": 11.0}, [9.0, 12.0]), (9.0, "hand"))
        self.assertEqual(socket_bed.away_level({"solved_level": 11.0}, [9.0, 12.0]), (11.0, "solve"))
        self.assertEqual(socket_bed.away_level({}, [9.0, 12.0]), (9.0, "fallback"))

    def test_give_levels_and_the_heights_rows(self):
        sockets = [{"id": GEM}, {"id": "gem.other"}]
        self.assertEqual(gem_nodes.give_levels(sockets, gem_nodes.floors_of({"rooms": {BID: {"floor": 12.5, "bed": GEM}, "4": {"floor": 3}}})), 1)
        self.assertEqual(sockets, [{"id": GEM, "solved_level": 12.5}, {"id": "gem.other"}])

    def test_a_far_entrance_says_nothing_of_the_node(self):
        rooms = {"1": {"x": 1, "y": 0}, "2": {"x": 30, "y": 0}}
        stand_in = gem_nodes.StandIn(rooms)
        stand_in.update({"50": BID, "51": BID})
        stand_in.gems[BID] = {"cells": [(0, 0)]}
        self.assertEqual(stand_in.seen_from("50", "1"), BID, "the room beside the gem meets its node")
        self.assertEqual(stand_in.seen_from("51", "2"), "51", "a way in 30 cells off stays that way's")
        self.assertEqual(stand_in.seen_from("3", "2"), "3", "a room of no gem is itself")
        readings = {"facts": [{"a": "1", "b": "50"}, {"a": "51", "b": "2"}, {"a": "50", "b": "51"}, {"a": "1", "b": "2"}]}
        gem_nodes.rekey_facts(readings, stand_in)
        self.assertEqual([(f["a"], f["b"]) for f in readings["facts"]], [("1", BID), (BID, BID), ("1", "2")])

if __name__ == "__main__":
    unittest.main()
