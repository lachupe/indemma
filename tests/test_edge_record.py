"""The barrier record per edge (FEAT.91 package 11): bake/surface/surface_borders.py edge_keys() names an edge as the client does
(MapRoomView.edge_key(): "v:x:y:z" the line west of cell x, "h:x:y:z" the line south of cell y; side 0 west, 1 north, 2 east, 3 south), so
the client's edge layer finds surface.json `borders.edges` by the same key from either room; edge_records() gives each a list of
EDGE_FIELDS on a made-up context.

    python3 -m unittest tests.test_edge_record
"""
import os
import sys
import types
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.surface import surface_borders as sb  # noqa: E402


class EdgeRecord(unittest.TestCase):
    def test_keys_as_the_client(self):
        rect = (9.5, -4.5, 1.0, 1.0)                                   # the cell (10, -4)
        self.assertEqual(sb.edge_keys(rect, "w"), ["v:10:-4:0"])
        self.assertEqual(sb.edge_keys(rect, "e"), ["v:11:-4:0"])
        self.assertEqual(sb.edge_keys(rect, "n"), ["h:10:-3:0"])
        self.assertEqual(sb.edge_keys(rect, "s"), ["h:10:-4:0"])
        # the room across names the shared edge alike: (11, -4)'s west is (10, -4)'s east
        self.assertEqual(sb.edge_keys((10.5, -4.5, 1.0, 1.0), "w"), sb.edge_keys(rect, "e"))
        self.assertEqual(sb.edge_keys((9.5, -3.5, 1.0, 1.0), "s"), sb.edge_keys(rect, "n"))
        # a room two cells wide: one edge a cell along its north side
        self.assertEqual(sb.edge_keys((9.5, -4.5, 2.0, 1.0), "n"), ["h:10:-3:0", "h:11:-3:0"])

    def test_records(self):
        class Index:
            def __init__(self, rooms):
                self.rooms = rooms

            def at(self, x, y, skip=None):
                for r in self.rooms.values():
                    w, s, ww, hh = r["rect"]
                    if r["id"] != skip and w <= x <= w + ww and s <= y <= s + hh:
                        return r
                return None
        rooms = {"7": {"id": "7", "rect": (9.5, -4.5, 1.0, 1.0), "cls": "mountains", "terrain": "MOUNTAINS", "cx": 10.0, "cy": -4.0},
                 "3": {"id": "3", "rect": (10.5, -4.5, 1.0, 1.0), "cls": "mountains", "terrain": "MOUNTAINS", "cx": 11.0, "cy": -4.0}}
        C = types.SimpleNamespace(rooms=rooms, index=Index(rooms), plate_by_id={"7": {}, "3": {}}, traps={})
        rows = [("7", "e", "ridge", None, {"reach": [1.5, 2.5], "height": 3.2}), ("7", "w", "tight", None, {}),
                ("3", "w", "theirs", None, {"of": "7"})]
        out = sb.edge_records(C, rows)
        self.assertEqual(sorted(out), ["v:10:-4:0", "v:11:-4:0"])
        rec = dict(zip(sb.EDGE_FIELDS, out["v:11:-4:0"]))
        self.assertEqual((rec["code"], rec["height"], rec["material"], rec["reach_in"], rec["reach_across"]), ("R", 3.2, "rock", 1.5, 2.5))
        self.assertEqual((rec["room"], rec["across"], rec["owner"], rec["flags"]), ("7", "3", "3", 0))
        self.assertEqual(dict(zip(sb.EDGE_FIELDS, out["v:10:-4:0"]))["flags"] & 1, 1)       # no room for the land: a wall mesh


if __name__ == "__main__":
    unittest.main()
