"""What one room's facts read: every room (and map cell) a rule looks at while it decides for the room, kept with the piece so that an
edit wakes exactly the rooms that read what it changed (bake/transform_rooms.py wakes()). A memo keeps what its value read and
gives it again on a hit, so a room's reads do not depend on which room asked first."""
from __future__ import annotations

_STACK = []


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


def unread(fn):
    _STACK.append(set())
    try:
        return fn()
    finally:
        _STACK.pop()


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
