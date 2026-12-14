import json
import os
import struct

MAGIC = b"glTF"
VERSION = 2
JSON_CHUNK = 0x4E4F534A
HEADER = struct.Struct("<4sII")
CHUNK = struct.Struct("<II")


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


def measure(path, key, cache, bounds):
    with open(path, "rb") as handle:
        if key not in cache:
            try:
                cache[key] = bounds(container_json(handle, os.fstat(handle.fileno()).st_size))
            except (struct.error, ValueError, KeyError, IndexError, TypeError, StopIteration) as error:
                raise ValueError(f"Cannot measure model {path}: {error}") from error
    return cache[key]
