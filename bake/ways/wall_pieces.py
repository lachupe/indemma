from __future__ import annotations

from bake.ways import way_records

KIND = "way_wall"
BY = "side_walls"
COURSE_GATE_BY = "a gate of a town ring's own course: its cut is the way's opening, its frame the faces' (side_pieces.face_walls())"


def put(tx, answers):
    return way_records.put_kind(tx, KIND, answers, BY)


def lay(doc, tx):
    answers = tx.all(KIND)
    if not answers:
        return 0
    changed = way_records.walled(doc, answers)
    course_gates(way_records.sides(doc), answers)
    return changed


def course_gates(rows, answers):
    """Marks the rows whose answer is a town ring's own gate (`ring_gate`): way_rules.ring_restored() holds them to the gate's own cut."""
    for key, answer in answers.items():
        if answer.get("ring_gate") and key in rows:
            rows[key].setdefault("by", {})["ring_gate"] = COURSE_GATE_BY


def step(store_path, answers):
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            return put(tx, answers)
    finally:
        store.close()
