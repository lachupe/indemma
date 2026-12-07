"""bake/tools/verify.py wayin_unrecorded(): every two-way DRAWN edge has a way-in row in mouth_seats.json `drawn` (fact wayin.drawn).

    python3 -m unittest tests.test_wayin_recorded
"""
import gzip
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from bake.tools import verify  # noqa: E402


def world(folder, rows, drawn):
    with gzip.open(os.path.join(folder, "edges.json.gz"), "wt", encoding="utf-8") as handle:
        json.dump({"edges": rows}, handle)
    with open(os.path.join(folder, "mouth_seats.json"), "w", encoding="utf-8") as handle:
        json.dump({"drawn": drawn}, handle)
    return folder


def edge(key, a, dir_a, b, dir_b, exit_b=True, kind="drawn"):
    return {"key": key, "kind": kind, "a": a, "dir_a": dir_a, "b": b, "dir_b": dir_b, "exit_a": True, "exit_b": exit_b}


class WayInRecorded(unittest.TestCase):
    def test_a_two_way_drawn_edge_with_a_row_on_either_face_is_recorded(self):
        with tempfile.TemporaryDirectory() as folder:
            rows = [edge("1:east|2:west", "1", "east", "2", "west"), edge("3:north|4:south", "3", "north", "4", "south")]
            world(folder, rows, {"1:east": {"drawn": "front"}, "4:south": {"drawn": "none", "why": "a gem is its front"}})
            self.assertEqual(verify.wayin_unrecorded(folder), [])

    def test_a_two_way_drawn_edge_with_no_row_is_named(self):
        with tempfile.TemporaryDirectory() as folder:
            world(folder, [edge("1:east|2:west", "1", "east", "2", "west")], {})
            self.assertEqual(verify.wayin_unrecorded(folder), ["1:east|2:west"])

    def test_a_one_way_drawn_edge_and_other_kinds_have_no_way_in_face(self):
        with tempfile.TemporaryDirectory() as folder:
            rows = [edge("5:south|", "5", "south", None, None, exit_b=None), edge("6:east|7:west", "6", "east", "7", "west", kind="open")]
            world(folder, rows, {})
            self.assertEqual(verify.wayin_unrecorded(folder), [])


if __name__ == "__main__":
    unittest.main()
