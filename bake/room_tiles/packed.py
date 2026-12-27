from __future__ import annotations

import argparse
import array
import os
import sys

import numpy as np

from bake.room_tiles import kinds
from bake.shared import code_ran, game_file, piece_runner
from bake.shared.dirty import ALL, Dirty
from bake.shared.pool_size import workers_for
from bake.shared.store import Store, load, store_path
from bake.tiles import pack

STEP = "room_tiles_packed"
CHUNK = 16


@code_ran.memo(4, key=lambda path: (os.getpid(), path))
def _reader(path):
    return Store(path, create=False).reader()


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


def tile_bytes(rooms, read, preloads=None):
    materials, names, batches, records, groups = [], [], [], {}, []
    appearances = {}
    indexes = array.array("i", [-1]) * len(rooms)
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
                appearance = bytes(trees["appearance"])
                which = appearances.setdefault(appearance, len(appearances))
                if indexes[index] not in (-1, which):
                    raise ValueError(f"room {room}: dressing kits disagree on appearance")
                indexes[index] = which
                slots[1 + k] = bytes(trees["record"])
                groups += placement_groups(trees["rows"], index, names)
        demand = game_file.Strings()
        by_room = False
        if "props" in families:
            props = game_file.decode(read(kinds.PROPS, room))
            slots[kinds.FAMILIES.index("props")] = props["poses"]
            demand = props["demand"]
            by_room = demand is None or props.get("by_room", True)
        if preloads is not None:
            preloads[room] = None if by_room else list(demand)
        slots.append(demand)
        records[index] = game_file.encode(slots, native=True)
    if appearances:
        records[pack.NO_ROOM] = game_file.encode([indexes, [game_file.decode(item) for item in appearances]], native=True)
    sections = {pack.KEYS: pack.pack_keys(materials, names), pack.GEOMETRY: pack.pack_geometry(batches, records)}
    if groups:
        sections[pack.PLACEMENTS] = pack.pack_placements(groups)
    raw = pack.pack_tile(sections)
    return kinds.tile_value(len(raw), pack.compress(raw))


def room_row(d, room):
    tile, families, asks, overlay = None, [], set(), None
    for family in kinds.FAMILIES:
        raw = d.get_bytes(kinds.IN, room + "|" + family)
        if raw is None:
            continue
        row = load(raw)
        location = kinds.tile_key(row)
        if tile is not None and (tile != location or overlay != row["overlay"]):
            raise ValueError("room %s has inconsistent family locations or overlays" % room)
        tile, overlay = location, row["overlay"]
        families.append(family)
        asks.update(tuple(ask) for ask in row["asks"])
    if tile is None:
        return None
    return {"tile": tile, "families": families, "overlay": overlay, "asks": [list(ask) for ask in sorted(asks)]}


def changed_rooms(d):
    if d.keys(kinds.IN) is ALL:
        return {key.split("|", 1)[0] for key in d.held(kinds.IN)} | set(d.held(kinds.TILE_OF)), set()
    payloads = {key.split("|", 1)[0] for kind in kinds.PAYLOADS for key in d.keys(kind)}
    return {key.split("|", 1)[0] for key in d.keys(kinds.IN)} | payloads, payloads


def run(store, say=print):
    d = Dirty(STEP, [kinds.IN, *kinds.PAYLOADS], store=store, own_line=True)
    try:
        if kinds.forced():
            d.all = True
        if d.skip:
            say("room tiles packed: nothing changed")
            return 0
        touched, payloads = changed_rooms(d)
        rows, previous = {}, {}
        todo = set(d.held(kinds.TILE)) if d.all else set()
        for room in sorted(touched):
            old = d.get_bytes(kinds.TILE_OF, room)
            before = load(old) if old is not None else {}
            previous[room] = before
            now = room_row(d, room)
            if now is None:
                if before:
                    d.remove(kinds.TILE_OF, room)
                    todo.add(before["tile"])
                continue
            rows[room] = now
            if d.all or room in payloads or before.get("tile") != now["tile"] or before.get("families") != now["families"]:
                todo.add(now["tile"])
                if before:
                    todo.add(before["tile"])
            else:
                now["index"] = before["index"]
                if "preload" in before:
                    now["preload"] = before["preload"]
        if not d.all:
            for room in d.readers(kinds.TILE_OF, todo) - touched:
                rows[room] = previous[room] = load(d.get_bytes(kinds.TILE_OF, room))
        tiles = {tile: [] for tile in todo}
        for room, row in rows.items():
            if row["tile"] in todo:
                tiles[row["tile"]].append(room)
        work = []
        for tile, members in sorted(tiles.items()):
            if not members:
                d.remove(kinds.TILE, tile)
                continue
            members.sort(key=int)
            work.append((tile, [(room, rows[room]["families"]) for room in members]))
            for index, room in enumerate(members):
                rows[room] = dict(rows[room], index=index)
        if work:
            parent = os.getpid()
            path = store.path

            def _pack(item):
                tile, spec = item
                read = d.get_bytes if os.getpid() == parent else _reader(path).get_bytes
                preloads = {}
                blob = tile_bytes(spec, read, preloads)
                return tile, blob, preloads

            workers = workers_for(STEP, len(work)) if len(work) >= piece_runner.MIN_KEYS else 1
            for tile, blob, preloads in piece_runner.imap(_pack, work, workers, step=STEP, chunk=CHUNK):
                for room, names in preloads.items():
                    rows[room]["preload"] = names
                d.put(kinds.TILE, tile, blob)
        for room, row in rows.items():
            if previous[room] != row:
                d.put(kinds.TILE_OF, room, row)
        counts = d.done(indexes={kinds.TILE_OF: lambda row: (row["tile"],)})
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
