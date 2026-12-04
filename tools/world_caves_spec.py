#!/usr/bin/env python3
"""The caves laid on the world's open land as instances: a place_by_hand spec (FEAT.212 plan step 2; the user, 2026-11-25: "no kit walls in
the open world"; 2026-11-10: "default instance; underground always").

A cave room of the world (no frame in the edge table: a cavern or a tunnel, or a room MMapper calls INDOORS whose name says cave, its sky
underground) drew its sides in the cave kit on the open land, and its open neighbours' sides faced it in that kit. Each such room, with the
world cave rooms it is joined to by a way, becomes one cave instance: its front the first way out to a room of the open land (by room id, then
north, east, south, west, up, down), as the Bear Den (MAPEDIT.106) and Cave 20680. A death trap stays in the world: a fall is drawn as a drop into
a cavern on the land (FEAT.91), and an instance would erase its chasm; a group holding one is left whole.

  tools/world_caves_spec.py --rooms=ID,ID... [--map=MAP] [--edges=data/world/edges.json.gz] [--out=tools/place_by_hand/world_caves.json]

`--rooms`: the rooms to look at (a census's, by today's map ids). Prints what it made and what it left, and why."""
from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import rooms as shell_rooms  # noqa: E402

WAYS = ("north", "east", "south", "west", "up", "down")
# Rooms the world holds under rock that are no cave by their words (judged 2026-11-25 with the Coordinator: "real caves become cave instances;
# the rest go by their own kind"): a group holding one is left to its own kind, by the server id that outlasts a map export.
NOT_CAVES = {
    "Beneath the Fortress": "a fortress's old stone room with carvings: the building's inside",
    "The Chief's Cache": "an earthen cellar under the thieves' tent, a ladder up: the tent's inside (houses)",
    "Wellinghall": "Treebeard's hall, a bay dug into the rock wall: the ents' own place",
    "Dugout Room in the Brambles": "partly dug, a bramble roof: a dugout house (houses)",
    "Cobwebbed Tube": "a web tunnel up in the trees: no rock",
    "Huge, Rotten Trunk": "inside a fallen trunk: no rock",
    "Under an Overhang": "the open mountain side under an overhang: open land",
    "A Musty Food Cellar": "a food cellar: a building's inside (houses)",
    "Root Cellar": "a root cellar under a home: the home's inside (houses)",
}
# Rooms whose words make them a shaft in the land, not a cave: an instance of their own entered at a shaft's head (the icon "shaft", as Foothills
# 518's mine shaft), not a cave mouth (the Coordinator, 2026-11-25: "shaft/crevice = a drop in the land").
SHAFTS = {"Bottom of the Well": "the bottom of a deep well, its walls slick and unclimbable"}
# Of those, the ones that are the open land itself: a hand sky "open" (the Coordinator, 2026-11-25), so their sides are the land's.
OPEN_LAND = ("Under an Overhang",)
CAVE_TERRAIN = ("CAVERN", "TUNNEL")


def read_map(path):
    """{id: {name, terrain, flags, exits: {dir: to}}} of the MMapper map."""
    out = {}
    text = open(path, encoding="utf-8").read()
    for m in re.finditer(r'<room id="(\d+)"([^>]*)>(.*?)</room>', text, re.S):
        attrs, body = m.group(2), m.group(3)
        named = re.search(r'name="([^"]*)"', attrs)
        server = re.search(r'server_id="(\d+)"', attrs)
        terrain = re.search(r"<terrain>(\w+)</terrain>", body)
        exits = {d: t for d, t in re.findall(r'<exit dir="(\w+)"[^>]*>\s*<to>(\d+)</to>', body)}
        out[m.group(1)] = {"name": named.group(1) if named else "", "server": server.group(1) if server else "", "terrain": terrain.group(1) if terrain else "", "body": body, "exits": exits}
    return out


# An INDOORS room is a cave by its name only (MasonryRule.INDOOR_CAVE, src/shared/map/masonry_rule.gd: the owner of who draws a room, FIX.816;
# this tool reads the raw export and lists candidates, the bake asks the owner's record).
INDOOR_CAVE = re.compile(r"\b(caves?|caverns?|grotto|grot|tunnels?|burrows?|den|lair|hole|pits?|mines?|hollow|chasm|crevice|fissure|cleft|warrens?"
                         r"|delvings?|passages?|excavations?|shafts?|crawlway)\b", re.I)


def is_cave(room) -> bool:
    return room["terrain"] in CAVE_TERRAIN or room["terrain"] == "INDOORS" and bool(INDOOR_CAVE.search(room["name"]))


def is_trap(room) -> bool:
    return "DEATHTRAP" in room["body"]


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "cave"


