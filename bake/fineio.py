"""height_fine.bin on disk (moved verbatim from tools/world_bake.py, which re-exports write_fine and read_fine)."""
from __future__ import annotations

import hashlib
import zlib

import numpy as np


def write_fine(path, fine, level=19):
    """height_fine.bin: float16 little-endian, zstd at `level` (default 19; Python 3.14 compression.zstd) or else deflate level 9.
    Returns (codec, sha256 of the file, bytes). The write stage of a bake the planes stage follows passes zstd's default 3: that stage
    writes the file again (planes_faces_stage.join_tiles()), so level 19 there was 19 s spent on bytes nobody reads (FEAT.107)."""
    raw = fine.astype("<f2").tobytes()
    try:
        from compression import zstd
        try:
            data = zstd.compress(raw, level=level, options={zstd.CompressionParameter.nb_workers: 4})
        except (AttributeError, TypeError, ValueError):
            data = zstd.compress(raw, level=level)
        codec = "zstd"
    except ImportError:
        data, codec = zlib.compress(raw, 9), "deflate"
    with open(path, "wb") as handle:
        handle.write(data)
    return codec, hashlib.sha256(data).hexdigest(), len(data)


def encode_fine(fine, level=None):
    """height_fine.bin's bytes as the planes stage stores the grid (zstd at its default level, single-threaded): the one encoder of every
    write after the write stage's (write_fine()), so that a stage stopped after any pass leaves a file whose sha256 world.json names."""
    return compress_fine(np.ascontiguousarray(np.asarray(fine).astype("<f2")).tobytes(), level)


def compress_fine(raw, level=None):
    """encode_fine() of the grid's float16 bytes (planes_faces' kept world hands it bytes)."""
    from compression import zstd
    return zstd.compress(raw) if level is None else zstd.compress(raw, level=level)


def decode_fine(data, codec):
    """height_fine.bin's bytes as float16 points (flat)."""
    if codec == "zstd":
        from compression import zstd
        raw = zstd.decompress(data)
    else:
        raw = zlib.decompress(data)
    return np.frombuffer(raw, "<f2")


def read_fine(path, codec, size):
    with open(path, "rb") as handle:
        return decode_fine(handle.read(), codec)
