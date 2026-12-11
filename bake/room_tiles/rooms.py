"""The room tiles store (data/world/room_tiles.bin): the room producer's output (src/shared/rooms/room_sink.gd RoomSink.to_dump(),
one JSON object a line) packed into TIL1 tiles of 8 x 8 cells of one frame and storey, read back by RoomTiles through TileStore."""
from __future__ import annotations

import base64
import hashlib
import json
import os
import re
import sys

import numpy as np

from bake import manifest
from bake.tiles import pack

CELLS = 8
PRODUCER = "src/shared/rooms/ground_producer.gd"


def script_reach(entry, root=manifest.PROJECT):
    """The scripts `entry` names, by class name, extends and preload, at every level (what RoomTiles checks against the store's stamp)."""
    classes = manifest._gd_classes(root)
    seen, stack = {entry}, [entry]
    while stack:
        rel = stack.pop()
        with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        code = manifest._gd_strip(text, False)
        named = {classes[word] for word in set(re.findall(r"\b[A-Za-z_]\w+\b", code)) if word in classes}
        named |= set(manifest._GD_LOAD.findall(manifest._gd_strip(text, True)))
        named |= set(manifest._GD_EXTENDS.findall(manifest._gd_strip(text, True)))
        for other in sorted(named):
            if other.endswith(".gd") and other not in seen and os.path.isfile(os.path.join(root, other)):
                seen.add(other)
                stack.append(other)
    return sorted(seen)


def code_stamp(root=manifest.PROJECT):
    """{script: sha256 of its bytes} of the producer's reach: the game reads a stored room only while every one is unchanged."""
    out = {}
    for rel in script_reach(PRODUCER, root):
        with open(os.path.join(root, rel), "rb") as handle:
            out[rel] = hashlib.sha256(handle.read()).hexdigest()
    return out


def _floats(text, width):
    return np.frombuffer(base64.b64decode(text), np.float32).astype(float).reshape(-1, width)


def batch_of(row, material, room):
    out = {"room": room, "material": material, "points": _floats(row["vertex"], 3), "normals": _floats(row["normal"], 3),
           "triangles": np.frombuffer(base64.b64decode(row["index"]), np.int32).astype(np.int64).reshape(-1, 3)}
    if "uv2" in row:
        out["uvs2"] = _floats(row["uv2"], 2)
    return out


def tile_of(dump):
    x, y = dump["cell"]
    return str(dump["frame"]), str(int(dump["storey"])), "%d,%d" % (x // CELLS, y // CELLS)


def pack_rooms(dumps):
    """(header, [packed tile bytes]) of every room in `dumps`."""
    materials, tiles = [], {}
    for dump in sorted(dumps, key=lambda d: str(d["id"])):
        tiles.setdefault(tile_of(dump), []).append(dump)
    header = {"tile": pack.TILE, "materials": materials, "frames": {}, "rooms": {}, "code": code_stamp()}
    blob, at = [], 0
    for (frame, storey, cell), rooms in sorted(tiles.items()):
        batches, records = [], {}
        for index, dump in enumerate(rooms):
            if index >= pack.NO_ROOM:
                raise ValueError("a tile with more rooms than 16 bits hold")
            drawn = [row for row in dump["batches"] if row.get("vertex") and row.get("index")]
            records[index] = {"id": dump["id"], "stamp": dump.get("stamp", ""), "batches": [{"part": b["part"], "record": b["record"]} for b in drawn]}
            for row in drawn:
                if row["key"] not in materials:
                    materials.append(row["key"])
                batches.append(batch_of(row, materials.index(row["key"]), index))
            header["rooms"][str(dump["id"])] = [frame, int(storey), cell, index]
        raw = pack.pack_tile({pack.GEOMETRY: pack.pack_geometry(batches, records)})
        packed = pack.compress(raw)
        header["frames"].setdefault(frame, {"storeys": {}})["storeys"].setdefault(storey, {})[cell] = [at, len(packed), len(raw)]
        blob.append(packed)
        at += len(packed)
    return header, blob


def read_dumps(*paths):
    out = []
    for path in paths:
        with open(path, encoding="utf-8") as handle:
            out += [json.loads(line) for line in handle if line.strip()]
    return out


def main(argv):
    source, target = argv[1], argv[2]
    header, blob = pack_rooms(read_dumps(source))
    pack.write_store(target, header, blob)
    print("room tiles: %d rooms, %d tiles, %d materials" % (len(header["rooms"]), len(blob), len(header["materials"])))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
