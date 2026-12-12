from __future__ import annotations

from bake.ways import way_records

KIND = "way_gate"
BY = "way_gates"


def put(tx, doc, sockets):
    return way_records.put_kind(tx, KIND, way_records.gated_rows(doc, sockets), BY)


def lay(doc, tx):
    return way_records.lay_gates(doc, tx.all(KIND))


def step(store, world_dir, say=print):
    doc = way_records.base(store.reader())
    gated = way_records.gated_rows(doc, way_records.sockets_in(world_dir)) if doc is not None else {}
    with store.tx() as tx:
        way_records.put_kind(tx, KIND, gated, BY)
        moved = dict(tx.puts)
    if doc is None:
        say("way records: the way bake has not run in this store: the world has no way records")
        return 0
    say("way records: %d ways through a gem's ring gate drawn by the gem (socket_bed.gates_of()); pieces %d changed, %d the same, %d removed" % (
        len(gated), moved["changed"], moved["same"], moved["removed"]))
    return way_records.report(doc, say)


def main(argv=None):
    """Release step 7v: the ring gates of the world in --world (its surface.json's sockets) put as the way records' pieces in the bake store."""
    import argparse
    from bake.shared.store import Store, store_path
    parser = argparse.ArgumentParser(description=main.__doc__)
    parser.add_argument("--world", required=True, help="the step's in/ folder: the world bake's surface.json")
    args = parser.parse_args(argv)
    store = Store(store_path())
    try:
        step(store, args.world)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
