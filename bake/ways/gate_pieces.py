from __future__ import annotations

from bake.ways import way_records

KIND = "way_gate"
BY = "way_gates"


def put(tx, doc, sockets):
    return way_records.put_kind(tx, KIND, way_records.gated_rows(doc, sockets), BY)


def lay(doc, tx):
    return way_records.lay_gates(doc, tx.all(KIND))


def step(store, sockets, say=print):
    doc = way_records.base(store.reader())
    gated = way_records.gated_rows(doc, sockets)
    with store.tx() as tx:
        way_records.put_kind(tx, KIND, gated, BY)
        moved = dict(tx.puts)
    say("way records: %d ways through a gem's ring gate drawn by the gem (socket_bed.gates_of()); pieces %d changed, %d the same, %d removed" % (
        len(gated), moved["changed"], moved["same"], moved["removed"]))
    return way_records.report(doc, say)


def main(argv=None):
    """Release step 7v: the ring gates of the world bake's surface.json sockets (its piece in the bake store, world_io.file_of()) put as the
    way records' pieces in the bake store."""
    import argparse
    import json
    from bake.shared import world_io
    from bake.shared.store import Store, store_path
    parser = argparse.ArgumentParser(description=main.__doc__)
    parser.add_argument("--stage", default="world", help="the world bake stage whose surface.json piece it reads")
    args = parser.parse_args(argv)
    store = Store(store_path())
    try:
        surface = json.loads(world_io.file_of(store.reader(), world_io.SURFACE, args.stage))
        step(store, way_records.sockets_of(surface))
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
