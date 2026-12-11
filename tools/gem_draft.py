#!/usr/bin/env python3
"""A draft gems_hand.json row with its exit table filled from the map (FEAT.348; docs/tasks/sockets/design.md, section 3.1).

    python3 tools/gem_draft.py ROOM_ID... [--place=atop|on|away] [--cells=W,H | --cells=X,Y;X,Y] [--gem=room_model] [--map=FILE]
                               [--space=SPACE] [--kit=orc-camp|dunlending-village]

ROOM_IDs are the map's own room ids (as tickets and found.json name rooms) or server ids ("mume:<id>"). Prints one JSON row: `rooms`, `cells`, `turn: auto` and `exits`, one
entry per way that crosses between the gem's rooms and the rest of the map (the outside room's key when it has the exit, else the gem
room's), with `side` the side the way arrives at (bake/socket_fit.arriving_side()), `way` / `size` / `leaf` guessed from the door name and
flags (a gate or portcullis word: gate; another name or door flag: door; none: opening; up/down: stair; CLIMB flag: climb). The piece or
space, the reason, the author and the date stay to write. For `away` rooms (an instance front entered from them) the gem has no room to
cross into: with --space, the space's ways in (found.json portals) are the table and its footprint the cells; without it only
their doors are proposed.

Sockets S3: the row is whole: `turn: auto`, `scale: auto` (a piece gem) or `size: auto` and `told` (a composed one), `main` on the space's front
exit. With --kit NAME (bake/sockets/gem_layout.py KITS) it is a composed gem: the kit's `enclosure` (a palisade ring), its `parts` (which pieces and
how many; the bake places them, gem_layout.lay_parts()) and its told size; an exit with a door is a gate (large, double) and one without an
opening (none). The tool then prints the parts as the layout would place them (gates at the middle of their sides) and, where
tools/gem_fit.py exists and a baked world is in data/world, the dry fit's verdict.
"""
import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # the project, for the package bake
from bake.shared import exit_rule  # noqa: E402
from bake.shared import mapxml  # noqa: E402
from bake.sockets import gem_layout  # noqa: E402
from bake.sockets.socket_fit import arriving_side  # noqa: E402

GATE_WORDS = re.compile(r"\b(gates?|gateway|portcullis|portcullises)\b", re.I)
PORTCULLIS = re.compile(r"portcullis", re.I)
FOUND = os.path.join(os.path.dirname(HERE), "data", "overlays", "found.json")


def guess_way(direction, doorname, doorflags, flags):
    """(way, size, leaf) for an exit: its door name and flags (the map's raw words) say what stands in it."""
    if "CLIMB" in flags:
        return "climb", "small", "none"
    has_door = bool(doorname) or bool(doorflags) or "DOOR" in flags     # (the map's exit flags carry DOOR; its door flags say more)
    if direction in ("up", "down") and not has_door:
        return "stair", "small", "none"
    if not has_door:
        return "opening", "small", "none"
    if doorname and PORTCULLIS.search(doorname):
        return "gate", "large", "portcullis"
    if doorname and GATE_WORDS.search(doorname):
        return "gate", "large", "double"
    return "door", "small", "single"


def draft(rooms, members, place="atop", cells=None, gem="room_model", server=None, ways_into=None, kit=None, front=None, space=None):
    """The draft row. `rooms` {map room id: [(direction, [target ids], flags, doorflags, doorname)]}; `members` the gem's room ids; `server`
    {map id: server id} for the row's `mume:` keys (none: the ids as given); `ways_into` the keys "<room> <direction>" of the ways into an
    AWAY gem's space (found.json's portals): with them those ways are the table, without them the away rooms' doors. `kit` a
    gem_layout.KITS name (a composed gem: ring gates for doors, openings for the rest), `front` the key of the main exit (the space's
    front), `space` the space's name."""
    server = server or {}
    members = [str(m) for m in members]
    inside = set(members) if place in ("on", "atop") else set()
    ways, exits = {}, []
    for room in sorted(rooms, key=int):
        for direction, targets, flags, doorflags, doorname in rooms[room]:
            if not exit_rule.is_exit(flags):
                continue
            for target in targets:
                if place == "away":
                    if ways_into is not None:
                        if "%s %s" % (room, direction) in ways_into:
                            ways.setdefault(frozenset((room, "away:" + direction)), (room, direction, flags, doorflags, doorname))
                    elif room in members and (doorname or doorflags):
                        ways.setdefault(frozenset((room, "away:" + direction)), (room, direction, flags, doorflags, doorname))
                elif (room in inside) != (target in inside):
                    way = frozenset((room, target))
                    # the outside room's own exit into the gem is the key; the gem room's exit out only when the outside has none
                    if way not in ways or (room not in inside and ways[way][0] in inside):
                        ways[way] = (room, direction, flags, doorflags, doorname)
    for way in sorted(ways, key=lambda w: sorted(w)):
        room, direction, flags, doorflags, doorname = ways[way]
        kind, size, leaf = guess_way(direction, doorname, doorflags, flags)
        if kit and kind in ("door", "gate"):
            kind, size, leaf = "gate", "large", "portcullis" if leaf == "portcullis" else "double"     # a ring's gate
        elif kit and kind == "opening":
            size = "large"
        entry = {"key": "%s %s" % (room, direction), "side": arriving_side(direction, room in inside), "way": kind, "size": size, "leaf": leaf}
        if front is not None and entry["key"] == front:
            entry["main"] = True
        exits.append(entry)
    name = space.split(":", 1)[1] if space else "draft"
    row = {"id": "gem.%s" % name, "socket": "land", "gem": gem, "rooms": {"mume:%s" % server.get(m, m): place for m in members},
           "cells": cells or [1, 1], "exits": exits, "turn": "auto", "base": "pad", "share": "auto"}
    if space:
        row["space"] = space
    if kit:
        preset = gem_layout.KITS[kit]
        row.update(model="composed:%s" % name, kit=kit, size="auto", told=preset["told"], replaces=["sides"],
                   enclosure=dict(preset["enclosure"]), parts=[dict(p) for p in preset["parts"]])
    else:
        row["scale"] = "auto"
    row.update(reason="TODO", author="TODO", made="TODO")
    return row


