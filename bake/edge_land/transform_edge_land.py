"""The edges on the land (FEAT.517, FEAT.586): the edge table with each record that asked the land (the edge step's `land_if`,
bake/edges/edge_pieces.py kind edge_land) answered by THIS bake's land, stored as `land_answer` pieces for the steps after the land's, and
every way through a side (`side_way`): the edge's side row, or the row of the alternative the answers pick.

    python3 -m bake.edge_land.transform_edge_land --map=M --stage=S [--store=P]

An edge whose alternatives changed can ask the same questions. Reuse those answers without loading the map, the land
or the other edges. An edit confined to non-realised rooms of an unchanged local frame uses the same land. The question
itself includes the local face decision. A new question, a change to the frame or land, or incomplete history requires a
fresh decision. Answers, side rows, the question lists, membership, counts and the cursor commit together.
"""
from __future__ import annotations

import argparse
import sys

from bake.edge_land import land_cells_step, side_banks, side_way_pieces
from bake.edges import edge_pieces
from bake.inputs import input_view
from bake.edge_land import answers as land_answers
from bake.edge_land.answered_edges import ANSWER, ASKED, FACES, NoAlternative, UnlistedAnswer, pick
from bake.edges import land_ask
from bake.layout_rooms import kinds as layout_kinds, stair_pieces
from bake.people import people_pieces
from bake.props import kinds as props_kinds, pieces as props_pieces
from bake.edge_land.land_cells import NoLand
from bake.edge_land.side_banks import NoBanks
from bake.layout_py import world_surface
from bake.shared import land_surface_pieces, room_ids

NAME = "edge_land"
FACE_INPUTS = "edge_land.inputs"
BY_EDGE = ("edge", side_way_pieces.EDGE_ROW, edge_pieces.LAND)


def inputs(stage):
    return ("room", "cell", "exit", "entry", layout_kinds.OUTPUT, layout_kinds.SPACE, layout_kinds.STOREY, layout_kinds.LAND, layout_kinds.ELEVATION,
            "edge", side_way_pieces.EDGE_ROW, edge_pieces.LAND, edge_pieces.TABLE, land_cells_step.kind(stage), side_banks.kind(stage),
            land_surface_pieces.kind(stage), props_kinds.ROOM, people_pieces.KIND, layout_kinds.STAIR)


class AnswersFailed(Exception):
    def __init__(self, missing):
        super().__init__("the land's answers miss %d questions: %s" % (len(missing), ", ".join(missing[:8])))
        self.code = 1


def faces_of(questions, map_path, land, props, people, front):
    """{question: answer} of the face questions on the land `land`: the 6e layout on it (solve.land_step) asked
    whether each side shows a raised face (answers.faces)."""
    if not questions:
        return {}
    from bake.layout_rooms import solve
    state = solve.land_step("6e", map_path, land, props, people, front).state
    return land_answers.faces(state.catalogue, state.overlay, state.layout, questions)


def faces_key(reader, stage, map_path, ingested):
    from bake.shared import manifest
    versions = reader.seqs([kind for kind in inputs(stage) if kind not in BY_EDGE + ("entry", layout_kinds.OUTPUT)])
    sources = {}
    if not ingested:
        import os
        from bake.shared import map_seed, overlay_defaults
        from bake.shared.common import PROJECT
        sources["map"] = map_seed.file_digest(map_path)
        for rel in overlay_defaults.DEFAULTS:
            path = os.path.join(PROJECT, rel)
            sources[rel] = manifest.file_sha(path) if os.path.isfile(path) else None
    return manifest.key({"data": manifest.step_data(NAME), "sources": sources, "versions": versions})


def local_frame(view):
    return view.get("frame") if view and view.get("realised") is False else None


def local_moves(d, reader):
    """Only placement inside the same unbuilt frames. Both sides of the edit must be known."""
    moved = set(d.keys(layout_kinds.OUTPUT))
    for key in d.keys("entry"):
        if not key.startswith(input_view.LAYOUT_ROOM) or reader.changed_fields("entry", key, d.cursor) != {"local"}:
            return False
        moved.add(input_view.room_named(key))
    for key in moved:
        frame = local_frame(reader.get(layout_kinds.OUTPUT, key))
        if not frame or frame != reader.get(FACE_INPUTS, "local/" + key):
            return False
    return bool(moved)


