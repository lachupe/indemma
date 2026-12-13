"""bake/shared/glb.py refuses a malformed GLB container (synthetic bytes only)."""
# reads: none
import json
import os
import struct
import tempfile
import unittest

from bake.shared import glb


def with_tail(data, tail):
    return struct.pack("<4sII", b"glTF", 2, len(data) + len(tail)) + data[12:] + tail


def with_bin(data, declared, present):
    return with_tail(data, struct.pack("<II", declared, 0x004E4942) + b"\0" * present)


def build(doc=None, version=2, total=None, length=None, kind=glb.JSON_CHUNK, magic=b"glTF", cut=0):
    body = json.dumps(doc if doc is not None else {"a": 1}).encode()
    body += b" " * (-len(body) % 4)
    whole = len(body) + 20
    data = struct.pack("<4sII", magic, version, whole if total is None else total)
    data += struct.pack("<II", len(body) if length is None else length, kind) + body
    return data[: len(data) - cut] if cut else data


class GlbContainerTest(unittest.TestCase):
    def measure(self, data):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "m.glb")
            with open(path, "wb") as handle:
                handle.write(data)
            return glb.measure(path, "k", {}, lambda doc: doc["a"])

    def test_valid_container_is_measured(self):
        self.assertEqual(self.measure(build()), 1)

    def test_malformed_containers_raise(self):
        good = build()
        cases = {
            "version": build(version=1),
            "magic": build(magic=b"glTX"),
            "chunk type": build(kind=0x004E4942),
            "length past end": build(length=len(good)),
            "total mismatch": build(total=len(good) + 4),
            "truncated json": build(cut=3),
            "short file": good[:10],
            "short chunk header": good[:16],
            "empty": b"",
            "bin without payload": with_bin(good, 4, 0),
            "bin past end": with_bin(good, 8, 4),
            "bin header cut": with_tail(good, b"\0\0\0"),
        }
        for name, data in cases.items():
            with self.subTest(name), self.assertRaises(ValueError):
                self.measure(data)

    def test_short_read_never_yields_valid_json(self):
        body = b'{"a": 1}'
        data = struct.pack("<4sII", b"glTF", 2, 20 + len(body) + 5) + struct.pack("<II", len(body) + 5, glb.JSON_CHUNK) + body
        with self.assertRaises(ValueError):
            self.measure(data)

    def test_valid_bin_chunk_passes(self):
        self.assertEqual(self.measure(with_bin(build(), 4, 4)), 1)

    def test_missing_file_is_not_hidden_by_the_cache(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "m.glb")
            with open(path, "wb") as handle:
                handle.write(build())
            cache = {}
            glb.measure(path, "k", cache, lambda doc: doc["a"])
            os.remove(path)
            with self.assertRaises(FileNotFoundError):
                glb.measure(path, "k", cache, lambda doc: doc["a"])

    def test_missing_key_raises_value_error(self):
        with self.assertRaises(ValueError):
            self.measure(build({"b": 2}))


if __name__ == "__main__":
    unittest.main()
