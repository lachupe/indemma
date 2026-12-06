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
    """The table over bake/piece_formats.py (its own tests: tests/test_piece_formats.py)."""

    def check(self, name, data):
        fmt, pieces = file_pieces.split(name, data)
        self.assertEqual(file_pieces.join(fmt, pieces), data, name)
        return fmt, pieces

    def test_json_gz_and_binary(self):
        raw = json.dumps(_doc(), indent=1).encode()
        self.check("x.json", raw)
        self.check("x.json.gz", gzip.compress(raw, 9, mtime=0))
        self.check("x.bin", os.urandom(300 * 1024))
        self.check("odd.txt", b"anything")

    def test_one_member_changed_is_one_piece_changed(self):
        doc = _doc()
        a = file_pieces.split("x.json", json.dumps(doc, indent=1).encode())[1]
        doc["rooms"]["mume:5"]["x"] = 9
        b = file_pieces.split("x.json", json.dumps(doc, indent=1).encode())[1]
        changed = [k for k in set(a) | set(b) if a.get(k) != b.get(k)]
        self.assertEqual(len(changed), 1, changed)
        self.assertIn("mume:5", changed[0])


if __name__ == "__main__":
    unittest.main()
