"""The props pieces (bake/props/kinds.py) as the readers of the bake ask for them: the checkout's store opened read-only. A store that is
missing, or holds no props pieces, is an error (NoStore, NoProps): the props step has not run."""
from __future__ import annotations

from bake.props import kinds


class NoProps(RuntimeError):
    pass


def rooms_of(tx):
    """{overlay key: entry} of every room's props piece; raises NoProps where there is none (the props step has not run)."""
    rooms = tx.all(kinds.ROOM)
    if not rooms:
        raise NoProps("the store holds no props pieces: run the props step")
    return rooms


def load(store_file=None):
    """rooms_of() on the checkout's piece store (bake/shared/store.py store_path()), opened read-only; raises NoStore where there is no
    store and NoProps where it holds no props piece."""
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path(), create=False)
    try:
        return rooms_of(store.reader())
    finally:
        store.close()
