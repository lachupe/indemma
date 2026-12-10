from __future__ import annotations

import math
import os
import re
import struct
import zlib

import numpy as np

from bake.shared import bc3

MAGIC = b"FARL"
VERSION = 2
HEAD = "<4sIIIII"
LEVEL = "<fIII"
ENTRY = "<IiiQI"
PARTS = 4
PART_LIMIT = 95_000_000
PART_NAME = "far_levels.%d.bin"
DRAWN = re.compile(r"far_levels\.\d+\.bin")
TOLERANCE = 2


def level(texel, tile, passes, apron):
    if (tile + 2 * apron) % bc3.BLOCK:
        raise ValueError("a far tile of %d texels and an apron of %d is no whole number of blocks" % (tile, apron))
    return {"texel": float(texel), "tile": int(tile), "passes": int(passes), "apron": int(apron)}


def side_of(spec_level):
    return spec_level["tile"] + 2 * spec_level["apron"]


def tile_of(spec_level, east, south):
    span = spec_level["texel"] * spec_level["tile"]
    return math.floor(east / span), math.floor(south / span)


def pass_bytes(spec_level):
    return side_of(spec_level) * side_of(spec_level) * bc3.BLOCK_BYTES // (bc3.BLOCK * bc3.BLOCK)


def blob_of(spec_level, passes):
    if len(passes) != spec_level["passes"] or any(len(p) != pass_bytes(spec_level) for p in passes):
        raise ValueError("a far tile is %d passes of %d bc3 bytes" % (spec_level["passes"], pass_bytes(spec_level)))
    return zlib.compress(b"".join(passes), 9)


def passes_of(spec_level, blob):
    raw = zlib.decompress(blob)
    size = pass_bytes(spec_level)
    if len(raw) != size * spec_level["passes"]:
        raise ValueError("a far tile inflates to %d bytes, not %d" % (len(raw), size * spec_level["passes"]))
    return [raw[k * size:(k + 1) * size] for k in range(spec_level["passes"])]


def part_bytes(index, held, levels, parts=PARTS):
    table = list(levels) if index == 0 else []
    at_byte = struct.calcsize(HEAD) + len(table) * struct.calcsize(LEVEL) + len(held) * struct.calcsize(ENTRY)
    out = [struct.pack(HEAD, MAGIC, VERSION, index, parts, len(table), len(held))]
    out += [struct.pack(LEVEL, row["texel"], row["tile"], row["passes"], row["apron"]) for row in table]
    for key, blob in held:
        out.append(struct.pack(ENTRY, key[0], key[1], key[2], at_byte, len(blob)))
        at_byte += len(blob)
    return b"".join(out + [blob for _key, blob in held])


def split(levels, blobs, limit=PART_LIMIT, parts=PARTS):
    order = sorted((key for key, blob in blobs.items() if blob), key=lambda k: (k[0], k[2], k[1]))
    filled = [[] for _ in range(parts)]
    room = struct.calcsize(HEAD) + len(levels) * struct.calcsize(LEVEL)
    at = 0
    for key in order:
        need = struct.calcsize(ENTRY) + len(blobs[key])
        if room + need >= limit:
            at, room = at + 1, struct.calcsize(HEAD)
            if at >= parts:
                raise ValueError("the far levels do not fit %d parts under %d bytes" % (parts, limit))
        filled[at].append((key, blobs[key]))
        room += need
    return [part_bytes(index, held, levels, parts) for index, held in enumerate(filled)]


def write(folder, levels, blobs, limit=PART_LIMIT, parts=PARTS, write_bytes=None):
    for key in blobs:
        if not 0 <= key[0] < len(levels):
            raise ValueError("far tile %s names no level" % (key,))
    files = []
    for index, data in enumerate(split(levels, blobs, limit, parts)):
        name = PART_NAME % index
        if write_bytes is None:
            with open(os.path.join(folder, name), "wb") as handle:
                handle.write(data)
        else:
            write_bytes(name, data)
        files.append({"file": name, "tiles": struct.unpack_from(HEAD, data, 0)[5], "bytes": len(data)})
    return files


def read(folder):
    levels, blobs, parts, index = [], {}, 1, 0
    while index < parts:
        name = PART_NAME % index
        with open(os.path.join(folder, name), "rb") as handle:
            data = handle.read()
        magic, version, number, total, count_levels, count = struct.unpack_from(HEAD, data, 0)
        if magic != MAGIC or version != VERSION or number != index or (index == 0) != (count_levels > 0):
            raise ValueError("%s is not far levels part %d of version %d" % (name, index, VERSION))
        parts = total if index == 0 else parts
        at = struct.calcsize(HEAD)
        for _n in range(count_levels):
            texel, tile, passes, apron = struct.unpack_from(LEVEL, data, at)
            levels.append(level(texel, tile, passes, apron))
            at += struct.calcsize(LEVEL)
        for n in range(count):
            lv, x, s, at_byte, length = struct.unpack_from(ENTRY, data, at + n * struct.calcsize(ENTRY))
            blobs[(lv, x, s)] = data[at_byte:at_byte + length]
        index += 1
    return levels, blobs


def is_drawn(name):
    return DRAWN.fullmatch(os.path.basename(name)) is not None


def without_drawn(manifest):
    if not isinstance(manifest, dict) or not isinstance(manifest.get("outputs"), dict):
        return manifest
    outputs = {name: ({k: v for k, v in row.items() if k not in ("sha256", "bytes")} if is_drawn(name) and isinstance(row, dict) else row)
               for name, row in manifest["outputs"].items()}
    return dict(manifest, outputs=outputs)


def hold(a_folder, b_folder, tolerance=TOLERANCE):
    levels_a, blobs_a = read(a_folder)
    levels_b, blobs_b = read(b_folder)
    if levels_a != levels_b:
        return False, "the far levels' table differs"
    if set(blobs_a) != set(blobs_b):
        return False, "%d far tiles are in one bake only" % len(set(blobs_a) ^ set(blobs_b))
    worst, differ = 0, 0
    for key in sorted(blobs_a):
        if blobs_a[key] == blobs_b[key]:
            continue
        differ += 1
        spec = levels_a[key[0]]
        side = side_of(spec)
        for one, two in zip(passes_of(spec, blobs_a[key]), passes_of(spec, blobs_b[key])):
            gap = np.abs(bc3.decode(one, side, side).astype(np.int16) - bc3.decode(two, side, side).astype(np.int16))
            worst = max(worst, int(gap.max()))
    return worst <= tolerance, "%d of %d far tiles differ, by at most %d a channel (tolerance %d)" % (differ, len(blobs_a), worst, tolerance)
