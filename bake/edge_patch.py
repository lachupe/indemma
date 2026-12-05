"""The door patch of a hand edit as the difference of two edge tables (FEAT.516, ADR 0257 D8; FEAT.207 step 3): the edge step run whole
with the user's overlay (tools/door_rebake.sh) against the kept edges file. No declared reach: every face whose edge or door differs
is in the patch, so it is exact by construction, also where a room moved.

    python3 -m bake.edge_patch BASE.json.gz EMIT.json.gz OUT.json --map=MAP [--rooms=ID,ID]

The client's format (EdgeWays.lay_patch()): {"schema", "base" (the sha256 of BASE's bytes: the client lays the patch over that file
only), "rooms" (the edit's rooms, as given), "faces" (sorted: every face of an edge of NEW that differs from or is missing in BASE,
of an edge of BASE gone from NEW, and every face whose door differs, is new or is gone), "doors" ({face: NEW's door} for every face
of `faces` that has one; a face of `faces` with none has none), "edges" ({edge key: NEW's record} of every edge of NEW with a face
in `faces`)}. The kept file is the land bake's marked table (bake/coarse_bodies.py extras()): the edge step's table with the gem fronts'
marks (bake/gem_fronts.py apply(): a way into a gem-fronted space keeps no doorway or portal piece) and the coarse marks. So NEW is marked
as the land bake marks it (gem_fronts.apply() with the map's hand fronts: its records keep `portal.gem` where the edit touches a gem
way), and the compare ignores the coarse marks only (coarse_bodies.MARKS: they need the land, which a door edit does not move).

Exit 0 written, 2 usage or an unreadable file.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
import os
import sys

from bake import edge_pieces, gem_fronts
from bake.coarse_bodies import MARKS     # the land bake's coarse marks (their owner): ignored in the compare

SCHEMA = 1


def _plain(record):
    return {k: v for k, v in record.items() if k not in MARKS}


def faces_of(record):
    out = ["%s:%s" % (record["a"], record["dir_a"])]
    if record.get("b"):
        out.append("%s:%s" % (record["b"], record["dir_b"]))
    return out


def patch(base_table, new_table, rooms=(), base="", fronts=None):
    """The patch laying `new_table`'s differences over `base_table` (the module's format); `base` the stamp of the kept file; `fronts`
    the gem fronts (gem_fronts.hand_fronts()) NEW is marked with as the land bake marks the kept file (None: NEW is compared as it is)."""
    marked = copy.deepcopy(new_table["edges"])
    if fronts is not None:
        gem_fronts.apply(marked, fronts)
    old_edges = {r["key"]: _plain(r) for r in base_table["edges"]}
    new_edges = {r["key"]: r for r in marked}
    faces = set()
    for key, record in new_edges.items():
        if old_edges.get(key) != record:
            faces.update(faces_of(record))
    for key, record in old_edges.items():
        if key not in new_edges:
            faces.update(faces_of(record))
    old_doors, new_doors = base_table.get("doors", {}), new_table.get("doors", {})
    for face in set(old_doors) | set(new_doors):
        if old_doors.get(face) != new_doors.get(face):
            faces.add(face)
    edges = {key: record for key, record in new_edges.items() if any(f in faces for f in faces_of(record))}
    return {"schema": SCHEMA, "base": base, "rooms": [str(r) for r in rooms], "faces": sorted(faces),
            "doors": {face: new_doors[face] for face in sorted(faces) if face in new_doors}, "edges": edges}


def stamp(path):
    """The stamp of a kept edges file: the sha256 of its bytes (EdgeTable.base_of(), the client's check), "" where there is none."""
    if not os.path.isfile(path):
        return ""
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def read(path):
    with open(path, "rb") as handle:
        data = handle.read()
    return json.loads(edge_pieces.ungz(data) if path.endswith(".gz") else data)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The door patch: the faces of EMIT that differ from the kept edges file BASE.")
    parser.add_argument("base")
    parser.add_argument("emit")
    parser.add_argument("out")
    parser.add_argument("--map", required=True, help="the map the gem fronts are resolved on (gem_fronts.hand_fronts())")
    parser.add_argument("--rooms", default="")
    a = parser.parse_args(argv)
    try:
        made = patch(read(a.base), read(a.emit), [r for r in a.rooms.split(",") if r], stamp(a.base), gem_fronts.hand_fronts(a.map))
    except (OSError, ValueError, KeyError) as error:
        print("edge_patch: %s" % error, file=sys.stderr)
        return 2
    folder = os.path.dirname(os.path.abspath(a.out))
    os.makedirs(folder, exist_ok=True)
    temporary = a.out + ".part"
    with open(temporary, "w", encoding="utf-8") as handle:
        json.dump(made, handle, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    os.replace(temporary, a.out)
    print("edge_patch: %d faces, %d doors, %d edges -> %s" % (len(made["faces"]), len(made["doors"]), len(made["edges"]), a.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
