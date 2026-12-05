"""A bake step's files as pieces (bake/file_pieces.py, FEAT.517): join(split(f)) == f byte for byte, whatever the file's spacing.

    python3 -m unittest tests.test_file_pieces
"""
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import file_pieces  # noqa: E402


def _doc():
    return {"rooms": {"mume:%d" % i: {"x": i * 0.1, "name": "Röom %d" % i, "list": [1, 2.50, {"a": None}]} for i in range(3000)},
            "edges": [{"a": i, "b": [i, i + 1]} for i in range(2000)], "scalars": list(range(5000)), "n": 1}


class RoundTrip(unittest.TestCase):
    def check(self, name, data):
        fmt, pieces = file_pieces.split(name, data)
        self.assertEqual(file_pieces.join(fmt, pieces), data, name)
        return fmt, pieces

    def test_json_in_any_spacing(self):
        for dump in (dict(indent=1, sort_keys=True), dict(separators=(",", ":")), dict(indent="\t", ensure_ascii=False)):
            data = (json.dumps(_doc(), **dump) + "\n").encode("utf-8")
            fmt, pieces = self.check("x.json", data)
            self.assertEqual(fmt["splitter"], "json")
            self.assertIn("/rooms/mume:7", pieces, "a room is a piece")
            self.assertIn("/edges/#3", pieces, "a list of records: a piece a member")
            self.assertIn("/scalars", pieces, "a list of numbers stays one piece")

    def test_one_member_changed_is_one_piece_changed(self):
        doc = _doc()
        a = file_pieces.split("x.json", json.dumps(doc, indent=1).encode())[1]
        doc["rooms"]["mume:5"]["x"] = 9
        b = file_pieces.split("x.json", json.dumps(doc, indent=1).encode())[1]
        self.assertEqual([k for k in a if a[k] != b.get(k)], ["/rooms/mume:5"])

    def test_gz_and_binary_and_broken_json(self):
        raw = json.dumps(_doc(), separators=(",", ":")).encode()
        for level in (9, 6, 1):
            fmt, _ = self.check("x.json.gz", gzip.compress(raw, level, mtime=0))
            self.assertIsNotNone(fmt["level"])
        self.check("x.bin", os.urandom(file_pieces.CHUNK * 2 + 17))
        self.check("x.bin", b"")
        fmt, _ = self.check("x.json", b'{"a": [1, 2,')
        self.assertEqual(fmt["splitter"], "chunks")


if __name__ == "__main__":
    unittest.main()
