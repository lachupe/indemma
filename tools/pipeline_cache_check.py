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
import json
import os
import stat
import struct
import sys
import time

MAGIC = 869
HEADER = 48
SEED = 0x7F07C65
RECENT_S = 60
WAIT_MOST_MS = 30000
STILL_MS = 500
SAVING_FRESH_S = 6.0
SAVING_WAIT_MOST_S = 150.0
SAVING_FOLDER = "still-saving"
SAVING_WAITED_ENV = "INDEMMA_SAVE_WAITED_S"
SAVING_WORDS = "The last game is still saving. This one starts as soon as it is done."
POLL_S = 0.02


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


def _parse_header(blob: bytes) -> tuple[bool, int, int]:
    magic, size, named = struct.unpack_from("<IIQ", blob)
    return magic == MAGIC and bool(size) and named <= 0xFFFFFFFF, size, named


def header_state(path: str) -> tuple[str, int, int]:
    try:
        with open(path, "rb") as file:
            length = os.fstat(file.fileno()).st_size
            if length < HEADER:
                return "SHORT", length, -1
            head = file.read(HEADER)
    except OSError:
        return "MISSING", -1, 0
    if len(head) < HEADER:
        return "SHORT", len(head), -1
    valid, size, _ = _parse_header(head)
    if not valid:
        return "INVALID", length, size
    full = HEADER + size
    if length == full:
        return "whole", length, size
    return ("SHORT" if length < full else "LONG"), length, size


def being_written(folder: str, recent_s: float = RECENT_S) -> list[str]:
    try:
        names = sorted(os.listdir(folder))
    except OSError:
        return []
    now = time.time()
    found: list[str] = []
    for name in names:
        if not name.startswith("pipelines.") or not name.endswith(".cache"):
            continue
        path = os.path.join(folder, name)
        try:
            st = os.lstat(path)
        except OSError:
            continue
        if not stat.S_ISREG(st.st_mode):
            continue
        if now - st.st_mtime <= recent_s and header_state(path)[0] == "SHORT":
            found.append(path)
    return found


def wait_for_caches(
    paths: list[str],
    most_ms: int = WAIT_MOST_MS,
    still_ms: int = STILL_MS,
    poll_s: float = POLL_S,
) -> list[str]:
    began = time.monotonic()
    lengths: dict[str, int] = {}
    changed: dict[str, float] = {}
    left = list(paths)
    given_up: list[str] = []
    while left and (time.monotonic() - began) * 1000.0 < most_ms:
        now = time.monotonic()
        for path in list(left):
            verdict, length, _ = header_state(path)
            if verdict in ("whole", "LONG"):
                left.remove(path)
                continue
            if path not in lengths or lengths[path] != length:
                lengths[path] = length
                changed[path] = now
            elif (now - changed[path]) * 1000.0 >= still_ms:
                given_up.append(path)
                left.remove(path)
        if left:
            time.sleep(poll_s)
    given_up.extend(left)
    return given_up


def classify(blob: bytes) -> tuple[str, int, int]:
    if len(blob) < HEADER:
        return "SHORT", len(blob), -1
    valid, size, named = _parse_header(blob)
    if not valid:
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


def games_saving(folder: str) -> list[str]:
    marks = os.path.join(os.path.dirname(os.path.normpath(folder)), SAVING_FOLDER)
    found: list[str] = []
    try:
        names = sorted(os.listdir(marks))
    except OSError:
        return found
    for name in names:
        path = os.path.join(marks, name)
        if not name.endswith(".json"):
            continue
        try:
            with open(path, encoding="utf-8") as file:
                beat = float(json.load(file)["beat"])
        except (OSError, ValueError, KeyError, TypeError):
            continue
        if abs(time.time() - beat) <= SAVING_FRESH_S:
            found.append(path)
    return found


def wait_left_s() -> float:
    try:
        waited = float(os.environ.get(SAVING_WAITED_ENV, "0"))
    except ValueError:
        waited = 0.0
    return max(0.0, SAVING_WAIT_MOST_S - max(0.0, waited))


def wait_for_games(folder: str, most_s: float = SAVING_WAIT_MOST_S, poll_s: float = 0.2) -> bool:
    until = time.monotonic() + most_s
    while games_saving(folder):
        if time.monotonic() >= until:
            return False
        time.sleep(poll_s)
    return True


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("paths", nargs="+")
    parser.add_argument("--mend", action="store_true", help="cut a LONG file to its header's size")
    parser.add_argument("--wait", action="store_true")
    args = parser.parse_args(argv)
    if args.wait:
        for target in args.paths:
            if games_saving(target):
                print(SAVING_WORDS, file=sys.stderr, flush=True)
                wait_for_games(target, wait_left_s())
        writing = [path for target in args.paths for path in being_written(target)]
        if not writing:
            return 0
        print(f"pipeline_cache_check: waiting for {', '.join(writing)}", file=sys.stderr, flush=True)
        left = wait_for_caches(writing)
        if left:
            print(f"pipeline_cache_check: still not whole: {', '.join(left)}", file=sys.stderr, flush=True)
            return 1
        return 0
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
