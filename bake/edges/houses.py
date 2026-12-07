from __future__ import annotations

from bake.room_facts import presentation as p
from bake.sides import door_models


def by_id(rid):
    return (int(rid), rid)


def record_of(step, rid):
    layout = step.layout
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


def part(step, rid):
    key = step.layout.house_key(rid)
    record = record_of(step, rid)
    if not key and not record:
        return {}
    return {"key": key, "record": record, "inside": [room for room in record.get("rooms", ()) if p.house_inside(step, [room])]}


def parts(step):
    return {rid: found for rid, found in ((rid, part(step, rid)) for rid in step.catalogue.rooms) if found}


def kept(parts):
    out, seen = [], set()
    for rid in sorted(parts, key=by_id):
        found = parts[rid]
        if found["key"]:
            if found["key"] in seen:
                continue
            seen.add(found["key"])
        if found["record"]:
            out.append(found)
    return out


def joined(parts):
    return [found["record"] for found in kept(parts)]


def records(step):
    return joined(parts(step))


def models(houses):
    return {room: house["model"] for house in houses for room in house["rooms"]}


def models_inside(parts, held):
    inside = {room for found in kept(parts) for room in found["inside"]}
    return [room for room in held if room in inside]
