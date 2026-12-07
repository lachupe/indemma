"""Transformer `edges` (FEAT.516, ADR 0257; per change FEAT.517 C): the edge step's table (borders design §1/§7) as pieces of the store,
and the one writer of the step's edges.json.gz, the export.

    python3 -m bake.transform_edges --map=M [--out=FILE] [--people=FILE] [--report=FILE] [--store=P] [--readings=DIR] [--no-ingest]

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "we expect the blast radius of changes to be rational and small".

One run (bake/dirty.py, worker D's contract): the inputs (room, exit, cell, entry, people pieces) changed since the step's cursor wake
rooms (woken()): each changed room, the rooms on the cells around it (x, y, z +-1) and around every changed cell, its exits' targets and
sources, and the rooms that share a record with it; a changed entry, the rooms it named at the step's last run (a piece each, NAMED: the
store keeps no earlier value of a piece) and the rooms it names now. The producer (bake/steps/bake_edges.gd, Godot, outside the store's lock) is run with
`--only` those rooms: their records and doors exactly as the whole map decides them (EdgeWays.sides_of()), grown to the rooms whose closed
pairing reaches them (the view file's `done`), with no land (no_land()); the whole-map sections (frames, world, models, kit_table, unplaced) every run, put per
piece. A new store or a changed code key (manifest.step_code(): this module's Python, the producer's Godot reach, the data files it reads that no piece
holds) runs the whole map. The producer's view of every room (the layout its records read: rectangle, storey, frame, rooms beside) is
a piece too: a room whose view moved and that the run did not decide wakes a
second run with it (at most TRIES, then the whole map). The table's order is the records' ranks (EdgeWays.rank_of(), a piece each).
Checks every run, the step stops on any: the whole emit split and joined gives back its own bytes (NotTheEmit) and its ranks its order;
no face in two records, every side of every decided room in one (FaceHole). Nothing is put before every check passed; the export is
the pieces joined, byte-equal to the producer's own encoding of the whole map (bake/tools/edges_proof.py proves it).
"""
from __future__ import annotations

import argparse
import itertools
import json
import os
import subprocess
import sys
import time

from bake import edge_pieces, godot_variant
from bake.common import PROJECT

NAME = "edges"
INPUTS = ("room", "exit", "cell", "entry", "people")
RANK, VIEW, STAIR, NAMED = "edge_rank", "edge_view", "front_stair", "edge_named"
KINDS = edge_pieces.KINDS + (RANK, VIEW, STAIR, NAMED)
BY_ROOM = ("edge", "door", "exit_door", "side_row", edge_pieces.LAND, RANK)
WHOLE = ("frame", "world_moved", "model", STAIR)
TABLE_PARTS = ("kit_table", "models_inside", "houses", "unplaced", "meta")
SIDES = ("west", "north", "east", "south")
TRIES = 3
OUT = os.path.join(PROJECT, "data", "world", "edges.json.gz")
STAIRS = "front_stairs.json"
STAIRS_SCHEMA = 1
PRODUCER = "bake/steps/bake_edges.gd"


class ProducerFailed(Exception):
    """The producer's exit (1 a rule failed or no map, 2 usage, 75 no Godot slot): the step stops with it, nothing is put."""

    def __init__(self, code):
        super().__init__("the edge producer exited %d" % code)
        self.code = code


class NotTheEmit(ValueError):
    """join(split(emit)) is not the emit's bytes, or the ranks do not give the emit's order: the pieces would not give back what the
    producer made (the step stops)."""


class FaceHole(ValueError):
    """The joined records hold a face twice, or leave a side of a decided room in none: the woken rooms did not reach (the step stops)."""


def scratch(name):
    """A file of this run in the scratch folder (never data/world: no default path, D3)."""
    from bake import paths
    folder = os.path.join(paths.scratch(), "edge_emit")
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, "%d.%s" % (os.getpid(), name))


