#!/usr/bin/env python3
"""A pack's unpacking instructions: what rebuilds a new pack from an installed older one (ADR 0221, FEAT.950).

    python3 tools/release/patch.py make BASE.pck NEW.pck OUT.patch
    python3 tools/release/patch.py apply INSTALLED.pck IN.patch OUT.pck [--sha256 SUM]

The instructions hold the new pack's header and directory and the bytes of the entries BASE lacks; entries are matched
by path, size and md5. The format is written down in docs/manual/releasing.md ("A pack's unpacking instructions").
"""
import argparse
import hashlib
import mmap
import os
import struct
import sys
from typing import NamedTuple

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packer  # noqa: E402

MAGIC = b"IPAT"
VERSION = 1
FIELDS = "<4sI3Q"
SUFFIX = ".patch"
BLOCK = 4 << 20


class Unfit(SystemExit):
    """The instructions, or the two packs, do not rebuild the new pack."""


class Missing(Unfit):
    """Entries neither the installed pack nor the instructions hold."""


class Made(NamedTuple):
    entries: int
    carried: int


class Instructions:
    """A mapped instructions file: the new pack's `head` and `directory` bytes, its `files` (Entry, offsets in the new
    pack) and `at`, each file's offset in the instructions, 0 when its bytes come from the installed pack."""

    def __init__(self, path):
        try:
            with open(path, "rb") as handle:
                self.blob = mmap.mmap(handle.fileno(), 0, access=mmap.ACCESS_READ)
            magic, version, self.pack_bytes, head_bytes, directory_bytes = struct.unpack_from(FIELDS, self.blob)
            if magic != MAGIC or version != VERSION:
                raise Unfit(f"{path}: not unpacking instructions of version {VERSION}")
            start = struct.calcsize(FIELDS)
            self.head = self.blob[start:start + head_bytes]
            start += head_bytes
            self.directory = self.blob[start:start + directory_bytes]
            _, base, self.dir_offset = packer.read_header(self.head, path)
            self.files, end = packer.read_directory(self.directory, 0, base, path)
            self.at = struct.unpack_from(f"<{len(self.files)}Q", self.blob, start + directory_bytes)
        except (struct.error, ValueError) as error:
            raise Unfit(f"{path}: not whole unpacking instructions ({error})") from None
        if end != directory_bytes or self.dir_offset + directory_bytes != self.pack_bytes:
            raise Unfit(f"{path}: the directory is not the end of the pack it describes")
        if any(at and at + entry.size > len(self.blob) for entry, at in zip(self.files, self.at, strict=True)):
            raise Unfit(f"{path}: cut short")


def key(entry):
    return entry.path, entry.size, entry.md5


def blocks(blob, at, size):
    for start in range(at, at + size, BLOCK):
        yield blob[start:min(start + BLOCK, at + size)]


def rebuilt(installed, instructions):
    """The new pack's bytes, block by block, from its first to its last."""
    held = {key(entry): entry for entry in installed.files}
    missing = [entry.path for entry, at in zip(instructions.files, instructions.at, strict=True)
               if entry.size and not at and key(entry) not in held]
    if missing:
        raise Missing(f"{len(missing)} entries are neither in the installed pack nor in the instructions: "
                      f"{', '.join(missing[:5])}")
    written = len(instructions.head)
    yield instructions.head
    for entry, at in sorted(zip(instructions.files, instructions.at, strict=True), key=lambda pair: pair[0].offset):
        if not entry.size:
            continue
        if entry.offset < written:
            raise Unfit(f"{entry.path} overlaps the entry before it")
        yield from blocks_of_zeros(entry.offset - written)
        if at:
            yield from blocks(instructions.blob, at, entry.size)
        else:
            yield from blocks(installed.blob, held[key(entry)].offset, entry.size)
        written = entry.offset + entry.size
    if instructions.dir_offset < written:
        raise Unfit("the directory lies before the end of the last entry")
    yield from blocks_of_zeros(instructions.dir_offset - written)
    yield instructions.directory


def blocks_of_zeros(size):
    while size > 0:
        yield b"\0" * min(size, BLOCK)
        size -= BLOCK


def make(base_path, new_path, out_path, sha256=None):
    """Writes the instructions that rebuild the pack at `new_path` (of `sha256`) from the one at `base_path`, proved by
    rebuilding it; Unfit, and no file, when they would not give the same bytes."""
    base, new = packer.open_pck(base_path), packer.open_pck(new_path)
    held = {key(entry) for entry in base.files}
    filled = sorted((entry for entry in new.files if entry.size), key=lambda entry: entry.offset)
    head = new.blob[:filled[0].offset if filled else new.dir_offset]
    directory = new.blob[new.dir_offset:new.dir_end]
    carried = [entry for entry in filled if key(entry) not in held]
    at = struct.calcsize(FIELDS) + len(head) + len(directory) + 8 * len(new.files)
    places = {}
    for entry in carried:
        places[entry.path] = at
        at += entry.size
    table = [places.get(entry.path, 0) for entry in new.files]
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "wb") as handle:
        handle.write(struct.pack(FIELDS, MAGIC, VERSION, len(new.blob), len(head), len(directory)))
        handle.write(head + directory + struct.pack(f"<{len(table)}Q", *table))
        for entry in carried:
            for block in blocks(new.blob, entry.offset, entry.size):
                handle.write(block)
    try:
        digest = hashlib.sha256()
        for block in rebuilt(base, Instructions(out_path)):
            digest.update(block)
        if digest.hexdigest() != (sha256 or packer.sha256_of(new_path)):
            raise Unfit(f"{new_path}: its layout does not come back from its header, directory and entries")
    except Unfit:
        os.unlink(out_path)
        raise
    return Made(len(new.files), len(carried))


def apply(installed_path, instructions_path, out_path, sha256=None):
    """Writes the new pack to `out_path` from any installed older one; returns its sha256. Nothing stands at `out_path`
    when an entry is missing or the sum is not `sha256`."""
    installed, instructions = packer.open_pck(installed_path), Instructions(instructions_path)
    part = out_path + ".part"
    digest = hashlib.sha256()
    try:
        with open(part, "wb") as handle:
            for block in rebuilt(installed, instructions):
                handle.write(block)
                digest.update(block)
        if sha256 and digest.hexdigest() != sha256:
            raise Unfit(f"{installed_path}: the rebuilt pack's sha256 is {digest.hexdigest()}, not {sha256}")
        os.replace(part, out_path)
    finally:
        if os.path.exists(part):
            os.unlink(part)
    return digest.hexdigest()


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    making = commands.add_parser("make")
    making.add_argument("base")
    making.add_argument("new")
    making.add_argument("out")
    applying = commands.add_parser("apply")
    applying.add_argument("installed")
    applying.add_argument("instructions")
    applying.add_argument("out")
    applying.add_argument("--sha256")
    args = parser.parse_args(argv)
    if args.command == "make":
        made = make(args.base, args.new, args.out)
        print(f"patch.py: {made.carried} of {made.entries} entries travel, {os.path.getsize(args.out)} bytes")
    else:
        print(apply(args.installed, args.instructions, args.out, args.sha256))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
