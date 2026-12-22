from __future__ import annotations


class NotHeld(RuntimeError):
    pass


class Held(dict):
    """The entries of `source` for the keys of `reach`, in `source`'s order, not to be changed. A key of `reach` that `source` lacks is absent as in
    any dict; a key outside `reach` was left out, and asking for it in any way stops the run. Walking it and its length give what it holds;
    `dict(held)` is a plain dict, a copy is a Held."""

    left_out = "the problem of a height window holds nothing of %s in its %s: it was left out"

    def __init__(self, what, source, reach):
        super().__init__((key, value) for key, value in source.items() if key in reach)
        self.what = what
        self.absent = frozenset(key for key in reach if key not in source)

    def entries(self):
        return dict.items(self)

    def _asked(self, key):
        if dict.__contains__(self, key):
            return True
        if key in self.absent:
            return False
        raise NotHeld(self.left_out % (key, self.what))

    def __contains__(self, key):
        return self._asked(key)

    def __missing__(self, key):
        self._asked(key)
        raise KeyError(key)

    def get(self, key, default=None):
        return dict.__getitem__(self, key) if self._asked(key) else default

    def copy(self):
        return self

    __copy__ = copy

    def __reduce__(self):
        return _held_again, (type(self), self.what, {key: value for key, value in self.entries()}, self.absent)

    def _refuse(self, *_args, **_kwargs):
        raise TypeError("the %s are not to be changed" % self.what)

    __setitem__ = __delitem__ = __ior__ = __or__ = __ror__ = _refuse
    pop = popitem = setdefault = update = clear = _refuse


class HandedOn(Held):
    """A Held of what step 5h hands on to step 5 (bake/land/heights_pieces.py): asking for a part it does not hand on stops step 5 with its name."""

    left_out = "step 5h hands on no %s in its %s: put it in bake/land/heights_pieces.py"

    def __init__(self, what, source, reach=None):
        super().__init__(what, source, source.keys() if reach is None else reach)


class Asked(Held):
    """A Held that answers by key alone. Walking it stops the run, so the order it was filled in reaches no result and counts in no sum of it
    (bake/land/window_pieces.py value_bytes())."""

    def _refuse_walk(self, *_args, **_kwargs):
        raise NotHeld("the %s of a height window's problem are asked by key: their order is not held" % self.what)

    __iter__ = __reversed__ = keys = values = items = _refuse_walk


class LeftOut(Asked):
    """A part the problem does not hold at all: any use of it stops the run, also whether it is empty."""

    def __init__(self, what, source=(), reach=()):
        super().__init__(what, dict(source), reach)

    def _refuse_use(self, *_args, **_kwargs):
        raise NotHeld("the problem of a height window does not hold the %s: they were left out" % self.what)

    __len__ = __bool__ = _refuse_use


class Growing(dict):
    """A dict a solve adds its results to: asking for what neither the problem nor the solve put in stops the run."""

    def __contains__(self, key):
        return dict.__contains__(self, key) or self.__missing__(key)

    def __missing__(self, key):
        raise NotHeld("a height window's solve asked for %s, which its problem does not hold" % (key,))

    def get(self, key, default=None):
        return self[key]


def _held_again(kind, what, values, absent):
    return kind(what, values, values.keys() | absent)