def no_land():
    """An empty folder the producer's bake folder points at (MUME_WORLD_FINE): it reads no world, heights, ledges, way records, cave shell
    or found answers of any bake (the user, 2026-12-05: "Lets try to break it and make the map reproducible")."""
    from bake import paths
    folder = os.path.join(paths.scratch(), "edge_no_land")
    os.makedirs(folder, exist_ok=True)
    if os.listdir(folder):
        raise ProducerFailed(2)
    return folder


def producer(map_path, emit, options):
    """The producer's command (run from the checkout): the edge step's Godot script, through a Godot slot, with no land (no_land(), the
    story off)."""
    cmd = ["env", "MUME_WORLD_FINE=%s" % no_land(), "INDEMMA_HEIGHTS=off",
           "tools/godot_slot.sh", "./run.sh", "--headless", "--script", PRODUCER, "--", "--map=%s" % map_path, "--emit=%s" % emit]
    for name in ("people", "report", "overlay", "view", "only"):
        if options.get(name):
            cmd.append("--%s=%s" % (name, options[name]))
    return cmd


def prepare(map_path, project, options, rooms=None, say=print):
    """The producer's emit and view for the map (outside the store's lock, D4): (emit path, view path). `rooms`: map ids for --only,
    None for the whole map. `options["emits"]`: a cache {None or tuple(sorted rooms): (emit, view)} (tools/edges_proof.py, the tests): a
    run found there is not made again, a new one is made into `options["emit_dir"]` and kept there. Raises ProducerFailed."""
    cache = options.get("emits")
    key = None if rooms is None else tuple(sorted(rooms))
    if cache is not None and key in cache:
        return cache[key]
    if cache is not None:
        stem = os.path.join(options["emit_dir"], "emit-%s" % ("whole" if key is None else "only%d" % len(cache)))
        emit, view = stem + ".json.gz", stem + ".view.json"
    else:
        emit, view = scratch("json.gz"), scratch("view.json")
    run = {name: options.get(name) for name in ("people", "report", "overlay")}
    run["view"] = view
    if rooms is not None:
        run["only"] = view[:-len(".view.json")] + ".only.json" if cache is not None else scratch("only.json")
        with open(run["only"], "w") as handle:
            json.dump({"rooms": sorted(rooms)}, handle)
    for path in (emit, view):
        if os.path.exists(path):
            os.remove(path)
    say("edges: the producer on %s" % ("the whole map" if rooms is None else "%d rooms (--only)" % len(rooms)))
    status = subprocess.call(producer(map_path, emit, run), cwd=project)
    if status != 0 or not os.path.isfile(emit) or not os.path.isfile(view):
        for path in (emit, view):
            if os.path.exists(path):
                os.remove(path)
        raise ProducerFailed(status or 1)
    if cache is not None:
        cache[key] = (emit, view)
    return emit, view


def rooms_of(kind, key):
    """The room keys a piece of BY_ROOM names: a door or an exit's door facts `K:dir`, an edge (side row, rank) `K:dir|K:dir` or `K:dir|`."""
    if kind in ("door", "exit_door"):
        return (key.rsplit(":", 1)[0],)
    return tuple(face.rsplit(":", 1)[0] for face in key.split("|") if face)


def _load(data):
    from bake.store import load
    return None if data is None else load(data)


def named(key, value, ids):
    """The rooms of `ids` an entry names: in its key (the part after the layer and the section) or anywhere in its value (bake/named.py);
    a removed entry (`value` None), in its key alone."""
    from bake.named import rooms_named
    return rooms_named([key.split("#", 2)[-1], value], ids)


def names(d):
    """The NAMED pieces of the entries held now {entry key: [room key]}: every entry that names a room (named()), by the rooms held now."""
    ids = set(d.held("room"))
    out = {}
    for key, data in d.all_bytes("entry").items():
        rooms = named(key, _load(data), ids)
        if rooms:
            out[key] = sorted(rooms)
    return out


