import json
import os
import struct

import numpy as np

from bake.shared import code_ran

MAGIC = b"glTF"
VERSION = 2
JSON_CHUNK = 0x4E4F534A
BINARY_CHUNK = 0x004E4942
HEADER = struct.Struct("<4sII")
CHUNK = struct.Struct("<II")
KINDS = {5121: "<u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTHS = {"SCALAR": 1, "VEC3": 3}


def container_json(handle, size):
    head = handle.read(HEADER.size)
    if len(head) != HEADER.size:
        raise ValueError("file shorter than a GLB header")
    magic, version, total = HEADER.unpack(head)
    if magic != MAGIC:
        raise ValueError("bad GLB magic")
    if version != VERSION:
        raise ValueError(f"GLB container version {version}, expected {VERSION}")
    if total != size:
        raise ValueError(f"GLB declares {total} bytes, file has {size}")
    chunk_head = handle.read(CHUNK.size)
    if len(chunk_head) != CHUNK.size:
        raise ValueError("file shorter than the first chunk header")
    length, kind = CHUNK.unpack(chunk_head)
    if kind != JSON_CHUNK:
        raise ValueError("first chunk is not JSON")
    remaining = size - HEADER.size - CHUNK.size
    if length > remaining:
        raise ValueError(f"JSON chunk declares {length} bytes, {remaining} remain")
    body = handle.read(length)
    if len(body) != length:
        raise ValueError(f"JSON chunk short read: {len(body)} of {length} bytes")
    position = HEADER.size + CHUNK.size + length
    while position < size:
        tail = handle.read(CHUNK.size)
        if len(tail) != CHUNK.size:
            raise ValueError(f"chunk header at {position} is cut short")
        extent, _kind = CHUNK.unpack(tail)
        position += CHUNK.size
        if extent > size - position:
            raise ValueError(f"chunk at {position} declares {extent} bytes, {size - position} remain")
        handle.seek(extent, os.SEEK_CUR)
        position += extent
    return json.loads(body)


def measure(path, bounds):
    with open(path, "rb"):
        pass
    return _measured(path, bounds)


@code_ran.memo()
def _measured(path, bounds):
    with open(path, "rb") as handle:
        try:
            return bounds(container_json(handle, os.fstat(handle.fileno()).st_size))
        except (struct.error, ValueError, KeyError, IndexError, TypeError, StopIteration) as error:
            raise ValueError(f"Cannot measure model {path}: {error}") from error


def binary_chunk(data):
    at = HEADER.size
    while at < len(data):
        length, kind = CHUNK.unpack_from(data, at)
        at += CHUNK.size
        if kind == BINARY_CHUNK:
            return data[at:at + length]
        at += length
    raise ValueError("no binary chunk")


def values(doc, binary, index):
    accessor = doc["accessors"][index]
    if "sparse" in accessor or accessor.get("normalized"):
        raise ValueError("a sparse or normalized accessor")
    view = doc["bufferViews"][accessor["bufferView"]]
    kind, wide = np.dtype(KINDS[accessor["componentType"]]), WIDTHS[accessor["type"]]
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    stride = view.get("byteStride") or kind.itemsize * wide
    return np.ndarray((accessor["count"], wide), kind, binary, start, (stride, kind.itemsize))


def corners(doc, binary, mesh):
    out = []
    for prim in mesh["primitives"]:
        if prim.get("mode", 4) != 4 or prim.get("extensions"):
            raise ValueError("a primitive that is no plain triangle list")
        at = values(doc, binary, prim["attributes"]["POSITION"]).astype(float)
        order = values(doc, binary, prim["indices"])[:, 0] if "indices" in prim else np.arange(len(at))
        out.append(at[order].reshape(-1, 3, 3))
    return np.concatenate(out)


def measure_corners(path, mesh_of, take):
    with open(path, "rb"):
        pass
    return _measured_corners(path, mesh_of, take)


@code_ran.memo()
def _measured_corners(path, mesh_of, take):
    with open(path, "rb") as handle:
        try:
            doc = container_json(handle, os.fstat(handle.fileno()).st_size)
            handle.seek(0)
            return take(corners(doc, binary_chunk(handle.read()), mesh_of(doc)))
        except (struct.error, ValueError, KeyError, IndexError, TypeError, StopIteration) as error:
            raise ValueError(f"Cannot measure model {path}: {error}") from error