def decided(reader, edge, entry, answers, row):
    """(whether an alternative of the edge stands, its side row): `row`, the edge step's own, where none does; None for no row."""
    chosen = pick(entry, answers) if entry else None
    if chosen is None:
        return False, row
    record, other = chosen
    source = reader.get("edge", edge)
    if not source or source["key"] != record["key"]:
        raise NoAlternative("edge_land: %s answered as %s" % (edge, record["key"]))
    return True, other or None


def reuse(d, reader, context, say):
    """A changed alternative can ask the same questions. Recheck that edge alone against its answers. The map's ids and the list of the edges
    are in `context`, so an edge here keeps its file key."""
    old = reader.get(FACE_INPUTS, FACES)
    if d.all or not old or old["context"] != context or not reader.get(ASKED, FACES):
        return
    if d.keys("entry") or d.keys(layout_kinds.OUTPUT):
        if not d.keys("entry") or not local_moves(d, reader):
            return
    changes, rows = {}, {}
    counts = old["counts"]
    pending = {edge for kind in BY_EDGE for edge in d.keys(kind)}
    for edge in pending:
        source = reader.get("edge", edge)
        if source is None:
            return
        entry = reader.get(edge_pieces.LAND, edge)
        saved = reader.get(FACE_INPUTS, "edge/" + edge)
        answers = {}
        if entry or saved:
            if not entry or not saved or entry["questions"] != saved[0]:
                return
            answers = {q: reader.get(ANSWER, q) for q in saved[0]}
            if None in answers.values():
                return
        chosen, rows[source["key"]] = decided(reader, edge, entry, answers, reader.get(side_way_pieces.EDGE_ROW, edge))
        if saved and chosen != saved[1]:
            changes[edge] = (saved[0], chosen)
            counts["answered"] += 1 if chosen else -1
    for edge, record in changes.items():
        d.put(FACE_INPUTS, "edge/" + edge, record)
    for key, row in rows.items():
        if row is None:
            d.remove(side_way_pieces.KIND, key)
        else:
            d.put(side_way_pieces.KIND, key, side_way_pieces.row_of(row))
    if changes:
        d.put(FACE_INPUTS, FACES, old)
    put = d.done()
    say("edge_land: %d changed edges checked, no land or face queries; pieces %d changed, %d the same, %d removed" % (
        len(pending), put["changed"], put["same"], put["removed"]))
    return dict(counts, moved=0, read_back=True, visited=len(pending))


def anchor_rooms(reader, meta):
    """{MMapper id: {name, at}} of the rooms in the cells that the land's anchors name: all that world_surface.fits_rooms() asks of a map."""
    cells = {"%s,%s,0" % (anchor.get("x"), anchor.get("y")) for anchor in meta.get("anchors") or () if isinstance(anchor, dict)}
    rows = [reader.get(room_ids.KIND, key) for cell in sorted(cells) for key in reader.get("cell", cell) or ()]
    return {str(row["map_id"]): {"name": row["name"], "at": [row["x"], row["y"], row["z"]]} for row in rows}


