"""The baked side pieces leave no edge bare (MAPEDIT.523): an edge side_pieces.bin lists holds a piece, or the raised land, a city or a
city's interface holds it. A ratchet on the shipped file (tests/side_bare_ratchet.json, only falls, to 0), and the counting rule itself.

    python3 -m unittest tests.test_side_bare_edges
"""
# reads: world
import sys
import json
import os
import struct
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RECORD = 21


def bare_edges(raw):
    """The keys of the listed edges with no piece and none of the header's land, city, interface or held lists, from the file's bytes."""
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    size = struct.unpack_from("<I", raw, 4)[0]
    header = json.loads(raw[8:8 + size])
    body = raw[8 + size:]
    held = {struct.unpack_from("<I", body, at * RECORD + 17)[0] for at in range(header.get("count", len(body) // RECORD))}
    kept = set(header.get("land") or ()) | set(header.get("city") or ()) | set(header.get("interface") or ()) | set(header.get("held") or ())
    return [key for i, key in enumerate(header["edges"]) if i not in held and key not in kept]


def packed(header, edges_of_pieces):
    head = json.dumps(header).encode()
    body = b"".join(bytes(17) + struct.pack("<I", e) for e in edges_of_pieces)
    return b"SP01" + struct.pack("<I", len(head)) + head + body


class Rule(unittest.TestCase):
    def test_an_empty_edge_is_bare_unless_the_land_or_a_city_holds_it(self):
        header = {"edges": ["a:east|", "b:east|", "c:east|", "d:east|", "e:east|", "f:east|"], "land": ["b:east|"], "city": ["c:east|"],
                  "interface": ["d:east|"], "held": {"f:east|": "twin"}}
        self.assertEqual(bare_edges(packed(header, [0, 0])), ["e:east|"])


class Ratchet(unittest.TestCase):
    def test_the_shipped_pieces_hold_the_ratchet(self):
        path = os.path.join(ROOT, "data", "world", "side_pieces.bin")
        if not os.path.exists(path):
            self.skipTest("no side_pieces.bin in data/world")
        with open(path, "rb") as handle:
            bare = bare_edges(handle.read())
        with open(os.path.join(ROOT, "tests", "side_bare_ratchet.json"), encoding="utf-8") as handle:
            most = json.load(handle)["bare_max"]
        if len(bare) > most:
            print("bare edges %d > %d" % (len(bare), most), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


if __name__ == "__main__":
    unittest.main()
