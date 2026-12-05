"""A bake step's output FILES as pieces of the store (FEAT.517, Fable's concept review, Wave 0): the table of the wrapper
(bake/bake_store_driver.py) over the formats of bake/piece_formats.py. The old writers stay: a step writes its files as today, the
wrapper splits each into pieces of the step's own kinds (read-on-write: the journal is the change log), and the file the next step reads
is exported from the pieces.

    fmt, pieces = split(name, data)          # pieces {key: bytes}; fmt the head piece (which table row split it)
    join(fmt, pieces) == data                # byte for byte (piece_formats redoes the compression it found)

TABLE: (file name pattern, splitter). `formats` is piece_formats.split/join (by the base name: JSON members, raster blocks, row bands,
container parts, side tiles; `#format` describes the file); no other row yet. Equality of a file is judged on its content (a .gz
decompressed, slice 2 D9): content().
"""
from __future__ import annotations

import fnmatch
import json
import zlib

from bake import piece_formats

HEAD = "~head"

# (file name pattern, splitter); the first match wins
TABLE = (
    ("*", "formats"),
)


def splitter_of(name):
    for pattern, kind in TABLE:
        if fnmatch.fnmatch(name, pattern):
            return kind
    return "formats"


def split(name, data):
    """(fmt, pieces) of the file `name` (a base name or relative path) holding `data`."""
    base = name.rsplit("/", 1)[-1]
    kind = splitter_of(base)
    pieces = piece_formats.split(bytes(data), base)
    return {"splitter": kind, "format": json.loads(pieces[piece_formats.FORMAT]).get("format")}, pieces


def join(fmt, pieces):
    """The file's bytes from its pieces."""
    return piece_formats.join(pieces)


def content(name, data):
    """What equality of a file is judged on: a .gz's decompressed bytes, else the bytes."""
    if name.endswith(".gz"):
        try:
            return zlib.decompress(data, 31)
        except zlib.error:
            return data
    return data


def first_difference(name, a, b):
    """Where two versions of a file first differ: a byte offset of the content, and the piece keys whose bytes differ."""
    pa, pb = split(name, a)[1], split(name, b)[1]
    ra, rb = content(name, a), content(name, b)
    at = next((i for i, (x, y) in enumerate(zip(ra, rb)) if x != y), min(len(ra), len(rb)))
    keys = [k for k in sorted(set(pa) | set(pb)) if pa.get(k) != pb.get(k)]
    head = "byte %d of %d/%d" % (at, len(ra), len(rb))
    if not keys:
        return head + " (pieces equal)"
    return head + "; %d pieces differ, first keys: %s" % (len(keys), ", ".join(keys[:5]))
