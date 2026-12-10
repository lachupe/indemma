"""Shapefiles: points, lines and polygons with their dBase attributes (read_dbf, read_shp, layer).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B2), which re-exports every name."""
from __future__ import annotations

import functools
import os
import struct


# --- Shapefiles (points, lines and polygons, with their dBase attributes) ----------------------

def read_dbf(path):
    with open(path, "rb") as handle:
        head = handle.read(32)
        count = struct.unpack("<I", head[4:8])[0]
        header_length, record_length = struct.unpack("<HH", head[8:12])
        fields = []
        while True:
            descriptor = handle.read(32)
            if descriptor[0] == 0x0D:
                break
            fields.append((descriptor[:11].split(b"\0")[0].decode("latin-1"), chr(descriptor[11]), descriptor[16]))
        handle.seek(header_length)
        rows = []
        for _ in range(count):
            record = handle.read(record_length)
            position, row = 1, {}
            for name, kind, size in fields:
                value = record[position:position + size].decode("utf-8", errors="replace").strip()
                position += size
                if kind in "NF":
                    try:
                        value = float(value) if value else None
                    except ValueError:
                        value = None
                row[name] = value
            rows.append(row)
    return rows


def read_shp(path):
    shapes = []
    with open(path, "rb") as handle:
        handle.seek(100)
        while True:
            head = handle.read(8)
            if len(head) < 8:
                break
            _, length = struct.unpack(">II", head)
            body = handle.read(length * 2)
            kind = struct.unpack("<i", body[:4])[0]
            if kind == 0:
                shapes.append([])
            elif kind in (1, 11, 21):
                shapes.append([[struct.unpack("<2d", body[4:20])]])
            else:
                parts_count, points_count = struct.unpack("<2i", body[36:44])
                parts = list(struct.unpack("<%di" % parts_count, body[44:44 + 4 * parts_count])) + [points_count]
                base = 44 + 4 * parts_count
                points = [struct.unpack("<2d", body[base + 16 * i:base + 16 * i + 16]) for i in range(points_count)]
                shapes.append([points[parts[i]:parts[i + 1]] for i in range(parts_count)])
    return shapes


@functools.lru_cache(maxsize=None)
def _layer(base, stamp):
    """The rows and shapes of one layer, parsed once per file stamp: `stamp` is the .dbf's and .shp's (mtime, size)."""
    return tuple(zip(read_dbf(base + ".dbf"), read_shp(base + ".shp")))


def layer(root, name):
    """The layer's (row, shape) pairs, as a tuple parsed once per process and per version of its files (BAKE.21: the bake read Rivers up to
    19 times). The rows and shapes are shared between the callers: read them, never change them. `layer.cache_info()` counts the parses."""
    base = os.path.join(root, name)
    stamp = tuple((stat.st_mtime_ns, stat.st_size) for stat in (os.stat(base + ".dbf"), os.stat(base + ".shp")))
    return _layer(base, stamp)


layer.cache_info = _layer.cache_info
layer.cache_clear = _layer.cache_clear
