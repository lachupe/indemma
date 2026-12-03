"""The rooms of one way record of data/world/edges.json.gz, for the bake's Python readers (fact `exit.record`, FIX.833).

Every exit of the map is exactly one record: a mirrored pair names both rooms (`a`, `b`); a bent exit, a loop and an exit with
several rooms are a one-face record of `a` alone with the room it leads to in `far` (src/shared/rooms/edge_way.gd far_of(),
which this mirrors). A reader that asks for a record's two rooms asks here, never `x['b']`: a one-face record has none.
"""
from __future__ import annotations


def rooms_of(x: dict) -> tuple[str, str] | None:
    """(a, the room across) of a way record: `b` of a pair, `far` of a one-face record; None for a record of no exit
    across (a side with no `a`, or a one-face record leading to no room of the map)."""
    a = str(x.get('a') or '')
    other = str(x.get('b') or x.get('far') or '')
    if not a or not other:
        return None
    return a, other