def run_step(store, map_path, stage, say=print, ask=None, *, ingested=False):
    """Use queued alternatives before loading a map, terrain, or all the questions."""
    from bake.shared.dirty import Dirty
    from bake.shared.store import canon, load
    reader = store.reader()
    if reader.get(edge_pieces.TABLE, "meta") is None:
        raise SystemExit("edge_land: the store holds no edge table (run bake/edges/transform_edges.py first)")
    d = Dirty(NAME, inputs(stage), store=store)
    context = faces_key(reader, stage, map_path, ingested)
    result = reuse(d, reader, context, say)
    if result is not None:
        return result
    reader = store.reader()
    land = land_surface_pieces.of_reader(reader, stage)
    meta = land.read_json("world.json")
    if not world_surface.fits_rooms(meta, anchor_rooms(reader, meta)):
        raise world_surface.NoLand("land at store:land_surface.%s does not fit this map" % stage)
    entries = reader.all(edge_pieces.LAND)
    questions = sorted({q for entry in entries.values() for q in entry["questions"]})
    faces = [q for q in questions if land_answers.kind_of(q) == land_ask.FACE]
    asked_of_land = [q for q in questions if land_answers.kind_of(q) != land_ask.FACE]
    if asked_of_land:
        box = meta["box"]
        answers = land_answers.of_land(asked_of_land, box, land_cells_step.read_tiles(stage, d.all_bytes(land_cells_step.kind(stage))),
                                       side_banks.read_rows(stage, d.all_bytes(side_banks.kind(stage))))
    else:
        answers = {}
    held = d.all_bytes(ANSWER)
    before = reader.get(FACE_INPUTS, FACES)
    read_back = bool(not d.all and before and before["context"] == context and not d.keys("entry")
                     and not d.keys(layout_kinds.OUTPUT) and all(q in held for q in faces))
    if read_back:
        answers.update({q: load(held[q]) for q in faces})
    else:
        people = people_pieces.doc_of(reader)
        front = stair_pieces.ids_of(reader)
        props = props_pieces.rooms_of(reader)
        if faces:
            answers.update(ask(faces, map_path, land, props) if ask else faces_of(faces, map_path, land, props, people, front))
    missing = [q for q in questions if q not in answers]
    if missing:
        raise AnswersFailed(missing)
    d.put(ASKED, FACES, canon(True))
    moved = 0
    for q in questions:
        data = canon(answers[q])
        if held.get(q) != data:
            d.put(ANSWER, q, data)
            moved += 1
    for q in set(held) - set(questions):
        d.remove(ANSWER, q)
        moved += 1
    changed = 0
    stale = set(reader.keys(FACE_INPUTS)) - {FACES}
    rows = reader.all(side_way_pieces.EDGE_ROW)
    for edge, entry in entries.items():
        chosen, rows[edge] = decided(reader, edge, entry, answers, rows.get(edge))
        changed += chosen
        stale.discard("edge/" + edge)
        d.put(FACE_INPUTS, "edge/" + edge, [entry["questions"], chosen])
    sides = {row["key"]: side_way_pieces.row_of(row) for row in rows.values() if row is not None}
    for key, row in sides.items():
        d.put(side_way_pieces.KIND, key, row)
    for key in set(reader.keys(side_way_pieces.KIND)) - set(sides):
        d.remove(side_way_pieces.KIND, key)
    for key, view in reader.all(layout_kinds.OUTPUT).items():
        frame = local_frame(view)
        if frame:
            stale.discard("local/" + key)
            d.put(FACE_INPUTS, "local/" + key, frame)
    for key in stale:
        d.remove(FACE_INPUTS, key)
    counts = dict(asked=len(entries), questions=len(questions), faces=len(faces), answered=changed)
    d.put(FACE_INPUTS, FACES, dict(context=context, counts=counts))
    d.done()
    say("edge_land: %d records asked the land (%d questions, %d faces %s, %d answers moved); %d answered other than no land; "
        "%d ways through a side -> store" % (
        len(entries), len(questions), len(faces), "read back" if read_back or not faces else "laid out", moved,
        changed, len(sides)))
    return dict(counts, moved=moved, read_back=read_back, visited=len(entries))


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table answered by this bake's land (FEAT.517).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--stage", required=True, help="the name of the land's pieces: land (the release's, step 5)")
    parser.add_argument("--store", default=None)
    parser.add_argument("--ingested", action="store_true", help="use the release ingestion cursor for the map and overlay layers")
    from bake.layout_rooms import solve
    solve.seeded(argv)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run_step(store, a.map, a.stage, ingested=a.ingested)
    except (AnswersFailed, NoAlternative, UnlistedAnswer, land_answers.NotAQuestion, NoLand, NoBanks, world_surface.NoLand,
                props_pieces.NoProps, people_pieces.NoPeople, stair_pieces.NoStairs, LookupError) as error:
        print("edge_land: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
