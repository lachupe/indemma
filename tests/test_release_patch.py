"""A pack's unpacking instructions rebuild the new pack byte for byte from any older one that holds the other entries."""
# guards: tools/release/patch.py, tools/release/packer.py
import hashlib
import os
import shutil
import struct
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import packer  # noqa: E402
import patch  # noqa: E402

GODOT = (4, 7, 2)
BASE = {"a/kept.scn": b"kept" * 50, "a/changed.scn": b"old" * 30, "a/moved.ctex": b"same size 1",
        "b/removed.res": b"gone" * 9, "b/empty.txt": b"", "z/last.bin": b"z" * 33}
NEW = {"a/added.scn": b"added" * 21, "a/changed.scn": b"new bytes" * 40, "a/kept.scn": b"kept" * 50,
       "a/moved.ctex": b"same size 2", "b/empty.txt": b"", "b/new_empty.txt": b"", "z/last.bin": b"z" * 33}


class PatchTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="release-patch-")
        self.addCleanup(shutil.rmtree, self.tmp)
        self.base = self.pack("base", BASE)
        self.new = self.pack("new", NEW)
        self.instructions = self.path("new.patch")

    def path(self, name):
        return os.path.join(self.tmp, name)

    def pack(self, name, files):
        path = self.path(name + ".pck")
        packer.write_pck(path, GODOT, [packer.Entry(p, files[p]) for p in sorted(files)])
        return path

    def read(self, path):
        with open(path, "rb") as handle:
            return handle.read()

    def assert_rebuilds(self, installed):
        out = self.path("out.pck")
        made = patch.apply(installed, self.instructions, out, packer.sha256_of(self.new))
        self.assertEqual(self.read(out), self.read(self.new))
        self.assertEqual(made, packer.sha256_of(self.new))

    def test_added_changed_removed_and_empty_entries_rebuild_byte_for_byte(self):
        made = patch.make(self.base, self.new, self.instructions)
        self.assertEqual(made, (len(NEW), 3))
        self.assert_rebuilds(self.base)

    def test_only_what_the_base_lacks_travels_in_the_new_packs_order(self):
        patch.make(self.base, self.new, self.instructions)
        read = patch.Instructions(self.instructions)
        travels = [entry.path for entry, at in zip(read.files, read.at, strict=True) if at]
        self.assertEqual(travels, [p for p in sorted(NEW) if NEW[p] and NEW[p] != BASE.get(p)])
        places = [at for at in read.at if at]
        self.assertEqual(places, sorted(places))
        self.assertEqual(b"".join(NEW[p] for p in travels), self.read(self.instructions)[places[0]:])

    def test_the_format_reads_with_fixed_fields_alone(self):
        patch.make(self.base, self.new, self.instructions)
        blob, new = self.read(self.instructions), self.read(self.new)
        magic, version, pack_bytes, head_bytes, directory_bytes = struct.unpack_from("<4sI3Q", blob)
        self.assertEqual((magic, version, pack_bytes), (b"IPAT", 1, len(new)))
        self.assertEqual(blob[32:32 + head_bytes], new[:head_bytes])
        self.assertEqual(blob[32 + head_bytes:32 + head_bytes + directory_bytes], new[-directory_bytes:])

    def test_a_pack_of_an_earlier_delta_and_one_older_than_the_base_rebuild_when_they_hold_the_kept_entries(self):
        patch.make(self.base, self.new, self.instructions)
        between = dict(BASE, **{"a/changed.scn": b"between" * 7, "a/only_here.scn": b"x" * 100})
        older = {p: BASE[p] for p in ("a/kept.scn", "z/last.bin")}
        self.assert_rebuilds(self.pack("between", between))
        self.assert_rebuilds(self.pack("older", older))
        self.assert_rebuilds(self.new)

    def test_an_entry_found_nowhere_is_named_and_nothing_is_written(self):
        patch.make(self.base, self.new, self.instructions)
        foreign = self.pack("foreign", dict(BASE, **{"a/kept.scn": b"Kept" * 50}))
        with self.assertRaisesRegex(patch.Missing, "a/kept.scn"):
            patch.apply(foreign, self.instructions, self.path("out.pck"))
        self.assertFalse([n for n in os.listdir(self.tmp) if n.startswith("out.pck")])

    def test_damaged_bytes_under_a_whole_directory_fail_the_sum_and_leave_nothing(self):
        patch.make(self.base, self.new, self.instructions)
        kept = next(e for e in packer.read_pck(self.base)[1] if e.path == "a/kept.scn")
        with open(self.base, "r+b") as handle:
            handle.seek(kept.offset)
            handle.write(b"?")
        with self.assertRaisesRegex(patch.Unfit, "sha256"):
            patch.apply(self.base, self.instructions, self.path("out.pck"), packer.sha256_of(self.new))
        self.assertFalse([n for n in os.listdir(self.tmp) if n.startswith("out.pck")])

    def test_cut_short_packs_and_instructions_are_refused(self):
        patch.make(self.base, self.new, self.instructions)
        cases = ((self.base, packer.NotAPack), (self.instructions, patch.Unfit))
        for path, refusal in cases:
            whole = self.read(path)
            for size in (0, 10, 60, len(whole) - 1):
                with self.subTest(path=os.path.basename(path), size=size):
                    with open(path, "wb") as handle:
                        handle.write(whole[:size])
                    with self.assertRaises(refusal):
                        patch.apply(self.base, self.instructions, self.path("out.pck"))
            with open(path, "wb") as handle:
                handle.write(whole)

    def write_by_hand(self, name, files, gap):
        """A pack of another writer's layout: format 3, offsets from the file's start, its own gaps between entries, its
        directory in another order than the bytes."""
        head = 160
        body, rows = bytearray(), []
        for path, data in files.items():
            stored = b"res://" + path.encode() + b"\0" * 5
            rows.append(struct.pack("<I", len(stored)) + stored + struct.pack("<2Q", head + len(body), len(data))
                        + hashlib.md5(data).digest() + bytes(4))
            body += data + gap * 40
        directory = struct.pack("<I", len(rows)) + b"".join(reversed(rows))
        header = struct.pack("<6I2Q", packer.MAGIC, 3, *GODOT, 0, 0, head + len(body))
        with open(self.path(name), "wb") as handle:
            handle.write(header + bytes(head - len(header)) + body + directory)
        return self.path(name)

    def test_another_writers_layout_comes_back_too_and_bytes_outside_it_are_refused(self):
        self.new = self.write_by_hand("foreign.pck", NEW, b"\0")
        patch.make(self.base, self.new, self.instructions)
        self.assert_rebuilds(self.base)
        os.unlink(self.instructions)
        with self.assertRaises(patch.Unfit):
            patch.make(self.base, self.write_by_hand("dirty.pck", NEW, b"!"), self.instructions)
        self.assertFalse(os.path.exists(self.instructions))


if __name__ == "__main__":
    unittest.main()
