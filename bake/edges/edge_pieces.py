"""The edge table as pieces (FEAT.516, ADR 0257; option A, ADR 0256): the ONE owner of the layout of the edge step's table
(bake/steps/bake_edges.gd: EdgeTable.build() + KitFace + FrameGeometry + WaySides) in the piece store and of the file made from them.

    split(table, keys) -> {(kind, key): value}     the table (parsed JSON) into pieces
    table_of(pieces, keys) -> table                 the pieces into the table; every dict it makes is in the order of its keys, as a piece's own are
    text(table) -> bytes                            the table's JSON text, byte-equal to Godot's EdgeTable.encode() text
    load_table() -> table                           table_of() the store's pieces: fresh objects at every call

split(), table_of() and text() are pure: no store, no Godot, no file. `keys` is {MMapper id: room key} (bake.shared.keys.overlay_keys(), the one maker; D5): piece keys are room keys,
never a bare map id; the VALUES keep the map ids the file holds (a, b, key, far, rooms), so the export is byte-equal to today's file.

| kind        | key                                                  | value                                         |
| edge        | `K(a):dir_a|K(b):dir_b`; one face: `K(a):dir_a|`      | one `edges[]` record                          |
| door        | `K(room):dir`                                        | `doors["room:dir"]`                           |
| side_row    | the edge's piece key                                 | `sides.rows[edge key]`                        |
| frame       | the frame id as written (exact match only)           | `frames[id]`                                  |
| world_moved | `K(room)`                                            | `world[room]`                                 |
| model       | `K(room)`                                            | `models[room]`                                |
| edge_land   | the edge's piece key                                 | `land_if[edge key]`: the record under each land answer (FEAT.517) |
| edge_table  | order / kit_table / models_inside / houses / plots / shells / unplaced / meta | edge piece keys in the table's order (D7) / ... / {schema, rooms, sides_schema} |
`counts` is no piece: table_of() counts the edges by kind. The file's text is json.dumps(sort_keys, no spaces, UTF-8): every dict of the
table is sorted by Godot's encoder too, and the one list whose order is the table's own (`edges`) is the `order` piece.
"""
from __future__ import annotations

import json
import zlib

from bake.room_rules.room_facts.catalogue import SIDES

SCHEMA = 2

TABLE = "edge_table"
LAND = "edge_land"
SIDE_ROW = "side_row"
KINDS = ("edge", "door", "exit_door", SIDE_ROW, "frame", "world_moved", "model", LAND, TABLE)
SECTIONS = ("schema", "rooms", "counts", "edges", "doors", "exit_doors", "unplaced", "kit_table", "frames", "world", "models", "models_inside", "houses", "plots", "shells", "sides",
            "land_if")


class NoRoomKey(ValueError):
    """A map id of the table that has no room key on the map (D5: the step stops, never a bare-id key)."""


def one_room_a_key(keys):
    """Two map ids on one room key (a server id twice on a map) would make the export write one room's ids for the other's pieces: stop."""
    if len(set(keys.values())) != len(keys):
        seen, twice = {}, []
        for i, k in sorted(keys.items(), key=lambda kv: str(kv[0])):
            if k in seen:
                twice.append("%s (%s, %s)" % (k, seen[k], i))
            seen[k] = i
        raise NoRoomKey("edge table: %d room keys name two map ids: %s" % (len(twice), ", ".join(twice[:5])))


def _key_of(keys):
    one_room_a_key(keys)
    by_id = {str(i): k for i, k in keys.items()}

    def K(room):
        room = str(room)
        if room not in by_id:
            raise NoRoomKey("edge table: room %r has no room key on this map" % room)
        return by_id[room]
    return K


def edge_key(record, K):
    """The piece key of an edge record: `K(a):dir_a|K(b):dir_b`, `K(a):dir_a|` for one face."""
    far = "%s:%s" % (K(record["b"]), record["dir_b"]) if record.get("b") else ""
    return "%s:%s|%s" % (K(record["a"]), record["dir_a"], far)


def _face(face, K):
    room, direction = face.rsplit(":", 1)
    return "%s:%s" % (K(room), direction)


def framed_faces(row):
    if row["frame"]["kind"] == "none":
        return []
    return [(str(face["room"]), SIDES.index(face["dir"])) for face in row["faces"].values()]


def framed_rooms(row):
    return [room for room, _side in framed_faces(row)]


def framed_sides(rows):
    out = {}
    for row in rows:
        for room, side in framed_faces(row):
            out[room] = out.get(room, 0) | 1 << side
    return dict(sorted(out.items()))


def rooms_of_key(key):
    return [face.rsplit(":", 1)[0] for face in key.split("|") if face]


