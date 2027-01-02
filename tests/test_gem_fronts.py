# reads: world
"""MAPEDIT.1089: a way into a space whose outside is a gem gets no doorway piece and no portal piece (bake/sockets/gem_fronts.py). Rules on a
made-up edge table, no map:
  - a portal way into a gem-fronted space from one of the gem's rooms: its doorway a bare gap (no piece, no file), its portal piece "";
  - a portal way into a plain space, and one into a fronted space from a room not of the gem, keep both;
  - a gem row resolve() refuses (a room off the map) fronts nothing: its ways keep both;
  - after the surface: a gem the fit check failed (not laid and drawn in surface.json `sockets`) gets its old pieces back (FAILED_KEEPS_OLD);
    one drawn keeps none;
  - the rule is idempotent and restore() undoes it.

    python3 -m unittest tests.test_gem_fronts
"""
import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.sockets import gem_fronts, socket_bed, socket_fit  # noqa: E402

DOORWAY = {"family": "worked", "file": "dungeonkit/gate", "kit": "", "piece": "gate"}


def way(a, b, space, piece, doorway=True):
    e = {"a": a, "b": b, "dir_a": "east", "dir_b": "west", "key": "%s:east|%s:west" % (a, b), "kind": "drawn",
         "portal": {"space": space, "piece": piece, "face": "a", "by": "rule"}}
    if doorway:
        e["doorway"] = dict(DOORWAY)
    return e


def gem_row(ident, space, rooms):
    return {"id": ident, "socket": "land", "gem": "instance_front", "space": space, "rooms": rooms, "cells": [[590, -70]],
            "size": [11.6, 11.6], "replaces": ["sides"]}


def table():
    return [way("1", "10", "space:camp", "town"), way("2", "11", "space:camp", "waymark", doorway=False),
            way("3", "20", "space:plain", "hut"), way("4", "12", "space:camp", "waymark")]


ID_OF = {"mume:1": "1", "mume:2": "2", "mume:3": "3", "mume:4": "4"}


