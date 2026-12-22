"""map.var, the map seed as the game's packed room table (step 8m, PERF.168): the columns RoomTable.pack() names
(src/shared/map/room_table.gd), with the hash of the seed it was made of in its head, so a checkout whose seed was edited reads the text."""
from __future__ import annotations

import argparse
import array
import hashlib
import os
import struct
import sys

from bake.layout_py import map_catalogue
from bake.shared import exit_rule, game_file, godot_bytes, paths
from bake.shared.common import PROJECT

OUT = "map.var"
FORMAT = "room_table"
VERSION = 1
LONG_KEYS = ("description", "contents", "note")
NONE = -1


class Shared:
    def __init__(self):
        self.numbers, self.items = {}, []

    def number(self, key, make):
        if key not in self.numbers:
            self.numbers[key] = len(self.items)
            self.items.append(make())
        return self.numbers[key]


def seed_hash(folder):
    hashing = hashlib.sha256()
    names = [map_catalogue.MAP_FILE]
    if os.path.isfile(os.path.join(folder, map_catalogue.MARKERS_FILE)):
        names.append(map_catalogue.MARKERS_FILE)
    rooms = os.path.join(folder, map_catalogue.ROOMS_FOLDER)
    names += [map_catalogue.ROOMS_FOLDER + "/" + name for name in sorted(os.listdir(rooms)) if name.endswith(".txt")]
    for name in names:
        with open(os.path.join(folder, name), "rb") as handle:
            map_catalogue._hash_file(hashing, name, handle.read())
    return hashing.hexdigest()


def frozen(fields):
    return tuple((key, tuple(held)) for key, held in fields.items())


def shape_of(entry):
    shape = {"door_name": entry["door_name"], "flags": entry["flags"], "door_flags": entry["door_flags"], "fields": entry["fields"]}
    if entry.get(exit_rule.MAP_DOOR):
        shape[exit_rule.MAP_DOOR] = True
    return shape


def shape_key(shape):
    return (shape["door_name"], tuple(shape["flags"]), tuple(shape["door_flags"]), frozen(shape["fields"]), exit_rule.MAP_DOOR in shape)


def packed(rooms):
    numbers = {rid: number for number, rid in enumerate(rooms)}
    names, texts, records, shapes, sets, absent = Shared(), Shared(), Shared(), Shared(), Shared(), Shared()
    places, name_of, record_of, set_of, first_target, targets, text_of = [], [], [], [], [], [], []
    for room in rooms.values():
        places.extend(room["map_position_enu"])
        name_of.append(names.number(room["name"], lambda: room["name"]))
        long, short = [NONE] * len(LONG_KEYS), {}
        for key, held in room["fields"].items():
            if key in LONG_KEYS and len(held) == 1:
                long[LONG_KEYS.index(key)] = texts.number(held[0], lambda: held[0].encode("utf-8"))
            else:
                short[key] = held
        told = room["attributes"].get("fingerprint", "")
        text_of.extend(long + [texts.number(told, lambda: told.encode("utf-8")) if told else NONE])
        record_of.append(records.number(frozen(short), lambda: short))
        first_target.append(len(targets))
        ways = []
        for direction, entry in room["exits"].items():
            shape = shape_of(entry)
            ways.append((direction, shapes.number(shape_key(shape), lambda: shape), len(entry["outgoing"])))
            for target in entry["outgoing"]:
                targets.append(numbers[target] if target in numbers else -absent.number(target, lambda: target) - 1)
        set_of.append(sets.number(tuple(ways), lambda: ways))
    starts = [0]
    for text in texts.items:
        starts.append(starts[-1] + len(text))
    ints = lambda items: array.array("i", items)
    return {"ids": game_file.Strings(rooms), "servers": game_file.Strings(room["server_id"] for room in rooms.values()),
            "places": game_file.Vec3s(places), "names": game_file.Strings(names.items), "name_of": ints(name_of),
            "records": records.items, "record_of": ints(record_of), "shapes": shapes.items,
            "set_ways": [game_file.Strings(way[0] for way in ways) for ways in sets.items],
            "set_shapes": [ints(way[1] for way in ways) for ways in sets.items],
            "set_counts": [ints(way[2] for way in ways) for ways in sets.items],
            "set_of": ints(set_of), "first_target": ints(first_target), "targets": ints(targets),
            "absent": game_file.Strings(absent.items), "text_bytes": b"".join(texts.items), "text_starts": ints(starts),
            "text_of": ints(text_of)}


def marker_of(marker):
    return {key: game_file.Vec3(*value) if key in ("at", "to") else value for key, value in marker.items()}


def table_of(folder, project):
    seed = seed_hash(folder)
    catalogue = map_catalogue.Catalogue(project)
    catalogue.load_map(folder)
    if seed_hash(folder) != seed:
        raise RuntimeError("%s changed while it was read: run step 8m again" % folder)
    return {"format": FORMAT, "version": VERSION, "seed": seed, "map_version": catalogue.xml_version,
            "markers": [marker_of(marker) for marker in catalogue.markers]}, packed(catalogue.rooms)


def bytes_of(values):
    encoded = [game_file.encode(value, native=True) for value in values]
    return godot_bytes.compressed_file(b"".join(struct.pack("<I", len(value)) + value for value in encoded))


def file_of(folder, project):
    return bytes_of(table_of(folder, project))


def read_file(path):
    with open(path, "rb") as handle:
        payload = game_file.payload_of(handle.read())
    values, at = [], 0
    while at < len(payload):
        (length,) = struct.unpack_from("<I", payload, at)
        values.append(game_file.decode(payload[at + 4:at + 4 + length]))
        at += 4 + length
    return values


def export(folder, out_folder, project, say=print):
    out = os.path.join(out_folder, OUT)
    data = file_of(folder, project)
    if os.path.isfile(out):
        with open(out, "rb") as handle:
            if handle.read() == data:
                say("map table: %s is the seed's already" % out)
                return False
    godot_bytes.write_file(out, data)
    say("map table: %.1f MB -> %s" % (len(data) / 1e6, out))
    return True


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.rooms.map_table",
                                     description="map.var, the map seed as the game's packed room table (8m).")
    parser.add_argument("--map", default=paths.map_path())
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    export(args.map, args.out, PROJECT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
