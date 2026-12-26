from __future__ import annotations

import os
from typing import NamedTuple
import xml.etree.ElementTree as ET

from bake.shared.common import PROJECT
from bake.shared import code_ran


class MapExit(NamedTuple):
    dir: str | None
    to: tuple
    flags: tuple
    doorflags: tuple
    doorname: str | None


class MapRoom(NamedTuple):
    id: str
    name: str
    server: str
    terrain: str
    x: int
    y: int
    z: int
    area: str
    desc: str
    contents: str
    note: str
    light: str
    align: str
    portable: str
    ridable: str
    sundeath: str
    loadflags: tuple
    mobflags: tuple
    exits: tuple


class MapRooms:

    def __init__(self, rooms):
        self.rooms = tuple(rooms)

    def __iter__(self):
        return iter(self.rooms)

    def __len__(self):
        return len(self.rooms)


def _views(seed):
    from bake.shared import exit_rule
    doors = exit_rule.seed_doors(seed.rooms)
    rooms = []
    for r in seed.rooms:
        text = {}
        rid_str = ""
        name = ""
        coord = None
        loadflags = []
        mobflags = []
        raw_exits = []
        for tag, value in r.items:
            if tag == "id":
                rid_str = value
            elif tag == "name":
                name = value
            elif tag == "coord":
                coord = value
            elif tag == "exit":
                raw_exits.append(value)
            elif tag == "loadflag":
                loadflags.append(value)
                text.setdefault(tag, value)
            elif tag == "mobflag":
                mobflags.append(value)
                text.setdefault(tag, value)
            elif tag != "fingerprint":
                text.setdefault(tag, value)
        rid = int(rid_str)
        x, y, z = (int(n) for n in coord.split(" "))
        exits = []
        for e in raw_exits:
            to, flags, door_flags, door_name = [], [], [], None
            for t, v in e.items:
                if t == "to":
                    to.append(v)
                elif t == "exitflag":
                    flags.append(v)
                elif t == "doorflag":
                    door_flags.append(v)
                elif t == "doorname" and door_name is None:
                    door_name = v
            exits.append(MapExit(e.dir, tuple(to), tuple(exit_rule.without_door(doors, rid, e.dir, flags)), tuple(door_flags), door_name))
        rooms.append(MapRoom(
            rid_str, name, r.server, text.get("terrain", ""), x, y, z, text.get("area", ""),
            text.get("description", ""), text.get("contents", ""), text.get("note", ""), text.get("light", ""),
            text.get("align", ""), text.get("portable", ""), text.get("ridable", ""), text.get("sundeath", ""),
            tuple(loadflags), tuple(mobflags), tuple(exits)))
    return MapRooms(rooms)


@code_ran.memo(1, key=lambda seed: id(seed))
def _rooms_of_seed(seed):
    return _views(seed)


def rooms_of(path):
    from bake.shared import map_seed
    return _rooms_of_seed(map_seed.read_cached(path))


def hidden_ways(rooms):
    from bake.shared import exit_rule, vocab
    back = vocab.opposite(6)
    rooms = list(rooms)
    by_id = {r.id: r for r in rooms}
    out = set()
    for r in rooms:
        for e in r.exits:
            if "HIDDEN" not in e.flags and not ("HIDDEN" in e.doorflags and exit_rule.DOOR in e.flags):
                continue
            out.add((r.id, e.dir))
            for t in e.to:
                far = by_id.get(t)
                if far is not None and e.dir in back and any(x.dir == back[e.dir] and r.id in x.to for x in far.exits):
                    out.add((t, back[e.dir]))
    return out


def read_map(path):
    parsed = rooms_of(path)
    hidden = {}
    for room, direction in hidden_ways(parsed):
        hidden.setdefault(room, []).append(direction)
    return {r.id: {
        "name": r.name, "server": r.server, "terrain": r.terrain, "x": r.x, "y": r.y, "z": r.z, "area": r.area,
        "exits": [(e.dir, list(e.to), list(e.flags)) for e in r.exits], "hidden": sorted(hidden.get(r.id, ())),
        "desc": r.desc, "sundeath": r.sundeath, "loadflags": list(r.loadflags)} for r in parsed}


RAW_TEXT = ("area", "terrain", "description", "contents", "note")


def raw_rooms(path):
    from bake.shared import map_seed
    rooms, exits = {}, {}
    for r in map_seed.read_cached(path).rooms:
        row = {"map_id": r.id, "server_id": r.server, "name": r.first("name", "")}
        more = {}
        for tag, value in r.items:
            if tag in ("id", "name"):
                continue
            if tag == "fingerprint":
                row["@" + tag] = value
            elif tag == "coord":
                row["x"], row["y"], row["z"] = r.coord()
            elif tag == "exit":
                continue
            elif tag in RAW_TEXT and tag not in row:
                row[tag] = value
            else:
                more.setdefault(tag, []).append(value)
        if more:
            row["more"] = more
        rooms[r.id] = row
        exits[r.id] = [dict({"dir": e.dir, "to": list(e.to), "flags": list(e.flags), "door_flags": list(e.door_flags),
                             "door_name": e.door_name}, **({"more": e.fields()} if e.fields() else {})) for e in r.exits]
    return rooms, exits


def read_pandora(path):
    rooms = {}
    for _, el in ET.iterparse(path):
        if el.tag != 'room':
            continue
        exits = {}
        for e in el.findall('exits/exit'):
            t = e.get('to') or ''
            exits[e.get('dir')] = int(t) if t.lstrip('-').isdigit() and int(t) > 0 else None
        rooms[int(el.get('id'))] = dict(
            name=el.findtext('roomname') or '', desc=el.findtext('desc') or '', region=el.get('region') or '',
            terrain=el.get('terrain') or '', x=int(el.get('x')), y=int(el.get('y')), z=int(el.get('z')), ex=exits)
        el.clear()
    return rooms


def default_map():
    from bake.shared import paths as store_paths
    return store_paths.map_path()
