from __future__ import annotations

import argparse
import os
import sys

from bake.ways import way_records

SEAT = "way_ground_seat"
HEIGHT = "way_height"
KINDS = (SEAT, HEIGHT)
BY = "way_seat"
STEP = "8s"


def put(tx, doc, seated_doc):
    seated = seated_doc["ends"]
    old, new = way_records.ground_ends(doc["ends"]), way_records.ground_ends(seated)
    if old != new:
        raise ValueError("way records: over the ground on one land only: %s" % sorted(old ^ new)[:20])
    way_records.put_kind(tx, SEAT, {k: {d: e for d, e in room.items() if e.get("ground")} for k, room in seated.items()
                                     if any(e.get("ground") for e in room.values())}, BY)
    way_records.put_kind(tx, HEIGHT, seated_doc.get("heights") or {}, BY)
    return sorted(new)


def lay(doc, tx):
    way_records.lay_seats(doc, tx.all(SEAT))
    way_records.put_heights(doc, tx.all(HEIGHT))


def step(store, given, seated_path, say=print):
    import collections
    doc = way_records.taken(given, store, "shell")
    seated_doc = way_records.read(seated_path)
    with store.tx() as tx:
        new = put(tx, doc, seated_doc)
        moved = dict(tx.puts)
    kinds = collections.Counter(seated_doc["ends"][k][d].get("way", "") for k, d in new)
    say("way records: %d ends over the ground seated on the final land (%s); pieces %d changed, %d the same, %d removed" % (
        len(new), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), moved["changed"], moved["same"], moved["removed"]))
    return len(new)


def seat_command(map_folder, world, out, shell, edges, people, records):
    return ["env", "MUME_WORLD_FINE=%s" % world, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map_folder,
            "--out=%s" % out, "--shell-rooms=%s" % shell, "--edges=%s" % edges, "--seat=ground", "--records=%s" % records] + (
        ["--people=%s" % people] if people else [])


def seat(store, given, map_folder, world, shell, edges, people=None, say=print):
    import subprocess
    from bake.shared import paths
    from bake.ways import way_export
    with paths.handover(STEP) as home:
        records = way_export.export(store, given, os.path.join(home, "records.json.gz"), "shell", say)
        if records is None:
            raise ValueError("way records: none to seat")
        seated = os.path.join(home, "seated.json.gz")
        subprocess.run(seat_command(map_folder, os.path.abspath(world), seated, shell, edges, people, records), cwd=paths.ROOT, check=True)
        return step(store, given, seated, say)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.seat_pieces",
                                     description="The ground ends seated on the final land (bake_ways.gd --seat=ground, handed the records through "
                                     "the cave shell in the step's hand-over home) and every end's heights, put as pieces (way_seat, way_height).")
    parser.add_argument("--ways", default=None, help="the way bake's records (release step 6m)")
    for name in ("map", "world", "shell", "edges"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--people", default=None)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        seat(store, a.ways, a.map, a.world, a.shell, a.edges, a.people)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
