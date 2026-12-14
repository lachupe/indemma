"""A frame's share of a run-wide table (bake/cave_shell/rooms.py frame_inputs()): the entries of the keys the frame may ask, and nothing else.

Strict holds the entries of `keys` that `source` has, in the keys' order. A lookup of a key outside `keys`, a walk over its keys or its length
raises OutsideSlice: a frame's load that asks more than its slice fails, never reads past what its task's key (bake/cave_shell/step.py
frame_prep()) holds. A key of `keys` that `source` lacks reads as missing, as in `source`."""
from __future__ import annotations

from collections.abc import Mapping


class OutsideSlice(Exception):
    pass


def _ordered(keys):
    return tuple(sorted(set(keys), key=lambda k: (type(k).__name__, k)))


class Strict(Mapping):
    __slots__ = ("_what", "_keys", "_data")

    def __init__(self, what, source, keys):
        self._what = what
        self._keys = frozenset(keys)
        self._data = {k: source[k] for k in _ordered(self._keys) if k in source}

    @classmethod
    def _made(cls, what, keys, items):
        out = cls.__new__(cls)
        out._what, out._keys, out._data = what, frozenset(keys), dict(items)
        return out

    def __reduce__(self):
        return (Strict._made, (self._what, _ordered(self._keys), tuple(self._data.items())))

    def _asked(self, key):
        if key not in self._keys:
            raise OutsideSlice("%s: %r is outside the frame's slice" % (self._what, key))

    def __getitem__(self, key):
        self._asked(key)
        return self._data[key]

    def get(self, key, default=None):
        self._asked(key)
        return self._data.get(key, default)

    def __contains__(self, key):
        self._asked(key)
        return key in self._data

    def __iter__(self):
        raise OutsideSlice("%s: a walk over every key is outside the frame's slice" % self._what)

    def __len__(self):
        raise OutsideSlice("%s: its length is outside the frame's slice" % self._what)

    def __bool__(self):
        return True

    def __eq__(self, other):
        return isinstance(other, Strict) and (self._what, self._keys, self._data) == (other._what, other._keys, other._data)

    __hash__ = None
