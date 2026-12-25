from __future__ import annotations

from bake.edge_land import side_way_pieces

END = "way_end"
READS = "way_reads"
KINDS = (END,)
BY = "way_land"


def put(tx, ends):
    from bake.ways import way_records
    return way_records.put_kind(tx, END, ends, BY)


def put_reads(tx, held):
    from bake.ways import way_records
    return way_records.put_kind(tx, READS, held, BY)


def put_delta(tx, ends, held, done, gone):
    for rid in sorted(done):
        if rid in ends:
            tx.put(END, rid, ends[rid], BY)
        else:
            tx.remove(END, rid, BY)
        tx.put(READS, rid, held[rid], BY)
    for rid in sorted(gone):
        tx.remove(END, rid, BY)
        tx.remove(READS, rid, BY)
    return dict(tx.puts)


def ends_of(tx):
    if tx.step(BY)["code"] is None:
        return None
    ends = tx.all(END)
    return {k: ends[k] for k in sorted(ends)}


def doc(tx, schema):
    ends = ends_of(tx)
    if ends is None:
        return None
    return {"schema": schema, "tool": "bake/ways/land_ways.py", "ends": ends,
            "sides": {"rows": tx.all(side_way_pieces.KIND), "schema": schema}}
