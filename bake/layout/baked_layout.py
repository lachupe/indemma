from __future__ import annotations

import hashlib

FIELD, ROOM, SPACE, GROUND = "baked_layout", "baked_room", "baked_space", "baked_ground"
KINDS = (FIELD, GROUND, ROOM, SPACE)
STATE = "state"
ROOM_ROWS = "room_rows"
SECTIONS = ("catalogue", "layout", "meta", ROOM_ROWS)
TAG = "#"
MARK = "pieces"
GROUNDS = "layout/grounds"
WORLD, LAND, SEAT = "world", "land", "seat"
WRITER = "layout"
STAGES = (WORLD, LAND, SEAT)

PATHS = {
    GROUNDS: GROUND,
    "room_rows/rooms": ROOM, "room_rows/feet": SPACE,
    "catalogue/house_floors": ROOM, "catalogue/open_skies": ROOM, "catalogue/rock_floors": ROOM, "catalogue/laid_floors": ROOM,
    "meta/water_flow/flows": ROOM, "meta/water_pace": ROOM,
    "layout/buildings/clusters": ROOM, "layout/buildings/keys": ROOM, "layout/buildings/holes": SPACE,
    "layout/doors/door_only": ROOM, "layout/doors/portals_from": ROOM, "layout/doors/side_doors": ROOM, "layout/doors/way_doors": ROOM,
    "layout/falls": ROOM, "layout/found_moves/under": ROOM,
    "layout/frames/frame_of": ROOM, "layout/frames/fronts_from": ROOM, "layout/frames/group_of": ROOM, "layout/frames/incoming": ROOM,
    "layout/land/bridges": ROOM, "layout/land/decks": ROOM, "layout/land/elevation": ROOM, "layout/land/elevation_records": ROOM,
    "layout/land/ledge_rooms": ROOM, "layout/land/under": ROOM, "layout/land/under_paths": ROOM,
    "layout/lifted/lifts": ROOM, "layout/lifted/subs": ROOM,
    "layout/places/hand": ROOM, "layout/places/held": ROOM, "layout/places/local": ROOM, "layout/places/moved": ROOM, "layout/places/stacked": ROOM,
    "layout/rects/authored": ROOM, "layout/rects/centres": ROOM, "layout/rects/realised": ROOM, "layout/rects/scales": ROOM,
    "layout/rects/sizes": ROOM,
    "layout/claimed/cells": SPACE, "layout/claimed/holes": SPACE, "layout/claimed/nested": SPACE, "layout/claimed/rects": SPACE,
    "layout/claimed/touching": SPACE, "layout/claimed/vertical": SPACE,
    "layout/derived": SPACE,
    "layout/doors/front_ways": SPACE, "layout/doors/portals": SPACE, "layout/doors/side_cells": SPACE,
    "layout/fit_answers": SPACE,
    "layout/frames/cells": SPACE, "layout/frames/chain": SPACE, "layout/frames/children": SPACE, "layout/frames/groups": SPACE,
    "layout/frames/spaces": SPACE,
    "layout/sea_levels": SPACE, "layout/space_facts": SPACE, "layout/space_grounds": SPACE, "layout/storeys": SPACE,
    "layout/superseded": SPACE,
}


class NotALayout(ValueError):
    pass


def kind_of(kind, stage):
    if stage not in STAGES:
        raise NotALayout("no layout stage %r: %s" % (stage, ", ".join(STAGES)))
    return kind if stage == WORLD else "%s.%s" % (stage, kind)


class Staged:
    def __init__(self, tx, stage):
        kind_of(FIELD, stage)
        self.tx, self.stage = tx, stage

    def _kind(self, kind):
        return kind_of(kind, self.stage)

    @property
    def puts(self):
        return self.tx.puts

    def get(self, kind, key):
        return self.tx.get(self._kind(kind), key)

    def all(self, kind):
        return self.tx.all(self._kind(kind))

    def keys(self, kind):
        return self.tx.keys(self._kind(kind))

    def put(self, kind, key, value, by):
        return self.tx.put(self._kind(kind), key, value, by)

    def remove(self, kind, key, by):
        return self.tx.remove(self._kind(kind), key, by)

    def hashes(self, kinds):
        return self.tx.hashes(tuple(self._kind(kind) for kind in kinds))


def put(tx, state, by):
    pieces = split(state)
    for (kind, key), value in sorted(pieces.items()):
        tx.put(kind, key, value, by)
    for kind in KINDS:
        for key in tx.keys(kind):
            if (kind, key) not in pieces:
                tx.remove(kind, key, by)
    return len(pieces)


