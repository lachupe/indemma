from __future__ import annotations

END = "way_end"
SIDE = "way_side"
KINDS = (END, SIDE)
BY = "way_land"


def put(tx, ends, sides):
    from bake.ways import way_records
    way_records.put_kind(tx, END, ends, BY)
    return way_records.put_kind(tx, SIDE, sides, BY)


def doc(tx, schema):
    ends = tx.all(END)
    if not ends:
        return None
    return {"schema": schema, "tool": "bake/ways/land_ways.py", "ends": {k: ends[k] for k in sorted(ends)},
            "sides": {"rows": tx.all(SIDE), "schema": schema}}
