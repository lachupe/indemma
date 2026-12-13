"""The edges on the land (FEAT.517, FEAT.586): the edge table with each record that asked the land (the edge step's `land_if`,
bake/edges/edge_pieces.py kind edge_land) answered by THIS bake's stage-1 land, written for the steps after stage 1.

    python3 -m bake.edge_land.transform_edge_land --map=M --land=DIR --stage=S --out=FILE [--store=P]

A river's bank, the land and the sea at a cell are read from the store's `side_bank` and `land_cells` pieces of stage S
(bake/edge_land/answers.py) every run (the land folder gives the box and Godot's land); a rock face is the layout's on that land, asked of Godot (bake/steps/edge_land.gd) only when the face questions or the land moved
(faces_key(); piece ASKED/"faces"). The answers are pieces of kind `land_answer` (question -> answer): the change log names the
questions whose answer moved, and the records they pick are the only ones that change (pick()).
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

from bake.edge_land import land_cells_step, side_banks
from bake.edges import edge_pieces
from bake.shared.common import PROJECT
from bake.edge_land import answers as land_answers
from bake.edges import land_ask
from bake.props import kinds as props_kinds, pieces as props_pieces
from bake.edge_land.land_cells import NoLand
from bake.edge_land.side_banks import NoBanks
from bake.shared.world_io import as_folder
from bake.shared.gzip_io import gzip_writer

NAME = "edge_land"
ANSWER = "land_answer"
ASKED = "land_asked"
FACES = "faces"
def inputs(stage):
    return edge_pieces.KINDS + (land_cells_step.kind(stage), side_banks.kind(stage), props_kinds.ROOM)
PRODUCER = "bake/steps/edge_land.gd"
NO_LAND = {"bank": "", "land": False, "sea": False}


class AnswersFailed(Exception):
    def __init__(self, code):
        super().__init__("the land's answers (bake/steps/edge_land.gd) exited %d" % code)
        self.code = code


class NoAlternative(ValueError):
    """A record's land answers pick an alternative whose key is not the record's: the table's order would break (the step stops)."""


def no_land_answer(question):
    kind = question.split("|", 1)[0]
    return question.endswith("|1") if kind == "face" else NO_LAND[kind]


def faces_of(questions, map_path, land, scratch):
    """{question: answer} of the face questions on stage 1's land `land` (Godot, through a slot). Raises AnswersFailed."""
    if not questions:
        return {}
    asked, out = os.path.join(scratch, "edge_land_questions.json"), os.path.join(scratch, "edge_land_answers.json")
    with open(asked, "w") as handle:
        json.dump(sorted(questions), handle)
    if os.path.exists(out):
        os.remove(out)
    status = subprocess.call(["env", "MUME_WORLD_FINE=%s" % os.path.abspath(land), "tools/godot_slot.sh", "./run.sh", "--headless",
                              "--script", PRODUCER, "--", "--map=%s" % map_path, "--questions=%s" % asked, "--out=%s" % out], cwd=PROJECT)
    if status != 0 or not os.path.isfile(out):
        raise AnswersFailed(status or 1)
    with open(out) as handle:
        return json.load(handle)


class UnlistedAnswer(ValueError):
    """The land's answers to a record's questions are neither an alternative's nor among those under which the table's record stands
    (`base`): the producer and the land disagree on what an answer can be (the step stops)."""


def pick(entry, answers):
    """The alternative of one land_if entry {"questions", "if", "base"} the answers choose: (record, row), or None where they are all
    "no land" or `base` lists them (the table's record stands). Answers listed nowhere raise UnlistedAnswer."""
    said = {q: answers[q] for q in entry["questions"] if answers[q] != no_land_answer(q)}
    if not said:
        return None
    for alternative in entry["if"]:
        if alternative["answers"] == said:
            return alternative["record"], alternative["row"]
    if said in entry["base"]:
        return None
    raise UnlistedAnswer("edge_land: %s" % ", ".join("%s=%r" % kv for kv in sorted(said.items())))


def answered(table, answers):
    """The edge table `table` (parsed, with `land_if`) with each record the land's `answers` pick replaced, its side row with it, and no
    `land_if`. Returns (table, [edge keys replaced])."""
    out = dict(table)
    out["edges"] = list(table["edges"])
    rows = dict(table["sides"]["rows"])
    changed = []
    at = {record["key"]: n for n, record in enumerate(out["edges"])}
    for key, entry in sorted(table.get("land_if", {}).items()):
        chosen = pick(entry, answers)
        if chosen is None:
            continue
        record, row = chosen
        if record["key"] != key:
            raise NoAlternative("edge_land: %s answered as %s" % (key, record["key"]))
        out["edges"][at[key]] = record
        if row:
            rows[key] = row
        else:
            rows.pop(key, None)
        changed.append(key)
    counts = {}
    for record in out["edges"]:
        counts[record["kind"]] = counts.get(record["kind"], 0) + 1
    out.update(counts=counts, sides=dict(table["sides"], rows=rows))
    out.pop("land_if", None)
    return out, changed


RUN_RECORDS = ("manifest.json",)


