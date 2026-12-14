"""The people pieces as the steps after the people step read them (kind `people`, one a room: {people, by, id}; bake/people/transform_people.py
writes them): {MMapper id: people}, the land's fronts' question, from the bake's piece store, never people.json."""
from __future__ import annotations

KIND = "people"


class NoPeople(LookupError):
    """The people step (2p) has not run on the store."""


def rows_of(reader):
    """{room key: {people, by, id}} of every room's people piece in `reader`; raises NoPeople where step 2p has not run."""
    from bake.people.transform_people import NAME
    if reader.step(NAME)["code"] is None:
        raise NoPeople("the people step (bake.people.transform_people) has not run on this store")
    return reader.all(KIND)


def doc_of(reader):
    """people.json's rooms/ids/by mapping built from the store's people pieces; raises NoPeople where step 2p has not run."""
    rows = rows_of(reader)
    return {
        "people": {key: str(row.get("people", "")) for key, row in sorted(rows.items())},
        "ids": {str(row["id"]): str(row.get("people", "")) for row in rows.values()},
        "by": {key: str(row.get("by", "")) for key, row in sorted(rows.items())},
    }


def ids_of(reader):
    """{MMapper id (str): people} of every room's people piece in `reader` (a store or its reader): empty where the map knows no
    people. Raises NoPeople where the people step has not run (its completion record, not its pieces: a room with no known
    people has no piece)."""
    return {str(row["id"]): row["people"] for row in rows_of(reader).values()}


def stored_ids(path=None):
    """ids_of() read from the bake's piece store (`path`, else the checkout's)."""
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(path or paths.bake_store(), create=False)
    try:
        return ids_of(store.reader())
    finally:
        store.close()
