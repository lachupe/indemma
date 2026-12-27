#!/usr/bin/env python3
"""Checks Godot's Vulkan pipeline cache files: will the next start take them? (FEAT.154, 2026-10-29)

    tools/pipeline_cache_check.py PATH [PATH ...]

PATH is a cache file (pipelines.<method>.<adapter>.cache), a user://vulkan folder, or any folder above one (an
XDG_DATA_HOME of a run: every */vulkan/*.cache below it). One line a file:

    whole      the header's data size is the file's, and its hash matches: the engine takes it
    LONG       the file holds more than the header names (Godot 4.7.2's save that copied the cache while it grew,
               src/runtime/core/quit_exit.gd's header): the engine throws the whole cache away; `--mend` cuts it to the
               header's size (what the game's quit does), which the engine then takes if the hash matches
    SHORT      less than the header names: a save cut off (killed while writing); thrown away
    BAD HASH   the size agrees but the hash does not; thrown away

The header (RenderingDeviceDriverVulkan::PipelineCacheHeader, 48 bytes): magic u32, data size u32, data hash u64
(Godot's hash_murmur3_buffer of the data, seed 0x7F07C65), vendor, device, driver version u32, UUID 16 bytes, ABI.
Exit 0 when every file is whole (after --mend, when every long one was mended), 1 otherwise, 2 when none is found.
"""
from __future__ import annotations

import argparse
import array
import os
import struct
import sys

MAGIC = 869
HEADER = 48
SEED = 0x7F07C65


def _rotl(x: int, r: int) -> int:
    return ((x << r) | (x >> (32 - r))) & 0xFFFFFFFF


def murmur3(data: bytes, seed: int = SEED) -> int:
    """Godot's hash_murmur3_buffer (core/templates/hashfuncs.cpp)."""
    c1, c2 = 0xCC9E2D51, 0x1B873593
    blocks = len(data) // 4
    words = array.array("I")
    words.frombytes(data[: blocks * 4])
    if sys.byteorder != "little":
        words.byteswap()
    h = seed
    for k in words:
        k = _rotl((k * c1) & 0xFFFFFFFF, 15)
        h ^= (k * c2) & 0xFFFFFFFF
        h = (_rotl(h, 13) * 5 + 0xE6546B64) & 0xFFFFFFFF
    tail = data[blocks * 4:]
    k = 0
    if len(tail) >= 3:
        k ^= tail[2] << 16
    if len(tail) >= 2:
        k ^= tail[1] << 8
    if tail:
        k ^= tail[0]
        k = _rotl((k * c1) & 0xFFFFFFFF, 15)
        h ^= (k * c2) & 0xFFFFFFFF
    h ^= len(data) & 0xFFFFFFFF
    h ^= h >> 16
    h = (h * 0x85EBCA6B) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 0xC2B2AE35) & 0xFFFFFFFF
    return h ^ (h >> 16)


def state(path: str, mend: bool = False) -> tuple[str, int, int]:
    if mend and os.path.islink(path):
        return "LINK", 0, -1
    with open(path, "r+b" if mend else "rb") as file:
        blob = file.read()
        verdict, length, size = classify(blob)
        if mend and verdict == "LONG":
            file.seek(0)
            if os.fstat(file.fileno()).st_size != length or file.read(HEADER) != blob[:HEADER]:
                return "CHANGED", length, size
            file.truncate(HEADER + size)
            return "whole", HEADER + size, size
        return verdict, length, size


def classify(blob: bytes) -> tuple[str, int, int]:
    if len(blob) < HEADER:
        return "SHORT", len(blob), -1
    magic, size, named = struct.unpack_from("<IIQ", blob)
    if magic != MAGIC or not size or named > 0xFFFFFFFF:
        return "INVALID", len(blob), size
    body = len(blob) - HEADER
    if body < size:
        return "SHORT", len(blob), size
    if murmur3(blob[HEADER:HEADER + size]) != named:
        return "BAD HASH", len(blob), size
    return ("whole" if body == size else "LONG"), len(blob), size


def cache_files(paths: list[str]) -> list[str]:
    found: list[str] = []
    for path in paths:
        if os.path.isfile(path):
            found.append(path)
            continue
        for folder, _dirs, names in os.walk(path):
            if os.path.basename(folder) == "vulkan":
                found.extend(os.path.join(folder, name) for name in sorted(names) if name.endswith(".cache"))
    return found


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("paths", nargs="+")
    parser.add_argument("--mend", action="store_true", help="cut a LONG file to its header's size")
    args = parser.parse_args(argv)
    files = cache_files(args.paths)
    if not files:
        print("pipeline_cache_check: no pipeline cache file found", file=sys.stderr)
        return 2
    bad = 0
    for path in files:
        verdict, length, size = state(path)
        line = f"{verdict:8}  {length} bytes, header names {size}  {path}"
        if verdict == "LONG" and args.mend:
            verdict = state(path, mend=True)[0]
            line += f"  -> {verdict}"
        print(line)
        bad += verdict != "whole"
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
