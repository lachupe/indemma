from __future__ import annotations

import os

from bake.shared import keys
from bake.shared import exit_rule
from bake.shared import code_ran

BLOCK = 1000
ROOM_ATTRS = ("id", "name", "fingerprint")
MMAPPER_EXIT_TAGS = ("to", "exitflag", "doorflag", "doorname")
SEED_EXIT_TAGS = ("door_kept",)
EXIT_TAGS = MMAPPER_EXIT_TAGS + SEED_EXIT_TAGS
MARKER_ATTRS = ("type", "class", "angle")
MARKER_TAGS = MARKER_ATTRS + ("pos1", "pos2", "text")
MAP_TAGS = ("type", "version", "position", "base")


class SeedError(ValueError):
    pass


def room_key(map_id, server_id):
    return keys.room_key(map_id, server_id)


def block_of(map_id):
    return "%03d.txt" % (int(map_id) // BLOCK)


class Room:
    __slots__ = ("key", "items")

    def __init__(self, key, items):
        self.key, self.items = key, items

    def first(self, tag, default=None):
        for t, v in self.items:
            if t == tag:
                return v
        return default

    def all(self, tag):
        return [v for t, v in self.items if t == tag]

    @property
    def id(self):
        return int(self.first("id"))

    @property
    def server(self):
        return keys.server_id_of(self.key)

    @property
    def exits(self):
        return [v for t, v in self.items if t == "exit"]

    def coord(self):
        c = self.first("coord")
        return tuple(int(n) for n in c.split(" ")) if c is not None else None

    def fields(self):
        return [(t, v) for t, v in self.items if t not in ROOM_ATTRS and t not in ("coord", "exit")]

    def __eq__(self, other):
        return isinstance(other, Room) and (self.key, self.items) == (other.key, other.items)

    def __repr__(self):
        return "Room(%r, %r)" % (self.key, self.items)


class Exit:
    __slots__ = ("dir", "items")

    def __init__(self, direction, items):
        self.dir, self.items = direction, items

    def all(self, tag):
        return [v for t, v in self.items if t == tag]

    @property
    def to(self):
        return self.all("to")

    @property
    def flags(self):
        return self.all("exitflag")

    @property
    def door_flags(self):
        return self.all("doorflag")

    @property
    def door_name(self):
        names = self.all("doorname")
        return names[0] if names else None

    def fields(self):
        out = {}
        for t, v in self.items:
            if t not in MMAPPER_EXIT_TAGS:
                out.setdefault(t, []).append(v)
        return out

    def __eq__(self, other):
        return isinstance(other, Exit) and (self.dir, self.items) == (other.dir, other.items)

    def __repr__(self):
        return "Exit(%r, %r)" % (self.dir, self.items)


def _line(out, indent, tag, value):
    if "\n" in value:
        out.append(indent + tag + "\n")
        out.extend("|" + part + "\n" for part in value.split("\n"))
    else:
        out.append(indent + tag + (" " + value if value else "") + "\n")


def _check_tag(tag):
    if not tag or not tag.replace("_", "").isalnum():
        raise SeedError("not a tag: %r" % tag)


def format_room(room, out=None):
    out = [] if out is None else out
    out.append("room %s\n" % room.key)
    for tag, value in room.items:
        _check_tag(tag)
        if tag == "exit":
            out.append("exit %s\n" % value.dir)
            for t, v in value.items:
                if t not in EXIT_TAGS or "\n" in v:
                    raise SeedError("room %s exit %s: %r %r" % (room.key, value.dir, t, v))
                _line(out, "  ", t, v)
        else:
            _line(out, "", tag, value)
    return out


def format_rooms(rooms):
    out = []
    for n, room in enumerate(rooms):
        if n:
            out.append("\n")
        format_room(room, out)
    return "".join(out)


def _split(line):
    tag, _, value = line.partition(" ")
    if " " not in line:
        value = ""
    elif value == "":
        raise SeedError("a space with no value: %r" % line)
    return tag, value


def _item(lines, at, indent, where):
    n = len(lines)
    if at >= n:
        return None, at
    line = lines[at]
    ilen = len(indent)
    if ilen:
        if not line.startswith(indent):
            return None, at
        body = line[ilen:]
    else:
        body = line
    if not body or body[0] == " " or body[0] == "|":
        return None, at
    sp = body.find(" ")
    if sp < 0:
        tag, value = body, ""
    else:
        tag, value = body[:sp], body[sp + 1:]
        if not value:
            raise SeedError("a space with no value: %r" % body)
    if not tag or not tag.replace("_", "").isalnum():
        raise SeedError("not a tag: %r" % tag)
    at += 1
    if at < n and lines[at].startswith("|"):
        if value:
            raise SeedError("%s: %r has a value and | lines" % (where, tag))
        parts = []
        while at < n and lines[at].startswith("|"):
            parts.append(lines[at][1:])
            at += 1
        if len(parts) < 2:
            raise SeedError("%s: %r: one | line is written `%s <value>`" % (where, tag, tag))
        value = "\n".join(parts)
    return (tag, value), at


def _items(lines, at, indent, where):
    items = []
    while True:
        item, at = _item(lines, at, indent, where)
        if item is None:
            return items, at
        items.append(item)


def parse_rooms(text, where="seed"):
    if text == "":
        return []
    if not text.endswith("\n"):
        raise SeedError("%s: no line break at the end" % where)
    lines = text[:-1].split("\n")
    rooms, at = [], 0
    while at < len(lines):
        if rooms:
            if lines[at] != "":
                raise SeedError("%s:%d: a blank line between rooms" % (where, at + 1))
            at += 1
        line = lines[at] if at < len(lines) else ""
        if not line.startswith("room ") or len(line) == 5:
            raise SeedError("%s:%d: expected `room <key>`, got %r" % (where, at + 1, line))
        key = line[5:]
        at += 1
        items = []
        while at < len(lines) and lines[at] != "":
            item, at = _item(lines, at, "", "%s:%d" % (where, at + 1))
            if item is None:
                raise SeedError("%s:%d: cannot read %r" % (where, at + 1, lines[at]))
            tag, value = item
            if tag == "exit":
                if not value or "\n" in value:
                    raise SeedError("%s:%d: `exit <direction>`" % (where, at))
                sub, at = _items(lines, at, "  ", "%s:%d" % (where, at + 1))
                for t, v in sub:
                    if t not in EXIT_TAGS or "\n" in v:
                        raise SeedError("%s: room %s exit %s: %r" % (where, key, value, t))
                items.append(("exit", Exit(value, sub)))
            else:
                items.append((tag, value))
        room = Room(key, items)
        _check_room(room, where)
        rooms.append(room)
    return rooms


def _check_room(room, where):
    ids = room.all("id")
    if len(ids) != 1 or not ids[0].isdigit() or str(int(ids[0])) != ids[0]:
        raise SeedError("%s: room %s: one `id <MMapper id>` line" % (where, room.key))
    if room.server:
        sid = room.server
        if not sid.isdigit() or str(int(sid)) != sid:
            raise SeedError("%s: room %s: a server id is a number" % (where, room.key))
    elif room.key != room_key(ids[0], ""):
        raise SeedError("%s: room %s: a room without a server id is keyed mm:<its id> (%s)" % (where, room.key, ids[0]))
    coords = room.all("coord")
    if len(coords) != 1 or len(coords[0].split(" ")) != 3 or not all(_is_int(n) for n in coords[0].split(" ")):
        raise SeedError("%s: room %s: one `coord x y z` line" % (where, room.key))
    for tag in ("name", "fingerprint"):
        if len(room.all(tag)) > 1:
            raise SeedError("%s: room %s: one %s" % (where, room.key, tag))


def _is_int(s):
    return s.lstrip("-").isdigit() and str(int(s)) == s


def format_items(items, head=None):
    out = []
    for tag, value in items:
        _line(out, "", tag, value)
    return "".join(out)


def parse_items(text, where):
    if text == "":
        return []
    if not text.endswith("\n"):
        raise SeedError("%s: no line break at the end" % where)
    lines = text[:-1].split("\n")
    items, at = _items(lines, 0, "", where)
    if at != len(lines):
        raise SeedError("%s:%d: cannot read" % (where, at + 1))
    return items


def format_markers(markers):
    out = []
    for n, items in enumerate(markers):
        if n:
            out.append("\n")
        out.append("marker\n")
        for tag, value in items:
            if tag not in MARKER_TAGS:
                raise SeedError("marker: %r" % tag)
            _line(out, "  ", tag, value)
    return "".join(out)


def parse_markers(text, where="markers.txt"):
    if text == "":
        return []
    if not text.endswith("\n"):
        raise SeedError("%s: no line break at the end" % where)
    lines = text[:-1].split("\n")
    out, at = [], 0
    while at < len(lines):
        if out:
            if lines[at] != "":
                raise SeedError("%s:%d: a blank line between markers" % (where, at + 1))
            at += 1
        if at >= len(lines) or lines[at] != "marker":
            raise SeedError("%s:%d: expected `marker`" % (where, at + 1))
        items, at = _items(lines, at + 1, "  ", "%s:%d" % (where, at + 1))
        for tag, _ in items:
            if tag not in MARKER_TAGS:
                raise SeedError("%s: marker tag %r" % (where, tag))
        out.append(items)
    return out


class Seed:

    def __init__(self, info, rooms, markers):
        self.info, self.rooms, self.markers = info, rooms, markers

    def by_key(self):
        return {r.key: r for r in self.rooms}

    def by_id(self):
        return {r.id: r for r in self.rooms}

    def info_value(self, tag, default=""):
        for t, v in self.info:
            if t == tag:
                return v
        return default


def _read(path):
    with open(path, encoding="utf-8", newline="") as handle:
        return handle.read()


def files(folder):
    rooms = os.path.join(folder, "rooms")
    names = sorted(n for n in os.listdir(rooms) if n.endswith(".txt")) if os.path.isdir(rooms) else []
    return [n for n in ("map.txt", "markers.txt") if os.path.isfile(os.path.join(folder, n))] + ["rooms/" + n for n in names]


def is_seed(path):
    return os.path.isdir(path) and os.path.isfile(os.path.join(path, "map.txt"))


def read(folder):
    if not is_seed(folder):
        raise SeedError("not a map seed (no map.txt): %s" % folder)
    info = parse_items(_read(os.path.join(folder, "map.txt")), "map.txt")
    for tag, _ in info:
        if tag not in MAP_TAGS:
            raise SeedError("map.txt: %r" % tag)
    markers_path = os.path.join(folder, "markers.txt")
    markers = parse_markers(_read(markers_path)) if os.path.isfile(markers_path) else []
    rooms, keys, ids = [], set(), set()
    for rel in files(folder):
        if not rel.startswith("rooms/"):
            continue
        for room in parse_rooms(_read(os.path.join(folder, rel)), rel):
            if "rooms/" + block_of(room.id) != rel:
                raise SeedError("%s: room %s (id %d) belongs in rooms/%s" % (rel, room.key, room.id, block_of(room.id)))
            if room.key in keys or room.id in ids:
                raise SeedError("%s: room %s (id %d) twice" % (rel, room.key, room.id))
            keys.add(room.key)
            ids.add(room.id)
            rooms.append(room)
    return Seed(info, rooms, markers)


def texts(seed):
    out = {"map.txt": format_items(seed.info), "markers.txt": format_markers(seed.markers)}
    blocks = {}
    for room in seed.rooms:
        blocks.setdefault("rooms/" + block_of(room.id), []).append(room)
    for rel, rooms in sorted(blocks.items()):
        out[rel] = format_rooms(rooms)
    return out


def write(folder, seed):
    changed = []
    wanted = texts(seed)
    os.makedirs(os.path.join(folder, "rooms"), exist_ok=True)
    for rel in files(folder):
        if rel not in wanted:
            os.unlink(os.path.join(folder, rel))
            changed.append(rel)
    for rel, text in wanted.items():
        path = os.path.join(folder, rel)
        if os.path.isfile(path) and _read(path) == text:
            continue
        with open(path + ".tmp", "w", encoding="utf-8", newline="") as handle:
            handle.write(text)
        os.replace(path + ".tmp", path)
        changed.append(rel)
    return changed


def read_cached(folder):
    folder = os.path.realpath(os.fspath(folder))
    stamp = tuple((rel, os.stat(os.path.join(folder, rel)).st_size, os.stat(os.path.join(folder, rel)).st_mtime_ns)
                  for rel in files(folder))
    return _read_stamped(folder, stamp)


@code_ran.memo(1)
def _read_stamped(folder, stamp):
    return read(folder)


MARKER_SCALE = (100.0, 100.0, 1.0)
DIGITS = "0123456789"


def is_valid_float(text):
    begin = 1 if text[:1] in ("+", "-") else 0
    numbers = exponent = period = sign = exponent_values = False
    for char in text[begin:]:
        if char in DIGITS:
            if exponent:
                exponent_values = True
            else:
                numbers = True
        elif numbers and not exponent and char == "e":
            exponent = True
        elif not period and not exponent and char == ".":
            period = True
        elif char in "+-" and exponent and not exponent_values and not sign:
            sign = True
        else:
            return False
    return numbers


def float_of(text, what):
    if not is_valid_float(text):
        raise SeedError("%s %r is no number" % (what, text))
    return float(text.rstrip("+-").rstrip("e"))


def _scaled(cell):
    return [axis / scale for axis, scale in zip(cell, MARKER_SCALE)]


def marker(items, place=_scaled):
    out = {"type": "", "class": "", "text": "", "angle": 0.0}
    for tag, value in items:
        if tag in ("type", "class"):
            out[tag] = value
        elif tag == "text":
            out["text"] = value.strip()
        elif tag == "angle":
            out["angle"] = float_of(value, "a marker's angle")
        elif tag in ("pos1", "pos2"):
            axes = value.split(" ")
            if len(axes) != 3:
                raise SeedError("a marker's %s %r is no position" % (tag, value))
            out["at" if tag == "pos1" else "to"] = place(tuple(float_of(axis, "a marker's " + tag) for axis in axes))
    return out


def neutral_exit(e, rid, doors):
    raw = [f.strip() for f in e.flags]
    flags = exit_rule.without_door(doors, rid, e.dir, raw)
    made = {"dir": e.dir, "to": [t.strip() for t in e.to], "flags": exit_rule.finish_flags(flags),
            "door_flags": [f.strip() for f in e.door_flags], "door_name": e.door_name or "", "fields": e.fields()}
    if flags is not raw:
        made[exit_rule.MAP_DOOR] = True
    return made


def neutral(seed):
    doors = exit_rule.seed_doors(seed.rooms)
    rooms = []
    for r in sorted(seed.rooms, key=lambda r: r.id):
        fields = {}
        for tag, value in r.fields():
            fields.setdefault(tag, []).append(value)
        x, y, z = r.coord()
        rooms.append({"id": str(r.id), "key": r.key, "server": r.server, "name": r.first("name", ""), "x": x, "y": y, "z": z,
                      "fields": fields,
                      "exits": [neutral_exit(e, r.id, doors) for e in r.exits]})
    markers = [marker(m) for m in seed.markers]
    return {"rooms": rooms, "markers": [m for m in markers if "at" in m]}


def _esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")


def _xyz_attrs(value):
    x, y, z = value.split(" ")
    return 'x="%s" y="%s" z="%s"' % (x, y, z)


def export_xml(seed):
    out = ['<?xml version="1.0" encoding="UTF-8"?>\n',
           '<map type="%s" version="%s">\n' % (_esc(seed.info_value("type")), _esc(seed.info_value("version")))]
    for room in seed.rooms:
        attrs = ['id="%d"' % room.id]
        if room.server:
            attrs.append('server_id="%s"' % room.server)
        for tag in ("name", "fingerprint"):
            for value in room.all(tag):
                attrs.append('%s="%s"' % (tag, _esc(value)))
        out.append("    <room %s>\n" % " ".join(attrs))
        for tag, value in room.items:
            if tag in ROOM_ATTRS:
                continue
            if tag == "coord":
                out.append("        <coord %s/>\n" % _xyz_attrs(value))
            elif tag == "exit":
                names = value.all("doorname")
                head = '<exit dir="%s"%s' % (_esc(value.dir), "".join(' doorname="%s"' % _esc(n) for n in names))
                kids = [(t, v) for t, v in value.items if t != "doorname"]
                if not kids:
                    out.append("        %s/>\n" % head)
                    continue
                out.append("        %s>\n" % head)
                out.extend("            <%s>%s</%s>\n" % (t, _esc(v), t) for t, v in kids)
                out.append("        </exit>\n")
            else:
                out.append("        <%s>%s</%s>\n" % (tag, _esc(value), tag))
        out.append("    </room>\n")
    for items in seed.markers:
        attrs = " ".join('%s="%s"' % (t, _esc(v)) for t, v in items if t in MARKER_ATTRS)
        out.append("    <marker %s>\n" % attrs)
        for t, v in items:
            if t in ("pos1", "pos2"):
                out.append("        <%s %s/>\n" % (t, _xyz_attrs(v)))
            elif t == "text":
                out.append("        <text>%s</text>\n" % _esc(v))
        out.append("    </marker>\n")
    position = seed.info_value("position", None)
    if position is not None:
        out.append("    <position %s/>\n" % _xyz_attrs(position))
    out.append("</map>\n")
    return "".join(out).encode("utf-8")


def map_digest(folder, algorithm="sha1"):
    """The digest of the seed itself: every file of it, by name and bytes."""
    import hashlib
    digest = hashlib.new(algorithm)
    for rel in files(folder):
        digest.update(rel.encode() + b"\0")
        with open(os.path.join(folder, rel), "rb") as handle:
            digest.update(handle.read())
        digest.update(b"\0")
    return digest.hexdigest()


def file_name(path):
    return os.path.basename(os.path.normpath(path))


def file_digest(path, algorithm="sha256"):
    import hashlib
    if is_seed(path):
        return map_digest(path, algorithm)
    digest = hashlib.new(algorithm)
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def file_size(path):
    if not is_seed(path):
        return os.path.getsize(path)
    return sum(os.path.getsize(os.path.join(path, rel)) for rel in files(path))
