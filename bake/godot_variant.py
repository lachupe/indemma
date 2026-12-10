"""The world pack's one writer of Godot-binary twins (FEAT.519, ADR 0262): a JSON bake output's value in Godot's binary
Variant encoding, so the game reads it with FileAccess.get_var() instead of parsing JSON.

    python3 -m bake.godot_variant twin FILE...       write each FILE's twin beside it (FILE a .json or .json.gz)
    python3 -m bake.godot_variant twin --all DIR     every file of TWINNED that DIR holds (a one-off conversion of a bake folder)
    python3 -m bake.godot_variant missing DIR...     the twins DIR lacks or holds older than their JSON (tools/preview_bake.sh)
    python3 -m bake.godot_variant check FILE...      exit 1 where a FILE's twin is missing or is not FILE's value now
    python3 -m bake.godot_variant game NAME IN.json OUT   the file the game reads for the JSON document IN as the bake's file NAME (a test's table)
    python3 -m bake.godot_variant rows IN.json OUT   the row file of a JSON document {head, defaults, tables} (rows_file(); a test's fixture)

The game's layout is a row file with no JSON beside it (bake/layout_rows.py, written by bake/transform_layout.py). read_file() and decode()
read what a Godot step hands over with store_var(): null, bool, int, float, String, StringName, untyped Array and Dictionary, and
raises on any other kind.

The encoding is the one marshalls.cpp writes for var_to_bytes() / FileAccess.store_var(): a 4-byte little-endian header
(the type, ENCODE_FLAG_64 in bit 16 for a 64-bit number), then the value. Only the kinds JSON gives are written: null, bool,
number, string, array, dictionary. Every number is a FLOAT, as Godot's JSON.parse() gives every number, so the value read is
the one the JSON parse gave and the readers' code is unchanged (a float that a 32-bit float holds exactly takes 4 bytes, as
Godot writes it). Keys and order are the JSON's own (json.load keeps them); same input, same bytes.

The twin file is FileAccess's compressed file (FileAccess.open_compressed(path, READ, COMPRESSION_DEFLATE)): the magic `GCPF`,
the mode (1, deflate), the block size, the whole length, each block's compressed length, then the blocks, each a zlib stream
(Compression::MODE_DEFLATE); inside, store_var()'s layout: the encoded length, then the encoding. Godot reads the block size
from the file, so the blocks are 1 MiB here (Godot's own writer uses 4 KiB).

The twin of NAME.json or NAME.json.gz is NAME.var in the same folder (twin_name()). src/shared/map/world_pack.gd is its one
reader; tests/test_world_pack_twins.py forbids parsing these files' JSON in src/.
"""
from __future__ import annotations

import argparse
import array
import gzip
import json
import math
import os
import struct
import sys
import zlib

NIL, BOOL, INT, FLOAT, STRING, STRING_NAME, DICTIONARY, ARRAY = 0, 1, 2, 3, 4, 21, 27, 28
PACKED_BYTES = 29
PACKED = {"i": (30, "<i"), "q": (31, "<q"), "f": (32, "<f"), "d": (33, "<d")}
PACKED_KINDS = {kind: (code, order) for code, (kind, order) in PACKED.items()}
ROWS_FORMAT = "rows"
ROWS_VERSION = 1
DEFLATE = "deflate"
ENCODE_FLAG_64 = 1 << 16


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


FIXED = {kind.KIND: kind for kind in (Vec2, Vec2i, Rect, Vec3, Vec3i, Vec4, Transform, Colour)}
FLAT = {kind.KIND: kind for kind in (Vec2s, Vec3s, Colours)}
NATIVE = (Name, Int, Fixed, Flat, Strings)
MAGIC = b"GCPF"
MODE_DEFLATE = 1
BLOCK = 1 << 20
LEVEL = 6
SUFFIX = ".var"

TWINNED = (
    "world.json", "heights.json", "ledges.json", "massifs.json", "sea_mask.json", "surface.json", "water.json",
    "edges.json.gz", "ways.json.gz", "people.json", "play_zones.json", "room_floors.json", "mouth_seats.json", "front_stairs.json",
    "rooms.json.gz",
)


def twin_name(name: str) -> str:
    """NAME.json / NAME.json.gz -> NAME.var: a trailing .gz, then a trailing .json, taken off (WorldPack.twin_of())."""
    base = os.path.basename(name)
    base = base[:-3] if base.endswith(".gz") else base
    base = base[:-5] if base.endswith(".json") else base
    return base + SUFFIX


def twin_path(path: str) -> str:
    return os.path.join(os.path.dirname(path), twin_name(path))


def _pad(data: bytes) -> bytes:
    return data + b"\0" * (-len(data) % 4)


