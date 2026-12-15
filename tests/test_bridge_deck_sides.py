"""A bridge's sides along its deck are the bridge's (FEAT.164): the closed sides across a bridge room's way are its parapet, which the bridge
prop draws, as a city draws its own walls; side pieces lay nothing there (held "bridge"). The rule (bake/side_small.deck_sides()) on made-up
edges, and on the shipped edges and heights.json: every such side stands under a bridge room, across its way.

    python3 -m unittest tests.test_bridge_deck_sides
"""
# reads: world
import gzip
import json
import os
import unittest

from bake.side_pieces import side_small as sm

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")


def edge(a, d, kind="closed", b=None, db=None):
    return dict({"key": "%s:%s|%s" % (a, d, ("%s:%s" % (b, db)) if b else ""), "a": a, "dir_a": d, "kind": kind}, **({"b": b, "dir_b": db} if b else {}))


class Rule(unittest.TestCase):
    def test_the_closed_sides_across_the_way_are_the_decks(self):
        way_x = [{"key": "bridge:1", "ax": 1.0, "ay": 0.0}]
        edges = [edge("1", "north"), edge("1", "south", "void"), edge("1", "east", "open"), edge("1", "west"), edge("2", "north")]
        self.assertEqual(sm.deck_sides([{"key": "bridge:1", "ax": 0.0, "ay": 1.0}], edges), {"1:west|"})
        self.assertEqual(sm.deck_sides(way_x, edges), {"1:north|", "1:south|"})

    def test_a_side_seen_from_the_other_room_counts(self):
        way_y = [{"key": "bridge:1", "ax": 0.0, "ay": 1.0}]
        self.assertEqual(sm.deck_sides(way_y, [edge("2", "east", "closed", "1", "west")]), {"2:east|1:west"})


class HandLinesOnTheParapet(unittest.TestCase):
    """A hand line (data/overlays/sides_hand.json) on a side the parapet holds would lay nothing (MAPEDIT.1305: the cliff east of A Creaking
    Bridge 8537, 0 pieces, held "bridge"): tools/side_kinds.py refuses it at --add-line and the bake's side-kinds stage warns of one that is
    there. The same across-the-way rule as deck_sides() (side_small.parapet_sides())."""

    def mm(self):
        room = lambda x, exs: {"at": [x, 0, 0], "exs": exs, "xf": {}}
        return {8537: room(0, {"n": [8538], "s": [8536]}), 8538: room(0, {"s": [8537]}), 8504: room(1, {}), 9000: room(5, {"e": [9001], "w": [9002]})}

    def test_the_rule_is_deck_sides_rule(self):
        self.assertEqual(sm.parapet_sides({"north", "south"}), ("east", "west"))
        self.assertEqual(sm.parapet_sides({"east", "west"}), ("north", "south"))
        self.assertEqual(sm.parapet_sides({"east", "west", "north"}), ("north", "south"), "an approach off the deck keeps the deck's way")

    def test_a_line_along_the_deck_is_refused(self):
        import sys
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from bake.planes import side_kinds
        mm, bridges = self.mm(), {"8537", "9000"}
        hand = {"cliff": {"sides": ["8537 east", "8504 north"]}, "ends": {"sides": ["8537 north"]}, "far": {"sides": ["9000 south"]}}
        self.assertEqual(side_kinds.parapet_lines(mm, hand, bridges), [("cliff", "8537 east"), ("far", "9000 south")])
        with self.assertRaises(ValueError) as refused:
            side_kinds.refuse_parapet(mm, "mapedit-1305-bridge-east-cliff", ["8537 east"], bridges)
        self.assertIn("8537 east", str(refused.exception))
        side_kinds.refuse_parapet(mm, "a-hedge", ["8504 north"], bridges)       # no bridge: taken
        self.assertEqual(side_kinds.parapet_lines(mm, hand, set()), [], "no bridge, nothing held")


class Shipped(unittest.TestCase):
    def test_every_held_side_is_a_bridge_rooms_across_its_way(self):
        path = os.path.join(WORLD, "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no edges.json.gz")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            edges = json.load(handle)["edges"]
        with open(os.path.join(WORLD, "heights.json"), encoding="utf-8") as handle:
            fixed = json.load(handle)["fixed"]
        rooms = {rid for rid, v in fixed.items() if (v or {}).get("kind") in ("bridge", "deck")}
        ways = {}
        for e in edges:
            if e.get("kind") in ("closed", "void"):
                continue
            for rk, dk in (("a", "dir_a"), ("b", "dir_b")):
                if e.get(rk) in rooms:
                    ways.setdefault(e[rk], set()).add(e[dk])
        bridges = [{"key": "bridge:" + rid, "ax": 1.0 if ({"east", "west"} & ways.get(rid, set())) else 0.0} for rid in sorted(rooms)]
        held = sm.deck_sides(bridges, edges)
        self.assertGreater(len(held), 0)
        by = {e["key"]: e for e in edges}
        for key in held:
            e = by[key]
            self.assertIn(e["kind"], ("closed", "void"))
            rid = e["a"] if e["a"] in rooms and e["dir_a"] in ({"north", "south"} if next(b for b in bridges if b["key"] == "bridge:" + e["a"])["ax"] else {"east", "west"}) else e.get("b")
            self.assertIn(rid, rooms, key)


if __name__ == "__main__":
    unittest.main()
