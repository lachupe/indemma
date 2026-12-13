from __future__ import annotations

from bake.inputs import room_reading
from bake.shared import keys as room_keys


def load_readings(mm, path):
    """{MMapper id: reading} of the stored readings (tools/room_reading.py's store, keyed by the overlay keys it
    makes with its own salt, which differ from ours only for the rare `local:` keys)."""
    store = room_reading.stored_readings([path])
    own = room_keys.overlay_keys(mm)
    index = {key: i for i, key in own.items()}
    return {index[key]: r for key, r in store.items() if key in index}
