from __future__ import annotations

GROUND = "side_ground"
MARK = "coarse_mark"
KINDS = (GROUND, MARK)
BY = "land.side_ground"


def ground_of(floors, landforms, hill, off, dry):
    rooms = {}
    for rid, floor in floors.items():
        if not isinstance(floor, (int, float)):
            continue
        row = {"floor": floor}
        if landforms.get(rid):
            row["landform"] = landforms[rid]
        if rid in hill:
            row["hill"] = True
        if rid in off:
            row["off"] = True
        if rid in dry:
            row["dry"] = dry[rid]
        rooms[str(rid)] = row
    return rooms


def put(store, ground, marks):
    with store.tx() as tx:
        for kind, rows in ((GROUND, ground), (MARK, marks)):
            for key, row in rows.items():
                tx.put(kind, key, row, BY)
            for key in tx.keys(kind):
                if key not in rows:
                    tx.remove(kind, key, BY)
        return dict(tx.puts)


def read(tx):
    ground = tx.all(GROUND)
    if not ground:
        raise LookupError("no %s pieces in the store: step 5 (the land) has not put the ground the side plan stands on" % GROUND)
    return ground, tx.all(MARK)