class Rule(unittest.TestCase):
    def fronts(self, rows):
        resolved, _ = socket_bed.resolve(rows, ID_OF, {})
        return gem_fronts.fronts_of(resolved)

    def test_two_roads_share_one_detached_front_and_both_open_the_hedge(self):
        row = gem_row("gem.camp", "space:camp", {"mume:1": "away"})
        row["exits"] = [{"key": "1 east", "side": "W", "way": "gate"},
                        {"key": "2 west", "side": "E", "way": "opening", "main": True}]
        row["enclosure"] = {"kind": "hedge"}
        resolved, refused = socket_bed.resolve([row], ID_OF, {})
        self.assertEqual(refused, [])
        front, = resolved
        self.assertEqual(front["rooms"], {"1": "away", "2": "away"})
        rooms = {"1": {"cx": 589, "cy": -70}, "2": {"cx": 591, "cy": -70}}
        gates = socket_bed.gates_of(front, rooms, (590, -70), list(front["rooms"]))
        self.assertEqual({g["room"]: g["side"] for g in gates}, {"1": "west", "2": "east"})
        edges = table()
        edges[1].update(dir_a="west", dir_b="east", key="2:west|11:east")
        self.assertEqual(gem_fronts.apply(edges, gem_fronts.fronts_of(resolved)), {"gem.camp": 2})
        self.assertEqual(edges[3]["portal"]["piece"], "waymark")

    def test_exit_does_not_convert_a_room_on_the_model_into_an_approach(self):
        row = gem_row("gem.camp", "space:camp", {"mume:1": "on"})
        row["exits"] = [{"key": "2 west", "side": "E", "way": "opening"}]
        resolved, refused = socket_bed.resolve([row], ID_OF, {})
        self.assertEqual(refused, [])
        self.assertEqual(resolved[0]["rooms"], {"1": "on"})

    def test_fronted_way_has_no_pieces_plain_way_keeps_them(self):
        edges = table()
        marked = gem_fronts.apply(edges, self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away", "mume:2": "away"})]))
        self.assertEqual(marked, {"gem.camp": 2})
        one, two, plain, other = edges
        self.assertEqual((one["portal"]["piece"], one["doorway"]["piece"], one["doorway"]["file"]), ("", "", ""))
        self.assertEqual(one["portal"]["gem"], "gem.camp")
        self.assertEqual(one["doorway"]["family"], "worked", "the way through keeps its family and kit, only no piece stands in it")
        self.assertEqual(two["portal"]["piece"], "")
        self.assertNotIn("doorway", two)
        self.assertEqual((plain["portal"]["piece"], plain["doorway"]), ("hut", DOORWAY), "a plain space's way keeps its pieces")
        self.assertEqual((other["portal"]["piece"], other["doorway"]), ("waymark", DOORWAY), "a room not of the gem keeps its way's pieces")

    def test_neither_half_of_a_fronted_way_keeps_a_piece_of_its_own(self):
        fronts = self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away"})])
        edges = table()
        edges[0].update(doorway_a=dict(DOORWAY), doorway_b=dict(DOORWAY))
        held = copy.deepcopy(edges)
        gem_fronts.apply(edges, fronts)
        gem_fronts.apply(edges, fronts)
        self.assertEqual([name for name in ("doorway_a", "doorway_b") if name in edges[0]], [])
        gem_fronts.apply(edges, {})
        self.assertEqual(edges, held)

    def test_an_own_copy_leaves_the_given_edges_as_they_were(self):
        fronts = self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away"})])
        given = table()
        given[0].update(doorway_a=dict(DOORWAY))
        held = copy.deepcopy(given)
        edges = gem_fronts.own(given)
        self.assertEqual(edges, held)
        self.assertTrue(gem_fronts.apply(edges, fronts))
        edges[-1]["coarse"] = "ridge:1"
        self.assertEqual(given, held)
        gem_fronts.apply(edges, {})
        self.assertEqual(given, held)

    def test_refused_gem_keeps_old_pieces(self):
        edges = table()
        self.assertEqual(gem_fronts.apply(edges, self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away", "mume:99": "away"})])), {})
        self.assertEqual(edges, table())

    def test_failed_fit_keeps_old_pieces(self):
        fronts = self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away"})])
        failed, drawn = table(), table()
        gem_fronts.apply(failed, fronts)
        gem_fronts.apply(drawn, fronts)
        gem_fronts.after_fit(failed, {"sockets": {"list": [{"id": "gem.camp", "space": "space:camp", "laid": False, "drawn": False}]}})
        gem_fronts.after_fit(drawn, {"sockets": {"list": [{"id": "gem.camp", "space": "space:camp", "laid": True, "drawn": True}]}})
        if socket_fit.FAILED_KEEPS_OLD:
            self.assertEqual(failed, table(), "a gem the fit check failed keeps the old doorway and portal pieces")
        self.assertEqual(drawn[0]["portal"]["piece"], "")
        self.assertEqual(gem_fronts.after_fit(drawn, None), 0, "no surface yet: the hand's decision stands")

    def test_idempotent_and_undone(self):
        fronts = self.fronts([gem_row("gem.camp", "space:camp", {"mume:1": "away"})])
        edges = table()
        gem_fronts.apply(edges, fronts)
        once = copy.deepcopy(edges)
        gem_fronts.apply(edges, fronts)
        self.assertEqual(edges, once)
        gem_fronts.apply(edges, {})
        self.assertEqual(edges, table(), "a gem row taken out gives the way its pieces back")

    def test_two_gems_sharing_one_space_front_both_ways(self):
        fronts = self.fronts([
            gem_row("gem.a", "space:camp", {"mume:1": "away"}),
            gem_row("gem.b", "space:camp", {"mume:2": "away"}),
        ])
        edges = table()
        self.assertEqual(gem_fronts.apply(edges, fronts), {"gem.a": 1, "gem.b": 1})
        self.assertEqual(edges[0]["portal"]["gem"], "gem.a")
        self.assertEqual(edges[1]["portal"]["gem"], "gem.b")

    def test_havens_small_models_match_current_town_inputs(self):
        from pathlib import Path

        from tools.house_lab import havens_small
        out = Path(__file__).resolve().parents[1] / "assets/house_parts/small_towns"
        self.assertEqual(havens_small.check_existing(out, "harlond"), 0)
        self.assertEqual(havens_small.check_existing(out, "forlond"), 0)

    def test_lorien_small_models_match_current_town_inputs(self):
        from pathlib import Path

        from tools.house_lab import lorien_small
        out = Path(__file__).resolve().parents[1] / "assets/house_parts/small_towns"
        self.assertEqual(lorien_small.check_existing(out), 0)

    def test_vale_small_models_match_current_town_inputs(self):
        from pathlib import Path

        from tools.house_lab import vale_small
        out = Path(__file__).resolve().parents[1] / "assets/house_parts/small_towns"
        self.assertEqual(vale_small.check_existing(out), 0)


if __name__ == "__main__":
    unittest.main()
