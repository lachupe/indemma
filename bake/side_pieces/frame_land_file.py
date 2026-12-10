import json
import struct


def split(data):
    if data[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(data[1:])
    else:
        import zlib
        raw = zlib.decompress(data[1:])
    assert raw[:4] == b"FLND"
    n = struct.unpack("<I", raw[4:8])[0]
    return json.loads(raw[8:8 + n].decode("utf-8")), raw[8 + n:]


def frames_with_land(data):
    return set(split(data)[0]["frames"])
