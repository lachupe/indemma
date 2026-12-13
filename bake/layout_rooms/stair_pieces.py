"""The front stairs as the steps after the layout step read them (kind `layout_stair`, one a room with a front stair, keyed by room
key; bake/layout_rooms/transform_layout_rooms.py writes them): {MMapper id: ends}, the rooms of front_stairs.json, from the bake's
piece store, never the file."""
from __future__ import annotations

from bake.layout_rooms.kinds import STAIR


class NoStairs(LookupError):
    """The layout step (3l) has not run on the store."""


def ids_of(reader, ids):
    """{MMapper id (str): ends} of every `layout_stair` piece in `reader` (a store or its reader); `ids` is {room key: MMapper id}.
    Raises NoStairs where the layout step has not run; a room key the map does not hold is an error."""
    from bake.layout_rooms.transform_layout_rooms import NAME
    if reader.step(NAME)["code"] is None:
        raise NoStairs("the layout step (bake.layout_rooms.transform_layout_rooms) has not run on this store")
    return {str(ids[key]): ends for key, ends in reader.all(STAIR).items()}


def stored_ids(map_path, path=None):
    """ids_of() read from the bake's piece store (`path`, else the checkout's), the room keys of the map at `map_path`."""
    from bake.inputs import room_reading
    from bake.shared import keys as keys_mod, paths
    from bake.shared.store import Store
    ids = {key: str(mm_id) for mm_id, key in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    store = Store(path or paths.bake_store(), create=False)
    try:
        return ids_of(store.reader(), ids)
    finally:
        store.close()
