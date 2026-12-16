"""Layer 1 of the layout: the map seed read as MapCatalogue.load_map() reads it (src/shared/map/map_catalogue.gd, map_seed.gd), the
seed's text parsed by bake/shared/map_seed.py, its rooms in the catalogue's shape; then WayRecords.mark_laid() and the catalogue's own
layout (MapLayout.new, GroundChoice.of)."""
from __future__ import annotations

import hashlib
import math
import os

from bake.layout_py import edge_doors, godot_math as gm, map_layout
from bake.layout_py.godot_values import GodotObject, PackedStringArray, Vector3, Vector3i, load_json, native
from bake.shared import exit_rule, keys, map_seed, vec32

MAP_FILE = "map.txt"
MARKERS_FILE = "markers.txt"
ROOMS_FOLDER = "rooms"
SERVER_PREFIX = "mume:"
LINEAGE_PREFIX = "mm:"
LINEAGE_FILE = "data/world/map_lineage.json"
LINEAGE_MIN_ANCHORS = 8
LINEAGE_SHARE = 0.75
FINGERPRINT_LENGTH = 12
MARK_REACH = 3.5
LAID_METAS = ("way_records_map",)
SEED_EXIT_TAGS = map_seed.SEED_EXIT_TAGS


class MapError(ValueError):
    pass


def append_field(fields, key, value):
    fields.setdefault(key, []).append(value)


def room_of(room, doors):
    """A seed room as MapSeed.parse_rooms() makes it: room_id, server_id, name, attributes, fields, exits, map_position_enu."""
    made = {"room_id": "", "server_id": "", "name": "", "attributes": {}, "fields": {}, "exits": {}}
    attributes = made["attributes"]
    for tag, value in room.items:
        if tag == "id":
            made["room_id"] = value
            attributes["id"] = value
            if room.key.startswith(SERVER_PREFIX):
                made["server_id"] = room.key[len(SERVER_PREFIX):]
                attributes["server_id"] = made["server_id"]
        elif tag == "name":
            made["name"] = value
            attributes["name"] = value
        elif tag == "fingerprint":
            attributes["fingerprint"] = value
        elif tag == "coord":
            made["map_position_enu"] = [int(axis) for axis in value.split(" ")]
        elif tag == "exit":
            made["exits"][value.dir] = exit_of(value, room.id, doors)
        else:
            append_field(made["fields"], tag, value)
    return made


def exit_of(seed_exit, rid, doors):
    exit_attributes = {"dir": seed_exit.dir}
    entry = {"outgoing": [], "door_name": "", "flags": [], "door_flags": [], "fields": {}, "attributes": exit_attributes}
    for tag, value in seed_exit.items:
        if tag == "to":
            entry["outgoing"].append(value.strip())
        elif tag == "exitflag":
            entry["flags"].append(value.strip())
        elif tag == "doorflag":
            entry["door_flags"].append(value.strip())
        elif tag == "doorname":
            entry["door_name"] = value
            exit_attributes["doorname"] = value
        elif tag in SEED_EXIT_TAGS:
            append_field(entry["fields"], tag, value)
    flags = exit_rule.without_door(doors, rid, seed_exit.dir, entry["flags"])
    if flags is not entry["flags"]:
        entry[exit_rule.MAP_DOOR] = True
    entry["flags"] = exit_rule.finish_flags(flags)
    return entry


def marker_at(cell):
    return Vector3(*(vec32.r(vec32.r(axis) / scale) for axis, scale in zip(cell, map_seed.MARKER_SCALE)))


def _hash_file(hashing, name, data):
    hashing.update(("%s\n%d\n" % (name, len(data))).encode("utf-8"))
    if data:
        hashing.update(data)


def _read(path):
    with open(path, "rb") as handle:
        return handle.read()


def digest(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:FINGERPRINT_LENGTH]


def carried_fingerprint(room):
    value = str(room.get("attributes", {}).get("fingerprint", "")).strip().lower()
    return value if len(value) == FINGERPRINT_LENGTH and all(c in "0123456789abcdef" for c in value) else ""


