"""Every bake output format as pieces (bake/piece_formats.py, FEAT.516 Wave 0): join(split(f)) == f byte for byte on made-up files of each
layout (JSON in the writers' styles, json.gz from one compress() and from gzip.open + json.dump, deflated rasters, water runs and sheet,
the three containers with a JSON header and offsets), and a small edit changes few pieces. Proof 0 on a real release folder is
tools/piece_formats_proof.py.

    python3 -m unittest tests.test_piece_formats
"""
import gzip
import io
import json
import os
import struct
import sys
import unittest
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import piece_formats as pf  # noqa: E402


def rooms_doc(n=400, edit=None):
    rooms = {str(i): {"cell": [i % 50, i // 50], "floor": i * 0.5, "words": ["grass", "x" * (i % 7)]} for i in range(n)}
    if edit:
        edit(rooms)
    return {"schema": 1, "rooms": rooms, "edges": [{"key": "%d:east|%d:west" % (i, i + 1), "drop": i % 3} for i in range(n)],
            "plain": list(range(50)), "anon": [[i, i * 2, "a"] for i in range(n)]}


def changed(a, b):
    return {k for k in set(a) | set(b) if a.get(k) != b.get(k)}


class Small(unittest.TestCase):
    def setUp(self):
        self.limit = pf.LIMIT
        pf.LIMIT = 512          # made-up files are small: split them as a release's are

    def tearDown(self):
        pf.LIMIT = self.limit

    def round(self, data, name):
        pieces = pf.split(data, name)
        self.assertEqual(pf.join(pieces), data, name)
        self.assertTrue(all(isinstance(v, bytes) for v in pieces.values()))
        return pieces

    def test_json_styles(self):
        doc = rooms_doc()
        for options, end in (({"separators": (",", ":")}, "\n"), ({"indent": 1}, "\n"), ({"indent": "\t"}, ""), ({}, ""),
                             ({"separators": (",", ":"), "sort_keys": True}, "\n"), ({"ensure_ascii": False}, "")):
            data = (json.dumps(doc, **options) + end).encode()
            pieces = self.round(data, "x.json")
            self.assertIn("$/rooms/7", pieces)
            self.assertIn("$/edges/7:east|8:west", pieces)

    def test_unicode_nan_and_odd_keys(self):
        doc = {"rooms": {"a/b": {"t": "é" * 300}, "#x": {"v": float("nan")}, "%2F": [1] * 200, "": {"k": "z" * 600}}}
        self.round(json.dumps(doc, ensure_ascii=False).encode(), "x.json")
        self.round(json.dumps(doc).encode(), "x.json")

    def test_small_file_one_piece(self):
        pieces = self.round(b'{"a": 1}\n', "sea_mask.json")
        self.assertEqual(set(pieces), {pf.FORMAT, "$"})

    def test_edit_one_room_changes_one_piece(self):
        data = json.dumps(rooms_doc(), sort_keys=True).encode()
        edited = json.dumps(rooms_doc(edit=lambda r: r["17"].update(floor=99.0)), sort_keys=True).encode()
        self.assertEqual(changed(pf.split(data, "x.json"), pf.split(edited, "x.json")), {"$/rooms/17"})
        added = json.dumps(rooms_doc(edit=lambda r: r.update({"9999": {"cell": [1, 1]}})), sort_keys=True).encode()
        self.assertEqual(changed(pf.split(data, "x.json"), pf.split(added, "x.json")), {"$/rooms/9999"})
        self.round(added, "x.json")

    def test_gzip_one_compress_and_writer_chunks(self):
        doc = rooms_doc(2000)
        text = json.dumps(doc, separators=(",", ":"), sort_keys=True).encode()
        for data in (gzip.compress(text, 9, mtime=0), zlib.compressobj(9, zlib.DEFLATED, 31).compress(text)):
            if data[:2] != b"\x1f\x8b" or len(data) < 20:
                c = zlib.compressobj(9, zlib.DEFLATED, 31)
                data = c.compress(text) + c.flush()
            self.round(data, "edges.json.gz")
        out = io.BytesIO()
        with gzip.GzipFile(filename="ways.json", mode="wb", fileobj=out, mtime=12345) as raw:
            with io.TextIOWrapper(raw, encoding="utf-8") as handle:
                json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
        pieces = self.round(out.getvalue(), "ways.json.gz")
        self.assertNotEqual(json.loads(pieces[pf.FORMAT])["format"], "whole")

    def test_rasters(self):
        raw = bytes(range(256)) * 1000
        for level in (9, 6):
            pieces = self.round(zlib.compress(raw, level), "height.bin")
            self.assertEqual(len([k for k in pieces if k.startswith("blk/")]), -(-len(raw) // pf.BLOCK))
        edited = bytearray(raw)
        edited[100000] ^= 1
        self.assertEqual(changed(pf.split(zlib.compress(raw, 9), "paint.bin"), pf.split(zlib.compress(bytes(edited), 9), "paint.bin")),
                         {"blk/%d" % (100000 // pf.BLOCK)})

    def test_zstd_raster(self):
        try:
            from compression import zstd
        except ImportError:
            self.skipTest("no compression.zstd")
        raw = bytes(range(256)) * 600
        self.round(zstd.compress(raw), "height_fine.bin")

    def test_water_runs_and_sheet(self):
        runs = [(row, 10, 1 + row % 4, 7) for row in range(100, 300) for _ in range(2)]
        data = b"".join(struct.pack("<4i", *r) for r in runs)
        pieces = self.round(zlib.compress(data, 6), "water.bin")
        self.assertIn("rows/%d" % (100 // pf.ROW_BAND), pieces)
        points = b"".join(struct.pack("<e", r[0] * 0.25) * r[2] for r in runs)
        self.round(zlib.compress(data + points, 9), "water_sheet.bin")

    def header_file(self, magic, header, body):
        head = json.dumps(header, separators=(",", ":")).encode()
        return magic + struct.pack("<I", len(head)) + head + body

    def test_containers(self):
        blobs = [bytes([k]) * (100 + k) for k in range(20)]
        at, frames = 0, {}
        for k, b in enumerate(blobs):
            frames["f%02d" % k] = {"storeys": {"0": {"3,4": [at, len(b), 999]}}}
            at += len(b)
        csh = self.header_file(b"CSH7", {"frames": frames, "pad": "x" * 600}, b"".join(blobs))
        pieces = self.round(csh, "cave_shell.bin")
        self.assertEqual(pieces["blob/frames/f03/storeys/0/3,4"], blobs[3])
        lands = {"f%02d" % k: {"offset": sum(map(len, blobs[:k])), "count": len(blobs[k])} for k in range(20)}
        raw = self.header_file(b"FLND", {"frames": lands}, b"".join(blobs))
        try:
            from compression import zstd
            self.round(b"Z" + zstd.compress(raw, 12), "frame_land.bin")
        except ImportError:
            pass
        self.round(b"D" + zlib.compress(raw, 9), "frame_land.bin")
        tiles, first = [], 0
        for k in range(10):
            tiles.append([k, -k, first, k + 1, 0, 0])
            first += k + 1
        sidp = self.header_file(b"SIDP", {"tile": 8, "tiles": tiles, "count": first}, bytes(range(21)) * first)
        pieces = self.round(b"D" + zlib.compress(sidp, 9), "side_pieces.bin")
        self.assertEqual(len(pieces["tile/0/0/3/-3"]), 21 * 4)

    def test_whole_fallbacks(self):
        self.round(zlib.compress(b"x" * 5000, 9)[:-1] + b"\0", "height.bin")     # a broken stream: its own bytes, uncompressed
        for data, name in ((b"anything", "readme.txt"), (b"{ not json" + b" " * 600, "x.json")):
            pieces = self.round(data, name)
            self.assertEqual(json.loads(pieces[pf.FORMAT])["format"], "whole", name)


if __name__ == "__main__":
    unittest.main()
