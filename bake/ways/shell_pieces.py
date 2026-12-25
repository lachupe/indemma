from __future__ import annotations

from bake.ways import way_encode, way_pieces, way_records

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


def lay_seats(doc, seated):
    """way_records.set_shell(), then every way down the shell seated with the spot and support the shell gave it in its own room's numbers
    (bake/cave_shell/ways.py follow()): set_shell() writes it the numbers of the way up it follows, which are another point in a room of
    another size or middle."""
    way_records.set_shell(doc, seated)
    for (rid, direction), anchor in seated.items():
        end = (doc["ends"].get(rid) or {}).get(direction)
        if end is None or direction != "down" or anchor.get("stays"):
            continue
        end["at"] = [round(float(v), 2) for v in anchor["at"][:2]] + list(end["at"][2:])
        if anchor.get("support") and end.get("support"):
            end["support"] = anchor["support"]


def lay_ends(doc, tx):
    lay_seats(doc, pairs(tx, SEAT))


def ends_through(tx):
    ends = way_pieces.ends_of(tx)
    if ends is None:
        raise way_records.NoWayBake("way records: the way bake (step %s) has not run in this store" % way_pieces.BY)
    lay_ends({"ends": ends}, tx)
    return ends


def lay(doc, tx):
    lay_ends(doc, tx)
    way_records.set_shell_windows(doc, pairs(tx, WINDOW))
    way_records.set_shell_crossings(doc, pairs(tx, CROSSING))
    way_encode.set_shell_arrivals(doc)


def step(store_path, seated, widths, crossings):
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            return put(tx, seated, widths, crossings)
    finally:
        store.close()
