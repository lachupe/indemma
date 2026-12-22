"""The front stairs as the steps after the layout step read them (kind `layout_stair`, one a room with a front stair, keyed by room
key; bake/layout_rooms/transform_layout_rooms.py writes them): {MMapper id: ends}, the rooms of front_stairs.json, from the bake's
piece store, never the file."""
from __future__ import annotations

from bake.layout_rooms.kinds import NAME, STAIR
from bake.shared import room_ids


class NoStairs(LookupError):
    """The layout step (3l) has not run on the store."""


def ids_of(reader):
    """{MMapper id (str): ends} of every `layout_stair` piece in `reader` (a store's reader). Raises NoStairs where the layout step has
    not run; a room key the map does not hold is an error."""
    if reader.step(NAME)["code"] is None:
        raise NoStairs("the layout step (bake.layout_rooms.transform_layout_rooms) has not run on this store")
    ids = room_ids.ids_of(reader)
    return {ids[key]: ends for key, ends in reader.all(STAIR).items()}


def stored_ids(map_path, path=None):
    """ids_of() read from the bake's piece store (`path`, else the checkout's). `map_path` is not read: the planes stage hands it over,
    and a change of that file's code solves every plane tile again."""
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(path or paths.bake_store(), create=False)
    try:
        return ids_of(store.reader())
    finally:
        store.close()
