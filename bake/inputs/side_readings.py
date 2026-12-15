import json
import os

from bake.inputs import room_reading


def load_sides(mm, sides_dir, map_path):
    """{room id: stored sides reading} for the rooms whose reading matches the room's current text."""
    import gzip
    from bake.shared import keys as room_keys
    out = {}
    if not os.path.isdir(sides_dir):
        return out
    rmm = room_reading.load(map_path)
    index = {k: i for i, k in room_keys.overlay_keys(mm).items()}
    for name in sorted(os.listdir(sides_dir)):
        if name.endswith(".jsonl.gz"):
            for line in gzip.open(os.path.join(sides_dir, name), "rt"):
                r = json.loads(line)
                i = index.get(r.get("key"))
                if i is not None and i in rmm and r.get("text_hash") == room_reading.text_hash(rmm, i):
                    out[i] = r
    return out
