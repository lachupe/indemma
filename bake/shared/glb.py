import json
import struct


def measure(path, key, cache, bounds):
    with open(path, "rb") as handle:
        if key not in cache:
            try:
                length = struct.unpack_from("<I", handle.read(20), 12)[0]
                cache[key] = bounds(json.loads(handle.read(length)))
            except (struct.error, ValueError, KeyError, IndexError, TypeError, StopIteration) as error:
                raise ValueError(f"Cannot measure model {path}: {error}") from error
    return cache[key]
