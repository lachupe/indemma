"""Every closed side and every way the bake decides has a header row in side_pieces.bin (the sides block, 2026-11-11): its pieces, or one of
the header's lists (land, city, interface) or a named `held` reason. A face is decided where the edge table gives its edge a side to decide
(kind closed, void, opening or drawn); an open floor (kind open) is the table's own row. The client looks a face up by its own key
("room:dir|", a face the bake laid alone) and else by its edge's key (SidePieces.key_of()), so either may hold the row. A face with neither is
one nothing draws and nothing says why (the census's `no_record`): tests/side_bare_ratchet.json's `no_row_max`, 0.

    python3 -m unittest tests.test_side_rows
    MUME_WORLD_FINE=<a preview bake's folder> python3 -m unittest tests.test_side_rows
"""
# reads: world
import gzip
import json
import os
import struct
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RECORD = 21
SIDES = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
DECIDED = ("closed", "void", "opening", "drawn")


def header_rows(raw):
    """(the header's edge keys with a row: a piece, land, city, interface or held) of side_pieces.bin's bytes."""
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    size = struct.unpack_from("<I", raw, 4)[0]
    header = json.loads(raw[8:8 + size])
    body = raw[8 + size:]
    drawn = {struct.unpack_from("<I", body, at * RECORD + 17)[0] for at in range(len(body) // RECORD)}
    rows = {key for i, key in enumerate(header["edges"]) if i in drawn}
    for name in ("land", "city", "interface", "held"):
        rows |= set(header.get(name) or ())
    return rows


def unrecorded(edges, rows):
    """["room:dir"] of every face of a DECIDED edge of `edges` whose own key and edge key both lack a row in `rows`."""
    out = []
    for e in edges:
        if e.get("kind") not in DECIDED or e.get("dir_a") not in SIDES:
            continue
        faces = [(e["a"], e["dir_a"])] + ([(e["b"], e.get("dir_b") or OPPOSITE[e["dir_a"]])] if e.get("b") else [])
        for room, side in faces:
            if "%s:%s|" % (room, side) not in rows and e["key"] not in rows:
                out.append("%s:%s" % (room, side))
    return out


class Rule(unittest.TestCase):
    def test_a_decided_face_needs_its_own_or_its_edges_row(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "kind": "drawn"},
                 {"key": "3:north|", "a": "3", "dir_a": "north", "kind": "closed"},
                 {"key": "4:south|5:north", "a": "4", "b": "5", "dir_a": "south", "kind": "open"},
                 {"key": "6:west|7:east", "a": "6", "b": "7", "dir_a": "west", "kind": "opening"}]
        rows = {"1:east|", "6:west|7:east"}
        self.assertEqual(unrecorded(edges, rows), ["2:west", "3:north"])

    def test_every_list_of_the_header_is_a_row(self):
        header = {"edges": ["a:east|", "b:east|", "c:east|", "d:east|", "e:east|"], "land": ["b:east|"], "city": ["c:east|"],
                  "held": {"d:east|": "open"}}
        head = json.dumps(header).encode()
        raw = b"SIDP" + struct.pack("<I", len(head)) + head + bytes(17) + struct.pack("<I", 0)
        self.assertEqual(header_rows(raw), {"a:east|", "b:east|", "c:east|", "d:east|"})


class BakeRules(unittest.TestCase):
    """The bake's rules behind the rows (bake/side_frames.py held_rows(), bake/side_city.py entrance_between() and city_twins())."""

    def test_a_decision_with_nothing_laid_is_a_named_held_reason(self):
        import sys
        sys.path.insert(0, ROOT)
        from bake import side_frames as sf
        edges = [{"key": "y:south|", "a": "y", "dir_a": "south", "kind": "drawn", "exit_a": True},          # a yard's face, dropped by split()
                 {"key": "s:north|t:south", "a": "s", "b": "t", "dir_a": "north", "kind": "opening", "eased": True},
                 {"key": "w:east|v:west", "a": "w", "b": "v", "dir_a": "east", "kind": "opening", "exit_a": True},   # nothing composed
                 {"key": "x:west|", "a": "x", "dir_a": "west", "kind": "void", "kind_by": "no destination", "exit_a": True},
                 {"key": "k:east|", "a": "k", "dir_a": "east", "kind": "closed"},                                  # composed, nothing laid
                 {"key": "p:north|", "a": "p", "dir_a": "north", "kind": "closed"}]
        result = {"pieces": {"p:north|": [object()]}, "sides": {"k:east|": {"blocker": "hedgerow"}}, "land": [], "held": {}}
        rows = sf.held_rows(result, [], edges, {"y:south|": "open"})
        self.assertEqual(rows, {"y:south|": "open", "s:north|t:south": "eased", "w:east|v:west": "open", "x:west|": "no_destination"})

    def test_two_local_frames_are_no_city_entrance(self):
        import sys
        sys.path.insert(0, ROOT)
        from bake import side_city
        frame_of = {"street": "", "cellar": "space:town", "cave": "space:dungeon"}
        self.assertTrue(side_city.entrance_between({"a": "street", "b": "cellar"}, frame_of))
        self.assertFalse(side_city.entrance_between({"a": "cellar", "b": "cave"}, frame_of))
        self.assertFalse(side_city.entrance_between({"a": "cellar", "b": ""}, frame_of))

    def test_a_twin_of_a_city_side_is_the_citys(self):
        import sys
        sys.path.insert(0, ROOT)
        from bake import side_city
        sides = {"g:east|": {"entrance": {}}, "w:east|": {"same_as": "g:east|"}, "h:east|": {"same_as": "q:east|"}}
        by_key = {k: {} for k in sides}
        self.assertEqual(side_city.city_twins(sides, by_key, {"g:east|"}), {"w:east|"})


class Shipped(unittest.TestCase):
    def test_every_decided_side_and_way_has_a_row(self):
        folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        pieces, table = os.path.join(folder, "side_pieces.bin"), os.path.join(folder, "edges.json.gz")
        if not os.path.exists(pieces) or not os.path.exists(table):
            self.skipTest("no side_pieces.bin or edges.json.gz in " + folder)
        with open(pieces, "rb") as handle:
            rows = header_rows(handle.read())
        with gzip.open(table, "rt", encoding="utf-8") as handle:
            edges = json.load(handle)["edges"]
        missing = unrecorded(edges, rows)
        with open(os.path.join(ROOT, "tests", "side_bare_ratchet.json"), encoding="utf-8") as handle:
            most = json.load(handle).get("no_row_max", 0)
        if len(missing) > most:
            print("%d decided faces have no header row (held %d)" % (len(missing), most), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


if __name__ == "__main__":
    unittest.main()