def preview(row):
    """The kit layout of a drafted composed row at its told size (gates at the middle of the sides its exits arrive at), before a bake."""
    parts, faults = gem_layout.expand(row.get("parts"), row.get("drop"), row.get("add"))
    gates, front = gem_layout.gates_from_table(row.get("exits"), 0.0)
    told = float(row.get("told") or 12.0)
    out = gem_layout.lay_parts(row["id"], (told, told), gates, front, parts, row)
    out["faults"] = faults + out["faults"]
    return out


def fit_verdict(row):
    """tools/gem_fit.py's dry fit of `row` on the last baked world, as text; None without gem_fit or a baked world."""
    try:
        import gem_fit
    except ImportError:
        return None
    if not gem_fit.world_ready():
        return None
    rooms, id_of = gem_fit.load_rooms()
    return "\n".join(gem_fit.render(r) for r in gem_fit.dry_fit([row], rooms, id_of))


def map_view(path):
    """The map's rooms as draft() reads them, by the map's own ids, and {map id: server id}."""
    parsed = mapxml.rooms_of(path)
    ids = {r.id for r in parsed}
    view = {str(r.id): [(e.dir, [str(t) for t in e.to if t in ids], e.flags, e.doorflags, e.doorname) for e in r.exits] for r in parsed}
    return view, {str(r.id): str(r.server) for r in parsed if r.server}


def space_ways(space, path=FOUND):
    """The keys of the ways into a space, its footprint cells and its front's key, from found.json (`bake.inputs.spaces[space].portals`, `footprint`,
    `front`)."""
    with open(path, encoding="utf-8") as handle:
        entry = (json.load(handle).get("bake") or {}).get("spaces", {}).get(space)
    if not entry:
        sys.exit("gem_draft.py: no space %s in %s" % (space, path))
    return {p["key"] for p in entry.get("portals") or ()}, [[c[0], c[1]] for c in entry.get("footprint") or ()], entry.get("front")


def cells_of(text):
    if not text:
        return None
    if ";" in text:
        return [[int(v) for v in pair.split(",")] for pair in text.split(";")]
    return [int(v) for v in text.split(",")]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("rooms", nargs="+")
    ap.add_argument("--place", default="atop", choices=("atop", "on", "away"))
    ap.add_argument("--cells", default="")
    ap.add_argument("--gem", default="room_model")
    ap.add_argument("--map", default="")
    ap.add_argument("--space", default="", help="an away gem's space (found.json): its ways in are the table, its footprint the cells")
    ap.add_argument("--kit", default="", choices=("",) + tuple(sorted(gem_layout.KITS)), help="a composed gem from a kit preset")
    a = ap.parse_args(argv)
    view, server = map_view(a.map or mapxml.default_map())
    by_server = {s: m for m, s in server.items()}
    a.rooms = [by_server.get(r[5:] if r.startswith("mume:") else r, r) if r not in view else r for r in a.rooms]
    unknown = [r for r in a.rooms if r not in view]
    if unknown:
        sys.exit("gem_draft.py: not on the map: %s" % ", ".join(unknown))
    ways_into, cells, front = None, cells_of(a.cells), None
    if a.space:
        ways_into, footprint, front = space_ways(a.space)
        cells = cells or footprint
    row = draft(view, a.rooms, a.place, cells, a.gem, server, ways_into, a.kit or None, front, a.space or None)
    print(json.dumps(row, indent=1))
    if a.kit:
        laid = preview(row)
        print("layout at the told size %.1f:" % row["told"], file=sys.stderr)
        for p in laid["parts"]:
            print("  %-40s at %s turn %s" % (p["piece"], p["at"], p["turn"]), file=sys.stderr)
        for name in laid["dropped"]:
            print("  %-40s left out: no place" % name, file=sys.stderr)
        for f in laid["faults"]:
            print("  hint %(hint)s %(part)s: %(detail)s" % f, file=sys.stderr)
    verdict = fit_verdict(row)
    print(verdict if verdict is not None else "gem_fit: not run (no tools/gem_fit.py or no baked world)", file=sys.stderr)


if __name__ == "__main__":
    main()
