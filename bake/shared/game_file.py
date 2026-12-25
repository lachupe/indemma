"""The game's binary files (ADR 0310, `<storage>/bake-model/switch/GAME-BINARY-FORMAT.md`): Godot's Variant encoding with its native
kinds, the row file of a table of records, and the one decoder. bake/shared/game_rows.py writes the room and edge tables through it; the
plain twins of the other JSON files are bake/shared/godot_variant.py's, which never holds this module, so a change here moves no
twin-writing step. Both share bake/shared/godot_bytes.py (the walk, the kinds JSON gives, the compressed file).

Native kinds: an int is an INT (64 bits past 32), Name a StringName, Int an int a dictionary keeps as its key, the Fixed kinds
(Vector2/2i/3/3i/4, Rect2, Transform3D, Color) their numbers, the Flat kinds (PackedVector2/3Array, PackedColorArray) and Strings
(PackedStringArray) their items, bytes a PackedByteArray, array.array of i/q/f/d a PackedInt32/Int64/Float32/Float64Array. A
dictionary key that is a native kind stays itself; any other becomes its string.

A row file is one dictionary {format, version, head, defaults, tables}; each table holds `index` (key -> row number), `starts` (each
row's byte offset), `bytes` (every row encoded, sparse against the table's `defaults`; with `packed` "deflate" each row is its
length then its zlib stream), `defaults`, `nested` and `packed`.
"""
from __future__ import annotations

import array
import struct
import zlib

from bake.shared import godot_bytes
from bake.shared.godot_bytes import ARRAY, BOOL, DICTIONARY, FLOAT, INT, MAGIC, MODE_DEFLATE, NIL, STRING

STRING_NAME = 21
PACKED_BYTES = 29
PACKED = {"i": (30, "<i"), "q": (31, "<q"), "f": (32, "<f"), "d": (33, "<d")}
PACKED_KINDS = {kind: (code, order) for code, (kind, order) in PACKED.items()}
ROWS_FORMAT = "rows"
ROWS_VERSION = 1
DEFLATE = "deflate"
TYPED_BUILTIN = 1 << 16
LEVEL = godot_bytes.LEVEL
BLOCK = godot_bytes.BLOCK
write_file = godot_bytes.write_file


class Name(str):
    pass


class Int(int):
    pass