def split(table, keys):
    if set(table) != set(SECTIONS):
        raise ValueError("edge table: sections %s, expected %s" % (sorted(table), sorted(SECTIONS)))
    K = _key_of(keys)
    out = {}

    def put(kind, key, value):
        if (kind, key) in out:
            raise ValueError("edge table: two values for %s %s" % (kind, key))
        out[(kind, key)] = value

    order, by_file_key = [], {}
    for record in table["edges"]:
        key = edge_key(record, K)
        put("edge", key, record)
        order.append(key)
        by_file_key[record["key"]] = key
    for face, door in table["doors"].items():
        put("door", _face(face, K), door)
    for face, facts in table["exit_doors"].items():
        put("exit_door", _face(face, K), facts)
    for file_key, row in table["sides"]["rows"].items():
        if file_key not in by_file_key:
            raise ValueError("edge table: side row %s has no edge" % file_key)
        put("side_row", by_file_key[file_key], row)
    for file_key, value in table["land_if"].items():
        if file_key not in by_file_key:
            raise ValueError("edge table: land_if %s has no edge" % file_key)
        put(LAND, by_file_key[file_key], value)
    for frame, value in table["frames"].items():
        put("frame", frame, value)
    for room, value in table["world"].items():
        put("world_moved", K(room), value)
    for room, value in table["models"].items():
        put("model", K(room), value)
    put(TABLE, "order", order)
    put(TABLE, "kit_table", table["kit_table"])
    put(TABLE, "models_inside", table["models_inside"])
    put(TABLE, "houses", table["houses"])
    put(TABLE, "plots", table["plots"])
    put(TABLE, "shells", table["shells"])
    put(TABLE, "unplaced", table["unplaced"])
    put(TABLE, "meta", {"schema": table["schema"], "rooms": table["rooms"], "sides_schema": table["sides"]["schema"]})
    if set(table["sides"]) != {"schema", "rows"}:
        raise ValueError("edge table: sides holds %s" % sorted(table["sides"]))
    return out


def table_of(pieces, keys):
    one_room_a_key(keys)
    ids = {k: str(i) for i, k in keys.items()}

    def room_of(key):
        if key not in ids:
            raise NoRoomKey("edge pieces: room key %r is not on this map" % key)
        return ids[key]

    by = {kind: {} for kind in KINDS}
    for (kind, key), value in pieces.items():
        by[kind][key] = value
    table = by[TABLE]
    meta = table["meta"]
    edges = [by["edge"][key] for key in table["order"]]
    if len(edges) != len(by["edge"]):
        raise ValueError("edge pieces: %d edges, the order lists %d" % (len(by["edge"]), len(edges)))
    counts = {}
    for record in edges:
        counts[record["kind"]] = counts.get(record["kind"], 0) + 1

    def of_faces(kind):
        out = {}
        for key, value in by[kind].items():
            room, direction = key.rsplit(":", 1)
            out["%s:%s" % (room_of(room), direction)] = value
        return in_order(out)

    def of_rooms(kind):
        return in_order({room_of(key): value for key, value in by[kind].items()})

    def of_edges(kind):
        return in_order({by["edge"][key]["key"]: value for key, value in by[kind].items()})

    return in_order({"schema": meta["schema"], "rooms": meta["rooms"], "counts": in_order(counts), "edges": edges, "doors": of_faces("door"),
                     "exit_doors": of_faces("exit_door"), "unplaced": table["unplaced"], "kit_table": table["kit_table"], "frames": in_order(by["frame"]),
                     "world": of_rooms("world_moved"), "models": of_rooms("model"), "models_inside": table["models_inside"],
                     "houses": table["houses"], "plots": table["plots"], "shells": table["shells"], "sides": {"rows": of_edges("side_row"), "schema": meta["sides_schema"]},
                     "land_if": of_edges(LAND)})


def in_order(rows):
    return dict(sorted(rows.items()))


def text(table):
    """The file's JSON text of a table: Godot's JSON.stringify(table, "", true) (sorted keys, no spaces), UTF-8."""
    return json.dumps(table, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def load_table(store_file=None):
    from bake.shared import room_ids, step_pieces
    with step_pieces.reader(store_file) as tx:
        pieces = {(kind, key): value for kind in KINDS for key, value in tx.all(kind).items()}
        if (TABLE, "meta") not in pieces:
            raise LookupError("step 3 (edges) has not run")
        ids = room_ids.ids_of(tx)
    return table_of(pieces, {room: key for key, room in ids.items()})


def load_houses(store_file=None):
    from bake.shared import step_pieces
    with step_pieces.reader(store_file) as tx:
        houses = tx.get(TABLE, "houses")
        if houses is None and tx.get(TABLE, "meta") is None:
            raise LookupError("step 3 (edges) has not run")
        return houses or []


def ungz(data):
    return zlib.decompress(data, 31)
