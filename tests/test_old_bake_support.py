"""tests/old_bake_support.py: needs_bake() skips only on an OldSidePieces of an older schema."""
import json
import os
import struct
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import side_pieces_file  # noqa: E402
from tests.old_bake_support import needs_bake  # noqa: E402


def packed(schema):
    head = json.dumps({"schema": schema, "count": 0}).encode()
    return b"SIDP" + struct.pack("<I", len(head)) + head


def reading(raw):
    @needs_bake
    def read():
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "side_pieces.bin")
            with open(path, "wb") as handle:
                handle.write(raw)
            return side_pieces_file.read(path)
    return read


class NeedsBake(unittest.TestCase):
    def test_an_older_schema_skips(self):
        with self.assertRaises(unittest.SkipTest) as caught:
            reading(packed(side_pieces_file.SCHEMA - 1))()
        self.assertIn("needs bake", str(caught.exception))

    def test_a_newer_schema_stays_red(self):
        with self.assertRaises(side_pieces_file.OldSidePieces):
            reading(packed(side_pieces_file.SCHEMA + 1))()

    def test_a_header_with_no_schema_stays_red(self):
        with self.assertRaises(side_pieces_file.OldSidePieces):
            reading(packed(None))()

    def test_a_damaged_file_stays_red(self):
        with self.assertRaises(Exception) as caught:
            reading(b"SIDP\x05\x00\x00\x00{no")()
        self.assertNotIsInstance(caught.exception, unittest.SkipTest)

    def test_a_missing_file_stays_red(self):
        @needs_bake
        def read():
            return side_pieces_file.read("/nonexistent/side_pieces.bin")
        with self.assertRaises(FileNotFoundError):
            read()

    def test_the_current_schema_runs(self):
        head, records = reading(packed(side_pieces_file.SCHEMA))()
        self.assertEqual(len(records), 0)

    def test_another_error_passes_through(self):
        @needs_bake
        def read():
            raise KeyError("x")
        with self.assertRaises(KeyError):
            read()


if __name__ == "__main__":
    unittest.main()