class Fixed(tuple):
    KIND, FORMAT = 0, ""

    def __new__(cls, *values):
        made = super().__new__(cls, values)
        if len(made) != struct.calcsize(cls.FORMAT) // 4:
            raise ValueError("%s takes %d numbers, not %d" % (cls.__name__, struct.calcsize(cls.FORMAT) // 4, len(made)))
        return made


class Vec2(Fixed):
    KIND, FORMAT = 5, "<2f"


class Vec2i(Fixed):
    KIND, FORMAT = 6, "<2i"


class Rect(Fixed):
    KIND, FORMAT = 7, "<4f"


class Vec3(Fixed):
    KIND, FORMAT = 9, "<3f"


class Vec3i(Fixed):
    KIND, FORMAT = 10, "<3i"


class Vec4(Fixed):
    KIND, FORMAT = 12, "<4f"


class Transform(Fixed):
    KIND, FORMAT = 18, "<12f"


class Colour(Fixed):
    KIND, FORMAT = 20, "<4f"


class Flat(tuple):
    KIND, WIDTH = 0, 1

    def __new__(cls, numbers=()):
        made = super().__new__(cls, numbers)
        if len(made) % cls.WIDTH:
            raise ValueError("%s takes %d numbers an item, not %d in all" % (cls.__name__, cls.WIDTH, len(made)))
        return made


class Vec2s(Flat):
    KIND, WIDTH = 35, 2


class Vec3s(Flat):
    KIND, WIDTH = 36, 3


class Colours(Flat):
    KIND, WIDTH = 37, 4


class Strings(tuple):
    KIND = 34


class Typed(list):
    def __init__(self, items=(), kind=STRING):
        super().__init__(items)
        self.kind = kind


class TypedDict(dict):
    def __init__(self, items=(), key=NIL, value=NIL):
        super().__init__(items)
        self.key, self.value = key, value


FIXED = {kind.KIND: kind for kind in (Vec2, Vec2i, Rect, Vec3, Vec3i, Vec4, Transform, Colour)}
FLAT = {kind.KIND: kind for kind in (Vec2s, Vec3s, Colours)}
NATIVE = (Name, Int, Fixed, Flat, Strings)


class NotDecoded(ValueError):
    pass


def _native(value, out: list) -> bool:
    if isinstance(value, Fixed):
        out.append(struct.pack("<I", value.KIND) + struct.pack(value.FORMAT, *value))
    elif isinstance(value, Flat):
        out.append(struct.pack("<II%df" % len(value), value.KIND, len(value) // value.WIDTH, *value))
    elif isinstance(value, Strings):
        out.append(godot_bytes.head(value.KIND, len(value)))
        for item in value:
            data = item.encode("utf-8") + b"\0"
            out.append(struct.pack("<I", len(data)))
            out.append(godot_bytes.pad(data))
    elif isinstance(value, Name):
        out.append(godot_bytes.text(STRING_NAME, value))
    elif isinstance(value, Typed):
        out.append(struct.pack("<III", ARRAY | TYPED_BUILTIN, value.kind, len(value)))
        for item in value:
            godot_bytes.walk(item, out, _native, _key)
    elif isinstance(value, TypedDict):
        kinds = [kind for kind in (value.key, value.value) if kind != NIL]
        flags = (TYPED_BUILTIN if value.key != NIL else 0) | (TYPED_BUILTIN << 2 if value.value != NIL else 0)
        out.append(struct.pack("<I%dI" % (len(kinds) + 1), DICTIONARY | flags, *kinds, len(value)))
        for name, item in value.items():
            godot_bytes.walk(_key(name), out, _native, _key)
            godot_bytes.walk(item, out, _native, _key)
    elif isinstance(value, int):
        if -(1 << 31) <= value < (1 << 31):
            out.append(struct.pack("<Ii", INT, value))
        else:
            out.append(struct.pack("<Iq", INT | godot_bytes.ENCODE_FLAG_64, value))
    elif isinstance(value, (bytes, bytearray)):
        out.append(godot_bytes.head(PACKED_BYTES, len(value)))
        out.append(godot_bytes.pad(bytes(value)))
    elif isinstance(value, array.array) and value.typecode in PACKED:
        kind, order = PACKED[value.typecode]
        out.append(godot_bytes.head(kind, len(value)))
        out.append(struct.pack("%s%d%s" % (order[0], len(value), order[1]), *value))
    else:
        return False
    return True


def _key(key):
    return key if isinstance(key, NATIVE) else str(key)


def encode(value, native: bool = False) -> bytes:
    """`value`'s Variant bytes; `native` writes the native kinds, else every number is a FLOAT (as a twin's)."""
    out: list = []
    if native:
        godot_bytes.walk(value, out, _native, _key)
    else:
        godot_bytes.walk(value, out)
    return b"".join(out)


def json_parsed(value):
    t = type(value)
    if t is str or t is float or t is bool or value is None:
        return value
    if t is int:
        return float(value)
    if t is dict:
        return {key: json_parsed(item) for key, item in value.items()}
    if t is list or t is tuple:
        return [json_parsed(item) for item in value]
    if isinstance(value, dict):
        return {key: json_parsed(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [json_parsed(item) for item in value]
    if isinstance(value, int) and not isinstance(value, bool):
        return float(value)
    return value


def same(a, b) -> bool:
    if isinstance(a, NATIVE) or isinstance(b, NATIVE):
        return type(a) is type(b) and a == b
    if isinstance(a, dict) and isinstance(b, dict):
        return len(a) == len(b) and all(key in b and same(item, b[key]) for key, item in a.items())
    if isinstance(a, (list, tuple)) and isinstance(b, (list, tuple)):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    return type(a) is type(b) and a == b


def sparse(record: dict, base: dict) -> dict:
    return {key: item for key, item in record.items() if not (key in base and same(item, base[key]))}


def _sparse_row(row: dict, base: dict, nested: dict, defaults: dict) -> dict:
    out = sparse(row, base)
    for field, name in nested.items():
        if isinstance(out.get(field), dict):
            out[field] = {key: sparse(record, defaults[name]) for key, record in out[field].items()}
    return out


def encoded_row(row, base, nested, defaults, packed):
    data = encode(_sparse_row(row, base, nested, defaults), native=True)
    return struct.pack("<I", len(data)) + zlib.compress(data, LEVEL) if packed else data


def rows_payload(head: dict, defaults: dict, tables: dict) -> bytes:
    from bake.shared import piece_runner, pool_size
    held = {}
    for name, table in tables.items():
        base = defaults[table["defaults"]] if table.get("defaults") else {}
        nested = dict(table.get("nested") or {})
        starts = array.array("q", [0])
        parts = []
        at = 0
        packed = table.get("packed") or ""
        if packed not in ("", DEFLATE):
            raise ValueError("rows table %s: no packing %s" % (name, packed))
        rows = table["rows"]
        if table.get("encoded"):
            for data in rows:
                parts.append(data)
                at += len(data)
                starts.append(at)
        else:
            workers = pool_size.workers_for("game_rows", len(rows)) if len(rows) >= 256 else 1
            if workers > 1 and not piece_runner.in_worker():
                chunks = piece_runner.chunks_of(rows, workers)
                for chunk_parts in piece_runner.imap(
                    lambda chunk, b=base, n=nested, p=packed: [encoded_row(row, b, n, defaults, p) for row in chunk],
                    chunks, workers, step="game_rows", chunk=1, min_items=2,
                ):
                    for data in chunk_parts:
                        parts.append(data)
                        at += len(data)
                        starts.append(at)
            else:
                for row in rows:
                    data = encoded_row(row, base, nested, defaults, packed)
                    parts.append(data)
                    at += len(data)
                    starts.append(at)
        for key, number in table["keys"].items():
            if not 0 <= number < len(rows):
                raise ValueError("rows table %s: key %s names row %d of %d" % (name, key, number, len(rows)))
        held[name] = {"index": dict(table["keys"]), "starts": starts, "bytes": b"".join(parts),
                      "defaults": table.get("defaults") or "", "nested": nested, "packed": packed}
    return encode({"format": ROWS_FORMAT, "version": ROWS_VERSION, "head": head, "defaults": defaults, "tables": held}, native=True)


def rows_file(head: dict, defaults: dict, tables: dict) -> bytes:
    return godot_bytes.stored(rows_payload(head, defaults, tables))


def decode(data: bytes):
    unpack = struct.unpack_from
    size = len(data)

    def text(at):
        (length,) = unpack("<I", data, at)
        end = at + 4 + length
        return data[at + 4:end].decode("utf-8"), end + (-length % 4)

    def value(at):
        (start,) = unpack("<I", data, at)
        kind, flags = start & 0xFF, start >> 16
        at += 4
        if kind == STRING:
            return text(at)
        if kind == STRING_NAME:
            made, end = text(at)
            return Name(made), end
        if kind == DICTIONARY:
            if flags & ~5:
                raise NotDecoded("a Dictionary typed by a class at byte %d" % (at - 4))
            typed = []
            for side in (1, 4):
                if flags & side:
                    typed.append(unpack("<I", data, at)[0])
                    at += 4
                else:
                    typed.append(NIL)
            (count,) = unpack("<I", data, at)
            at += 4
            out = TypedDict(key=typed[0], value=typed[1]) if flags else {}
            for _ in range(count & 0x7FFFFFFF):
                key, at = value(at)
                if not isinstance(key, (str, Fixed, int)) or isinstance(key, bool):
                    raise NotDecoded("a Dictionary key of kind %s at byte %d" % (type(key).__name__, at))
                out[key], at = value(at)
            return out, at
        if kind == ARRAY:
            if flags & ~1:
                raise NotDecoded("an Array typed by a class at byte %d" % (at - 4))
            if flags:
                out = Typed(kind=unpack("<I", data, at)[0])
                at += 4
            else:
                out = []
            (count,) = unpack("<I", data, at)
            at += 4
            for _ in range(count & 0x7FFFFFFF):
                item, at = value(at)
                out.append(item)
            return out, at
        if kind == FLOAT:
            return (unpack("<d", data, at)[0], at + 8) if flags & 1 else (unpack("<f", data, at)[0], at + 4)
        if kind == INT:
            return (unpack("<q", data, at)[0], at + 8) if flags & 1 else (unpack("<i", data, at)[0], at + 4)
        if kind == BOOL:
            return unpack("<I", data, at)[0] != 0, at + 4
        if kind == NIL:
            return None, at
        if kind in FIXED and not flags:
            made = FIXED[kind](*unpack(FIXED[kind].FORMAT, data, at))
            return made, at + struct.calcsize(made.FORMAT)
        if kind in FLAT and not flags:
            (count,) = unpack("<I", data, at)
            numbers = count * FLAT[kind].WIDTH
            return FLAT[kind](unpack("<%df" % numbers, data, at + 4)), at + 4 + 4 * numbers
        if kind == Strings.KIND:
            (count,) = unpack("<I", data, at)
            at += 4
            items = []
            for _ in range(count):
                (length,) = unpack("<I", data, at)
                items.append(data[at + 4:at + 4 + length].rstrip(b"\0").decode("utf-8"))
                at += 4 + length + (-length % 4)
            return Strings(items), at
        if kind == PACKED_BYTES:
            (count,) = unpack("<I", data, at)
            return bytes(data[at + 4:at + 4 + count]), at + 4 + count + (-count % 4)
        if kind in PACKED_KINDS:
            code, order = PACKED_KINDS[kind]
            (count,) = unpack("<I", data, at)
            width = struct.calcsize(order)
            return array.array(code, unpack("%s%d%s" % (order[0], count, order[1]), data, at + 4)), at + 4 + count * width
        raise NotDecoded("a Variant of kind %d at byte %d" % (kind, at - 4))

    made, end = value(0)
    if end != size:
        raise NotDecoded("%d bytes after the value" % (size - end))
    return made


def payload_of(data: bytes) -> bytes:
    if data[:4] != MAGIC:
        raise NotDecoded("not a FileAccess compressed file")
    mode, block, total = struct.unpack_from("<III", data, 4)
    if mode != MODE_DEFLATE:
        raise NotDecoded("a compressed file of mode %d" % mode)
    count = total // block + 1
    sizes = struct.unpack_from("<%dI" % count, data, 16)
    at, parts = 16 + 4 * count, []
    for size in sizes:
        parts.append(zlib.decompress(data[at:at + size]) if size else b"")
        at += size
    payload = b"".join(parts)[:total]
    if len(payload) != total:
        raise NotDecoded("%d of %d bytes" % (len(payload), total))
    return payload


def read_bytes(data: bytes):
    payload = payload_of(data)
    (length,) = struct.unpack_from("<I", payload, 0)
    return decode(payload[4:4 + length])


def read_file(path: str):
    """The value FileAccess.get_var() reads from the compressed file at `path` (a twin or a row file)."""
    with open(path, "rb") as handle:
        return read_bytes(handle.read())