def _encode(value, out: list, native: bool) -> None:
    if value is None:
        out.append(struct.pack("<I", NIL))
    elif value is True or value is False:
        out.append(struct.pack("<Ii", BOOL, 1 if value else 0))
    elif isinstance(value, Fixed):
        out.append(struct.pack("<I", value.KIND) + struct.pack(value.FORMAT, *value))
    elif isinstance(value, Flat):
        out.append(struct.pack("<II%df" % len(value), value.KIND, len(value) // value.WIDTH, *value))
    elif isinstance(value, Strings):
        out.append(struct.pack("<II", value.KIND, len(value)))
        for item in value:
            data = item.encode("utf-8") + b"\0"
            out.append(struct.pack("<I", len(data)))
            out.append(_pad(data))
    elif isinstance(value, Name):
        data = value.encode("utf-8")
        out.append(struct.pack("<II", STRING_NAME, len(data)))
        out.append(_pad(data))
    elif native and isinstance(value, int):
        if -(1 << 31) <= value < (1 << 31):
            out.append(struct.pack("<Ii", INT, value))
        else:
            out.append(struct.pack("<Iq", INT | ENCODE_FLAG_64, value))
    elif isinstance(value, (int, float)):
        number = float(value)
        try:
            single = struct.unpack("<f", struct.pack("<f", number))[0]
        except OverflowError:
            single = math.nan
        if single == number:
            out.append(struct.pack("<If", FLOAT, number))
        else:
            out.append(struct.pack("<Id", FLOAT | ENCODE_FLAG_64, number))
    elif isinstance(value, str):
        data = value.encode("utf-8")
        out.append(struct.pack("<II", STRING, len(data)))
        out.append(_pad(data))
    elif isinstance(value, dict):
        out.append(struct.pack("<II", DICTIONARY, len(value)))
        for key, item in value.items():
            _encode(key if isinstance(key, NATIVE) else str(key), out, native)
            _encode(item, out, native)
    elif isinstance(value, (list, tuple)):
        out.append(struct.pack("<II", ARRAY, len(value)))
        for item in value:
            _encode(item, out, native)
    elif isinstance(value, (bytes, bytearray)):
        out.append(struct.pack("<II", PACKED_BYTES, len(value)))
        out.append(_pad(bytes(value)))
    elif isinstance(value, array.array) and value.typecode in PACKED:
        kind, order = PACKED[value.typecode]
        out.append(struct.pack("<II", kind, len(value)))
        out.append(struct.pack("%s%d%s" % (order[0], len(value), order[1]), *value))
    else:
        raise TypeError(f"no Godot encoding for {type(value).__name__}")


def encode(value, native: bool = False) -> bytes:
    out: list = []
    _encode(value, out, native)
    return b"".join(out)


def json_parsed(value):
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


def rows_payload(head: dict, defaults: dict, tables: dict) -> bytes:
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
        for row in table["rows"]:
            data = encode(_sparse_row(row, base, nested, defaults), native=True)
            if packed:
                data = struct.pack("<I", len(data)) + zlib.compress(data, LEVEL)
            parts.append(data)
            at += len(data)
            starts.append(at)
        for key, number in table["keys"].items():
            if not 0 <= number < len(table["rows"]):
                raise ValueError("rows table %s: key %s names row %d of %d" % (name, key, number, len(table["rows"])))
        held[name] = {"index": dict(table["keys"]), "starts": starts, "bytes": b"".join(parts),
                      "defaults": table.get("defaults") or "", "nested": nested, "packed": packed}
    return encode({"format": ROWS_FORMAT, "version": ROWS_VERSION, "head": head, "defaults": defaults, "tables": held}, native=True)


def rows_file(head: dict, defaults: dict, tables: dict) -> bytes:
    payload = rows_payload(head, defaults, tables)
    return compressed_file(struct.pack("<I", len(payload)) + payload)


def compressed_file(payload: bytes) -> bytes:
    """FileAccess's compressed file (mode deflate) holding `payload`."""
    count = len(payload) // BLOCK + 1
    blocks = [zlib.compress(payload[i * BLOCK:(i + 1) * BLOCK], LEVEL) for i in range(count)]
    head = MAGIC + struct.pack("<III", MODE_DEFLATE, BLOCK, len(payload)) + b"".join(struct.pack("<I", len(b)) for b in blocks)
    return head + b"".join(blocks)


def file_bytes(value) -> bytes:
    """A twin's bytes: FileAccess.store_var(value) in a compressed file."""
    encoded = encode(value)
    return compressed_file(struct.pack("<I", len(encoded)) + encoded)


class NotDecoded(ValueError):
    pass


def decode(data: bytes):
    unpack = struct.unpack_from
    size = len(data)

    def text(at):
        (length,) = unpack("<I", data, at)
        end = at + 4 + length
        return data[at + 4:end].decode("utf-8"), end + (-length % 4)

    def value(at):
        (head,) = unpack("<I", data, at)
        kind, flags = head & 0xFF, head >> 16
        at += 4
        if kind == STRING:
            return text(at)
        if kind == STRING_NAME:
            made, end = text(at)
            return Name(made), end
        if kind == DICTIONARY:
            if flags:
                raise NotDecoded("a typed Dictionary at byte %d" % (at - 4))
            (count,) = unpack("<I", data, at)
            at += 4
            out = {}
            for _ in range(count & 0x7FFFFFFF):
                key, at = value(at)
                if not isinstance(key, (str, Fixed, int)) or isinstance(key, bool):
                    raise NotDecoded("a Dictionary key of kind %s at byte %d" % (type(key).__name__, at))
                out[key], at = value(at)
            return out, at
        if kind == ARRAY:
            if flags:
                raise NotDecoded("a typed Array at byte %d" % (at - 4))
            (count,) = unpack("<I", data, at)
            at += 4
            out = []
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


def read_file(path: str):
    with open(path, "rb") as handle:
        payload = payload_of(handle.read())
    (length,) = struct.unpack_from("<I", payload, 0)
    return decode(payload[4:4 + length])


def write_file(path: str, value) -> str:
    data = file_bytes(value)
    temp = path + ".tmp"
    with open(temp, "wb") as handle:
        handle.write(data)
    os.replace(temp, path)
    return path


def game_file(path: str, value) -> bytes:
    """The bytes of the file the game reads for the JSON file `path` holding `value`: a row file for a table of records (bake/game_rows.py
    FILES), else the value's twin."""
    from bake import game_rows
    name = os.path.basename(path)
    return game_rows.file_of(name, value) if name in game_rows.FILES else file_bytes(value)


def rows_document_file(doc: dict, packed: str = "") -> bytes:
    tables = {name: dict(table, rows=json_parsed(table["rows"]), packed=packed) for name, table in doc["tables"].items()}
    return rows_file(json_parsed(doc["head"]), json_parsed(doc["defaults"]), tables)


def json_value(path: str):
    """The value of the JSON file at `path`; a .gz one is unpacked (the plain one through bake/paths.py read_json, the one reader)."""
    if path.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    from bake import paths
    return paths.read_json(path)


def write_twin(path: str, value=None) -> str:
    """Writes the twin of the JSON file `path` (its value `value` when the caller has it, else read from `path`), beside it and
    renamed into place. Returns the twin's path."""
    if value is None:
        value = json_value(path)
    target = twin_path(path)
    data = game_file(path, value)
    temp = target + ".tmp"
    with open(temp, "wb") as handle:
        handle.write(data)
    os.replace(temp, target)
    return target


def twin_all(folder: str) -> list:
    """The twin of every TWINNED file `folder` holds; the twins written."""
    return [write_twin(os.path.join(folder, name)) for name in TWINNED if os.path.exists(os.path.join(folder, name))]


def twin_holds(path: str) -> bool:
    target = twin_path(path)
    if not os.path.exists(target):
        return False
    with open(target, "rb") as handle:
        return handle.read() == game_file(path, json_value(path))


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="verb", required=True)
    twin = sub.add_parser("twin")
    twin.add_argument("--all", action="store_true", help="the arguments are bake folders: twin every TWINNED file in each")
    twin.add_argument("paths", nargs="+")
    check = sub.add_parser("check")
    check.add_argument("paths", nargs="+")
    game = sub.add_parser("game")
    game.add_argument("name")
    game.add_argument("source")
    game.add_argument("target")
    rows = sub.add_parser("rows")
    rows.add_argument("--packed", action="store_true", help="every table's rows deflated one by one")
    rows.add_argument("source")
    rows.add_argument("target")
    args = parser.parse_args(argv)
    if args.verb == "game":
        with open(args.target + ".tmp", "wb") as handle:
            handle.write(game_file(args.name, json_value(args.source)))
        os.replace(args.target + ".tmp", args.target)
        print(args.target)
        return 0
    if args.verb == "rows":
        with open(args.target, "wb") as handle:
            handle.write(rows_document_file(json_value(args.source), DEFLATE if args.packed else ""))
        print(args.target)
        return 0
    if args.verb == "twin":
        for path in args.paths:
            for written in (twin_all(path) if args.all else [write_twin(path)]):
                print(written)
        return 0
    bad = [path for path in args.paths if not twin_holds(path)]
    for path in bad:
        print(f"{path}: its twin {twin_name(path)} is missing or stale (python3 -m bake.godot_variant twin {path})")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
