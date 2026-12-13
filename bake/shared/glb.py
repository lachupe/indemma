import json
import os
import struct

MAGIC = b"glTF"
JSON_CHUNK = 0x4E4F534A


def measure(path, key, cache, bounds):
    with open(path, "rb") as handle:
        if key not in cache:
            try:
                magic, _version, total, length, chunk = struct.unpack("<4sIIII", handle.read(20))
                if magic != MAGIC or chunk != JSON_CHUNK or total != os.fstat(handle.fileno()).st_size:
                    raise ValueError("not a whole GLB container")
                cache[key] = bounds(json.loads(handle.read(length)))
            except (struct.error, ValueError, KeyError, IndexError, TypeError, StopIteration) as error:
                raise ValueError(f"Cannot measure model {path}: {error}") from error
    return cache[key]
