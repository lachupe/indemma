"""The river's bank on each side of a room (FEAT.586): the rule is bank() (the room's own row of the land's `borders.banks`, else the back
row of the first room beside that side), resolved once with the rooms beside each side as the layout holds them (the `layout_room` pieces,
bake/room_rules/room_facts/layout.py beside()). The step `side_bank` reads the `layout_room` pieces through its Dirty, the rooms' map ids (bake/shared/room_ids.py) and the land folder's surface.json
(the planes stage's own file), and puts one piece of kind `side_bank.<stage>` (kind()) a room keyed by the room (stage `land`, the release's step 5, or
`bake` for the tiers with no tile pieces, bake/shared/tile_keep.py stage_name()), only rooms with a bank on some side, and one piece
keyed MADE saying the stage was made. The edge step reads those pieces; the world
folder's side_banks.json {"schema", "banks": {room id: [w, n, e, s]}} and its row file (bake/shared/game_rows.py), which the game reads, are
exported from the stage's pieces by the planes stage.

    python3 -m bake.edge_land.side_banks --map=M --land=DIR --stage=S [--store=P]         (the pieces only: no file is written)
    run(folder, map_path, stage, store=None, export=True) -> rooms with a bank
"""
from __future__ import annotations

import argparse
import json
import sys

from bake.shared import room_ids
from bake.shared.world_io import as_folder

KIND = "side_bank"
MADE = "made"
LAYOUT = "layout_room"
META = "meta"
INPUTS = (LAYOUT, room_ids.KIND)
FILE = "side_banks.json"
TABLE = "banks"
SCHEMA = 1
SIDE_LETTERS = ("w", "n", "e", "s")
NO_SIDES = [[], [], [], []]


class NoLayout(ValueError):
    pass


class NoRoom(ValueError):
    pass


class NoBanks(ValueError):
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
        sides = beside.get(rid) or NO_SIDES
        row = [bank(banks, rid, side, sides[side]) for side in range(4)]
        if any(row):
            out[rid] = row
    return out


def beside_of(d):
    """{room id: its beside lists} of the `layout_room` pieces `d` (a Dirty declaring them) reads."""
    from bake.shared.store import load
    views = {key: load(data) for key, data in d.all_bytes(LAYOUT).items() if key != META}
    if not views:
        raise NoLayout("side_banks: the store holds no layout_room pieces (bake/layout_rooms/transform_layout_rooms.py)")
    ids = room_ids.ids_of(d.store.reader())
    lost = sorted(set(views) - set(ids))
    if lost:
        raise NoRoom("side_banks: layout_room pieces of rooms the map lacks: %s" % ", ".join(lost[:5]))
    return {ids[key]: [[str(n) for n in side] for side in view.get("beside") or NO_SIDES] for key, view in views.items()}


def pieces(stage, store=None):
    """The stage's Dirty: its own step kind(stage), whose code kind is kind(stage).code; one stage never moves another's."""
    from bake.shared.dirty import Dirty
    return Dirty(kind(stage), INPUTS, store=store)


def run(folder, map_path, stage, store=None, say=print, export=True):
    """The banks of the land in `folder`, put as the stage's pieces. `map_path` is not read: the planes stage hands it over, and a change of
    that file's code solves every plane tile again."""
    world = as_folder(folder)
    d = pieces(stage, store)
    try:
        made = put(stage, table(banks_of(world), beside_of(d)), d, say)
    finally:
        d.close()
    if export:
        write(world, made)
    return len(made)


def kind(stage):
    return "%s.%s" % (KIND, stage)


def put(stage, made, d, say):
    held = set(d.held(kind(stage))) - {MADE}
    d.put(kind(stage), MADE, {"rooms": len(made)})
    for rid, row in sorted(made.items()):
        d.put(kind(stage), rid, row)
    for key in sorted(held - set(made)):
        d.remove(kind(stage), key)
    counts = d.done()
    out = rows_of(d.all_bytes(kind(stage)))
    say("side_banks (%s): %d rooms, %d changed, %d removed" % (stage, len(out), counts.get("changed", 0), counts.get("removed", 0)))
    return out


def rows_of(pieces):
    """{room id: [w, n, e, s]} of a stage's `side_bank` pieces `pieces` {key: bytes}."""
    from bake.shared.store import load as parse
    return {key: parse(data) for key, data in pieces.items() if key != MADE}


def read_rows(stage, pieces):
    """rows_of() of the stage's pieces (d.all_bytes(kind(stage))) when the stage was made, else NoBanks."""
    if MADE not in pieces:
        raise NoBanks("no %s pieces (bake/edge_land/side_banks.py puts them)" % kind(stage))
    return rows_of(pieces)


def write(world, made):
    from bake.shared import game_rows, godot_variant
    doc = {"schema": SCHEMA, TABLE: {rid: made[rid] for rid in sorted(made)}}
    world.write_bytes(FILE, (json.dumps(doc, sort_keys=True, separators=(",", ":")) + "\n").encode("utf-8"))
    world.write_bytes(godot_variant.twin_name(FILE), game_rows.file_of(FILE, doc))


def main(argv=None):
    parser = argparse.ArgumentParser(description="The river banks of each room as `side_bank` pieces (FEAT.586).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--land", required=True, help="the land folder whose surface.json holds borders.banks")
    parser.add_argument("--stage", required=True, help="the name of the pieces: land (the release's, step 5)")
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run(a.land, a.map, a.stage, store, export=False)
    except (NoLayout, NoRoom, room_ids.NoRooms) as error:
        print("side_banks: %s; nothing put" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
