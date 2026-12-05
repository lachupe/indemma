"""The MMapper XML map (moved verbatim from tools/world_bake.py; world_bake re-exports read_map and default_map)."""
from __future__ import annotations

import os
from typing import NamedTuple
import xml.etree.ElementTree as ET

from bake.common import PROJECT


class MapExit(NamedTuple):
    """One exit of a room: its direction word, the texts of its <to>, <exitflag> and <doorflag> children (raw, None when empty)
    and the door's name."""
    dir: str | None
    to: tuple
    flags: tuple
    doorflags: tuple
    doorname: str | None


class MapRoom(NamedTuple):
    """One <room> of the map, every field as the file has it (strings, '' when absent; flag lists raw)."""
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
    """The rooms of one MMapper XML map, in file order, parsed once per process (rooms_of(path)). Iterating gives MapRoom;
    each tool shapes its own view from them and never opens the XML itself (tests/test_mapxml.py forbids that)."""

    def __init__(self, rooms):
        self.rooms = tuple(rooms)

    def __iter__(self):
        return iter(self.rooms)

    def __len__(self):
        return len(self.rooms)


def _parse(path):
    rooms = []
    for _, element in ET.iterparse(path):
        if element.tag != "room":
            continue
        coord = element.find("coord")
        text = element.findtext
        exits = tuple(
            MapExit(e.get("dir"), tuple(t.text for t in e.findall("to")), tuple(f.text for f in e.findall("exitflag")),
                    tuple(f.text for f in e.findall("doorflag")), e.get("doorname"))
            for e in element.findall("exit"))
        rooms.append(MapRoom(
            element.get("id"), element.get("name") or "", element.get("server_id") or "", text("terrain") or "",
            int(coord.get("x")), int(coord.get("y")), int(coord.get("z")), text("area") or "",
            text("description") or "", text("contents") or "", text("note") or "", text("light") or "",
            text("align") or "", text("portable") or "", text("ridable") or "", text("sundeath") or "",
            tuple(f.text for f in element.findall("loadflag")), tuple(f.text for f in element.findall("mobflag")), exits))
        element.clear()
    return MapRooms(rooms)


_PARSED = {}


def rooms_of(path):
    """The MapRooms of `path`, parsed on the first call and kept for the process (keyed by file, size and mtime)."""
    path = os.fspath(path)
    stat = os.stat(path)
    key = (os.path.realpath(path), stat.st_size, stat.st_mtime_ns)
    if key not in _PARSED:
        _PARSED.clear()
        _PARSED[key] = _parse(path)
    return _PARSED[key]


def corrected_exits(path):
    """The map's exits as corrected (FIX.927): (exits_of {room id: [(direction, [to], [raw flags])]} without the dropped and transferred
    exits, {room id: [transfer rows]}, {(room id, direction)} faces kept as doors, [report]), the table's rows applied by
    exit_rule.corrections() with this map's keys (bake/keys.py resolver(): `mume:` by server id, `mm:` only on a map of the
    shipped lineage). Made once a parse. read_map() and bake/ingest.py ask it: the one corrected-exits step of the bake."""
    from bake import exit_rule, keys
    parsed = rooms_of(path)
    cache = _CORRECTED.get(id(parsed))
    if cache is not None and cache[0] is parsed:
        return cache[1]
    raw = {r.id: [(e.dir, list(e.to), list(e.flags)) for e in r.exits] for r in parsed}
    resolve = keys.resolver({int(r.id): {"server": r.server} for r in parsed if str(r.id).isdigit()})

    def room_of(key):
        found = resolve(key)
        return None if found is None else str(found)
    actions, reports = exit_rule.corrections(exit_rule.read_corrections(), raw, room_of)
    exits, transfers, kept = exit_rule.corrected(raw, actions)
    _CORRECTED.clear()
    _CORRECTED[id(parsed)] = (parsed, (exits, transfers, kept, reports))
    return exits, transfers, kept, reports


_CORRECTED = {}


def hidden_ways(rooms, kept=frozenset()):
    """{(room id, direction)} of the HIDDEN ways among MapRooms `rooms`: an exit flagged HIDDEN (exit or door flag), and the way back of it, since
    the map often flags only one face (the crack: 8438 north, not 8439 south). The one reading of "this way is hidden" for the gems' rules.
    A HIDDEN of a DOOR that is no door (exit_rule.door_face(), FIX.928: a DOOR on one face of a two-way side, 6919 west) hides nothing."""
    from bake import exit_rule, vocab
    back = vocab.opposite(6)
    rooms = list(rooms)
    by_id = {r.id: r for r in rooms}
    doors = exit_rule.door_faces({r.id: [(e.dir, list(e.to), list(e.flags)) for e in r.exits] for r in rooms}, kept)
    out = set()
    for r in rooms:
        for e in r.exits:
            if "HIDDEN" not in e.flags and "HIDDEN" not in e.doorflags:
                continue
            if exit_rule.DOOR in e.flags and (r.id, e.dir) not in doors:
                continue
            out.add((r.id, e.dir))
            for t in e.to:
                far = by_id.get(t)
                if far is not None and e.dir in back and any(x.dir == back[e.dir] and r.id in x.to for x in far.exits):
                    out.add((t, back[e.dir]))
    return out


