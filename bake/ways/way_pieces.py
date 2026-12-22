from __future__ import annotations

from bake.edge_land import way_side_pieces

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


def doc(tx, schema):
    if tx.step(BY)["code"] is None:
        return None
    ends = tx.all(END)
    return {"schema": schema, "tool": "bake/ways/land_ways.py", "ends": {k: ends[k] for k in sorted(ends)},
            "sides": {"rows": tx.all(way_side_pieces.KIND), "schema": schema}}
