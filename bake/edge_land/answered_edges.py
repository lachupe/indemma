"""The edge table as step 6e (bake/edge_land/transform_edge_land.py) answered it: its pieces' kinds, the pick of each record that asked
the land (pick(), answered()) and the read of the answered table from the store (load_answered()), for the steps after it without
the producer's code in their keys."""
from __future__ import annotations

from bake.edges import edge_pieces

ANSWER = "land_answer"
ASKED = "land_asked"
FACES = "faces"
NO_LAND = {"bank": "", "land": False, "sea": False}


class NoAlternative(ValueError):
    """A record's land answers pick an alternative whose key is not the record's: the table's order would break (the step stops)."""


def no_land_answer(question):
    kind = question.split("|", 1)[0]
    return question.endswith("|1") if kind == "face" else NO_LAND[kind]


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


def load_answered(map_path, store_file=None):
    from bake.shared import step_pieces
    table = edge_pieces.load_table(map_path, store_file=store_file)
    with step_pieces.reader(store_file) as tx:
        answers = tx.all(ANSWER)
        if not answers and tx.get(ASKED, FACES) is None:
            raise LookupError("step 6e (edge_land) has not run")
    resolved, _ = answered(table, answers)
    return resolved


def export(map_path, out, store_file=None):
    import os
    from bake.shared.gzip_io import gzip_writer
    resolved = load_answered(map_path, store_file=store_file)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    temporary = out + ".part"
    with gzip_writer(temporary, compresslevel=-1) as handle:
        handle.write(edge_pieces.text(resolved))
    os.replace(temporary, out)
    return out


def main(argv=None):
    import argparse
    import sys
    parser = argparse.ArgumentParser(description="Export the answered edge table from the piece store.")
    parser.add_argument("--map", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    export(a.map, a.out, store_file=a.store)
    return 0


if __name__ == "__main__":
    import sys
    sys.exit(main())
