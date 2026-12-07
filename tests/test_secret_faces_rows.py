"""A door hidden from one face only (FIX.434: the edge bake's discovery.secret_a and secret_b differ) laid by its pair's key has the
face states in its entrance row (side_pieces.bin entrances[key][4].secret_faces, bake/side_portals.shared()): the client stands the
hidden face's cover from them (FaceCover). A way laid face by face (side_portals.split(): one_face()) has each face's own door, and
the hidden face's own record holds its cover; a way whose faces only another row holds (a city's, the interface, `held`, a way-in model's
pieces) has no doorway of the side passes. The census prints each kind; a door with no row of any kind is a bake miss."""
# reads: world

import gzip
import json
import os
import struct
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}


def header_of(raw):
    """side_pieces.bin's header (its JSON) of the file's bytes."""
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    size = struct.unpack_from("<I", raw, 4)[0]
    return json.loads(raw[8:8 + size])


def one_hidden(e, doors=None):
    """bake/side_portals.shared()'s test: hidden from one face only, and the seen face holds a door in `doors` (FIX.632)."""
    disc = e.get("discovery") or {}
    if not (bool(e.get("b")) and e.get("dir_a") in OPPOSITE and "secret_a" in disc and bool(disc["secret_a"]) != bool(disc.get("secret_b"))):
        return False
    seen = ("%s:%s" % (e["b"], e.get("dir_b") or OPPOSITE[e["dir_a"]])) if disc["secret_a"] else "%s:%s" % (e["a"], e["dir_a"])
    return doors is None or bool(doors.get(seen))


def census(edges, header, rows=frozenset(), doors=None):
    """{"pair": n, "pair_without_faces": [keys], "split": n, "other": n, "no_row": [keys]} of the ways hidden from one face only; `rows` the
    header's other rows (test_side_rows.header_rows())."""
    entrances = header.get("entrances") or {}
    out = {"pair": 0, "pair_without_faces": [], "split": 0, "other": 0, "no_row": []}
    for e in edges:
        if not one_hidden(e, doors):
            continue
        faces = ["%s:%s|" % (e["a"], e["dir_a"]), "%s:%s|" % (e["b"], e.get("dir_b") or OPPOSITE[e["dir_a"]])]
        row = entrances.get(e["key"])
        if row is not None:
            out["pair"] += 1
            if not (isinstance(row, list) and len(row) > 4 and isinstance(row[4], dict) and row[4].get("secret_faces")):
                out["pair_without_faces"].append(e["key"])
        elif any(f in entrances for f in faces):
            out["split"] += 1
        elif e["key"] in rows or any(f in rows for f in faces):
            out["other"] += 1
        else:
            out["no_row"].append(e["key"])
    return out


class Rule(unittest.TestCase):
    def test_a_pair_row_without_face_states_is_counted(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "discovery": {"secret_a": True, "secret_b": False}},
                 {"key": "3:east|4:west", "a": "3", "b": "4", "dir_a": "east", "discovery": {"secret_a": True, "secret_b": False}},
                 {"key": "5:east|6:west", "a": "5", "b": "6", "dir_a": "east", "discovery": {"secret_a": True, "secret_b": True}}]
        header = {"entrances": {"1:east|2:west": [0, 1, "doorway", "", {"secret_faces": {"1:east": {}}}],
                                "3:east|4:west": [0, 1, "doorway", "", {}]}}
        got = census(edges, header)
        self.assertEqual((got["pair"], got["pair_without_faces"]), (2, ["3:east|4:west"]))


class Shipped(unittest.TestCase):
    def test_every_pair_row_of_a_door_hidden_from_one_face_names_its_faces(self):
        folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        pieces, table = os.path.join(folder, "side_pieces.bin"), os.path.join(folder, "edges.json.gz")
        if not os.path.exists(pieces) or not os.path.exists(table):
            self.skipTest("no side_pieces.bin or edges.json.gz in " + folder)
        import sys
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        from test_side_rows import header_rows
        with open(pieces, "rb") as handle:
            raw = handle.read()
        header = header_of(raw)
        with gzip.open(table, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        got = census(table["edges"], header, header_rows(raw), table.get("doors") or {})
        print("doors hidden from one face only: %d by pair (%d without face states), %d laid face by face, %d held by another row, %d with no row"
              % (got["pair"], len(got["pair_without_faces"]), got["split"], got["other"], len(got["no_row"])))
        self.assertEqual(got["pair_without_faces"], [], "pair rows without secret_faces")
        self.assertEqual(got["no_row"], [], "doors hidden from one face only with no row at all")


if __name__ == "__main__":
    unittest.main()
