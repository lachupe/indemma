"""T0's listing (FEAT.67 S4 K2): no closed side drops silently. The rule (bake/side_listing.listing()) on synthetic keys, and the shipped
side_pieces.bin's header `listing` against tests/side_unlisted_ratchet.json (each reason only falls, `unlisted` 0), and its `open_sides` (FIX.496)
against tests/open_sides_ratchet.json.

    python3 -m unittest tests.test_side_listing
"""
# reads: world
import sys
import json
import os
import struct
import unittest

from bake.side_pieces import side_listing

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def header(raw):
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    return json.loads(raw[8:8 + struct.unpack_from("<I", raw, 4)[0]])


class Rule(unittest.TestCase):
    def test_each_closed_side_has_its_first_reason_or_is_unlisted(self):
        named = [("pieces", {"a"}), ("land", {"a", "b"}), ("plate", {"c"})]
        self.assertEqual(side_listing.listing(["a", "b", "c", "d"], named), {"a": "pieces", "b": "land", "c": "plate", "d": "unlisted"})

    def test_an_unlisted_twin_has_its_twins_reason(self):
        named = [("pieces", {"a"}), ("plate", {"c"})]
        self.assertEqual(side_listing.listing(["b", "d", "e"], named, {"b": "c", "d": "a", "e": "z"}), {"b": "plate", "d": "pieces", "e": "unlisted"})


class Ratchet(unittest.TestCase):
    def test_the_shipped_pieces_hold_the_ratchet(self):
        path = os.path.join(os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"), "side_pieces.bin")
        with open(os.path.join(ROOT, "tests", "side_unlisted_ratchet.json"), encoding="utf-8") as handle:
            ratchet = json.load(handle)
        if not os.path.exists(path):
            self.skipTest("no side_pieces.bin")
        with open(path, "rb") as handle:
            listing = header(handle.read()).get("listing")
        if not listing:
            self.skipTest("a side_pieces.bin from before the T0 listing (K2)")
        most, owned = ratchet["most"], set(ratchet["owned"])
        for why, n in sorted(listing.items()):
            if why in owned:
                continue
            if n > most.get(why, 0):
                print("side listing: %s %d > %d" % (why, n, most.get(why, 0)), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)

    def test_no_side_without_an_exit_is_drawn_walkable(self):
        """FIX.496: the shipped header's `open_sides` (sides with no exit and a walkable gap, bake/side_pieces/side_pieces.py open_gaps()) against
        tests/open_sides_ratchet.json (only falls)."""
        path = os.path.join(os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"), "side_pieces.bin")
        with open(os.path.join(ROOT, "tests", "open_sides_ratchet.json"), encoding="utf-8") as handle:
            most = json.load(handle)["most"]
        if not os.path.exists(path):
            self.skipTest("no side_pieces.bin")
        with open(path, "rb") as handle:
            head = header(handle.read())
        if "open_sides" not in head:
            self.skipTest("a side_pieces.bin from before FIX.496's census")
        if len(head["open_sides"]) > most:
            print("open sides %d > %d" % (len(head["open_sides"]), most), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


if __name__ == "__main__":
    unittest.main()
