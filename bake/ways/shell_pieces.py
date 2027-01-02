from __future__ import annotations

from bake.room_rules import wall_kits
from bake.ways import way_encode, way_pieces, way_records

SEAT = "way_shell_seat"
WINDOW = "way_shell_window"
CROSSING = "way_shell_crossing"
SUPPORT = "way_shell_support"
SLAB = "way_shell_slab"
PEOPLE = "people"
KINDS = (SEAT, WINDOW, CROSSING, SUPPORT, SLAB)
BY = "cave_shell_ways"


def by_first(pairs):
    out = {}
    for (first, second), value in pairs.items():
        out.setdefault(str(first), {})[str(second)] = value
    return out


def support_pieces(people):
    """{post, beam}: the pieces that hold a cave opening among `people` (data/props/wall_kits.json supports); empty where they have none."""
    held = wall_kits.part("supports")
    return dict(held.get(people, held["default"]) or {})


def support_records(supports, people):
    """{row key: {post, beam, face}} of `supports` (cave_shell rooms.supports_of()), the pieces by the people of the room each stands in."""
    out = {}
    for key, (face, room) in supports.items():
        held = support_pieces(people.get(str(room), ""))
        if held:
            out[str(key)] = {"post": held["post"], "beam": held["beam"], "face": str(face)}
    return out


def people_of(tx):
    """{room id: its people} from the people step."""
    return {str(row["id"]): str(row["people"]) for row in tx.all(PEOPLE).values()}


def pieces(seated, widths, crossings, supports=None, slabs=None):
    return {SEAT: by_first(seated), WINDOW: by_first(widths), CROSSING: by_first({k: [at[0], at[1]] for k, at in crossings.items()}),
            SUPPORT: dict(supports or {}), SLAB: dict(slabs or {})}


def put(tx, seated, widths, crossings, supports=None, slabs=None):
    for kind, made in pieces(seated, widths, crossings, supports, slabs).items():
        way_records.put_kind(tx, kind, made, BY)
    return dict(tx.puts)


def pairs(tx, kind):
    return {(first, second): value for first, inner in tx.all(kind).items() for second, value in inner.items()}


def lay_seats(doc, seated):
    """way_records.set_shell() and each way down follows its way up's spot and support."""
    way_records.set_shell(doc, seated)
    for (rid, direction), anchor in seated.items():
        end = (doc["ends"].get(rid) or {}).get(direction)
        if end is None or direction != "down" or anchor.get("stays"):
            continue
        end["at"] = [round(float(v), 2) for v in anchor["at"][:2]] + list(end["at"][2:])
        way_records.lay_support(end, anchor.get("support"))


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
    way_records.set_shell_supports(doc, tx.all(SUPPORT))
    way_records.set_shell_slabs(doc, tx.all(SLAB))
    way_encode.set_shell_arrivals(doc)


def step(store_path, seated, widths, crossings, supports=None, slabs=None):
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            return put(tx, seated, widths, crossings, support_records(supports or {}, people_of(tx)), slabs)
    finally:
        store.close()
