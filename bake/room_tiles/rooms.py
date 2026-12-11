"""The room tiles store (data/world/room_tiles.bin): the room producer's output (src/shared/rooms/room_sink.gd RoomSink.to_dump(),
one JSON object a line) packed into TIL1 tiles of 8 x 8 cells of one frame and storey, read back by RoomTiles through TileStore."""
from __future__ import annotations

import base64
import json
import os
import sys

import numpy as np

from bake.shared import manifest
from bake.tiles import pack

CELLS = 8
PRODUCER = "src/shared/rooms/ground_producer.gd"
DRESSING = "src/shared/rooms/dressing_site.gd"


def code_stamp(root=manifest.PROJECT):
    """{file: sha256 of its bytes} of the producer's reach as the bake keys a Godot step (manifest.gd_files()): the game reads a stored
    room only while every one is unchanged."""
    return {rel: manifest.file_sha(os.path.join(root, rel)) for rel in manifest.gd_files(PRODUCER, DRESSING, root=root)}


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
    kinds = []
    header = {"tile": pack.TILE, "materials": materials, "kinds": kinds, "frames": {}, "rooms": {}, "code": code_stamp()}
    blob, at = [], 0
    for (frame, storey, cell), rooms in sorted(tiles.items()):
        batches, records, groups = [], {}, []
        for index, dump in enumerate(rooms):
            if index >= pack.NO_ROOM:
                raise ValueError("a tile with more rooms than 16 bits hold")
            drawn = [row for row in dump["batches"] if row.get("vertex") and row.get("index")]
            records[index] = {"id": dump["id"], "stamp": dump.get("stamp", ""), "batches": [{"part": b["part"], "record": b["record"]} for b in drawn]}
            if dump.get("dress"):
                records[index]["dress"] = {kit: {name: value for name, value in dressed.items() if name != "rows"} for kit, dressed in dump["dress"].items()}
                groups += placement_groups(dump["dress"], index, kinds)
            for row in drawn:
                if row["key"] not in materials:
                    materials.append(row["key"])
                batches.append(batch_of(row, materials.index(row["key"]), index))
            header["rooms"][str(dump["id"])] = [frame, int(storey), cell, index]
        sections = {pack.GEOMETRY: pack.pack_geometry(batches, records)}
        if groups:
            sections[pack.PLACEMENTS] = pack.pack_placements(groups)
        raw = pack.pack_tile(sections)
        packed = pack.compress(raw)
        header["frames"].setdefault(frame, {"storeys": {}})["storeys"].setdefault(storey, {})[cell] = [at, len(packed), len(raw)]
        blob.append(packed)
        at += len(packed)
    return header, blob


def placement_groups(dress, index, kinds):
    """The P groups of one room's dressing (DressingStore.dump(): per kit, its rows by "kit|plan|kind"), kinds indexed in `kinds`."""
    out = []
    for kit in sorted(dress):
        for row in dress[kit]["rows"]:
            if not row["position"]:
                continue
            if row["kind"] not in kinds:
                kinds.append(row["kind"])
            if len(kinds) > 0xFFFF or row["own"] > 0xFFFF or row["extra"] > 0xFFFF:
                raise ValueError("a dressing group past 16 bits")
            out.append(dict(row, room=index, kind=kinds.index(row["kind"])))
    return out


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
