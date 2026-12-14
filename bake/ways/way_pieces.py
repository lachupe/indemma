from __future__ import annotations

END = "way_end"
SIDE = "way_side"
LEDGE = "ledge_course"
READS = "way_reads"
KINDS = (END, SIDE, LEDGE)
BY = "way_land"


def put(tx, ends, sides, ledges):
    from bake.ways import way_records
    way_records.put_kind(tx, END, ends, BY)
    way_records.put_kind(tx, LEDGE, ledges, BY)
    return way_records.put_kind(tx, SIDE, sides, BY)


def put_reads(tx, held):
    from bake.ways import way_records
    return way_records.put_kind(tx, READS, held, BY)


def put_delta(tx, ends, sides, ledges, held, done, gone, update_sides=True, update_ledges=True):
    from bake.ways import way_records
    for rid in sorted(done):
        if rid in ends:
            tx.put(END, rid, ends[rid], BY)
        else:
            tx.remove(END, rid, BY)
        tx.put(READS, rid, held[rid], BY)
    for rid in sorted(gone):
        tx.remove(END, rid, BY)
        tx.remove(READS, rid, BY)
    if update_ledges and ledges is not None:
        way_records.put_kind(tx, LEDGE, ledges, BY)
    if update_sides:
        way_records.put_kind(tx, SIDE, sides, BY)
    return dict(tx.puts)


def ledges(tx):
    return tx.all(LEDGE)


def doc(tx, schema):
    if tx.step(BY)["code"] is None:
        return None
    ends = tx.all(END)
    return {"schema": schema, "tool": "bake/ways/land_ways.py", "ends": {k: ends[k] for k in sorted(ends)},
            "sides": {"rows": tx.all(SIDE), "schema": schema}}