def plain(value):
    if isinstance(value, list):
        return [plain(part) for part in value]
    if not isinstance(value, dict):
        return value
    tag = value.get(TAG)
    if tag == "d":
        return {key if isinstance(key, (str, int, float)) else tuple(key): held for key, held in zip(plain(value["k"]), plain(value["v"]))}
    if tag is not None:
        return plain(value["v"])
    return {key: plain(held) for key, held in value.items()}


def _own(fields, name):
    node = fields.get(name)
    if not isinstance(node, dict):
        return None
    if node.get(TAG) == "o":
        node = dict(node, v=dict(node.get("v") or {}))
        fields[name] = node
        return node["v"]
    if TAG in node:
        return None
    fields[name] = dict(node)
    return fields[name]


def _copy(node):
    if isinstance(node, dict):
        return {key: _copy(value) for key, value in node.items()}
    if isinstance(node, list):
        return [_copy(value) for value in node]
    return node


def split(state):
    for section in SECTIONS:
        if not isinstance(state.get(section), dict):
            raise NotALayout("the layout holds no %r" % section)
    pieces = {(FIELD, STATE): {name: value for name, value in state.items() if name not in SECTIONS}}
    held = {ROOM: {}, SPACE: {}}
    for section in SECTIONS:
        for name, value in state[section].items():
            field = "%s/%s" % (section, name)
            kept = {"at": value}
            for path, kind in PATHS.items():
                if path != field and not path.startswith(field + "/"):
                    continue
                names = ["at"] + path.split("/")[2:]
                holder = kept
                for name in names[:-1]:
                    holder = _own(holder, name) if holder is not None else None
                last = names[-1]
                table = holder.get(last) if holder is not None else None
                if not isinstance(table, dict) or TAG in table:
                    continue
                for key, entry in table.items():
                    if kind == GROUND:
                        pieces[(GROUND, key)] = entry
                    else:
                        held[kind].setdefault(key, {})[path] = entry
                holder[last] = {TAG: MARK, "of": kind, "path": path}
            pieces[(FIELD, field)] = kept["at"]
    for kind, rows in held.items():
        for key, row in rows.items():
            pieces[(kind, key)] = row
    return pieces


def _marks(node, found):
    if isinstance(node, dict):
        if node.get(TAG) == MARK:
            found.append(node)
            return
        for value in node.values():
            _marks(value, found)
    elif isinstance(node, list):
        for value in node:
            _marks(value, found)


def _joined(fields, of_kind):
    marks = []
    _marks(fields, marks)
    tables = {}
    for kind in sorted({mark["of"] for mark in marks}):
        wanted = {mark["path"] for mark in marks if mark["of"] == kind}
        for path in wanted:
            tables[path] = {}
        rows = of_kind(kind)
        for key in sorted(rows):
            if kind == GROUND:
                tables[GROUNDS][key] = rows[key]
                continue
            for path, entry in rows[key].items():
                if path in wanted:
                    tables[path][key] = entry
    for mark in marks:
        table = tables[mark["path"]]
        mark.clear()
        mark.update(table)
    return fields


def _state(top, fields):
    state = dict(top)
    for section in SECTIONS:
        state[section] = {}
    for field in sorted(fields):
        section, name = field.split("/", 1)
        state[section][name] = fields[field]
    return {name: state[name] for name in sorted(state)}


def join(pieces):
    if (FIELD, STATE) not in pieces:
        raise NotALayout("no layout among the pieces")
    fields = {key: _copy(value) for (kind, key), value in pieces.items() if kind == FIELD and key != STATE}
    _joined(fields, lambda wanted: {key: value for (kind, key), value in pieces.items() if kind == wanted})
    return _state(pieces[(FIELD, STATE)], fields)


def read(tx, fields=None):
    top = tx.get(FIELD, STATE)
    if top is None:
        raise NotALayout("the store holds no baked layout (python3 -m bake.layout.transform_layout step)")
    if fields is None:
        held = {key: value for key, value in tx.all(FIELD).items() if key != STATE}
        return _state(top, _joined(held, tx.all))
    held = {}
    for name in fields:
        value = tx.get(FIELD, "layout/%s" % name)
        if value is not None:
            held["layout/%s" % name] = value
    return {"layout": {field.split("/", 1)[1]: value for field, value in _joined(held, tx.all).items()}}


def read_section(tx, section, names):
    held = {}
    for name in names:
        value = tx.get(FIELD, "%s/%s" % (section, name))
        if value is not None:
            held["%s/%s" % (section, name)] = value
    if not held:
        raise NotALayout("the store's layout holds no %s (python3 -m bake.layout.transform_layout step)" % section)
    return {field.split("/", 1)[1]: value for field, value in _joined(held, tx.all).items()}


def digest(tx):
    sha = hashlib.sha256()
    for kind, key, held in tx.hashes(KINDS):
        sha.update(kind.encode("utf-8") + b"\0" + key.encode("utf-8") + b"\0" + bytes(held))
    return sha.hexdigest()
