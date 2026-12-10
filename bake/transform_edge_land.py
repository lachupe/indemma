"""The edges on the land (FEAT.517): the edge table with each record that asked the land (the edge step's `land_if`, bake/edge_pieces.py
kind edge_land) answered by THIS bake's stage-1 land, written for the steps after stage 1 (ways, stage 2, the shipped table).

    python3 -m bake.transform_edge_land --map=M --land=DIR --out=FILE [--store=P]

The user (2026-12-05): "Lets try to break it and make the map reproducible". The edge step (bake/transform_edges.py) reads no land; the
land's three answers its rules read (LandAsk: a river's bank, the land at a water room's side, the sea at a shore) are asked here, of
stage 1's land, by the same LandAsk code (bake/steps/edge_land.gd, Godot, outside the store's lock), never by a Python copy of it. Each
record's alternative whose answers are the land's replaces it and its side row; a record whose answers are all "no land" stays. The
answers are pieces of this step's own kind `land_answer` (question -> answer): the change log names the questions whose answer moved,
and the records they pick are the only ones that change (pick()). The export: the edge step's table so answered, without `land_if`.
The answers are kept under the key of what they answer (asked_key(): the step's code, the bake's inputs and map, every land file but
the run's records (land_sums()) and the questions; piece ASKED/"key"): a run whose key is the kept one and whose every question is held asks no Godot (PERF.79).
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

from bake import edge_pieces
from bake.common import PROJECT

NAME = "edge_land"
ANSWER = "land_answer"
ASKED = "land_asked"
INPUTS = edge_pieces.KINDS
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


def answers_of(questions, map_path, land, scratch):
    """{question: answer} of stage 1's land `land` (Godot, through a slot). Raises AnswersFailed."""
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
CLOCKED = ("planes_faces.json",)


def unclocked(value):
    """`value` without the run's clocks: every `timing` and every `*seconds` field, at any depth."""
    if isinstance(value, dict):
        return {k: unclocked(v) for k, v in value.items() if k != "timing" and not k.endswith("seconds")}
    if isinstance(value, list):
        return [unclocked(v) for v in value]
    return value


def land_sums(land):
    """{name: sha256} of every file of the land folder (below it too) but the run's records: manifest.json left out (it records the
    outputs' sums and every step's code key) and planes_faces.json taken without its clocks (unclocked()). A file a load of the land
    may read is never left out: a mistake asks the land again."""
    import hashlib
    from bake import manifest
    sums = {}
    for name, sha in manifest._tree(land).items():
        if name in RUN_RECORDS:
            continue
        if name in CLOCKED:
            with open(os.path.join(land, name)) as handle:
                sha = hashlib.sha256(json.dumps(unclocked(json.load(handle)), sort_keys=True).encode()).hexdigest()
        sums[name] = sha
    return sums


def asked_key(code, map_path, land, questions):
    """What the land's answers are answers of: the step's code key, the bake's input sums with the map's, the land's content
    (land_sums()), and the questions."""
    from bake import manifest
    return manifest.key({"code": code, "inputs": manifest.input_sums({"map": map_path}), "land": land_sums(land), "questions": questions})


def run_step(store, map_path, land, out, scratch=None, say=print, ask=None):
    """One run: the edge step's table from its pieces, the land's answers (read back when asked_key() is the kept one and every question
    is held, else asked of the land by `ask`: answers_of(), Godot), the answers and their key put as pieces with the cursor in one
    transaction, the answered table written to `out`. Returns its counts."""
    from bake import keys as keys_mod, paths, room_reading
    from bake.dirty import Dirty
    keys = {str(i): k for i, k in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
    d = Dirty(NAME, INPUTS, store=store)
    from bake.store import load
    pieces = {(kind, key): load(data) for kind in edge_pieces.KINDS for key, data in d.all_bytes(kind).items()}
    if not pieces:
        raise SystemExit("edge_land: the store holds no edge table (run bake/transform_edges.py first)")
    table = json.loads(edge_pieces.join(pieces, keys))
    questions = sorted({q for entry in table["land_if"].values() for q in entry["questions"]})
    from bake.store import canon
    held = d.all_bytes(ANSWER)
    key = canon(asked_key(d.code, map_path, land, questions))
    read_back = d.get_bytes(ASKED, "key") == key and all(q in held for q in questions)
    if read_back:
        answers = {q: load(held[q]) for q in questions}
    else:
        answers = (ask or answers_of)(questions, map_path, land, scratch or paths.scratch())
    missing = [q for q in questions if q not in answers]
    if missing:
        raise AnswersFailed(1)
    d.put(ASKED, "key", key)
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
    say("edge_land: %d records asked the land (%d questions, %s, %d answers moved); %d answered other than no land -> %s" % (
        len(table["land_if"]), len(questions), "read back: the same land, inputs and code" if read_back else "asked of the land",
        moved, len(changed), out))
    return {"asked": len(table["land_if"]), "questions": len(questions), "moved": moved, "answered": len(changed), "read_back": read_back}


def edge_pieces_write(table, out):
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(edge_pieces.gz(edge_pieces.text(table)))
    os.replace(temporary, out)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table answered by this bake's stage-1 land (FEAT.517).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--land", required=True, help="stage 1's land folder (world.json, surface.json, the rasters)")
    parser.add_argument("--out", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        run_step(store, a.map, a.land, a.out)
    except (AnswersFailed, NoAlternative, UnlistedAnswer) as error:
        print("edge_land: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
