"""The world pack's one writer of Godot-binary twins (FEAT.519, ADR 0262): a JSON bake output's value in Godot's binary
Variant encoding, so the game reads it with FileAccess.get_var() instead of parsing JSON.

    python3 -m bake.godot_variant twin FILE...       write each FILE's twin beside it (FILE a .json or .json.gz)
    python3 -m bake.godot_variant twin --all DIR     every file of TWINNED that DIR holds (a one-off conversion of a bake folder)
    python3 -m bake.godot_variant missing DIR...     the twins DIR lacks or holds older than their JSON (store pull, worktree setup)
    python3 -m bake.godot_variant check FILE...      exit 1 where a FILE's twin is missing or is not FILE's value now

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
import gzip
import json
import math
import os
import struct
import sys
import zlib

# Godot 4's Variant::Type numbers (core/variant/variant.h).
NIL, BOOL, INT, FLOAT, STRING, DICTIONARY, ARRAY = 0, 1, 2, 3, 4, 27, 28
ENCODE_FLAG_64 = 1 << 16
MAGIC = b"GCPF"
MODE_DEFLATE = 1
BLOCK = 1 << 20
LEVEL = 6
SUFFIX = ".var"

# The bake outputs the game reads, by the JSON's name: each gets a twin wherever it is finalised (bake/manifest.py OUTPUTS
# lists the twins as outputs of the world pack). The order is no meaning.
TWINNED = (
    "world.json", "heights.json", "ledges.json", "massifs.json", "sea_mask.json", "surface.json", "water.json",
    "edges.json.gz", "ways.json.gz", "people.json", "play_zones.json", "room_floors.json", "mouth_seats.json", "front_stairs.json",
    "rooms.json.gz", "layout.json",
)
# Not twinned: found_land.json (the found tool, a Godot step, writes it after the bake and a local found refresh writes it again: a
# twin would go stale between; 0.2 MB). The hand's and the play's files beside the bake's (exits.json, features.json.gz,
# room_notes.json.gz, map_lineage.json, rule_settings.json) are no bake outputs.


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


def _encode(value, out: list) -> None:
    if value is None:
        out.append(struct.pack("<I", NIL))
    elif value is True or value is False:
        out.append(struct.pack("<Ii", BOOL, 1 if value else 0))
    elif isinstance(value, (int, float)):
        number = float(value)
        # As marshalls.cpp: 32 bits where float(d) == d, else ENCODE_FLAG_64 (a NaN or a number past float's range too).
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
            _encode(str(key), out)
            _encode(item, out)
    elif isinstance(value, (list, tuple)):
        out.append(struct.pack("<II", ARRAY, len(value)))
        for item in value:
            _encode(item, out)
    else:
        raise TypeError(f"no Godot encoding for {type(value).__name__}")


def encode(value) -> bytes:
    """var_to_bytes(value) as Godot writes it, for a value json.load gives (numbers as FLOAT)."""
    out: list = []
    _encode(value, out)
    return b"".join(out)


def compressed_file(payload: bytes) -> bytes:
    """FileAccess's compressed file (mode deflate) holding `payload`."""
    count = len(payload) // BLOCK + 1    # as FileAccessCompressed: one block more than whole blocks, the last maybe empty
    blocks = [zlib.compress(payload[i * BLOCK:(i + 1) * BLOCK], LEVEL) for i in range(count)]
    head = MAGIC + struct.pack("<III", MODE_DEFLATE, BLOCK, len(payload)) + b"".join(struct.pack("<I", len(b)) for b in blocks)
    return head + b"".join(blocks)


def file_bytes(value) -> bytes:
    """A twin's bytes: FileAccess.store_var(value) in a compressed file."""
    encoded = encode(value)
    return compressed_file(struct.pack("<I", len(encoded)) + encoded)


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
    data = file_bytes(value)
    temp = target + ".tmp"
    with open(temp, "wb") as handle:
        handle.write(data)
    os.replace(temp, target)
    return target


def twin_all(folder: str) -> list:
    """The twin of every TWINNED file `folder` holds; the twins written."""
    return [write_twin(os.path.join(folder, name)) for name in TWINNED if os.path.exists(os.path.join(folder, name))]


def write_missing(folder: str) -> list:
    """The twins `folder` lacks, or holds older than their JSON (a world pack pulled from before the twins, or a JSON written again
    by a tool), written; the twins written. tools/store.sh pull and tools/worktree_setup.sh run it on data/world."""
    written = []
    for name in TWINNED:
        path = os.path.join(folder, name)
        if not os.path.isfile(path):
            continue
        target = twin_path(path)
        if not os.path.isfile(target) or os.path.getmtime(target) < os.path.getmtime(path):
            written.append(write_twin(path))
    return written


def twin_holds(path: str) -> bool:
    target = twin_path(path)
    if not os.path.exists(target):
        return False
    with open(target, "rb") as handle:
        return handle.read() == file_bytes(json_value(path))


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="verb", required=True)
    twin = sub.add_parser("twin")
    twin.add_argument("--all", action="store_true", help="the arguments are bake folders: twin every TWINNED file in each")
    twin.add_argument("paths", nargs="+")
    missing = sub.add_parser("missing", help="write the twins FOLDER lacks or holds older than their JSON")
    missing.add_argument("folders", nargs="+")
    check = sub.add_parser("check")
    check.add_argument("paths", nargs="+")
    args = parser.parse_args(argv)
    if args.verb == "twin":
        for path in args.paths:
            for written in (twin_all(path) if args.all else [write_twin(path)]):
                print(written)
        return 0
    if args.verb == "missing":
        for folder in args.folders:
            for written in write_missing(folder):
                print(written)
        return 0
    bad = [path for path in args.paths if not twin_holds(path)]
    for path in bad:
        print(f"{path}: its twin {twin_name(path)} is missing or stale (python3 -m bake.godot_variant twin {path})")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
