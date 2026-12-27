"""tools/pipeline_cache_check.py: the verdicts on Godot's pipeline cache files, and --mend."""
import os
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import pipeline_cache_check as check  # noqa: E402


def cache(path: str, data: bytes, named: int | None = None, extra: bytes = b"") -> None:
    size = len(data) if named is None else named
    header = struct.pack("<IIQ", 869, size, check.murmur3(data[:size])) + bytes(check.HEADER - 16)
    with open(path, "wb") as file:
        file.write(header + data + extra)


class PipelineCacheCheckTest(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.vulkan = os.path.join(self.dir.name, "godot", "vulkan")
        os.makedirs(self.vulkan)

    def tearDown(self) -> None:
        self.dir.cleanup()

    def path(self, name: str) -> str:
        return os.path.join(self.vulkan, name)

    def test_murmur3_known_values(self) -> None:
        # Godot's hash_murmur3_buffer is MurmurHash3 x86_32: the reference values with seed 0.
        self.assertEqual(check.murmur3(b"", 0), 0)
        self.assertEqual(check.murmur3(b"hello", 0), 0x248BFA47)
        self.assertEqual(check.murmur3(b"The quick brown fox jumps over the lazy dog", 0), 0x2E4FF723)

    def test_verdicts(self) -> None:
        data = bytes(range(256)) * 4
        cache(self.path("whole.cache"), data)
        cache(self.path("long.cache"), data, named=700)
        cache(self.path("short.cache"), data[:500], named=1024)
        cache(self.path("hash.cache"), data)
        with open(self.path("hash.cache"), "r+b") as file:
            file.seek(check.HEADER + 3)
            file.write(b"\xff")
        verdicts = {os.path.basename(p): check.state(p)[0] for p in check.cache_files([self.dir.name])}
        self.assertEqual(verdicts, {"whole.cache": "whole", "long.cache": "LONG", "short.cache": "SHORT",
                                    "hash.cache": "BAD HASH"})

    def test_mend_cuts_a_long_file_to_a_whole_one(self) -> None:
        data = bytes(range(256)) * 4
        cache(self.path("long.cache"), data, named=700)
        self.assertEqual(check.main([self.path("long.cache"), "--mend"]), 0)
        self.assertEqual(check.state(self.path("long.cache")), ("whole", check.HEADER + 700, 700))

    def test_mend_leaves_bad_headers_and_links_untouched(self) -> None:
        path = self.path("pipelines.invalid.cache")
        for magic, size in [(0, 64), (869, 0)]:
            data = bytes(range(128))
            header = struct.pack("<IIQ", magic, size, check.murmur3(data[:size])) + bytes(check.HEADER - 16)
            with open(path, "wb") as file:
                file.write(header + data)
            self.assertEqual(check.main([path, "--mend"]), 1)
            with open(path, "rb") as file:
                self.assertEqual(file.read(), header + data)
        cache(path, data, named=64)
        link = self.path("pipelines.link.cache")
        os.symlink(path, link)
        self.assertEqual(check.main([link, "--mend"]), 1)
        self.assertEqual(check.state(path)[0], "LONG")

    def test_nothing_found(self) -> None:
        self.assertEqual(check.main([os.path.join(self.dir.name, "nowhere")]), 2)


if __name__ == "__main__":
    unittest.main()
