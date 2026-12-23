from __future__ import annotations

import json
import struct

import numpy as np
from compression import zstd

from bake.floor_pictures import kinds

LEVEL = 3
HEAD = struct.Struct("<I")
WHERE, SHADE, GROUNDS, LAND_A, LAND_B = 1, 2, 4, 8, 16
VOLATILE = ("mesa", "stamp")
SLOT_COUNT = 4
NO_KIND = -1


def levels_of(width, height, least):
    out = [(width, height)]
    while min(out[-1]) // 2 >= least:
        out.append((max(1, out[-1][0] // 2), max(1, out[-1][1] // 2)))
    return out


def halved(a, width, height):
    a = a[:height * 2, :width * 2].astype(np.uint16)
    return ((a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2] + 2) >> 2).astype(np.uint8)


def chain(a, count):
    out = [np.ascontiguousarray(a)]
    for level in range(1, count):
        height, width = out[0].shape[:2]
        out.append(halved(out[-1], max(1, width >> level), max(1, height >> level)))
    return out


def says_something(where, shade):
    wants_where = bool((where[..., :3] > 1).any() or (where[..., 3] < 255).any())
    wants_shade = bool((np.abs(shade[..., :3].astype(int) - 128) > 1).any() or (shade[..., 3] > 1).any())
    return wants_where, wants_shade


def slot_rows(quality, grounds):
    rows = []
    for index in range(SLOT_COUNT):
        if index < 2 or grounds:
            held = quality["ids"][index] if index < len(quality["ids"]) else None
            if held is None:
                rows.append((NO_KIND, (0, 0, 0, 0)))
            else:
                colour = np.clip(np.round(np.asarray(held[1:4], float) * 255), 0, 255).astype(int)
                rows.append((int(held[0]), (int(colour[0]), int(colour[1]), int(colour[2]), 255)))
        else:
            style = quality["C"] if index == 2 else quality["D"]
            rows.append((NO_KIND if style is None else int(style), (0, 0, 0, 0)))
    return rows


def pack(where, shade, quality, land_flag, mesa, stamp=""):
    least = kinds.layout()["mip_least_side"]
    wants_where, wants_shade = says_something(where, shade)
    grounds = bool(quality["more"][0] or quality["more"][1])
    wants_where = wants_where or grounds or bool(land_flag)
    flags = (WHERE if wants_where else 0) | (SHADE if wants_shade else 0)
    if flags:
        flags |= (GROUNDS if grounds else 0) | land_flag
    if not flags:
        return none_needed(mesa, stamp)
    height, width = where.shape[:2]
    count = len(levels_of(width, height, least))
    parts = []
    for flag, picture in ((WHERE, where), (SHADE, shade)):
        if flags & flag:
            parts.extend(level.tobytes() for level in chain(picture, count))
    frame = zstd.compress(b"".join(parts), level=LEVEL)
    meta = {"flags": flags, "width": int(width), "height": int(height), "mips": count,
            "slots": [[kind, list(colour)] for kind, colour in slot_rows(quality, grounds)], "mesa": mesa, "stamp": stamp}
    text = json.dumps(meta, sort_keys=True, separators=(",", ":")).encode()
    return HEAD.pack(len(text)) + text + frame


def none_needed(mesa, stamp):
    meta = {"flags": 0, "width": 0, "height": 0, "mips": 0, "slots": [[NO_KIND, [0, 0, 0, 0]] for _ in range(SLOT_COUNT)], "mesa": mesa, "stamp": stamp}
    text = json.dumps(meta, sort_keys=True, separators=(",", ":")).encode()
    return HEAD.pack(len(text)) + text


def unpack(piece):
    (size,) = HEAD.unpack_from(piece, 0)
    meta = json.loads(piece[HEAD.size:HEAD.size + size])
    return meta, piece[HEAD.size + size:]


def planes(meta, frame):
    if not meta["flags"]:
        return {}
    raw = zstd.decompress(frame)
    sizes = levels_of(meta["width"], meta["height"], kinds.layout()["mip_least_side"])
    out, at = {}, 0
    for flag, name in ((WHERE, "where"), (SHADE, "shade")):
        if meta["flags"] & flag:
            out[name] = []
            for width, height in sizes:
                size = width * height * 4
                out[name].append(np.frombuffer(raw, np.uint8, size, at).reshape(height, width, 4))
                at += size
    return out


def same_within_a_step(old, new):
    a, b = unpack(old), unpack(new)
    ma, mb = a[0], b[0]
    if {k: v for k, v in ma.items() if k not in VOLATILE} != {k: v for k, v in mb.items() if k not in VOLATILE}:
        return False
    pa, pb = planes(ma, a[1]), planes(mb, b[1])
    return all(int(np.abs(x.astype(int) - y.astype(int)).max()) <= 1 for name in pa for x, y in zip(pa[name], pb[name]))


def with_stamp(piece, mesa, stamp):
    meta, frame = unpack(piece)
    meta["mesa"] = mesa
    meta["stamp"] = stamp
    text = json.dumps(meta, sort_keys=True, separators=(",", ":")).encode()
    return HEAD.pack(len(text)) + text + frame
