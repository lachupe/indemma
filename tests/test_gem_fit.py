"""The dry fit of the gems (tools/gem_fit.py, FEAT.287 `gem_fit.py --dry`): a gems_hand.json row the bake's socket stage would refuse turns
this red before a landing bake.
  - Shipped: every row of data/overlays/gems_hand.json lays on the last baked world and the map (skipped without data/world's surface.json
    and heights.json, a fresh checkout until tools/store.sh pull); a refusal names the row, the rule and the numbers;
  - Fixture: on made-up rooms a row whose bed is bigger than the share of its cells allows is refused for R2, a fitting one lays, a room off
    the map is refused by the resolve step;
  - R13 (landing s1122e, 2026-11-22: a dry fit that passed crashed the bake): an AWAY gem whose space a river also enters has the river's
    way left out of its bed node and listed; a node that took the water's way (a regression in bake/sockets/gem_nodes.py) refuses the row.

    python3 -m unittest tests.test_gem_fit
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_fit  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402


def room(i, x, y, cls="field"):
    return {"id": i, "name": "r" + i, "terrain": "FIELD", "cls": cls, "rect": (x - 0.5, y - 0.5, 1.0, 1.0), "f": 10.0, "cx": float(x),
            "cy": float(y), "exits": [], "realised": False}


def row(ident, size, rooms=None):
    return {"id": ident, "socket": "land", "gem": "room_model", "rooms": rooms or {"mume:1": "on"}, "cells": [1, 1], "size": size,
            "turn": 0, "base": "pad", "share": "auto", "replaces": []}


class Fixture(unittest.TestCase):
    rooms = {"1": room("1", 0, 0, "mountains"), "2": room("2", 5, 5)}
    id_of = {"mume:1": "1", "mume:2": "2"}

    def fit(self, rows):
        return gem_fit.dry_fit(rows, self.rooms, self.id_of, {})

    def test_too_big_for_the_mountain_share_is_r2(self):
        (res,) = self.fit([row("g.big", [14.4, 14.4])])       # bed 15.4 > 0.8 * 16
        self.assertFalse(res["laid"])
        self.assertEqual(res["rule"], "R2")
        self.assertEqual(gem_fit.refusals([res])[0][:2], ("g.big", "R2"))

    def test_fitting_row_lays(self):
        (res,) = self.fit([row("g.ok", [11.6, 11.6])])
        self.assertTrue(res["laid"], res)
        self.assertGreater(res["allows"][0], res["bed"][0])

    def test_open_land_takes_the_whole_cell(self):
        (res,) = self.fit([row("g.field", [14.4, 14.4], {"mume:2": "on"})])
        self.assertTrue(res["laid"], res)

    def test_room_off_the_map_is_refused_by_resolve(self):
        (res,) = self.fit([row("g.lost", [8, 8], {"mume:99": "on"})])
        self.assertFalse(res["laid"])
        self.assertEqual(res["rule"], "resolve")

    def test_rooms_not_changed(self):
        before = self.rooms["1"]["f"]
        self.fit([row("g.ok", [11.6, 11.6])])
        self.assertEqual(self.rooms["1"]["f"], before)


class BedNode(unittest.TestCase):
    """node_check() on made-up map rooms (mapxml's shape): 4 walks north into the space's 50, the river 80 flows east into it too."""

    def setUp(self):
        def add(i, x, y, terrain, exits):
            self.mp[i] = {"name": i, "desc": "", "server": i, "terrain": terrain, "x": x, "y": y, "z": 0, "area": "", "exits": exits}
        self.mp = {}
        add("4", 3, 0, "FIELD", [("north", ["50"], ["DOOR"])])
        add("80", 2, 1, "WATER", [("east", ["50"], ["FLOW"])])
        add("50", 3, 1, "INDOORS", [("south", ["4"], [])])
        self.spaces = {"space:x": {"rooms": {"50"}, "portals": [{"room": "4", "dir": "north", "to": "50"}, {"room": "80", "dir": "east", "to": "50"}]}}
        self.rows = [{"id": "gem.x", "socket": "land", "gem": "instance_front", "space": "space:x", "rooms": {"mume:4": "away"},
                      "cells": [[3, 1]], "size": [10.0, 10.0], "turn": 0, "base": "pad", "share": "auto", "replaces": ["sides"]}]
        self.id_of = {"mume:4": "4"}

    def test_the_rivers_way_is_left_out_and_listed(self):
        check = gem_fit.node_check(self.rows, self.id_of, self.mp, self.spaces)["gem.x"]
        self.assertEqual((check["ways"], check["dropped"], check["fails"]), ([("4", "north")], [("80", "east")], []))

    def test_a_node_on_the_water_refuses_the_row(self):
        from bake.sockets import gem_nodes
        kept = gem_nodes.ways_into
        gem_nodes.ways_into = lambda s, space, rooms: [("4", "north", "50", ["DOOR"]), ("80", "east", "50", ["FLOW"])]
        try:
            check = gem_fit.node_check(self.rows, self.id_of, self.mp, self.spaces)["gem.x"]
        finally:
            gem_nodes.ways_into = kept
        self.assertTrue(check["fails"] and all(f["rule"] == "R13" for f in check["fails"]), check)
        rooms = {"4": room("4", 3, 0)}
        res = gem_fit.dry_fit(self.rows, rooms, self.id_of, {}, nodes={"gem.x": check})[0]
        self.assertFalse(res["laid"])
        self.assertEqual(res["rule"], "R13")


@unittest.skipUnless(gem_fit.world_ready(), "no baked world in data/world (tools/store.sh pull): the dry fit has nothing to run on")
class Shipped(unittest.TestCase):
    def test_every_shipped_row_lays(self):
        rooms, id_of = gem_fit.load_rooms()
        nodes = gem_fit.node_check(hand_layers.gems(), id_of, gem_fit.map_rooms(), gem_fit.found_spaces())
        results = gem_fit.dry_fit(hand_layers.gems(), rooms, id_of, nodes=nodes, map_rooms=gem_fit.map_rooms())
        bad = ["%s %s: %s" % r for r in gem_fit.refusals(results)]
        self.assertEqual(bad, [], "a gems_hand.json row the bake would refuse (tools/gem_fit.py shows the detail):\n  " + "\n  ".join(bad))

    def test_every_town_miniature_has_a_room_with_a_plate(self):
        rooms, id_of = gem_fit.load_rooms()
        towns = [r for r in hand_layers.gems() if r.get("piece", "").endswith("_small")]
        self.assertTrue(towns)
        bare = [r["id"] for r in towns if not any(id_of.get(key) in rooms for key in r["rooms"])]
        self.assertEqual(bare, [], "a town miniature whose rooms are all without a plate (a bridge, a deck, a room inside a space) is never laid")


if __name__ == "__main__":
    unittest.main()
