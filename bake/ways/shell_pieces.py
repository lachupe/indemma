from __future__ import annotations

from bake.ways import way_encode, way_records

SEAT = "way_shell_seat"
WINDOW = "way_shell_window"
CROSSING = "way_shell_crossing"
KINDS = (SEAT, WINDOW, CROSSING)
BY = "cave_shell_ways"


def by_first(pairs):
    out = {}
    for (first, second), value in pairs.items():
        out.setdefault(str(first), {})[str(second)] = value
    return out


def pieces(seated, widths, crossings):
    return {SEAT: by_first(seated), WINDOW: by_first(widths), CROSSING: by_first({k: [at[0], at[1]] for k, at in crossings.items()})}


def put(tx, seated, widths, crossings):
    for kind, made in pieces(seated, widths, crossings).items():
        way_records.put_kind(tx, kind, made, BY)
    return dict(tx.puts)


def pairs(tx, kind):
    return {(first, second): value for first, inner in tx.all(kind).items() for second, value in inner.items()}


def arrive_at_seats(doc):
    for _room, room_ends in sorted(doc["ends"].items()):
        lost = [d for d, end in sorted(room_ends.items())
                if end.get(way_records.SEATED_BY) == "shell" and end.get("arrow_off") is not None and end.get(way_records.ARRIVE_OFF) is None]
        if not lost:
            continue
        places = {d: way_encode.decode(end, d) for d, end in sorted(room_ends.items())}
        for direction in lost:
            end = room_ends[direction]
            arrive = way_encode.arrive_spot(direction, places[direction], way_encode.kept_of(places))
            if arrive is not None:
                end[way_records.ARRIVE_OFF] = [way_encode.snapped(float(arrive[0]) - float(end["at"][0]), 0.01), way_encode.snapped(-float(arrive[1]) - float(end["at"][1]), 0.01)]


def lay(doc, tx):
    way_records.set_shell(doc, pairs(tx, SEAT))
    arrive_at_seats(doc)
    way_records.set_shell_windows(doc, pairs(tx, WINDOW))
    way_records.set_shell_crossings(doc, pairs(tx, CROSSING))


def step(store_path, seated, widths, crossings):
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            return put(tx, seated, widths, crossings)
    finally:
        store.close()