def woken(d, edges):
    """The rooms the inputs changed since the cursor wake ({room key}), or None for the whole map (a new store, a changed code key, an
    entry that names no room now and named none before). A changed entry wakes the rooms it named when the step last ran (its NAMED
    piece) and the rooms it names now (named()): a room it stopped naming is woken too. `edges`: the edge piece keys held."""
    from bake.dirty import ALL
    if d.all or any(d.keys(kind) is ALL for kind in INPUTS):
        return None
    rooms, cells = set(d.keys("room")) | set(d.keys("people")), set(d.keys("cell"))
    for key in d.keys("exit"):
        rooms.add(key.rsplit(":", 2)[0])
    entries = d.keys("entry")
    if entries:
        ids = set(d.held("room"))
        for key in entries:
            its = named(key, _load(d.get_bytes("entry", key)), ids) | set(_load(d.get_bytes(NAMED, key)) or ())
            if not its:
                return None
            rooms |= its
    return around(d, rooms, cells, edges)


def around(d, rooms, cells, edges):
    """`rooms` and what they bear on: the rooms on the cells x, y, z +-1 of theirs and of `cells`, their exits' targets and sources (the
    exit pieces now) and the rooms sharing a record with them (the edge piece keys held: the targets and sources before, the room across)."""
    if not rooms and not cells:
        return set()
    cells = set(cells)
    for room in rooms:
        value = _load(d.get_bytes("room", room))
        if value and "x" in value:
            cells.add("%d,%d,%d" % (value["x"], value["y"], value["z"]))
    out = set(rooms)
    for cell in cells:
        x, y, z = (int(v) for v in cell.split(","))
        for dx, dy, dz in itertools.product((-1, 0, 1), repeat=3):
            out.update(_load(d.get_bytes("cell", "%d,%d,%d" % (x + dx, y + dy, z + dz))) or ())
    for key, data in d.all_bytes("exit").items():
        source = key.rsplit(":", 2)[0]
        targets = [t for t in (_load(data) or {}).get("to", []) if not t.startswith("map:")]
        if source in rooms:
            out.update(targets)
        if rooms.intersection(targets):
            out.add(source)
    for key in edges:
        named = rooms_of("edge", key)
        if rooms.intersection(named):
            out.update(named)
    return out


def _read(path):
    with open(path, "rb") as handle:
        return handle.read()


def ranked(ranks, view):
    """The edge piece keys in the table's order: by rank (EdgeWays.rank_of(): phase, the room's place in the catalogue's order for a
    way's record or in id order for a closed one, the direction)."""
    places = ({i: n for n, i in enumerate(view["rooms"])}, {i: n for n, i in enumerate(view["sorted"])})
    ids = view["ids"]

    def place(key):
        phase, room, direction = ranks[key]
        return phase, places[phase][ids[room]], direction
    return sorted(ranks, key=place)


def faces_checked(edges, rooms):
    """FaceHole where a face is in two records, or a side of a room of `rooms` in none."""
    held = {}
    for key in edges:
        for face in key.split("|"):
            if not face:
                continue
            if face in held:
                raise FaceHole("edges: face %s in two records (%s, %s)" % (face, held[face], key))
            held[face] = key
    holes = ["%s:%s" % (room, side) for room in sorted(rooms) for side in SIDES if "%s:%s" % (room, side) not in held]
    if holes:
        raise FaceHole("edges: %d sides of decided rooms in no record: %s" % (len(holes), ", ".join(holes[:8])))


