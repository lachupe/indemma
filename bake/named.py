"""What a record names: the rooms of a set that a value names anywhere in it."""
from __future__ import annotations


def rooms_named(x, ids):
    """The members of `ids` a record names anywhere in it (dict keys and values at any depth, as strings)."""
    out, todo = set(), [x]
    while todo:
        value = todo.pop()
        if isinstance(value, dict):
            out.update(str(k) for k in value if str(k) in ids)
            todo.extend(value.values())
        elif isinstance(value, (list, tuple, set, frozenset)):
            todo.extend(value)
        elif isinstance(value, (str, int)) and not isinstance(value, bool) and str(value) in ids:
            out.add(str(value))
    return out
