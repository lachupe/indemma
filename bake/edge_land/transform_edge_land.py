"""The edges on the land (FEAT.517, FEAT.586): the edge table with each record that asked the land (the edge step's `land_if`,
bake/edges/edge_pieces.py kind edge_land) answered by THIS bake's stage-1 land, stored as `land_answer` pieces for the steps after stage 1.

    python3 -m bake.edge_land.transform_edge_land --map=M --stage=S [--store=P]

A river's bank, the land and the sea at a cell are read from the store's `side_bank` and `land_cells` pieces of stage S
(bake/edge_land/answers.py) every run (the `land_surface.<stage>` pieces give the box); a rock face is the layout's on that land
(faces_of(): the 6e layout in Python), laid out only when the face questions, the land, the props, the people, the front stairs or the
code moved (faces_key(); piece edge_land.inputs/"faces"). The answers are pieces of kind `land_answer` (question -> answer): the change log names
the questions whose answer moved, and the records they pick are the only ones that change (answered_edges.pick()).
"""
from __future__ import annotations

import argparse
import hashlib
import sys

from bake.edge_land import land_cells_step, side_banks
from bake.edges import edge_pieces
from bake.edge_land import answers as land_answers
from bake.edge_land.answered_edges import ANSWER, ASKED, FACES, NoAlternative, UnlistedAnswer, pick
from bake.edges import land_ask
from bake.layout_rooms import kinds as layout_kinds, stair_pieces
from bake.people import people_pieces
from bake.props import kinds as props_kinds, pieces as props_pieces
from bake.edge_land.land_cells import NoLand
from bake.edge_land.side_banks import NoBanks
from bake.layout_py import world_surface
from bake.shared import land_surface_pieces

NAME = "edge_land"
FACE_INPUTS = "edge_land.inputs"


def inputs(stage):
    return ("edge", edge_pieces.LAND, edge_pieces.TABLE, land_cells_step.kind(stage), side_banks.kind(stage),
            land_surface_pieces.kind(stage), props_kinds.ROOM, people_pieces.KIND, layout_kinds.STAIR)


class AnswersFailed(Exception):
    def __init__(self, missing):
        super().__init__("the land's answers miss %d questions: %s" % (len(missing), ", ".join(missing[:8])))
        self.code = 1


def faces_of(questions, map_path, land, props, people, front):
    """{question: answer} of the face questions on stage 1's land `land`: the 6e layout on it (transform_layout_rooms.land_step) asked
    whether each side shows a raised face (answers.faces)."""
    if not questions:
        return {}
    from bake.layout_rooms import transform_layout_rooms
    state = transform_layout_rooms.land_step("6e", map_path, land, props, people, front).state
    return land_answers.faces(state.catalogue, state.overlay, state.layout, questions)


def piece_sums(held):
    return {key: hashlib.sha256(data).hexdigest() for key, data in sorted(held.items())}


def props_sums(held):
    """{room key: sha256} of the props pieces' bytes ({key: bytes}); raises NoProps where there is none (the props step has not run)."""
    if not held:
        raise props_pieces.NoProps("the store holds no props pieces: run the props step")
    return piece_sums(held)


def faces_key(data, map_path, land, questions, props, people, stairs):
    """What the face answers are answers of: the step's tables (manifest.step_data(); a change of its code empties the held answers, Dirty), the bake's input sums with the map's, the land's content
    (land.sums()), the props, people and front-stairs pieces the rooms are laid out with, and the face questions."""
    from bake.shared import manifest
    from bake import bake_inputs
    return manifest.key({"data": data, "inputs": bake_inputs.input_sums({"map": map_path}), "land": land.sums(),
                         "props": props, "people": people, "stairs": stairs, "questions": questions})


def run_step(store, map_path, stage, say=print, ask=None):
    """One run over the questions emitted by edges; the bank, land and sea answers read from the `side_bank` and `land_cells` pieces of `stage`; the face answers read
    back when faces_key() is the kept one and every face question is held, else answered by `ask` (faces_of()); the answers and
    the key put as pieces with the cursor in one transaction. Returns its counts."""
    from bake.inputs import room_reading
    from bake.shared import keys as keys_mod
    from bake.shared.dirty import Dirty
    from bake.shared.store import canon, load
    mm = room_reading.load(map_path)
    keys = {str(i): k for i, k in keys_mod.overlay_keys(mm).items()}
    reader = store.reader()
    land = land_surface_pieces.of_reader(reader, stage)
    meta = land.read_json("world.json")
    if not world_surface.fits_rooms(meta, mm):
        raise world_surface.NoLand("land at store:land_surface.%s does not fit this map" % stage)
    d = Dirty(NAME, inputs(stage), store=store)
    if reader.get(edge_pieces.TABLE, "meta") is None:
        raise SystemExit("edge_land: the store holds no edge table (run bake/edges/transform_edges.py first)")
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
    from bake.shared import manifest
    versions = reader.seqs((props_kinds.ROOM, people_pieces.KIND, layout_kinds.STAIR))
    key = canon(faces_key(manifest.step_data(NAME), map_path, land, faces, versions[props_kinds.ROOM],
                          versions[people_pieces.KIND], versions[layout_kinds.STAIR]))
    read_back = not d.all and d.get_bytes(FACE_INPUTS, FACES) == key and all(q in held for q in faces)
    if read_back:
        answers.update({q: load(held[q]) for q in faces})
    else:
        people = people_pieces.doc_of(reader)
        front = stair_pieces.ids_of(reader, {k: i for i, k in keys.items()})
        props = props_pieces.rooms_of(reader)
        if faces:
            answers.update(ask(faces, map_path, land, props) if ask else faces_of(faces, map_path, land, props, people, front))
    missing = [q for q in questions if q not in answers]
    if missing:
        raise AnswersFailed(missing)
    d.put(FACE_INPUTS, FACES, key)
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
    for edge, entry in entries.items():
        chosen = pick(entry, answers)
        if chosen is None:
            continue
        record, _ = chosen
        source = reader.get("edge", edge)
        if not source or source["key"] != record["key"]:
            raise NoAlternative("edge_land: %s answered as %s" % (edge, record["key"]))
        changed += 1
    d.done()
    say("edge_land: %d records asked the land (%d questions, %d faces %s, %d answers moved); %d answered other than no land -> store" % (
        len(entries), len(questions), len(faces), "read back" if read_back or not faces else "laid out", moved,
        changed))
    return {"asked": len(entries), "questions": len(questions), "faces": len(faces), "moved": moved, "answered": changed,
            "read_back": read_back}


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table answered by this bake's stage-1 land (FEAT.517).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--stage", required=True, help="the stage of the land's pieces: land (stage 1's), world (the shipped land's)")
    parser.add_argument("--store", default=None)
    from bake.layout_rooms import transform_layout_rooms
    transform_layout_rooms.seeded(argv)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run_step(store, a.map, a.stage)
    except (AnswersFailed, NoAlternative, UnlistedAnswer, land_answers.NotAQuestion, NoLand, NoBanks, world_surface.NoLand,
                props_pieces.NoProps, people_pieces.NoPeople, stair_pieces.NoStairs, LookupError) as error:
        print("edge_land: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
