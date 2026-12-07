from __future__ import annotations

from bake.room_facts import presentation as p
from bake.sides import door_models


def by_id(rid):
    return (int(rid), rid)


def record_of(step, rid):
    layout = step.layout
    if not layout.stands(rid):
        return {}
    rooms = layout.house(rid)
    for room in rooms:
        model = door_models.building_model(step, room)
        if model:
            record = {"rooms": rooms, "model": model}
            front = layout.house_facing(rid)
            if front:
                record["front"] = {"room": front["room"], "dir": front["dir"], "to": front["to"], "door": front["door"]}
            return record
    return {}


def records(step):
    out, seen = [], set()
    for rid in sorted(step.catalogue.rooms, key=by_id):
        key = step.layout.house_key(rid)
        if key:
            if key in seen:
                continue
            seen.add(key)
        record = record_of(step, rid)
        if record:
            out.append(record)
    return out


def models(houses):
    return {room: house["model"] for house in houses for room in house["rooms"]}


def models_inside(step, held):
    return [room for room in held if p.house_inside(step, [room])]
