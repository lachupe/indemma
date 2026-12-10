"""The river's bank on each side of a room (FEAT.586): the rule is bank() (the room's own row of surface.json's `borders.banks`, else the
back row of the first room beside that side), resolved once with the rooms beside each side as the layout holds them (the
`layout_room` pieces, bake/room_facts/layout.py beside()). One piece of kind `side_bank` a room keyed `<stage>:room` (stage `land` or
`world`, as land_cells), only rooms with a bank on some side; side_banks.json {"schema", "banks": {room id: [w, n, e, s]}} exported from
the stage's pieces with its row file (bake/game_rows.py), which the game and the bake's Godot steps read.

    run(folder, map_path, stage=None, store=None) -> rooms with a bank
"""
from __future__ import annotations

import json

from bake.world_io import as_folder

NAME = "side_bank"
KIND = "side_bank"
LAYOUT = "layout_room"
FILE = "side_banks.json"
TABLE = "banks"
SCHEMA = 1
SIDE_LETTERS = ("w", "n", "e", "s")


class NoLayout(ValueError):
    pass


def banks_of(world):
    meta = world.meta
    document = (meta.get("surface") or {}).get("document")
    if not document or not world.exists(document):
        return {}
    banks = (json.loads(world.read_bytes(document)).get("borders") or {}).get("banks")
    return banks if isinstance(banks, dict) else {}


def bank(banks, rid, side, neighbours):
    own = (banks.get(rid) or {}).get(SIDE_LETTERS[side])
    if own is not None:
        return str(own)
    back = SIDE_LETTERS[(side + 2) % 4]
    for neighbour in neighbours:
        theirs = (banks.get(str(neighbour)) or {}).get(back)
        if theirs is not None:
            return str(theirs)
    return ""


def table(banks, beside):
    """{room: [bank w, n, e, s]} of every room of `beside` {room: [rooms beside each side]} with a bank on some side, and of every room
    with a row of its own in `banks`."""
    out = {}
    for rid in sorted(set(beside) | set(banks)):
        sides = beside.get(rid) or [[], [], [], []]
        row = [bank(banks, rid, side, sides[side]) for side in range(4)]
        if any(row):
            out[rid] = row
    return out


def beside_of(store, map_path):
    """{room id: its beside lists} of the `layout_room` pieces."""
    from bake import keys as keys_mod, room_reading
    from bake.store import load
    ids = {key: str(mm_id) for mm_id, key in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    with store.tx() as tx:
        views = {key: load(data) for key, data in tx.all_bytes(LAYOUT).items()}
    beside = {ids[key]: [[str(n) for n in side] for side in view.get("beside") or [[], [], [], []]]
              for key, view in views.items() if key in ids and isinstance(view, dict)}
    if not beside:
        raise NoLayout("side_banks: the store holds no layout_room pieces (bake/transform_layout_rooms.py)")
    return beside


def run(folder, map_path, stage=None, store=None, say=print):
    from bake.store import Store, store_path
    world = as_folder(folder)
    own = store is None
    store = store if store is not None else Store(store_path())
    try:
        made = table(banks_of(world), beside_of(store, map_path))
        if stage:
            made = put(stage, made, store, say)
    finally:
        if own:
            store.close()
    write(world, made)
    return len(made)


def put(stage, made, store, say):
    from bake.dirty import Dirty
    from bake.store import load
    prefix = stage + ":"
    d = Dirty(NAME, [], store=store)
    held = {key for key in d.held(KIND) if key.startswith(prefix)}
    for rid, row in sorted(made.items()):
        d.put(KIND, prefix + rid, row)
    for key in sorted(held - {prefix + rid for rid in made}):
        d.remove(KIND, key)
    counts = d.done()
    out = {key[len(prefix):]: load(data) for key, data in d.all_bytes(KIND).items() if key.startswith(prefix)}
    say("side_banks (%s): %d rooms, %d changed, %d removed" % (stage, len(out), counts.get("changed", 0), counts.get("removed", 0)))
    return out


def write(world, made):
    from bake import game_rows
    doc = {"schema": SCHEMA, TABLE: {rid: made[rid] for rid in sorted(made)}}
    world.write_bytes(FILE, (json.dumps(doc, sort_keys=True, separators=(",", ":")) + "\n").encode("utf-8"))
    game_rows.write(world.path(FILE), doc)


def read(folder):
    """{room id: [w, n, e, s]} of side_banks.json in `folder` ({} without one is refused: NoBanks)."""
    world = as_folder(folder)
    if not world.exists(FILE):
        raise NoBanks("%s: no %s (bake/side_banks.py writes it)" % (getattr(world, "folder", folder), FILE))
    return world.load(FILE)[TABLE]


class NoBanks(ValueError):
    pass
