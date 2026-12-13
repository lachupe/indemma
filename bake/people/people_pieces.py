"""The people pieces as the steps after the people step read them (kind `people`, one a room: {people, by, id}; bake/people/transform_people.py
writes them): {MMapper id: people}, the land's fronts' question, from the bake's piece store, never people.json."""
from __future__ import annotations

KIND = "people"


class NoPeople(LookupError):
    """The store holds no people piece: the people step (2p) has not run."""


def ids_of(reader):
    """{MMapper id (str): people} of every room's people piece in `reader` (a store or its reader); raises NoPeople where there is none."""
    rows = reader.all(KIND)
    if not rows:
        raise NoPeople("the store holds no %s pieces: run the people step (bake.people.transform_people) first" % KIND)
    return {str(row["id"]): row["people"] for row in rows.values()}


def stored_ids(path=None):
    """ids_of() read from the bake's piece store (`path`, else the checkout's)."""
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(path or paths.bake_store(), create=False)
    try:
        return ids_of(store.reader())
    finally:
        store.close()
