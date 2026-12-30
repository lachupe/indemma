"""Reads what Godot wrote with FileAccess.store_var() into a compressed file (FileAccess.open_compressed, COMPRESSION_DEFLATE): a release
file the game reads, read the same way by a tool or a test that runs in a checkout (bake/shared/godot_bytes.py is the writer's half).

The Variant kinds are marshalls.cpp's decode_variant(): a 4-byte little-endian header (the type in the low byte, ENCODE_FLAG_64 in bit 16,
a typed container's element types in bits 16-19), then the value. A kind not listed here is an error, never skipped."""
from __future__ import annotations

import struct
import zlib

from bake.shared import godot_bytes

STRING_NAME, NODE_PATH = 21, 22
VECTORS = {5: "ff", 6: "ii", 9: "fff", 10: "iii", 12: "ffff", 13: "iiii", 20: "ffff"}
PACKED = {30: "i", 31: "q", 32: "f", 33: "d"}
PACKED_VECTORS = {35: "ff", 36: "fff"}
PACKED_BYTES, PACKED_STRINGS = 29, 34
TYPED_BUILTIN = 1


class NotReadable(ValueError):
    pass


def unpacked(data: bytes) -> bytes:
    """The payload of a compressed file's bytes (`GCPF`, deflate blocks)."""
    if data[:4] != godot_bytes.MAGIC:
        raise NotReadable("not a Godot compressed file (no %r)" % godot_bytes.MAGIC)
    mode, block, total = struct.unpack_from("<III", data, 4)
    if mode != godot_bytes.MODE_DEFLATE:
        raise NotReadable("compression mode %d is not deflate" % mode)
    count = total // block + 1
    sizes = struct.unpack_from("<%dI" % count, data, 16)
    at, parts = 16 + 4 * count, []
    for size in sizes:
        parts.append(zlib.decompress(data[at:at + size]))
        at += size
    out = b"".join(parts)
    if len(out) != total:
        raise NotReadable("the blocks hold %d bytes, the file says %d" % (len(out), total))
    return out


class _Bytes:
    def __init__(self, data: bytes):
        self.data, self.at = data, 0

    def take(self, size: int) -> bytes:
        if self.at + size > len(self.data):
            raise NotReadable("the value runs past its bytes at %d" % self.at)
        part = self.data[self.at:self.at + size]
        self.at += size
        return part

    def unpack(self, form: str):
        return struct.unpack("<" + form, self.take(struct.calcsize("<" + form)))

    def text(self) -> str:
        (size,) = self.unpack("I")
        value = self.take(size).decode("utf-8")
        self.take(-size % 4)
        return value

    def element_type(self, how: int) -> None:
        if how == TYPED_BUILTIN:
            self.unpack("I")
        elif how:
            self.text()

    def value(self):
        (header,) = self.unpack("I")
        kind, flags, wide = header & 0xFF, header >> 16, bool(header & godot_bytes.ENCODE_FLAG_64)
        if kind == godot_bytes.NIL:
            return None
        if kind == godot_bytes.BOOL:
            return bool(self.unpack("I")[0])
        if kind == godot_bytes.INT:
            return self.unpack("q" if wide else "i")[0]
        if kind == godot_bytes.FLOAT:
            return self.unpack("d" if wide else "f")[0]
        if kind in (godot_bytes.STRING, STRING_NAME, NODE_PATH):
            return self.text()
        if kind in VECTORS:
            form = VECTORS[kind]
            return list(self.unpack(form.replace("f", "d") if wide else form))
        if kind == godot_bytes.DICTIONARY:
            self.element_type(flags & 3)
            self.element_type(flags >> 2 & 3)
            (count,) = self.unpack("I")
            out = {}
            for _ in range(count & 0x7FFFFFFF):
                name = self.value()
                out[name] = self.value()
            return out
        if kind == godot_bytes.ARRAY:
            self.element_type(flags & 3)
            (count,) = self.unpack("I")
            return [self.value() for _ in range(count & 0x7FFFFFFF)]
        if kind == PACKED_BYTES:
            (size,) = self.unpack("I")
            value = self.take(size)
            self.take(-size % 4)
            return value
        if kind in PACKED:
            (count,) = self.unpack("I")
            return list(self.unpack("%d%s" % (count, PACKED[kind])))
        if kind in PACKED_VECTORS:
            form = PACKED_VECTORS[kind].replace("f", "d") if wide else PACKED_VECTORS[kind]
            (count,) = self.unpack("I")
            return [list(self.unpack(form)) for _ in range(count)]
        if kind == PACKED_STRINGS:
            (count,) = self.unpack("I")
            return [self.text() for _ in range(count)]
        raise NotReadable("Variant type %d at byte %d is not read here" % (kind, self.at - 4))


def decode(data: bytes):
    """The value of var_to_bytes() bytes (no objects)."""
    return _Bytes(data).value()


def read_file(path: str):
    """The value FileAccess.get_var() reads from the compressed file at `path`."""
    with open(path, "rb") as handle:
        payload = unpacked(handle.read())
    (size,) = struct.unpack_from("<I", payload)
    return decode(payload[4:4 + size])