def read_map(path):
    """Every room of an MMapper XML map: name, terrain, cell, area, exits (a DOOR that is no door taken off: exit_rule.finish_doors()), its
    HIDDEN ways' directions (hidden_ways()) and description (the bake's view)."""
    from bake import exit_rule
    parsed = rooms_of(path)
    # The map's exits as the corrections table has them (FIX.927), then a door needs both faces of a two-way side, a one-way's its own
    # (FIX.928) but where the table keeps it: exit_rule's, as MapCatalogue reads it.
    corrected, transfers, kept, _reports = corrected_exits(path)
    exits = exit_rule.finish_doors(corrected, kept)
    hidden = {}
    for room, direction in hidden_ways(parsed, kept):
        if any(row[0] == direction for row in exits.get(room) or ()):
            hidden.setdefault(room, []).append(direction)
    return {r.id: {
        "name": r.name, "server": r.server, "terrain": r.terrain, "x": r.x, "y": r.y, "z": r.z, "area": r.area,
        "exits": exits[r.id], "hidden": sorted(hidden.get(r.id, ())), "transfers": transfers.get(r.id, []),
        "desc": r.desc, "sundeath": r.sundeath, "loadflags": list(r.loadflags)} for r in parsed}


RAW_TEXT = ("area", "terrain", "description", "contents", "note")


def raw_rooms(path):
    """The map as written, for the piece store's ingest (bake/ingest.py; the seed of the exits review, FABLE-REVIEW.md section 3):
    ({map id: room}, {map id: [exit]}). A room: map_id, server_id, name, x, y, z, its plain text children of RAW_TEXT once each, every
    other attribute as "@name" and every other child under `more` {tag: [text, or [text, attributes]]}. An exit: dir, to (the <to>
    texts in order), flags (<exitflag> in order), door_flags, door_name, and anything else under `more`. Nothing interpreted:
    no synthetic EXIT, `unknown` and NO_EXIT exits kept."""
    rooms, exits = {}, {}
    for _, el in ET.iterparse(path):
        if el.tag != "room":
            continue
        rid = el.get("id")
        row = {"map_id": int(rid), "server_id": el.get("server_id") or "", "name": el.get("name") or ""}
        for k, v in el.attrib.items():
            if k not in ("id", "server_id", "name"):
                row["@" + k] = v
        more, ways = {}, []
        for c in el:
            if c.tag == "coord":
                row["x"], row["y"], row["z"] = int(c.get("x")), int(c.get("y")), int(c.get("z"))
                extra = {k: v for k, v in c.attrib.items() if k not in ("x", "y", "z")}
                if extra:
                    more.setdefault("coord", []).append(extra)
            elif c.tag == "exit":
                e = {"dir": c.get("dir"), "to": [], "flags": [], "door_flags": [], "door_name": c.get("doorname")}
                rest = {}
                for k, v in c.attrib.items():
                    if k not in ("dir", "doorname"):
                        rest["@" + k] = v
                for x in c:
                    if x.tag == "to":
                        e["to"].append(x.text or "")
                    elif x.tag == "exitflag":
                        e["flags"].append(x.text or "")
                    elif x.tag == "doorflag":
                        e["door_flags"].append(x.text or "")
                    else:
                        rest.setdefault(x.tag, []).append([x.text or "", dict(x.attrib)] if x.attrib else x.text or "")
                if rest:
                    e["more"] = rest
                ways.append(e)
            elif c.tag in RAW_TEXT and c.tag not in row and not c.attrib:
                row[c.tag] = c.text or ""
            else:
                more.setdefault(c.tag, []).append([c.text or "", dict(c.attrib)] if c.attrib else c.text or "")
        if more:
            row["more"] = more
        rooms[int(rid)] = row
        exits[int(rid)] = ways
        el.clear()
    return rooms, exits


def read_pandora(path):
    """The rooms of a Pandora map (a different file than the MMapper export: <room region= x= y= z=>), by Pandora id."""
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
    """The map ./run.sh loads: MUME_MAP in the environment, else map.conf's default, the store's current map
    (tools/store_paths.py map_path(), S1)."""
    from bake import paths as store_paths
    return store_paths.map_path()
