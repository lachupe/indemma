"""Which space holds each room, and from where each is entered (the settling loop of LayoutSpaces.apply_spaces with SpaceEntries
settle_front and parent_of): smaller spaces take their rooms first; a space left with none, entered from inside itself or standing in the
world as it is drops out, and the rest settle again until none drops."""
from __future__ import annotations

from bake.layout.in_world import stands_in_world
from bake.layout.map_state import WORLD
from bake.layout.way_in import way_in_of


def by_size(record):
    return (len(record["claimed"]), str(record["id"]))


def settle_front(state, record, holder):
    own = record["members"]
    if not own:
        state.warnings.append("Space %s: every room it names is a smaller space's" % record["id"])
        return False
    said = record.setdefault("said_front", dict(record["front"]))
    record["front"] = dict(said)
    entered = bool(record.get("entered", False))
    if holder.get(str(said["to"]), None) == record["id"] and (str(said["room"]) or not entered):
        return True
    if not entered:
        record["front"]["to"] = own[0]
        return True
    way = way_in_of(state, set(own))
    was = "%s %s" % (said["room"], said["dir"])
    if not way:
        state.warnings.append("Space %s: its way in (%s) leads into none of its rooms now, and no other way does; drawn only from inside"
                              % (record["id"], was))
        record["front"] = {"room": "", "dir": "", "to": own[0]}
        return True
    state.warnings.append("Space %s: its way in (%s) leads into none of its rooms now; entered by %s %s" % (record["id"], was, way[0], way[1]))
    record["front"] = {"room": way[0], "dir": str(way[1]), "to": way[2]}
    return True


def parent_of(state, record, holder, by_id):
    stored = record["hand"].get("parent")
    if isinstance(stored, str):
        if not stored:
            return WORLD
        if stored in by_id and stored != record["id"]:
            return stored
        state.warnings.append("Space %s: its parent %s is laid out nowhere; nested by its way in" % (record["id"], stored))
    main_room = str(record["front"].get("room", ""))
    return holder.get(main_room, WORLD) if main_room else WORLD


def _circular(record, by_id):
    seen = {record["id"]}
    up = record["parent"]
    while up != WORLD:
        if up in seen:
            return True
        seen.add(up)
        up = str(by_id.get(up, {}).get("parent", WORLD))
    return False


def _hold(candidates):
    holder = {}
    for record in candidates:
        own = []
        for room in record["claimed"]:
            if room not in holder:
                holder[room] = record["id"]
                own.append(room)
        record["members"] = own
    return holder


def settle(state, candidates):
    candidates = sorted(candidates, key=by_size)
    holder = {}
    for _ in range(len(candidates) + 1):
        holder = _hold(candidates)
        by_id = {record["id"]: record for record in candidates}
        dropped, unsettled = [], set()
        for record in candidates:
            if not settle_front(state, record, holder):
                dropped.append(record)
                unsettled.add(record["id"])
        for record in candidates:
            record["parent"] = parent_of(state, record, holder, by_id)
        for record in candidates:
            if record["id"] not in unsettled and _circular(record, by_id):
                state.warnings.append("Space %s is entered from inside itself" % record["id"])
                dropped.append(record)
        for record in candidates:
            if record["id"] not in unsettled and not any(d is record for d in dropped) and stands_in_world(state, record, holder):
                dropped.append(record)
                state.in_world.append(record["id"])
        if not dropped:
            break
        gone = {id(record) for record in dropped}
        candidates = [record for record in candidates if id(record) not in gone]
    return candidates, holder
