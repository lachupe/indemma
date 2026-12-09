"""Whether the layout the room steps decided on is the layout the game lays: the edge table's `world` rows (bake/edges/frames.py
world_moved(), made of the `layout_room` pieces: every room of the world's frame drawn off its MMapper cell, with its rectangle and storey)
against the baked layout's pieces in the store (bake/baked_layout.py, what the game's layout.var is exported from). A room whose two answers
differ had its edges, sides and room facts decided on a layout the game never draws. FOLDER's layout.var must be the export of the store's
pieces (bake/transform_layout.py exported()); of_folder() is None where it is not.

    python3 -m bake.tools.layout_pieces FOLDER [--map=SEED] [--store=P]
"""
from __future__ import annotations

import gzip
import json
import os
import sys

WORLD = ""
NEAR = 1e-3


def plain(value):
    if isinstance(value, list):
        return [plain(part) for part in value]
    if not isinstance(value, dict):
        return value
    kind = value.get("#")
    if kind == "d":
        return {key if isinstance(key, (str, int, float)) else tuple(key): held
                for key, held in zip(plain(value["k"]), plain(value["v"]))}
    if kind is not None:
        return plain(value["v"])
    return {key: plain(held) for key, held in value.items()}


class Laid:
    def __init__(self, document):
        layout = document["layout"]
        self.frames = plain(layout["frames"])["frame_of"]
        self.local = plain(layout["places"])["local"]
        rects = plain(layout["rects"])
        self.centres, self.sizes, self.realised = rects["centres"], rects["sizes"], rects["realised"]

    def frame_of(self, room):
        if room in self.realised:
            return self.realised[room]
        return self.frames.get(room, WORLD)

    def drawn(self, room, coord):
        cell = self.local.get(room, coord)
        centre = self.centres.get(room, cell[:2])
        size = self.sizes.get(room, (1.0, 1.0))
        return [centre[0] - size[0] / 2.0, centre[1] - size[1] / 2.0, size[0], size[1]], int(cell[2])


def differences(rows, laid, coords):
    found = []
    for room in sorted(coords, key=lambda key: (len(key), key)):
        row = rows.get(room)
        if laid.frame_of(room) != WORLD:
            if row is not None:
                found.append((room, "frame", WORLD, laid.frame_of(room)))
            continue
        rect, storey = laid.drawn(room, coords[room])
        if row is None:
            coord = coords[room]
            row = [coord[0] - 0.5, coord[1] - 0.5, 1.0, 1.0, coord[2]]
        if int(row[4]) != storey:
            found.append((room, "storey", int(row[4]), storey))
        elif any(abs(float(a) - float(b)) > NEAR for a, b in zip(row[:4], rect)):
            found.append((room, "rect", [float(part) for part in row[:4]], rect))
    return found


LAYOUT_FIELDS = ("frames", "places", "rects")


def of_folder(folder, map_path=None, store_file=None):
    from bake import baked_layout, paths, transform_layout
    from bake.room_facts.catalogue import Catalogue
    from bake.store import Store, store_path
    store = Store(store_file or store_path())
    try:
        with store.tx() as tx:
            if not transform_layout.exported(tx, folder):
                return None
            laid = Laid(baked_layout.read(tx, LAYOUT_FIELDS))
    finally:
        store.close()
    catalogue = Catalogue.read(map_path or paths.map_path())
    with gzip.open(os.path.join(folder, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        rows = json.load(handle)["world"]
    return differences(rows, laid, {room: record["coord"] for room, record in catalogue.rooms.items()})


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    map_path = next((arg.split("=", 1)[1] for arg in args if arg.startswith("--map=")), None)
    store_file = next((arg.split("=", 1)[1] for arg in args if arg.startswith("--store=")), None)
    folders = [arg for arg in args if not arg.startswith("--")]
    if len(folders) != 1:
        print(__doc__)
        return 2
    found = of_folder(folders[0], map_path, store_file)
    if found is None:
        print("layout_pieces: %s holds no layout.var exported from the store's pieces: not compared" % folders[0])
        return 2
    for room, what, piece, game in found:
        print("%s %s: the room steps %s, the game %s" % (room, what, piece, game))
    print("layout_pieces: %d rooms differ" % len(found))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
