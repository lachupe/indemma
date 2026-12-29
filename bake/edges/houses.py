from __future__ import annotations

from bake.layout_py.overlay_check import MODEL_BUILT
from bake.room_rules.room_facts.catalogue import SIDES
from bake.room_rules.side_records import door_models, plot_house

MINIATURE = "miniature"
FRONT = "front"
SHELL_FIELDS = ("at", "fit", "facing", "model_height", "model_scale", "model_shift")


def by_id(rid):
    return (int(rid), rid)


def record_of(step, rid):
    stood = door_models.standing(step, rid) if step.layout.house(rid) else {"model": ""}
    if not stood["model"]:
        return {}
    record = {"rooms": step.layout.house(rid), "model": stood["model"]}
    if stands := door_models.stand_rooms(step, record["rooms"]):
        record["house_stands"] = stands
    front = stood["front"]
    if front:
        record["front"] = {"room": front["room"], "dir": front["dir"], "to": front["to"], "door": front["door"]}
    return record


def under_model(step, rid):
    return rid in record_of(step, rid).get("rooms", ())


def part(step, rid):
    key = step.layout.house_key(rid)
    record = record_of(step, rid)
    if not key and not record:
        plot = plot_house.part(step, [rid]) if plot_house.legend_setup(step, [rid]) else {}
        return {"key": "", "record": {}, "inside": [], "plot": plot} if plot else {}
    found = {"key": key, "record": record, "inside": [room for room in record.get("rooms", ()) if step.layout.keeps_inside(room)]}
    plot = {} if record else plot_house.part(step, step.layout.house(rid))
    return {**found, "plot": plot} if plot else found


def plots(parts):
    return list({found["plot"]["key"]: found["plot"] for found in (parts[rid] for rid in sorted(parts, key=by_id)) if found.get("plot")}.values())


def miniature_shell(step, rid):
    own = step.layout.of(rid).get("own_space") or {}
    space, front = str(own.get("space", "")), str(own.get("front", ""))
    if str(own.get("display", "")) != MINIATURE or not space or front not in step.catalogue.rooms:
        return {}
    for found in step.layout.portals(front):
        model = str(found.get("model", ""))
        if str(found.get("space", "")) == space and str(found.get("by", "")) == FRONT and str(found.get("dir", "")) in SIDES and model and model != MODEL_BUILT:
            into = found.get("into") or {}
            record = {"space": space, "model": model}
            for field in SHELL_FIELDS:
                if field in into:
                    record[field] = into[field]
            return record
    return {}


def shells(shell_by_room):
    out = {}
    for rid in sorted(shell_by_room, key=by_id):
        found = shell_by_room[rid]
        if found:
            entry = out.setdefault(found["space"], {**{k: v for k, v in found.items() if k != "space"}, "rooms": []})
            entry["rooms"].append(rid)
    return out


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
