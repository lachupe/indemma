"""Translate a solitary owner's rectangle on an otherwise empty storey."""
from __future__ import annotations

import gzip
import json
import os
import sys

from bake.ground_owners import ground_owners as owners


def translated(record, change):
    room = change["room"]
    x, y, z = change["cell"]
    frame = record["frames"].get(change["frame"], {})
    cells = frame.get("storeys", {}).get(str(z), {})
    if len(cells) != 1 or frame.get("base") != owners.SURROUND:
        return False
    key, rects = next(iter(cells.items()))
    left, top = map(int, key.split(","))

    def rectangle(a, b):
        return [[a - 0.5, b - 0.5, a + 0.5, b + 0.5, [[owners.ROOM + room, owners.SEEN + room], [owners.SURROUND, ""]]]]

    if rects != rectangle(left, top):
        return False
    del cells[key]
    cells[owners.cell_key(x, y)] = rectangle(x, y)
    return True


def export(base, change):
    with gzip.open(os.path.join(base, "tmp", "previous", owners.FILE)) as source:
        record = json.load(source)
    if not translated(record, change) or owners.faults(record):
        return 76
    owners.write(record, os.path.join(base, "out"))
    print("ground owners: moved one rectangle in %s" % change["frame"])
    return 0


if __name__ == "__main__":
    sys.exit(export(sys.argv[1], json.loads(sys.argv[2])))
