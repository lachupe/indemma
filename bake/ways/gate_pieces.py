from __future__ import annotations

from bake.ways import way_records

KIND = "way_gate"
BY = "way_gates"


def put(tx, doc, sockets):
    return way_records.put_kind(tx, KIND, way_records.gated_rows(doc, sockets), BY)


def lay(doc, tx):
    return way_records.lay_gates(doc, tx.all(KIND))


def step(store, world_dir, given=None, say=print):
    doc = way_records.taken(given)
    gated = way_records.gated_rows(doc, way_records.sockets_in(world_dir)) if doc is not None else {}
    with store.tx() as tx:
        way_records.put_kind(tx, KIND, gated, BY)
        moved = dict(tx.puts)
    if doc is None:
        say("way records: none given and none in data/world: the world has no way records")
        return 0
    if not given:
        say("way records: no --ways: the last world's records (data/world)")
    say("way records: %d ways through a gem's ring gate drawn by the gem (socket_bed.gates_of()); pieces %d changed, %d the same, %d removed" % (
        len(gated), moved["changed"], moved["same"], moved["removed"]))
    return way_records.report(doc, say)
