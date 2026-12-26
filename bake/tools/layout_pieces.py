"""Whether the layout the room steps decided on is the layout the game lays: the edge table's `world` rows (bake/edges/frames.py
world_moved(), made of the `layout_room` pieces: every room of the world's frame drawn off its MMapper cell, with its rectangle and storey)
against the baked layout's pieces in the store; and for a room in a nested space the layout step 8s placed the ways on (its `seat` pieces):
the space it is in, its rectangle and storey there, and where and how large that space stands in the world.

    python3 -m bake.tools.layout_pieces FOLDER [--map=SEED] [--store=P]
"""
from __future__ import annotations

import gzip
import json
import os
import sys

WORLD = ""
NEAR = 1e-3


class Laid:
    def __init__(self, document):
        from bake.layout.baked_layout import plain
        layout = document["layout"]
        frames = plain(layout["frames"])
        self.frames, self.chain = frames["frame_of"], frames["chain"]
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

    def stands(self, frame):
        return list(self.chain.get(frame, ()))


def apart(ours, theirs):
    return len(ours) != len(theirs) or any(abs(float(a) - float(b)) > NEAR for a, b in zip(ours, theirs))


def nested_difference(room, coord, seated, laid):
    ours, theirs = seated.frame_of(room), laid.frame_of(room)
    if ours != theirs:
        return room, "frame", ours, theirs
    (rect, storey), (drawn, drawn_storey) = seated.drawn(room, coord), laid.drawn(room, coord)
    if storey != drawn_storey:
        return room, "storey", storey, drawn_storey
    if apart(rect, drawn):
        return room, "rect", rect, drawn
    if apart(seated.stands(ours), laid.stands(ours)):
        return room, "space", seated.stands(ours), laid.stands(ours)
    return None


def differences(rows, seated, laid, coords):
    found = []
    for room in sorted(coords, key=lambda key: (len(key), key)):
        row = rows.get(room)
        if laid.frame_of(room) != WORLD and row is not None:
            found.append((room, "frame", WORLD, laid.frame_of(room)))
            continue
        if laid.frame_of(room) != WORLD or seated.frame_of(room) != WORLD:
            nested = nested_difference(room, coords[room], seated, laid)
            if nested is not None:
                found.append(nested)
            continue
        rect, storey = laid.drawn(room, coords[room])
        if row is None:
            coord = coords[room]
            row = [coord[0] - 0.5, coord[1] - 0.5, 1.0, 1.0, coord[2]]
        if int(row[4]) != storey:
            found.append((room, "storey", int(row[4]), storey))
        elif apart(row[:4], rect):
            found.append((room, "rect", [float(part) for part in row[:4]], rect))
    return found


LAYOUT_FIELDS = ("frames", "places", "rects")


def of_folder(folder, map_path=None, store_file=None, edges=None, coords=None, store=None):
    from bake.layout import baked_layout, transform_layout
    from bake.shared import paths
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.shared.store import NoStore, Store, store_path
    owned = store is None
    if owned:
        try:
            store = Store(store_file or store_path(), create=False)
        except NoStore:
            return None
    try:
        tx = store.reader()
        if not transform_layout.exported(tx, folder):
            return None
        laid = Laid(baked_layout.read(tx, LAYOUT_FIELDS))
        seated = Laid(baked_layout.read(baked_layout.Staged(tx, baked_layout.SEAT), LAYOUT_FIELDS))
    finally:
        if owned:
            store.close()
    if coords is None:
        catalogue = Catalogue.read(map_path or paths.map_path())
        coords = {room: record["coord"] for room, record in catalogue.rooms.items()}
    if edges is None:
        with gzip.open(os.path.join(folder, "edges.json.gz"), "rt", encoding="utf-8") as handle:
            rows = json.load(handle)["world"]
    else:
        rows = edges["world"]
    return differences(rows, seated, laid, coords)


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