def run_step(store, map_path, out, options=None, readings=None, ingest=True, project=PROJECT, say=print):
    """One run of the edge step on `store`: ingest (unless the bake's driver did, `ingest` False; `project` the folder of its layers),
    the dirty rooms, the producer (run in the checkout), the checks, the pieces put and the cursor in one transaction (Dirty.done()), the
    export. Returns its counts."""
    from bake import ingest as ingest_mod, keys as keys_mod, room_reading
    from bake.dirty import Dirty
    t0 = time.time()
    options = dict(options or {})
    if ingest:
        with store.tx() as tx:
            ingest_mod.ingest(tx, map_path, readings, project, say=say)
    keys = {str(i): k for i, k in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    edge_pieces.one_room_a_key(keys)
    by_key = {k: i for i, k in keys.items()}
    d = Dirty(NAME, INPUTS, store=store)
    raw = {kind: d.all_bytes(kind) for kind in KINDS}
    held = {kind: {k: _load(v) for k, v in raw[kind].items()} for kind in KINDS if kind not in (VIEW, NAMED)}
    entry_rooms = names(d)
    stairs = options.get("front_stairs") or os.path.join(os.path.dirname(os.path.abspath(out)), STAIRS)
    if d.skip and raw["edge"] and raw[RANK]:
        export(held, keys, out, stairs)
        say("edges: no input changed, code key equal: %d pieces exported -> %s (%.1fs)" % (sum(map(len, held.values())), out, time.time() - t0))
        return {"rooms": len(keys), "woken": 0, "decided": 0, "changed": 0, "removed": 0}
    wake = woken(d, set(held["edge"])) if raw["edge"] and raw[RANK] and raw[VIEW] else None
    tries = 0
    while True:
        ids = None if wake is None else sorted(by_key[k] for k in wake if k in by_key)
        emit, view_file = prepare(map_path, PROJECT, options, ids, say)
        try:
            data = edge_pieces.ungz(_read(emit))
            view = json.loads(_read(view_file))
        finally:
            if options.get("emits") is None:
                for path in (emit, view_file):
                    if os.path.exists(path):
                        os.remove(path)
        views = {keys[i]: h for i, h in view["views"].items()}
        done = None if wake is None else {keys[i] for i in view["done"]} | {k for k in wake if k not in by_key}
        moved = {k for k in set(views) | set(raw[VIEW]) if raw[VIEW].get(k) != (None if k not in views else _canon(views[k]))}
        if done is None or moved <= done:
            break
        tries += 1
        say("edges: %d rooms' views moved outside the %d decided (%s ...)%s" % (len(moved - done), len(done), ", ".join(sorted(moved - done)[:5]),
            "" if tries < TRIES else "; the whole map"))
        wake = None if tries >= TRIES else wake | done | around(d, moved - done, set(), set(held["edge"]))
    table = json.loads(data)
    pieces = edge_pieces.split(table, keys)
    if done is None and edge_pieces.join(pieces, keys) != data:
        raise NotTheEmit("edges: join(split(emit)) differs from the producer's emit")
    file_keys = {record["key"]: edge_pieces.edge_key(record, lambda room: keys[str(room)]) for record in table["edges"]}
    made = {kind: {} for kind in KINDS}
    for (kind, key), value in pieces.items():
        made[kind][key] = value
    made[RANK] = {file_keys[f]: [r[0], keys[str(r[1])], r[2]] for f, r in view["ranks"].items()}
    if view["front_stairs"]["schema"] != STAIRS_SCHEMA:
        raise NotTheEmit("edges: front stairs of schema %r, expected %d" % (view["front_stairs"]["schema"], STAIRS_SCHEMA))
    made[STAIR] = {keys[str(room)]: ends for room, ends in view["front_stairs"]["rooms"].items()}
    new = {}
    for kind in BY_ROOM:
        kept = {} if done is None else {k: v for k, v in held[kind].items() if not done.intersection(rooms_of(kind, k))}
        kept.update(made[kind])
        new[kind] = kept
    for kind in WHOLE:
        new[kind] = made[kind]
    view["ids"] = by_key
    order = ranked(new[RANK], view)
    if done is None and order != made[edge_pieces.TABLE]["order"]:
        raise NotTheEmit("edges: the ranks do not give the emit's order")
    if set(order) != set(new["edge"]):
        raise FaceHole("edges: %d records with no rank, %d ranks of no record" % (len(set(new["edge"]) - set(order)), len(set(order) - set(new["edge"]))))
    new[edge_pieces.TABLE] = dict({part: made[edge_pieces.TABLE][part] for part in TABLE_PARTS}, order=order)
    faces_checked(new["edge"], set(keys.values()) if done is None else done & set(keys.values()))
    new[VIEW] = views
    new[NAMED] = entry_rooms
    changed = removed = 0
    for kind in KINDS:
        for key, value in new[kind].items():
            data = _canon(value)
            if raw[kind].get(key) != data:
                d.put(kind, key, data)
                changed += 1
        for key in set(raw[kind]) - set(new[kind]):
            d.remove(kind, key)
            removed += 1
    d.done()
    export(new, keys, out, stairs)
    counts = {"rooms": len(keys), "woken": len(keys) if wake is None else len(wake), "decided": len(keys) if done is None else len(done),
              "changed": changed, "removed": removed}
    say("edges: %d rooms in, %s, %d decided, %d pieces put, %d removed -> %s (%.1fs)" % (
        counts["rooms"], "the whole map" if wake is None else "%d woken" % len(wake), counts["decided"], changed, removed, out, time.time() - t0))
    return counts


def _canon(value):
    from bake.store import canon
    return canon(value)


def write(data, out):
    """edges.json.gz of the edge step: the ONE writer (tests/test_transform_edges.py forbids any other), and its binary twin edges.var
    (bake/godot_variant.py, the twins' one writer)."""
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, out)
    godot_variant.write_twin(out)       # edges.var, the table the game reads (FEAT.519)


