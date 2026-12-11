from __future__ import annotations

import argparse
import sys

from bake.ways import way_records

SEAT = "way_ground_seat"
HEIGHT = "way_height"
KINDS = (SEAT, HEIGHT)
BY = "way_seat"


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


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.seat_pieces",
                                     description="The ground ends seated on the final land and every end's heights (bake_ways.gd --seat=ground) "
                                     "put as pieces (way_seat, way_height).")
    parser.add_argument("--ways", default=None, help="the way bake's records (release step 6m)")
    parser.add_argument("--seated", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        step(store, a.ways, a.seated)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
