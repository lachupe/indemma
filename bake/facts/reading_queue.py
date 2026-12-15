"""Room and exit dependencies for height facts, including one-way exits and old and new named-place searches."""
from bake.facts import terrain_facts as rules

ROOM = "room.pm"
WIDTH = 6


def ordered(row, order):
    if order:
        values = row["verdicts"]
        if set(order) != values.keys():
            raise ValueError("the reading and its verdict order disagree")
        return dict(row, verdicts={name: values[name] for name in order})
    return row


def memberships(room):
    yield "id:%s" % room["id"]
    yield "cell:%d:%d:%d" % (room["x"] // WIDTH, room["y"] // WIDTH, room["z"])
    for targets in room["exs"].values():
        for rid in targets:
            yield "to:%s" % rid


def nearby(tokens):
    reach = (max(rules.LONG_RADIUS, rules.GENERIC_RADIUS) + WIDTH - 1) // WIDTH
    for token in tokens:
        if token.startswith("cell:"):
            x, y, z = map(int, token.split(":")[1:])
            for a in range(x - reach, x + reach + 1):
                for b in range(y - reach, y + reach + 1):
                    for c in range(z - 1, z + 2):
                        yield "cell:%d:%d:%d" % (a, b, c)


def incoming(tokens):
    return {"to:" + t[3:] for t in tokens if t.startswith("id:")}


def wakes(changed, tx, got):
    moved = {k for kind, k in changed if kind == ROOM}
    old = tx.dependencies(ROOM, moved)
    tx.refresh_index(ROOM, memberships)
    tokens = old | tx.dependencies(ROOM, moved)
    calls = {k for _, k in changed}
    calls.update(tx.readers(ROOM, incoming(tokens)))
    calls.update(tx.readers(ROOM, set(nearby(tokens))))
    got.notes["reading_delta"] = True
    return calls


def inputs(tx, calls):
    tokens = tx.dependencies(ROOM, calls)
    origins = calls | tx.readers(ROOM, incoming(tokens) | set(nearby(tokens)))
    scope = tx.dependencies(ROOM, origins)
    adjacent = tx.readers(ROOM, {"id:" + t[3:] for t in scope if t.startswith("to:")})
    context = tx.dependencies(ROOM, adjacent)
    extra = {"id:" + t[3:] for t in context if t.startswith("to:")}
    keys, rooms, readings = {}, {}, {}
    for key in origins | adjacent | tx.readers(ROOM, extra | set(nearby(scope))):
        row = tx.get(ROOM, key)
        if row is None:
            continue
        rid = row.pop("id")
        keys[rid], rooms[rid] = key, row
        if key in origins or key in adjacent:
            value = tx.get("reading", key)
            if value is not None:
                readings[rid] = ordered(value, tx.get("reading.order", key))
    return origins, rooms, keys, readings
