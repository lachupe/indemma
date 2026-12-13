"""Transformer `edges` (FEAT.516, ADR 0257; per change FEAT.517 C): the edge step's table (borders design §1/§7) decided in Python
(bake/edges/, the per-room run bake/edges/per_room.py) as pieces of the store, and the one writer of the step's edges.json.gz, the export.

    python3 -m bake.edges.transform_edges --map=M [--out=FILE] [--report=FILE] [--store=P] [--readings=DIR] [--no-ingest]

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "we expect the blast radius of changes to be rational and small".

Inputs: the map seed, the shipped hand and reading layers (`entry` pieces), the people (`people` pieces, bake/people/transform_people.py) and the
layout (`layout_room` and `layout_space` pieces, bake/layout_rooms/transform_layout_rooms.py, which runs before this step). One run: the pieces changed
since the step's cursor become the per-room run's tokens (a room, a cell, a space; a layer section that is no room's, the layout's
`meta` or a new store or code key: the whole map), and per_room.run() decides again only the records, rooms and frames whose reads hold
one of them; the rest keep their pieces. Every run puts the whole table read-on-write, so only what really moved changes. The checks
stop the step with nothing put: a face in two records or a side of a room in none (FaceHole), an order that is not the records
(NotTheEmit), any of bake/edges/checks.py (checks.Problems). The front stairs are the layout step's: the kinds this step put before
(RETIRED) are removed by its next run.
"""
from __future__ import annotations

import os
import sys

from bake.edges import step as edges
from bake.edges import edge_pieces
from bake.inputs import transform
from bake.shared import game_rows, piece_runner
from bake.edges import checks, per_room
from bake.room_rules.room_facts import reads
from bake.props import pieces
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout, SPACE
from bake.room_rules.room_facts.overlay import Overlay
from bake.room_rules.room_facts.people import People
from bake.shared.gzip_io import gzip_writer

NAME = "edges"
FILE = "edges.json.gz"
REACH = transform.WHOLE_MAP
SKIPPABLE = True
LAYOUT, LAYOUT_SPACE, META, PROPS = "layout_room", "layout_space", "meta", "props_room"
INPUTS = ("room", "exit", "cell", "entry", "people", LAYOUT, LAYOUT_SPACE, PROPS)
OUTPUT = "edge"
KINDS = per_room.KINDS
RETIRED = ("front_stair", "edge_rank", "edge_view", "edge_named")
CALL = "map"
SIDES = ("west", "north", "east", "south")
RUN = {"map": None, "report": None}


class NotTheEmit(ValueError):
    pass


class FaceHole(ValueError):
    pass


class NoLayout(ValueError):
    pass


def all_calls(got):
    return {CALL}


def makers(kind, key, value):
    return (CALL,)


def tokens_of(changed, catalogue):
    found = set()
    for kind, key in changed:
        if kind in ("room", "people", PROPS):
            found.add(key)
        elif kind == "exit":
            found.add(key.rsplit(":", 2)[0])
        elif kind == "cell":
            found.add(reads.cell_token(int(v) for v in key.split(",")))
        elif kind == LAYOUT_SPACE:
            found.add(reads.room_token(SPACE, key))
        elif kind == LAYOUT and key != META:
            found.add(key)
        elif kind == "entry" and len(key.split("#", 2)) == 3 and key.split("#", 2)[1] == "rooms":
            named = key.split("#", 2)[2]
            found.add(catalogue.keys.get(catalogue.room_of_key(named), named))
        else:
            return per_room.ALL
    return found


def step_of(tx, got):
    catalogue = Catalogue.read(RUN["map"])
    ids = catalogue.ids
    views = tx.all(LAYOUT)
    if META not in views:
        raise NoLayout("edges: the store holds no layout (run bake/layout_rooms/transform_layout_rooms.py first)")
    meta = views.pop(META) or {}
    layout = Layout({ids[k]: v for k, v in views.items() if k in ids}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)),
                    tx.all(LAYOUT_SPACE))
    people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in tx.all("people").items() if k in ids})
    step = edges.Step(catalogue, Overlay.load(catalogue, got.project, props=pieces.rooms_of(tx)), people, layout)
    step.prepare()
    return step


def held(tx):
    return {(kind, key): value for kind in KINDS for key, value in tx.all(kind).items()}


def changed_since(tx, catalogue):
    from bake.shared import code_ran, manifest
    state = tx.step(NAME)
    if not code_ran.Kept(tx, NAME, state["code"], manifest.static_code(NAME)).current:
        return per_room.ALL
    return tokens_of(tx.changed(INPUTS, state["seen"]), catalogue)


def compute(calls, tx, got):
    step = step_of(tx, got)
    before = held(tx)
    changed = changed_since(tx, step.catalogue) if before else per_room.ALL
    first_run = len(piece_runner.RUNS)
    made = per_room.run(step, before or None, changed)
    checked(step, made.pieces)
    for line in piece_runner.report(per_room.POOL, since=first_run):
        print(line)
    return made.pieces


def checked(step, pieces):
    keys = step.catalogue.keys
    order = pieces[(edge_pieces.TABLE, "order")]
    records = {key for kind, key in pieces if kind == "edge"}
    if len(order) != len(set(order)) or set(order) != records:
        raise NotTheEmit("edges: the order lists %d records, %d held" % (len(order), len(records)))
    faces_checked(records, set(keys.values()))


def faces_checked(records, rooms):
    held_by = {}
    for key in sorted(records):
        for face in key.split("|"):
            if not face:
                continue
            if face in held_by:
                raise FaceHole("edges: face %s in two records (%s, %s)" % (face, held_by[face], key))
            held_by[face] = key
    holes = ["%s:%s" % (room, side) for room in sorted(rooms) for side in SIDES if "%s:%s" % (room, side) not in held_by]
    if holes:
        raise FaceHole("edges: %d sides of rooms in no record: %s" % (len(holes), ", ".join(holes[:8])))


def write(data, out):
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with gzip_writer(temporary, compresslevel=-1) as handle:
        handle.write(data)
    os.replace(temporary, out)
    game_rows.write(out)


def table_pieces(tx):
    return {(kind, key): value for kind in edge_pieces.KINDS for key, value in tx.all(kind).items()}


def export(tx, got, out, say=print):
    pieces = table_pieces(tx)
    if out:
        keys = {str(i): k for i, k in got.keys.items()}
        write(edge_pieces.join(pieces, keys), out)
    if RUN["report"]:
        with open(RUN["report"], "w", encoding="utf-8") as handle:
            handle.write(per_room.report(None, pieces) + "\n")
    say("edges: %d pieces of the table -> %s" % (len(pieces), out + " and its twin" if out else "store"))
    return len(pieces)


def main(argv=None):
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    parser = transform.arguments("The edge table (every side of every room one edge) on the piece store: " + FILE + ".", None)
    parser.add_argument("--report", default=None, help="the step's report: edges by kind, the unplaced exits")
    a = parser.parse_args(argv)
    RUN.update(map=a.map or paths.map_path(), report=a.report)
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, RUN["map"], a.out, a.readings, ingest=not a.no_ingest)
    except (edge_pieces.NoRoomKey, NotTheEmit, FaceHole, NoLayout, checks.Problems) as error:
        print("edges: %s; nothing put, no file written" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
