"""The land faces' census on a world folder (bake/drawn_sides.py census(), which says what each row counts): sides with "nothing
across" that a drawn room touches, room_land neighbours that are not beside the side where the rooms are drawn, crest members read
off their drawn cell. Reads the shipped map and found.json's `bake` (the drawn layout) and WORLD_DIR's edges.json.gz,
room_land.json.gz and landform_groups.json; bakes nothing.

    python3 tools/land_faces_census.py [WORLD_DIR] [--top=10] [--rooms=ID,...] [--json=FILE]
"""
from __future__ import annotations

import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import drawn_sides  # noqa: E402
from bake import paths as store_paths  # noqa: E402


def _read(path):
    if not os.path.exists(path):
        return {}
    with (gzip.open if path.endswith(".gz") else open)(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def main(argv):
    import argparse
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world", nargs="?", default=os.path.join(store_paths.ROOT, "data", "world"))
    ap.add_argument("--top", type=int, default=10)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--json", default=None)
    a = ap.parse_args(argv)
    layout, _rooms = drawn_sides.read_drawn()
    found = drawn_sides.census(layout, _read(os.path.join(a.world, "edges.json.gz")).get("edges") or (),
                               _read(os.path.join(a.world, "room_land.json.gz")).get("rooms") or {},
                               _read(os.path.join(a.world, "landform_groups.json")).get("crest") or ())
    print(json.dumps({k: len(v) for k, v in found.items()}))
    for name, rows in found.items():
        for r in rows[:a.top]:
            print(name, r)
    for k in [x for x in a.rooms.split(",") if x]:
        print(k, {name: [r for r in rows if r.get("room") == k] for name, rows in found.items()})
    if a.json:
        with open(a.json, "w") as handle:
            json.dump(found, handle)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
