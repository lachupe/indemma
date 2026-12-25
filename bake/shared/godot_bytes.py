"""Godot's Variant bytes, the part both of the bake's writers share: the plain twins (bake/shared/godot_variant.py) and the game's binary
files (bake/shared/game_file.py). It holds the one walk over a value and the kinds JSON gives (null, bool, number, string, array,
dictionary), FileAccess's compressed file and the file's rename into place; the writer of the game's files hands the walk its own
kinds (`kind`) and keys (`key`). It imports the standard library alone, so a change to the native kinds moves no twin step.

The encoding is the one marshalls.cpp writes for var_to_bytes() / FileAccess.store_var(): a 4-byte little-endian header (the type,
ENCODE_FLAG_64 in bit 16 for a 64-bit number), then the value. A number the walk is not handed as a native kind is a FLOAT, as
Godot's JSON.parse() gives every number (32 bits where a float holds it exactly, as Godot writes it). Keys and order are the
value's own; same input, same bytes.

The compressed file is FileAccess.open_compressed(path, READ, COMPRESSION_DEFLATE)'s: the magic `GCPF`, the mode (1, deflate), the
block size, the whole length, each block's compressed length, then the blocks, each a zlib stream (Compression::MODE_DEFLATE).
Godot reads the block size from the file, so the blocks are 1 MiB here; godot_stored() gives Godot's own writer's bytes (4 KiB blocks, the
magic again at the end).
"""
from __future__ import annotations

import math
import os
import struct
import zlib

NIL, BOOL, INT, FLOAT, STRING, DICTIONARY, ARRAY = 0, 1, 2, 3, 4, 27, 28
ENCODE_FLAG_64 = 1 << 16
MAGIC = b"GCPF"
MODE_DEFLATE = 1
BLOCK = 1 << 20
GODOT_BLOCK = 1 << 12
LEVEL = 6
_PAD = (b"", b"\0\0\0", b"\0\0", b"\0")
_NIL = struct.pack("<I", NIL)
_TRUE = struct.pack("<Ii", BOOL, 1)
_FALSE = struct.pack("<Ii", BOOL, 0)
_PACK_II = struct.Struct("<II").pack
_PACK_F = struct.Struct("<f").pack
_UNPACK_F = struct.Struct("<f").unpack
_PACK_IF = struct.Struct("<If").pack
_PACK_ID = struct.Struct("<Id").pack


def pad(data: bytes) -> bytes:
    return data + _PAD[len(data) & 3]


def head(kind: int, count: int) -> bytes:
    return _PACK_II(kind, count)


def text(kind: int, value: str) -> bytes:
    data = value.encode("utf-8")
    return _PACK_II(kind, len(data)) + data + _PAD[len(data) & 3]


def real(number) -> bytes:
    number = float(number)
    try:
        single = _UNPACK_F(_PACK_F(number))[0]
    except OverflowError:
        single = math.nan
    if single == number:
        return _PACK_IF(FLOAT, number)
    return _PACK_ID(FLOAT | ENCODE_FLAG_64, number)


def walk(value, out: list, kind=None, key=str) -> None:
    """Appends `value`'s encoding to `out`. `kind(value, out)` writes a value of the caller's own kinds and answers True; `key`
    makes a dictionary key the value written."""
    if value is None:
        out.append(_NIL)
        return
    t = type(value)
    if t is str:
        data = value.encode("utf-8")
        out.append(_PACK_II(STRING, len(data)) + data + _PAD[len(data) & 3])
    elif t is float:
        out.append(real(value))
    elif t is bool:
        out.append(_TRUE if value else _FALSE)
    elif t is dict:
        out.append(_PACK_II(DICTIONARY, len(value)))
        for name, item in value.items():
            if type(name) is str:
                data = name.encode("utf-8")
                out.append(_PACK_II(STRING, len(data)) + data + _PAD[len(data) & 3])
            else:
                walk(key(name), out, kind, key)
            walk(item, out, kind, key)
    elif t is list:
        out.append(_PACK_II(ARRAY, len(value)))
        for item in value:
            walk(item, out, kind, key)
    elif kind is not None and kind(value, out):
        return
    elif isinstance(value, (int, float)):
        out.append(real(value))
    elif isinstance(value, str):
        out.append(text(STRING, value))
    elif isinstance(value, dict):
        out.append(_PACK_II(DICTIONARY, len(value)))
        for name, item in value.items():
            walk(key(name), out, kind, key)
            walk(item, out, kind, key)
    elif isinstance(value, (list, tuple)):
        out.append(_PACK_II(ARRAY, len(value)))
        for item in value:
            walk(item, out, kind, key)
    else:
        raise TypeError(f"no Godot encoding for {type(value).__name__}")


def compressed_file(payload: bytes, block: int = BLOCK) -> bytes:
    count = len(payload) // block + 1
    blocks = [zlib.compress(payload[i * block:(i + 1) * block], LEVEL) for i in range(count)]
    start = MAGIC + struct.pack("<III", MODE_DEFLATE, block, len(payload)) + b"".join(struct.pack("<I", len(b)) for b in blocks)
    return start + b"".join(blocks)


def stored(encoded: bytes, block: int = BLOCK) -> bytes:
    """FileAccess.store_var()'s layout of an encoded value (its length, then the encoding) in a compressed file."""
    return compressed_file(struct.pack("<I", len(encoded)) + encoded, block)


def godot_stored(encoded: bytes) -> bytes:
    return stored(encoded, GODOT_BLOCK) + MAGIC


def write_file(target: str, data: bytes) -> str:
    temp = target + ".tmp"
    with open(temp, "wb") as handle:
        handle.write(data)
    os.replace(temp, target)
    return target
