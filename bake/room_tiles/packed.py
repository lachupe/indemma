from __future__ import annotations

import argparse
import sys

import numpy as np

from bake.room_tiles import kinds
from bake.shared import game_file
from bake.shared.dirty import ALL, Dirty
from bake.shared.store import Store, load, store_path
from bake.tiles import pack

STEP = "room_tiles_packed"


def floats(data, width):
    return np.frombuffer(bytes(data), np.float32).astype(float).reshape(-1, width)


def batch_of(row, material, index):
    out = {"room": index, "material": material, "points": floats(row["vertex"], 3), "normals": floats(row["normal"], 3),
           "triangles": np.frombuffer(bytes(row["index"]), np.int32).astype(np.int64).reshape(-1, 3)}
    if "uv2" in row:
        out["uvs2"] = floats(row["uv2"], 2)
    return out


def placement_groups(rows, index, names):
    out = []
    for row in rows:
        if not len(row["position"]):
            continue
        if row["kind"] not in names:
            names.append(row["kind"])
        if len(names) > 0xFFFF or row["own"] > 0xFFFF or row["extra"] > 0xFFFF:
            raise ValueError("a dressing group past 16 bits")
        out.append(dict(row, room=index, kind=names.index(row["kind"])))
    return out


def tile_bytes(rooms, read):
    materials, names, batches, records, groups = [], [], [], {}, []
    for index, (room, families) in enumerate(rooms):
        if index >= pack.NO_ROOM:
            raise ValueError("a tile with more rooms than 16 bits hold")
        slots = [b""] * len(kinds.FAMILIES)
        if "ground" in families:
            ground = game_file.decode(read(kinds.GROUND, room))
            slots[0] = bytes(ground["record"])
            for row in ground["batches"]:
                if row["key"] not in materials:
                    materials.append(row["key"])
                batches.append(batch_of(row, materials.index(row["key"]), index))
        for k, kit in enumerate(kinds.KITS):
            if "trees." + kit in families:
                trees = game_file.decode(read(kinds.TREES, "%s|%s" % (room, kit)))
                slots[1 + k] = bytes(trees["record"])
                groups += placement_groups(trees["rows"], index, names)
        records[index] = game_file.encode(slots, native=True)
    sections = {pack.KEYS: pack.pack_keys(materials, names), pack.GEOMETRY: pack.pack_geometry(batches, records)}
    if groups:
        sections[pack.PLACEMENTS] = pack.pack_placements(groups)
    raw = pack.pack_tile(sections)
    return kinds.tile_value(len(raw), pack.compress(raw))


def run(store, say=print):
    d = Dirty(STEP, [kinds.IN, kinds.GROUND, kinds.TREES], store=store, own_line=True)
    try:
        if d.skip:
            say("room tiles packed: nothing changed")
            return 0
        held = {key: load(value) for key, value in d.all_bytes(kinds.IN).items()}
        rooms, tiles = {}, {}
        for key, value in held.items():
            room, family = key.split("|", 1)
            rooms.setdefault(room, (kinds.tile_key(value), set()))[1].add(family)
        for room, (tile, _) in rooms.items():
            tiles.setdefault(tile, []).append(room)
        was = {room: load(value)["tile"] for room, value in d.all_bytes(kinds.TILE_OF).items()}
        if d.keys(kinds.IN) is ALL:
            touched = set(rooms) | set(was)
            stale = set(d.held(kinds.TILE)) - set(tiles)
        else:
            touched = {key.split("|", 1)[0] for kind in (kinds.IN, kinds.GROUND, kinds.TREES) for key in d.keys(kind)}
            stale = set()
        todo = {rooms[room][0] for room in touched if room in rooms} | {was[room] for room in touched if room in was} | stale
        for tile in sorted(todo):
            members = sorted(tiles.get(tile, []), key=int)
            if not members:
                d.remove(kinds.TILE, tile)
                continue
            d.put(kinds.TILE, tile, tile_bytes([(room, rooms[room][1]) for room in members], d.get_bytes))
            for index, room in enumerate(members):
                d.put(kinds.TILE_OF, room, {"tile": tile, "index": index})
        for room in touched:
            if room not in rooms and room in was:
                d.remove(kinds.TILE_OF, room)
        counts = d.done()
        say("room tiles packed: %d tiles of %d rooms redone; %d changed, %d the same, %d removed" % (
            len(todo), len(touched), counts.get("changed", 0), counts.get("same", 0), counts.get("removed", 0)))
        return len(todo)
    finally:
        d.close()


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.room_tiles.packed",
                                     description="The room tiles' tiles from the produced rooms' pieces, only where a room changed (8tp).")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
