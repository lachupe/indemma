"""The map seed as the room rules read it: MapCatalogue's reading of a seed folder (src/shared/map/map_catalogue.gd), with no
Discovery (the bake knows every exit)."""
from __future__ import annotations

from bake.shared import exit_rule, keys as keys_mod, map_seed
from bake.room_rules.room_facts.reads import Tracked, TrackedCells, room_token, touch, unread

SIDES = ("west", "north", "east", "south")
DIRECTIONS = ("west", "north", "east", "south", "up", "down")
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}
OFFSETS = ((-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0))
CITY_MIN = 30
STREET = "street"
SEED_EXIT_TAGS = ("door_kept",)


def room_of(room, doors):
    fields = {}
    for tag, value in room.fields():
        fields.setdefault(tag, []).append(value)
    exits = {}
    for e in room.exits:
        kept = {}
        for tag, value in e.items:
            if tag in SEED_EXIT_TAGS:
                kept.setdefault(tag, []).append(str(value))
        raw = [f.strip() for f in e.flags]
        flags = exit_rule.without_door(doors, room.id, e.dir, raw)
        exits[e.dir] = {"outgoing": [t.strip() for t in e.to], "door_name": e.door_name or "",
                        "flags": exit_rule.finish_flags(flags), "door_flags": [f.strip() for f in e.door_flags],
                        "fields": kept, "attributes": dict({"dir": e.dir}, **({} if e.door_name is None else {"doorname": e.door_name}))}
        if flags is not raw:
            exits[e.dir][exit_rule.MAP_DOOR] = True
    return {"room_id": str(room.id), "server_id": room.server, "name": room.first("name", "") or "", "fields": fields, "exits": exits,
            "coord": room.coord(), "key": room.key}


class Catalogue:
    def __init__(self, rooms):
        self.rooms = Tracked(rooms)
        self.server_ids = {r["server_id"]: i for i, r in rooms.items() if r["server_id"]}
        cells = {}
        for i, r in rooms.items():
            cells.setdefault(r["coord"], []).append(i)
        self.cells = TrackedCells(cells)
        self.keys = {i: r["key"] for i, r in rooms.items()}
        self.ids = {r["key"]: i for i, r in rooms.items()}
        self._streets = None
        self._lineage = None
        self.discovery = None

    @classmethod
    def read(cls, folder):
        seed = map_seed.read_cached(folder)
        doors = exit_rule.seed_doors(seed.rooms)
        return cls({str(r.id): room_of(r, doors) for r in sorted(seed.rooms, key=lambda r: r.id)})

    def field(self, rid, key, fallback=""):
        return str(self.rooms[rid]["fields"].get(key, [fallback])[0])

    def name(self, rid):
        return self.rooms[rid]["name"] if rid in self.rooms else ""

    def exits_of(self, rid):
        if rid not in self.rooms:
            return {}
        return self.rooms[rid]["exits"] if self.discovery is None else self.discovery.exits(self, rid)

    def targets(self, rid, direction):
        return self.entry_targets(self.rooms[rid]["exits"].get(direction, {}))

    def entry_targets(self, entry):
        if "EXIT" not in entry.get("flags", ()):
            return []
        return [t for t in entry.get("outgoing", ()) if t in self.rooms]

    def deathtrap(self, rid):
        return "DEATHTRAP" in self.rooms.get(rid, {}).get("fields", {}).get("loadflag", [])

    def drawn(self, rid):
        return rid in self.rooms and not self.deathtrap(rid)

    def lineage_state(self):
        if self._lineage is None:
            mm = {int(i): {"server": r["server_id"]} for i, r in self.rooms.items()}
            self._lineage = keys_mod.lineage(mm)[0]
        return self._lineage

    def room_of_key(self, key, own=False):
        if key.startswith(keys_mod.SERVER_PREFIX):
            return self.server_ids.get(key[len(keys_mod.SERVER_PREFIX):], "")
        if key.startswith(keys_mod.LINEAGE_PREFIX):
            if not own and self.lineage_state() != "same":
                return ""
            number = key[len(keys_mod.LINEAGE_PREFIX):]
            return number if number in self.rooms else ""
        return key if key in self.rooms else ""

    def streets(self):
        if self._streets is None:
            self._streets = unread(self._make_streets)
        return self._streets

    def city_street(self, rid):
        touch(room_token(STREET, rid))
        return rid in self.streets()

    def _make_streets(self):
        near = {}
        for i in self.rooms:
            if self.field(i, "terrain") != "CITY":
                continue
            for direction in self.rooms[i]["exits"]:
                for t in self.targets(i, direction):
                    if t != i and self.field(t, "terrain") == "CITY":
                        near.setdefault(i, {})[t] = True
                        near.setdefault(t, {})[i] = True
        out, seen = set(), set()
        for start in self.rooms:
            if start in seen or self.field(start, "terrain") != "CITY":
                continue
            group = [start]
            seen.add(start)
            at = 0
            while at < len(group):
                for n in near.get(group[at], {}):
                    if n not in seen:
                        seen.add(n)
                        group.append(n)
                at += 1
            if len(group) >= CITY_MIN:
                out.update(group)
        return out
