"""Every closed side and every way the bake decides has a header row in side_pieces.bin (the sides block, 2026-11-11): its pieces, or one of
the header's lists (land, city, interface) or a named `held` reason. A face is decided where the edge table gives its edge a side to decide
(kind closed, void, opening or drawn); an open floor (kind open) is the table's own row. The client looks a face up by its own key
("room:dir|", a face the bake laid alone) and else by its edge's key (SidePieces.key_of()), so either may hold the row. A face with neither is
one nothing draws and nothing says why. The same rows say which listed edge is bare (MAPEDIT.523). The rules are bake/verification/world_rules.py's; the
check `side_rows` of release step 7sy counts them on every bake.

    python3 -m unittest tests.test_side_rows
"""
import contextlib
import io
import json
import os
import struct
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_pieces import side_frames, side_pieces_file  # noqa: E402
from bake.verification import checks, world_rules  # noqa: E402

HEADER = {"edges": ["a:east|", "b:east|", "c:east|", "d:east|", "e:east|", "f:east|"], "land": ["b:east|"], "city": ["c:east|"],
          "interface": ["d:east|"], "held": {"f:east|": "twin"}}


def packed(header, edges_of_pieces):
    head = json.dumps(dict(header, schema=side_pieces_file.SCHEMA, count=len(edges_of_pieces))).encode()
    rec = np.zeros(len(edges_of_pieces), side_pieces_file.RECORD)
    rec["edge"] = edges_of_pieces
    return b"SIDP" + struct.pack("<I", len(head)) + head + rec.tobytes()


class Rule(unittest.TestCase):
    def test_a_decided_face_needs_its_own_or_its_edges_row(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "kind": "drawn"},
                 {"key": "3:north|", "a": "3", "dir_a": "north", "kind": "closed"},
                 {"key": "4:south|5:north", "a": "4", "b": "5", "dir_a": "south", "kind": "open"},
                 {"key": "6:west|7:east", "a": "6", "b": "7", "dir_a": "west", "kind": "opening"}]
        rows = {"1:east|", "6:west|7:east"}
        self.assertEqual(world_rules.unrecorded_faces(edges, rows), ["2:west", "3:north"])

    def test_every_list_of_the_header_is_a_row_and_an_edge_with_none_is_bare(self):
        header, pieces = side_pieces_file.of_bytes(packed(HEADER, [0, 0]))
        drawn = set(pieces["edge"].tolist())
        self.assertEqual(world_rules.header_rows(header, drawn), {"a:east|", "b:east|", "c:east|", "d:east|", "f:east|"})
        self.assertEqual(world_rules.bare_edges(header, drawn), ["e:east|"])


class Report(unittest.TestCase):
    def test_the_check_counts_each_fault_and_fails_none(self):
        faults = dict(HEADER, listing={"unlisted": 2, "land": 1, "drop": 70, "eased": 6}, open_sides=["9:north|"])
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            with open(os.path.join(folder, "side_pieces.bin"), "wb") as handle:
                handle.write(packed(faults, [0]))
            table = {"edges": [{"key": "3:north|", "a": "3", "dir_a": "north", "kind": "closed"}], "doors": {}}
            with mock.patch.object(checks._World, "edges", return_value=table):
                records, expect = [], mock.Mock()
                expect.count = lambda name, value, line: records.append((name, value, checks.count_bands.check(name, value, line, checks.verify_bands())[0]))
                checks.verify_side_rows(checks._World(folder), expect)
        self.assertEqual({name: value for name, value, _ in records}, {"side_no_row": 1, "side_bare": 1, "side_unlisted": 2, "side_left": 76, "side_open": 1})
        self.assertEqual({verdict for _, _, verdict in records}, {"warn"})


class BakeRules(unittest.TestCase):
    """The bake's rules behind the rows (bake/side_pieces/side_frames.py held_rows())."""

    def test_a_decision_with_nothing_laid_is_a_named_held_reason(self):
        edges = [{"key": "y:south|", "a": "y", "dir_a": "south", "kind": "drawn", "exit_a": True},          # a yard's face, dropped by split()
                 {"key": "s:north|t:south", "a": "s", "b": "t", "dir_a": "north", "kind": "opening", "eased": True},
                 {"key": "w:east|v:west", "a": "w", "b": "v", "dir_a": "east", "kind": "opening", "exit_a": True},   # nothing composed
                 {"key": "x:west|", "a": "x", "dir_a": "west", "kind": "void", "kind_by": "no destination", "exit_a": True},
                 {"key": "k:east|", "a": "k", "dir_a": "east", "kind": "closed"},                                  # composed, nothing laid
                 {"key": "p:north|", "a": "p", "dir_a": "north", "kind": "closed"}]
        result = {"pieces": {"p:north|": [object()]}, "sides": {"k:east|": {"blocker": "hedgerow"}}, "land": [], "held": {}}
        rows = side_frames.held_rows(result, [], edges, {"y:south|": "open"})
        self.assertEqual(rows, {"y:south|": "open", "s:north|t:south": "eased", "w:east|v:west": "open", "x:west|": "no_destination"})


if __name__ == "__main__":
    unittest.main()
