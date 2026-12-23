#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import json
import os
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]

import house_drawers  # noqa: E402

from bake.room_rules.side_records import house_type  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

COMPASS = ("west", "north", "east", "south")
DOOR, IN_VIEW, ROOFED, ALONE = "door on open ground", "seen, no door on open ground", "room of a roofed place", "alone in its place"
PLAIN, CROWN, JOINS, INSIDE, NO_HOUSE, UNDECIDED, FAMILY = "plain house", "town plan", "part of a house", "inside only", "no house", "undecided", "other people's parts"
MANNISH = ("mannish", "unknown", "dunlending", "numenorean")


def view_of(world, room):
    return str(world.drawn_in.get(room) or world.frame_of.get(room) or "")


class Views:
    def __init__(self, world):
        self.world = world
        self.rooms = collections.defaultdict(set)
        for room in world.rooms:
            self.rooms[view_of(world, room)].add(room)
        self.building = {room: key for key, cluster in world.clusters.items() for room in cluster["rooms"]}

    def of(self, rooms):
        held, here = set(rooms), view_of(self.world, rooms[0])
        ways = {to for room in rooms for side, way in self.world.rooms[room]["exits"].items() if side in COMPASS for to in way.get("targets") or ()}
        beside = {room for room in self.rooms[here] - held if self.world.rooms[room]["sky"] == "open"}
        if ways & beside:
            return DOOR
        if beside:
            return IN_VIEW
        return ROOFED if any(room in self.building for room in self.rooms[here] - held) else ALONE


def gets(said, terrains, seen, people, town):
    if people not in MANNISH:
        return FAMILY
    if not house_type.is_house(said, terrains):
        return NO_HOUSE
    if seen in (ROOFED, ALONE):
        return INSIDE
    if seen == IN_VIEW and (said.type == house_type.ROOM or said.room_of):
        return JOINS
    if said.type in (house_type.ROOM, house_type.UNDECIDED):
        return UNDECIDED
    return CROWN if town else PLAIN


def typed(world):
    views = Views(world)
    keys = {str(room.id): room.key for room in map_seed.read_cached(store_paths.map_path()).rooms}
    out = []
    for row in house_drawers.roofs(world):
        if row["drawer"] != "roof_older":
            continue
        rooms = [room for room in row["rooms"] if room in world.rooms]
        said = house_type.type_of([world.words(room) for room in rooms], row["ruined"], [keys.get(room, "") for room in rooms])
        seen = views.of(rooms)
        terrains = [world.rooms[room]["floor_terrain"] for room in rooms]
        town = (world.spaces.get(row["frame"]) or {}).get("icon") == "town"
        out.append({"place": rooms[0], "rooms": rooms, "names": [world.words(room)[0] for room in rooms], "frame": row["frame"], "people": row["people"],
                    "type": said.type, "kind": house_type.kind_of(said), "by": said.by, "word": said.word, "seen": seen, "gets": gets(said, terrains, seen, row["people"], town)})
    return out


def crossed(rows, down, across):
    count = collections.Counter((row[down], row[across]) for row in rows)
    heads = [name for name, _ in collections.Counter(row[across] for row in rows).most_common()]
    lines = ["| %s | %s | all |" % (down, " | ".join(heads)), "|---|" + "---:|" * (len(heads) + 1)]
    for name, total in collections.Counter(row[down] for row in rows).most_common():
        lines.append("| %s | %s | %d |" % (name, " | ".join(str(count[name, head] or "") for head in heads), total))
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description="What kind of house each place on the old roofs is by its words, and what it gets")
    parser.add_argument("--root", default=house_drawers.ROOT)
    parser.add_argument("--json", metavar="FILE", help="write every row")
    parser.add_argument("--list", metavar="GETS", help="print the places that get this")
    args = parser.parse_args()
    rows = typed(house_drawers.Baked(args.root))
    print("%d places\n" % len(rows))
    for down, across in (("gets", "people"), ("gets", "seen"), ("type", "gets"), ("by", "gets")):
        print(crossed(rows, down, across) + "\n")
    for row in rows:
        if row["gets"] == args.list:
            print("%s | %s | %s | %s | %s | %s" % (row["place"], " / ".join(row["names"]), row["people"], row["type"], row["word"], row["seen"]))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump(rows, handle, indent=1)


if __name__ == "__main__":
    main()
