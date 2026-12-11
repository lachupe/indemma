from __future__ import annotations

import argparse
import subprocess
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


def seated_of(ways, doc):
    from bake.ways import placed_ways, way_heights
    rooms = list(ways.w.catalogue.keys)
    ground = {}
    for rid in placed_ways.ordered(rooms):
        own = {d: e for d, e in ways.records(rid).items() if e.get("ground")}
        if own:
            ground[rid] = own
    laid = {k: dict(room) for k, room in doc["ends"].items()}
    for rid, own in ground.items():
        laid.setdefault(rid, {}).update(own)
    return {"ends": ground, "heights": way_heights.of_records(ways.laid, set(rooms), ways.far, laid)}


def step(store, seated_doc, say=print):
    import collections
    doc = way_records.taken(None, store, "shell")
    with store.tx() as tx:
        new = put(tx, doc, seated_doc)
        moved = dict(tx.puts)
    kinds = collections.Counter(seated_doc["ends"][k][d].get("way", "") for k, d in new)
    say("way records: %d ends over the ground seated on the final land (%s); pieces %d changed, %d the same, %d removed" % (
        len(new), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), moved["changed"], moved["same"], moved["removed"]))
    return len(new)


def seat(store, map_folder, world, shell, edges, people=None, say=print, project=None):
    from bake.layout import baked_layout
    from bake.ways import land_ways
    land_ways.laid_out(store, map_folder, world, edges, people, say, step_tag=STEP, stage=baked_layout.SEAT)
    doc = way_records.taken(None, store, "shell")
    if not doc.get("ends"):
        raise ValueError("way records: none to seat")
    with store.tx() as tx:
        ways = land_ways.ways_of(tx, map_folder, world, shell, project, baked_layout.SEAT)
    return step(store, seated_of(ways, doc), say)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.seat_pieces",
                                     description="The ground ends seated on the final land (its layout laid out by bake_ways.gd in the step's hand-over "
                                     "home and put as the seat stage's layout pieces, the ends decided in Python) and every end's heights over the "
                                     "records through the cave shell, put as pieces (way_ground_seat, way_height).")
    for name in ("map", "world", "shell", "edges"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--people", default=None)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        seat(store, a.map, a.world, a.shell, a.edges, a.people)
    except (ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
