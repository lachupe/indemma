"""Transformer `facts`: the room readings' height facts of the whole map (data/world/reading_facts.json, read by the bake's first solve
through bake/readings.py) on the piece store (option A, ADR 0256). The rules stay tools/terrain_facts.py reading_facts(); this step runs
them and exports the file.

    python3 tools/transform_facts.py --map=M [--out=FILE] [--readings=DIR] [--store=P]

In tools/ beside its rules (bake/ imports no tools/ module: tests/test_bake_layering.py).

Reach: the whole map (ADR 0256; Fable's review of slice 1, F1 and F2). Every run computes every room's facts (about 4 s) and puts them per
piece, read-on-write, so the facts that really changed are the only ones that move and later steps see only those. A per-room reach would
need the step's own old view of the map kept in the store (a moved room's old neighbourhood) and the rules' data tables
(data/vocab/terrain_kinds.json, directions.json, data/world/bake.json) as pieces or in the step's key; neither is there yet.
Output kind `fact` keyed by fact id, no `rev`; the outputs index lists a fact under its `a` and its `b`. The run prints the readings'
counts and the contradictions (the queue) as the old whole-map writer did.
"""
from __future__ import annotations

import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]  # the project (the package bake), then tools/
import terrain_facts as T  # noqa: E402  (the rules: reading_facts(), the file's form)
from bake.common import PROJECT  # noqa: E402
from bake.transform import WHOLE_MAP  # noqa: E402

BY = 'tools/terrain_facts.py reading_facts(), every room the mask, area "*"'
WHAT = ('The room readings\' height facts of every room of the map (TODO Y.1 option A): read by '
        'tools/world_bake.py --readings into its first map-wide solve, only where bake.json\'s '
        'heights.readings.mode is not "off". Generated, never edited by hand.')
NAME = "facts"
INPUTS = ("room.pm", "reading")
REACH = WHOLE_MAP
SKIPPABLE = True       # no input piece changed and the code key (below: the rules' code and data tables) is equal: nothing to compute
OUTPUT = "fact"
## the data tables the rules read besides pieces (the audit of tests/test_transform_rules.py: directions and terrain kinds at import, the
## recipe's heights.step_max through bake.grid); they are part of the code key, so an edit to one computes every fact again
DATA = ("data/vocab/directions.json", "data/vocab/terrain_kinds.json", "data/world/bake.json")
OUT = os.path.join(PROJECT, "data", "world", "reading_facts.json")


def code():
    import hashlib
    from bake import manifest
    digest = hashlib.sha256(manifest.code_key("transform_facts", stop=manifest.CODE_STOP["facts"]).encode())
    for rel in DATA:
        with open(os.path.join(PROJECT, rel), "rb") as handle:
            digest.update(b"\0" + rel.encode() + b"\0" + handle.read())
    return digest.hexdigest()


def all_calls(got):
    return set(got.keys.values())


def compute(calls, tx, got):
    """Every fact of the map (REACH: the driver passes every call). The rules' report (the readings' counts, the contradictions) is left
    in got.notes for the export to print."""
    facts, info = T.reading_facts(set(got.keys.values()), got.mm_pm, got.keys, got.readings, "", T.EVERYWHERE)
    got.notes[NAME] = info
    return {(OUTPUT, f["id"]): f for f in unstamped(facts)}


def unstamped(facts):
    """The facts without `rev` (a result carries no input stamp: the user, 2026-12-05, "We should never reference the map hash")."""
    return [{k: v for k, v in f.items() if k != "rev"} for f in facts]


def counts_of(facts):
    """reading_facts.json's `counts`: facts by kind, basis and held."""
    counts = collections.Counter()
    for f in facts:
        counts["%s %s%s" % (f["kind"], f.get("basis", ""), " held" if f.get("held") else "")] += 1
    return dict(sorted(counts.items()))


def document(facts):
    """reading_facts.json's document from the facts sorted by id."""
    return {"schema": T.SCHEMA, "generated_by": BY, "area": T.EVERYWHERE, "what": WHAT, "counts": counts_of(facts), "facts": facts}


def write(data, path):
    """reading_facts.json: the header, then one fact to a line, every object's keys sorted (a piece has no key order of its own;
    terrain_facts.json keeps terrain_facts.write()). The one writer of the file (tests/test_transform_rules.py)."""
    head = {k: v for k, v in data.items() if k != "facts"}
    lines = [json.dumps(head, sort_keys=True)[:-1] + ', "facts": [']
    lines += [json.dumps(f, sort_keys=True) + ("," if n + 1 < len(data["facts"]) else "") for n, f in enumerate(data["facts"])]
    lines.append("]}")
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")


def makers(kind, key, value):
    return tuple(k for k in (value.get("a"), value.get("b")) if k)


def export(tx, got, out, say=print):
    facts = [v for _k, v in sorted(tx.all(OUTPUT).items())]
    data = document(facts)
    write(data, out)
    info = got.notes.get(NAME) or {"counts": {}, "contradictions": []}
    for line, n in data["counts"].items():
        say("%-28s %d" % (line, n))
    for line, n in sorted(info["counts"].items()):
        say("reading: %-40s %d" % (line, n))
    say("%d contradictions (queue)" % len(info["contradictions"]))
    say("reading facts: %d -> %s" % (len(facts), out))
    return len(facts)


def main(argv=None):
    from bake import transform
    return transform.main(sys.modules[__name__], "The room readings' height facts of every room on the piece store: reading_facts.json.",
                          OUT, argv)


if __name__ == "__main__":
    sys.exit(main())
