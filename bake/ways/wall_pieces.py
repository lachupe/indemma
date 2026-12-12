from __future__ import annotations

from bake.ways import way_records

KIND = "way_wall"
BY = "side_walls"


def put(tx, answers):
    return way_records.put_kind(tx, KIND, answers, BY)


def lay(doc, tx):
    answers = tx.all(KIND)
    return way_records.walled(doc, answers) if answers else 0


def step(store_path, answers):
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            return put(tx, answers)
    finally:
        store.close()