class Catalogue:
    """MapCatalogue.load_map() over a seed folder; `catalogue` is the MapCatalogue object the layout reads."""

    def __init__(self, project):
        self.project = project
        self.rooms, self.server_ids, self.cells = {}, {}, {}
        self.markers, self.mob_marks, self.warnings = [], {}, []
        self.fingerprints, self.keys = {}, {}
        self.fingerprints_carried = 0
        self.fingerprint_census = {}
        self.unresolved_keys = {}
        self.lineage_state, self.lineage_why = "unchecked", ""
        self.xml_version, self.source_path = "", ""

    @classmethod
    def of_rooms(cls, rooms, project=""):
        made = cls(project)
        for rid, room in rooms.items():
            rid = str(rid)
            entry = dict(room)
            entry["room_id"] = rid
            entry.setdefault("server_id", "")
            entry.setdefault("name", "")
            entry.setdefault("map_position_enu", [0, 0, 0])
            entry.setdefault("fields", {})
            entry.setdefault("exits", {})
            made.rooms[rid] = entry
            sid = str(entry["server_id"])
            if sid:
                made.server_ids[sid] = rid
            pos = entry["map_position_enu"]
            cell = Vector3i(int(pos[0]), int(pos[1]), int(pos[2]))
            made.cells.setdefault(cell, []).append(rid)
        return made

    def load_map(self, path):
        self.source_path = path
        if not map_seed.is_seed(path):
            raise MapError("Cannot open map: " + path)
        for tag, value in map_seed.parse_items(_read(os.path.join(path, MAP_FILE)).decode("utf-8"), MAP_FILE):
            if tag == "version":
                self.xml_version = value
        markers_path = os.path.join(path, MARKERS_FILE)
        if os.path.isfile(markers_path):
            data = _read(markers_path)
            for items in map_seed.parse_markers(data.decode("utf-8"), MARKERS_FILE):
                marker = map_seed.marker(items, marker_at)
                if "at" in marker:
                    self.markers.append(marker)
        folder = os.path.join(path, ROOMS_FOLDER)
        names = sorted(name for name in os.listdir(folder) if name.endswith(".txt")) if os.path.isdir(folder) else []
        parsed = [(name, map_seed.parse_rooms(_read(os.path.join(folder, name)).decode("utf-8"), ROOMS_FOLDER + "/" + name)) for name in names]
        doors = exit_rule.seed_doors(seed_room for _, found in parsed for seed_room in found)
        for name, found in parsed:
            block = name[:-len(".txt")]
            for seed_room in found:
                room = room_of(seed_room, doors)
                rid = room["room_id"]
                if not keys.is_valid_int(block) or int(rid) // map_seed.BLOCK != int(block) or rid in self.rooms:
                    raise MapError("Missing, invalid or duplicate local room ID: %s (%s)" % (rid, name))
                self.index_room(room)
        if not self.rooms:
            raise MapError("The map seed holds no room: " + path)
        self.place_mob_marks()
        self.index_fingerprints()
        self.check_lineage()

    def index_room(self, room):
        rid, server = room["room_id"], room["server_id"]
        if server:
            if not server.isdigit() or int(server) < 1 or int(server) >= 4294967295 or str(int(server)) != server or server in self.server_ids:
                raise MapError("Invalid or duplicate server ID: " + server)
            self.server_ids[server] = rid
        self.rooms[rid] = room
        if carried_fingerprint(room):
            self.fingerprints_carried += 1
        cell = Vector3i(*room["map_position_enu"])
        if cell in self.cells:
            self.warnings.append("Multiple rooms at (%d, %d, %d)" % cell)
            self.cells[cell].append(rid)
        else:
            self.cells[cell] = [rid]

    def place_mob_marks(self):
        reach = math.ceil(MARK_REACH)
        for mark in self.markers:
            if mark["class"] != "MOB" or not str(mark["text"]):
                continue
            at = mark["at"]
            centre = (gm.roundi(at.x), gm.roundi(at.y), gm.roundi(at.z))
            best, best_distance = "", MARK_REACH
            for y in range(-reach, reach + 1):
                for x in range(-reach, reach + 1):
                    cell = Vector3i(centre[0] + x, centre[1] + y, centre[2])
                    for rid in self.cells.get(cell, []):
                        distance = vec32.length(vec32.v2(cell.x - at.x, cell.y - at.y))
                        if distance <= best_distance:
                            best, best_distance = str(rid), distance
            if best:
                self.mob_marks.setdefault(best, PackedStringArray()).append(str(mark["text"]))

    def room_fingerprint(self, rid):
        known = self.fingerprints.get(rid, "")
        if not known:
            known = carried_fingerprint(self.rooms[rid]) or digest(keys.fingerprint_text(self.rooms, rid))
            self.fingerprints[rid] = known
        return known

    def index_fingerprints(self):
        groups, counted = {}, 0
        for rid, room in self.rooms.items():
            if str(room.get("server_id", "")):
                continue
            counted += 1
            groups.setdefault(self.room_fingerprint(rid), []).append(rid)
        unique, shared = 0, []
        for own, ids in groups.items():
            if len(ids) == 1:
                self.keys[str(ids[0])] = own
                unique += 1
            else:
                shared.extend(str(rid) for rid in ids)
        second = {}
        for rid in shared:
            second.setdefault(digest(keys.fingerprint_text(self.rooms, rid, True)), []).append(rid)
        extended, ambiguous = 0, []
        for wider, ids in second.items():
            if len(ids) == 1 and wider not in groups:
                self.keys[str(ids[0])] = wider
                extended += 1
                continue
            ambiguous.extend(str(rid) for rid in ids)
        ambiguous.sort(key=int)
        self.fingerprint_census = {"rooms": counted, "unique": unique, "extended": extended, "ambiguous": len(ambiguous),
                                   "ambiguous_rooms": ambiguous}

    def check_lineage(self):
        path = os.path.join(self.project, LINEAGE_FILE)
        record = load_json(path) if os.path.isfile(path) else {}
        anchors = record.get("anchors", {}) if isinstance(record.get("anchors"), dict) else {}
        if not anchors:
            self.lineage_state, self.lineage_why = "unchecked", "no lineage record"
            return
        present = same = 0
        for rid, server in anchors.items():
            if str(rid) in self.rooms:
                present += 1
                if str(self.rooms[str(rid)].get("server_id", "")) == str(server):
                    same += 1
        if present < LINEAGE_MIN_ANCHORS:
            self.lineage_state, self.lineage_why = "unchecked", "%d of %d anchors in the map" % (present, len(anchors))
        elif same < LINEAGE_SHARE * present:
            self.lineage_state = "other"
            self.lineage_why = ("only %d of %d anchors carry their server id: the map is not of lineage %s, so its mm: keys name nothing"
                                % (same, present, str(record.get("lineage", "?"))))
            self.warnings.append(self.lineage_why)
        else:
            self.lineage_state, self.lineage_why = "same", "%d of %d anchors" % (same, present)

    def room_of_key(self, key, own=False):
        """MapCatalogue.room_of_key(): the map id a `mume:` or `mm:` key names ("" for none, noted in unresolved_keys); `own` is
        RoomKey.Source.OWN (an `mm:` key binds whatever the lineage)."""
        if key.startswith(SERVER_PREFIX):
            served = str(self.server_ids.get(key[len(SERVER_PREFIX):], ""))
            return served or self.unresolved(key, "no room has this server id")
        if key.startswith(LINEAGE_PREFIX):
            rid = key[len(LINEAGE_PREFIX):]
            if not own and self.lineage_state != "same":
                return self.unresolved(key, "a shipped mm: key binds only on a map of its lineage; this map is %s: %s"
                                       % (self.lineage_state, self.lineage_why))
            return rid if rid in self.rooms else self.unresolved(key, "no room has this MMapper id")
        if key in self.rooms:
            return key
        return self.unresolved(key, "not a room key (FIX.915: only mume:<server id> and mm:<MMapper id> name rooms; rewrite an old one with tools/fix915_rekey.py)")

    def stable_key(self, rid):
        if rid not in self.rooms:
            return ""
        server = str(self.rooms[rid].get("server_id", ""))
        return SERVER_PREFIX + server if server else keys.unserved_key(rid)

    def unresolved(self, key, why):
        self.unresolved_keys[key] = why
        return ""

    def field(self, rid, key, fallback=""):
        return str(self.rooms[rid]["fields"].get(key, [fallback])[0])

    def godot(self, people, edge_table=None):
        """The MapCatalogue object as LayoutPipeline.load() leaves it after the parse (EdgeDoors.install() of `edge_table` when given,
        MapCatalogue.sibling()'s fields, the layout made for it, WayRecords.mark_laid()); `people` the people step's record (PlacePeople's
        held record)."""
        made = GodotObject("MapCatalogue", {
            "rooms": self.rooms, "server_ids": self.server_ids, "cells": self.cells, "source_path": self.source_path,
            "bake_folder": "", "xml_version": self.xml_version, "error": "", "warnings": self.warnings,
            "load_ms": 0, "place_floors": None, "open_skies": {}, "house_floors": {}, "rock_floors": {}, "laid_floors": {},
            "place_floor_lock": native("Mutex"), "_city_streets": None, "_city_lock": native("Mutex"), "markers": self.markers,
            "mob_marks": self.mob_marks, "layout": None, "discovery": None, "discovery_lock": native("Mutex"), "maze": None,
            "lineage_state": self.lineage_state, "lineage_why": self.lineage_why, "unresolved_keys": self.unresolved_keys,
            "fingerprints_carried": self.fingerprints_carried, "fingerprint_census": self.fingerprint_census,
            "_fingerprints": self.fingerprints, "_keys": self.keys, "_keys_for": len(self.rooms), "_by_fingerprint": {},
            "_by_fingerprint_for": -1, "_fingerprint_lock": native("Mutex"), "_derived": {}, "_memo_lock": native("Mutex"),
            "rule_settings": None})
        made.props["layout"] = map_layout.new(made)
        if edge_table:
            edge_doors.install(made, edge_table)
        for meta in LAID_METAS:
            made.meta[meta] = True
        made.meta["place_people"] = people
        return made
