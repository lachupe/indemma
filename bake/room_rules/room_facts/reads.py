"""What one room's facts read: every room (and map cell) a rule looks at while it decides for the room, kept with the piece so that an
edit wakes exactly the rooms that read what it changed (bake/rooms/transform_rooms.py wakes()). A memo keeps what its value read and
gives it again on a hit, so a room's reads do not depend on which room asked first.

A derived fact of a room (its sky, its floor's terrain) is asked through the world's `facts`: Poured gives the asker everything the
fact read, as a memo does; Valued gives the asker one token, `fact:ROOM:NAME`, and keeps what the fact read with its value, so that
whoever runs the step can decide the fact again when something it read changed and wake its askers only when its value moved
(bake/edges/per_room.py).

A read of a piece kind other than the rooms' is a Keyed dict's: its token is `<kind>:<key>`, so the step's changed pieces of that kind
name it. A read of what no piece holds yet (a stage's land files, one slice of a whole-map field) touches a token of a source a Checked
names: the step keeps each such token's digest with the reads and asks the source again at its next run (moved()); a token whose
value moved is a changed token as a changed piece's is."""
from __future__ import annotations

import hashlib
import json

_STACK = []
FACT = "fact"


def touch(token):
    if _STACK:
        _STACK[-1].add(token)


def touch_all(tokens):
    if _STACK:
        _STACK[-1].update(tokens)


def begin():
    _STACK.append(set())


def end():
    found = _STACK.pop()
    if _STACK:
        _STACK[-1].update(found)
    return found


def apart(fn):
    _STACK.append(set())
    try:
        value = fn()
    finally:
        found = _STACK.pop()
    return value, found


def unread(fn):
    return apart(fn)[0]


def room_token(kind, rid):
    return "%s:%s" % (kind, rid)


def memo(table, key, fn):
    kept = table.get(key)
    if kept is not None:
        touch_all(kept[1])
        return kept[0]
    begin()
    try:
        value = fn()
    finally:
        found = end()
    table[key] = (value, frozenset(found))
    return value


def fact_token(rid, name):
    return "%s:%s:%s" % (FACT, rid, name)


class Poured:
    def __init__(self):
        self.held = {}

    def of(self, name, rid, fn):
        return memo(self.held, (name, rid), fn)

    def drop(self, names):
        for key in [key for key in self.held if key[0] in names]:
            del self.held[key]


class Valued:
    def __init__(self):
        self.held = {}

    def of(self, name, rid, fn):
        token = fact_token(rid, name)
        kept = self.held.get(token)
        if kept is None:
            value, found = apart(fn)
            kept = self.held[token] = (value, frozenset(found))
        touch(token)
        return kept[0]

    def drop(self, names):
        ends = tuple(":" + name for name in names)
        for token in [token for token in self.held if token.endswith(ends)]:
            del self.held[token]


def cell_token(cell):
    return "cell:%d,%d,%d" % tuple(cell)


class Tracked(dict):
    """A dict whose reads by key are read of that key (rooms by id)."""

    def __getitem__(self, key):
        touch(key)
        return dict.__getitem__(self, key)

    def get(self, key, default=None):
        touch(key)
        return dict.get(self, key, default)

    def __contains__(self, key):
        touch(key)
        return dict.__contains__(self, key)


class Keyed(dict):
    """A dict of one piece kind's values by key, read as that kind's pieces: `<prefix><key>`."""

    def __init__(self, prefix, values=()):
        dict.__init__(self, values)
        self.prefix = prefix

    def copy(self):
        return Keyed(self.prefix, self)

    def __getitem__(self, key):
        touch(self.prefix + str(key))
        return dict.__getitem__(self, key)

    def get(self, key, default=None):
        touch(self.prefix + str(key))
        return dict.get(self, key, default)

    def __contains__(self, key):
        touch(self.prefix + str(key))
        return dict.__contains__(self, key)


class UnknownSource(ValueError):
    pass


def value_digest(value):
    text = json.dumps(value, sort_keys=True, separators=(",", ":"), default=repr)
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:20]


class Checked:
    """The sources whose reads are kept by value: {name: fn(argument)}. A read touches `name:argument` (token()); digests(found) the
    values of those of `found` now, moved(kept) the tokens of `kept` {token: digest} whose value is another now. A token of no source
    raises UnknownSource."""

    def __init__(self, sources):
        self.sources = dict(sources)
        self._now = {}

    @staticmethod
    def token(name, argument):
        return "%s:%s" % (name, argument)

    def holds(self, token):
        return token.partition(":")[0] in self.sources

    def digest(self, token):
        kept = self._now.get(token)
        if kept is None:
            name, _, argument = token.partition(":")
            if name not in self.sources:
                raise UnknownSource("no source %r for the read %s" % (name, token))
            kept = self._now[token] = unread(lambda: value_digest(self.sources[name](argument)))
        return kept

    def digests(self, found):
        return {token: self.digest(token) for token in sorted(found) if self.holds(token)}

    def moved(self, kept):
        return {token for token, digest in kept.items() if self.digest(token) != digest}


class TrackedCells(dict):
    def __getitem__(self, key):
        touch(cell_token(key))
        return dict.__getitem__(self, key)

    def get(self, key, default=None):
        touch(cell_token(key))
        return dict.get(self, key, default)

    def __contains__(self, key):
        touch(cell_token(key))
        return dict.__contains__(self, key)
