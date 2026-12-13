from __future__ import annotations

import math
import os
import re
import struct
import zlib

import numpy as np

from bake.far import far_geometry
from bake.far.far_geometry import side_of, tile_name
from bake.shared import bc3

MAGIC = b"FARL"
VERSION = 3
HEAD = "<4sIIIII"
LEVEL = "<fIIII"
ENTRY = "<IiiQI"
PARTS = 4
PART_LIMIT = 95_000_000
PART_NAME = "far_levels.%d.bin"
DRAWN = re.compile(r"far_levels\.\d+\.bin")
TOLERANCE = 2


def whole_blocks(spec_level):
    if side_of(spec_level) % bc3.BLOCK:
        raise ValueError("a far tile of %d texels and an apron of %d is no whole number of blocks" % (spec_level["tile"], spec_level["apron"]))
    return spec_level


def level(texel, tile, passes, apron):
    return whole_blocks(far_geometry.level(texel, tile, passes, apron))


def tile_of(spec_level, east, south):
    span = spec_level["texel"] * spec_level["tile"]
    return math.floor(east / span), math.floor(south / span)


def mips_of(spec_level):
    count, step = 1, 2
    while spec_level["apron"] >= step and spec_level["apron"] % step == 0 and spec_level["tile"] % step == 0:
        count, step = count + 1, step * 2
    return count


def mip_sides(spec_level):
    return [side_of(spec_level) >> k for k in range(mips_of(spec_level))]


def blocked(side):
    return -(-side // bc3.BLOCK) * bc3.BLOCK


def mip_bytes(side):
    return blocked(side) * blocked(side) * bc3.BLOCK_BYTES // (bc3.BLOCK * bc3.BLOCK)


def pass_bytes(spec_level):
    return sum(mip_bytes(side) for side in mip_sides(spec_level))


def mips_in(spec_level, data):
    out, at = [], 0
    for side in mip_sides(spec_level):
        size = mip_bytes(side)
        out.append(bc3.decode(data[at:at + size], blocked(side), blocked(side))[:side, :side])
        at += size
    return out


def blob_of(spec_level, passes):
    whole_blocks(spec_level)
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
    out += [struct.pack(LEVEL, row["texel"], row["tile"], row["passes"], row["apron"], mips_of(row)) for row in table]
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
            texel, tile, passes, apron, mips = struct.unpack_from(LEVEL, data, at)
            levels.append(level(texel, tile, passes, apron))
            if mips != mips_of(levels[-1]):
                raise ValueError("%s level %d holds %d mips, its apron of %d holds %d" % (name, len(levels) - 1, mips, apron, mips_of(levels[-1])))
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


def worst_by_pass(levels, blobs_a, blobs_b):
    worst = {(index, bake_pass): 0 for index, spec in enumerate(levels) for bake_pass in range(spec["passes"])}
    differ = 0
    for key in sorted(set(blobs_a) & set(blobs_b)):
        if blobs_a[key] == blobs_b[key]:
            continue
        differ += 1
        spec = levels[key[0]]
        for bake_pass, (one, two) in enumerate(zip(passes_of(spec, blobs_a[key]), passes_of(spec, blobs_b[key]))):
            for mip_a, mip_b in zip(mips_in(spec, one), mips_in(spec, two)):
                at = (key[0], bake_pass)
                worst[at] = max(worst[at], int(np.abs(mip_a.astype(np.int16) - mip_b.astype(np.int16)).max()))
    return worst, differ


def hold_blobs(levels_a, blobs_a, levels_b, blobs_b, tolerance=TOLERANCE):
    if levels_a != levels_b:
        return False, "the far levels' table differs", {}
    if set(blobs_a) != set(blobs_b):
        return False, "%d far tiles are in one bake only" % len(set(blobs_a) ^ set(blobs_b)), {}
    worst, differ = worst_by_pass(levels_a, blobs_a, blobs_b)
    most = max(worst.values(), default=0)
    said = ", ".join("level %d pass %d: %d" % (index, bake_pass, worst[(index, bake_pass)]) for index, bake_pass in sorted(worst))
    return most <= tolerance, "%d of %d far tiles differ, by at most %d a channel (tolerance %d; %s)" % (
        differ, len(blobs_a), most, tolerance, said), worst


def hold(a_folder, b_folder, tolerance=TOLERANCE):
    held, said, _worst = hold_blobs(*read(a_folder), *read(b_folder), tolerance=tolerance)
    return held, said