def make(rooms, wanted, framed):
    """(spaces, left) for the world cave rooms among `wanted` and their joined world cave rooms."""
    seen, spaces, left = set(), {}, []
    for start in sorted(wanted, key=int):
        if start in seen or start not in rooms or start in framed or not is_cave(rooms[start]):
            continue
        group, todo = set(), [start]
        while todo:
            k = todo.pop()
            if k in group:
                continue
            group.add(k)
            for to in rooms[k]["exits"].values():
                if to in rooms and to not in framed and is_cave(rooms[to]):
                    todo.append(to)
            for other, r in rooms.items():        # a way into the group from a joined cave room (one-way ways)
                if other not in group and other not in framed and is_cave(r) and k in r["exits"].values():
                    todo.append(other)
        seen |= group
        members = sorted(group, key=int)
        traps = [k for k in members if is_trap(rooms[k])]
        kinds = sorted({rooms[k]["name"] for k in members} & set(NOT_CAVES))
        if kinds:
            left.append((members, "no cave by its words: " + "; ".join("%s, %s" % (n, NOT_CAVES[n]) for n in kinds)))
            continue
        if traps:
            left.append((members, "a death trap's fall stays on the land: %s" % ", ".join(traps)))
            continue
        front = front_of(rooms, group, members, framed)
        if not front:
            left.append((members, "no way out to the open land"))
            continue
        name = rooms[members[0]]["name"]
        key = "space:%s-%s" % (slug(name), members[0])
        shaft = any(rooms[k]["name"] in SHAFTS for k in members)
        spaces[key] = {"name": name, "rooms": ["map:%s" % k for k in members], "display": "instance", "icon": "shaft" if shaft else "cave",
                       "kind": "shaft" if shaft else "cave",
                       "origin": "hand", "front": "map:%s %s" % front,
                       "evidence": ("FEAT.212 step 2 (the user, 2026-11-25: \"no kit walls in the open world\"; 2026-11-10: \"default instance; "
                                    "underground always\"): %s laid on the world's open land, its sides in the cave kit, is a cave instance of its "
                                    "own entered from %s (%s), drawn by the cave shell (tools/world_caves_spec.py). Undo: drop this line")
                                   % (", ".join("%s %s" % (k, rooms[k]["name"]) for k in members), front[0], rooms[front[0]]["name"])}
    return spaces, left


def front_of(rooms, group, members, framed):
    """The way in of a cave group: (room of the open land, its way) whose exit leads INTO the group, the first by room id, then
    north, east, south, west, up, down. A way out is not a way in: 17874 Bottom of the Well leaves west to 2122 Forgotten Trail by
    a one-way exit, but is entered by 2123 Thinker's Hill down, and 2122 east leads to 2123 (the reversed way out made the front
    "2122 east", which the layout warned leads into none of its rooms). Only a group no open room leads into takes the reverse of
    its first way out to the open land."""
    for other in sorted(rooms, key=int):
        r = rooms[other]
        if other in group or other in framed or is_cave(r):
            continue
        for way in WAYS:
            if r["exits"].get(way) in group:
                return (other, way)
    for k in members:
        for way in WAYS:
            to = rooms[k]["exits"].get(way)
            if to and to not in group and to in rooms and to not in framed and not is_cave(rooms[to]):
                return (to, {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}[way])
    return None


def open_rooms(rooms, left):
    """The room lines giving the rooms of a left group that is the open land (OPEN_LAND) a hand sky "open"."""
    lines = []
    for members, _why in left:
        if any(rooms[k]["name"] in OPEN_LAND for k in members):
            for k in members:
                lines.append({"room": "map:%s" % k, "frame": "", "fields": {"sky": "open"},
                              "evidence": ("FEAT.212 step 2 (the Coordinator, 2026-11-25): %s %s, the open mountain side under an overhang (its words: \"the "
                                           "hostile mountain to the north ... shelters you\"), is the open land: its sky open, its sides the land's, no cave "
                                           "kit (tools/world_caves_spec.py). Undo: drop this line") % (k, rooms[k]["name"])})
    return lines


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--rooms", required=True)
    ap.add_argument("--map", default=None)
    ap.add_argument("--edges", default="data/world/edges.json.gz")
    ap.add_argument("--out", default="tools/place_by_hand/world_caves.json")
    args = ap.parse_args()
    rooms = read_map(args.map or shell_rooms.default_map())
    with gzip.open(args.edges, "rt") as handle:
        framed = {r for f in json.load(handle)["frames"].values() for r in f["rooms"]}
    from bake import hand_layers          # a room a hand's space already holds (Cave 20680) is that space's
    for space in (hand_layers.read("layout").get("spaces") or {}).values():
        if isinstance(space, dict) and space.get("state") != "rejected":
            for key in space.get("rooms", []):      # "map:ID" or the stable "mume:SERVER_ID"
                kind, _, value = str(key).partition(":")
                framed |= {value} if kind == "map" else {k for k, r in rooms.items() if r["server"] == value}
    spaces, left = make(rooms, [r.strip() for r in args.rooms.split(",") if r.strip()], framed)
    spec = {"name": "world-caves", "who": "the user, 2026-11-25 (via the Coordinator: no kit walls in the open world; FEAT.212 step 2, A)",
            "queries": [], "rooms": open_rooms(rooms, left), "spaces": spaces,
            "watch": sorted({int(k[4:]) for s in spaces.values() for k in s["rooms"]})}
    spec["watch"] = sorted(set(spec["watch"]) | {int(r["room"][4:]) for r in spec["rooms"]})
    with open(args.out, "w", encoding="utf-8") as handle:
        handle.write(json.dumps(spec, indent=1, ensure_ascii=False) + "\n")
    print("made %d spaces (%d rooms) -> %s" % (len(spaces), sum(len(s["rooms"]) for s in spaces.values()), args.out))
    for members, why in left:
        print("left: %s: %s" % (",".join(members), why))


if __name__ == "__main__":
    main()
