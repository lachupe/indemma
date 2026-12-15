from __future__ import annotations

import hashlib
import json
import os

from bake.inputs import room_reading
from bake.shared import keys as room_keys

FILES = "reading.files"


def indexed(readings):
    return {key: [room_reading.version_of(row), hashlib.sha256(json.dumps(row, separators=(",", ":")).encode()).hexdigest()]
            for key, row in readings.items()}


def updates(tx, directory, before, now, owner, rebuild):
    """Only revisit keys changed in one source. A removed winner exposes the next version, with sorted file order breaking ties."""
    cache, index, changed = {}, {}, set()

    def rows(name):
        if name not in cache:
            cache[name] = room_reading.stored_readings([os.path.join(directory, name)])
        return cache[name]

    names = set(tx.keys(FILES)) | set(now) if rebuild else before.keys() | now.keys()
    for name in sorted(names):
        if not rebuild and before.get(name) == now.get(name):
            continue
        old = tx.get(FILES, name) or {}
        current = indexed(rows(name)) if name in now else {}
        if name in now:
            tx.put(FILES, name, current, owner)
            index[name] = current
        else:
            tx.remove(FILES, name, owner)
        changed.update(k for k in old.keys() | current.keys() if rebuild or old.get(k) != current.get(k))
    tx.refresh_index(FILES, iter)
    if rebuild:
        changed.update(tx.keys("reading"))
        changed.update(tx.keys("reading.order"))
    selected = {}
    for key in sorted(changed):
        names = tx.readers(FILES, (key,))
        if not names or tx.get("room.pm", key) is None:
            continue
        for name in names:
            if name not in index:
                index[name] = tx.get(FILES, name)
        winner = max(names, key=lambda n: (index[n][key][0], n))
        selected[key] = rows(winner)[key]
    return selected, changed


def load_readings(mm, path):
    """{MMapper id: reading} of the stored readings (tools/room_reading.py's store, keyed by the overlay keys it
    makes with its own salt, which differ from ours only for the rare `local:` keys)."""
    store = room_reading.stored_readings([path])
    own = room_keys.overlay_keys(mm)
    index = {key: i for i, key in own.items()}
    return {index[key]: r for key, r in store.items() if key in index}