def stairs_text(stairs, keys):
    ids = {k: str(i) for i, k in keys.items()}
    rooms = {ids[key]: ends for key, ends in stairs.items()}
    return json.dumps({"schema": STAIRS_SCHEMA, "rooms": rooms}, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def export(new, keys, out, stairs):
    """The files from the step's pieces `new` {kind: {key: value}}: the table's kinds joined into `out` (gz), the front stairs into `stairs`."""
    pieces = {(kind, key): value for kind in edge_pieces.KINDS for key, value in new[kind].items()}
    write(edge_pieces.gz(edge_pieces.join(pieces, keys)), out)
    write(stairs_text(new.get(STAIR, {}), keys), stairs)
    return len(pieces)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table (every side of every room one edge) on the piece store: edges.json.gz.")
    parser.add_argument("--map", default=None)
    parser.add_argument("--out", default=OUT)
    parser.add_argument("--front-stairs", default=None, help="the placed ways of every space's front room and entrance entered up or down, "
                        "with no land (default: front_stairs.json beside --out)")
    parser.add_argument("--people", default=None, help="the people step's record (default: the producer's, data/world/people.json)")
    parser.add_argument("--report", default=None, help="the producer's report file")
    parser.add_argument("--store", default=None, help="the piece store (default: store_path(), MUME_BAKE_STORE)")
    parser.add_argument("--readings", default=None, help="the stored room readings (default data/world/readings)")
    parser.add_argument("--no-ingest", action="store_true", help="the bake's driver ingested the inputs at its start (FEAT.517 F3)")
    a = parser.parse_args(argv)
    from bake import paths
    from bake.store import Store, store_path
    map_path = a.map or paths.map_path()
    store = Store(a.store or store_path())
    try:
        run_step(store, map_path, a.out, options={"people": a.people, "report": a.report, "front_stairs": a.front_stairs}, readings=a.readings, ingest=not a.no_ingest)
    except ProducerFailed as failed:
        print("edges: %s; nothing put, no file written" % failed, file=sys.stderr)
        return failed.code
    except (edge_pieces.NoRoomKey, NotTheEmit, FaceHole) as error:
        print("edges: %s; nothing put, no file written" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