def land_sums(land):
    """Hash the files in the land folder, excluding the run manifest."""
    from bake.shared import manifest
    return {name: sha for name, sha in manifest.tree_sums(land).items() if name not in RUN_RECORDS}


def props_sums(held):
    """{room key: sha256} of the props pieces' bytes ({key: bytes}); raises NoProps where there is none (the props step has not run)."""
    import hashlib
    if not held:
        raise props_pieces.NoProps("the store holds no props pieces: run the props step")
    return {key: hashlib.sha256(data).hexdigest() for key, data in sorted(held.items())}


def faces_key(code, map_path, land, questions, props):
    """What the face answers are answers of: the step's Godot reach (manifest.static_code()), the bake's input sums with the map's, the land's content
    (land_sums()), the props pieces Godot lays the rooms out with (props_sums()), and the face questions."""
    from bake.shared import manifest
    from bake import bake_inputs
    return manifest.key({"code": code, "inputs": bake_inputs.input_sums({"map": map_path}), "land": land_sums(land), "props": props,
                         "questions": questions})


def run_step(store, map_path, land, out, stage, scratch=None, say=print, ask=None):
    """One run: the edge step's table from its pieces; the bank, land and sea answers read from the `side_bank` and `land_cells` pieces of `stage`; the face answers read
    back when faces_key() is the kept one and every face question is held, else asked of Godot by `ask` (faces_of()); the answers and
    the key put as pieces with the cursor in one transaction, the answered table written to `out`. Returns its counts."""
    from bake.inputs import room_reading
    from bake.shared import keys as keys_mod, paths
    from bake.shared.dirty import Dirty
    from bake.shared.store import canon, load
    keys = {str(i): k for i, k in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    d = Dirty(NAME, inputs(stage), store=store)
    pieces = {(kind, key): load(data) for kind in edge_pieces.KINDS for key, data in d.all_bytes(kind).items()}
    if not pieces:
        raise SystemExit("edge_land: the store holds no edge table (run bake/edges/transform_edges.py first)")
    table = json.loads(edge_pieces.join(pieces, keys))
    questions = sorted({q for entry in table["land_if"].values() for q in entry["questions"]})
    faces = [q for q in questions if land_answers.kind_of(q) == land_ask.FACE]
    asked_of_land = [q for q in questions if land_answers.kind_of(q) != land_ask.FACE]
    if asked_of_land:
        box = as_folder(land).meta["box"]
        answers = land_answers.of_land(asked_of_land, box, land_cells_step.read_tiles(stage, d.all_bytes(land_cells_step.kind(stage))),
                                       side_banks.read_rows(stage, d.all_bytes(side_banks.kind(stage))))
    else:
        answers = {}
    held = d.all_bytes(ANSWER)
    from bake.shared import manifest
    key = canon(faces_key(manifest.static_code(NAME), map_path, land, faces, props_sums(d.all_bytes(props_kinds.ROOM))))
    read_back = d.get_bytes(ASKED, FACES) == key and all(q in held for q in faces)
    if read_back:
        answers.update({q: load(held[q]) for q in faces})
    elif faces:
        answers.update((ask or faces_of)(faces, map_path, land, scratch or paths.scratch()))
    missing = [q for q in questions if q not in answers]
    if missing:
        raise AnswersFailed(1)
    d.put(ASKED, FACES, key)
    moved = 0
    for q in questions:
        data = canon(answers[q])
        if held.get(q) != data:
            d.put(ANSWER, q, data)
            moved += 1
    for q in set(held) - set(questions):
        d.remove(ANSWER, q)
        moved += 1
    resolved, changed = answered(table, answers)
    d.done()
    edge_pieces_write(resolved, out)
    say("edge_land: %d records asked the land (%d questions, %d faces %s, %d answers moved); %d answered other than no land -> %s" % (
        len(table["land_if"]), len(questions), len(faces), "read back" if read_back or not faces else "asked of Godot", moved,
        len(changed), out))
    return {"asked": len(table["land_if"]), "questions": len(questions), "faces": len(faces), "moved": moved, "answered": len(changed),
            "read_back": read_back}


def edge_pieces_write(table, out):
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    temporary = out + ".part"
    with gzip_writer(temporary, compresslevel=-1) as handle:
        handle.write(edge_pieces.text(table))
    os.replace(temporary, out)


def load_answered(map_path, store_file=None):
    from bake.shared import step_pieces
    table = edge_pieces.load_table(map_path, store_file=store_file)
    with step_pieces.reader(store_file) as tx:
        answers = tx.all(ANSWER)
        if not answers and tx.get(ASKED, FACES) is None:
            raise LookupError("step 6e (edge_land) has not run")
    resolved, _ = answered(table, answers)
    return resolved


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table answered by this bake's stage-1 land (FEAT.517).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--land", required=True, help="stage 1's land folder (world.json, surface.json, the rasters)")
    parser.add_argument("--stage", required=True, help="the stage of the land's pieces: land (stage 1's), world (the shipped land's)")
    parser.add_argument("--out", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run_step(store, a.map, a.land, a.out, a.stage)
    except (AnswersFailed, NoAlternative, UnlistedAnswer, land_answers.NotAQuestion, NoLand, NoBanks,
                props_pieces.NoProps) as error:
        print("edge_land: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
