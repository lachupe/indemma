"""Transformer `people` (facts.json place.people, O1, ADR 0231; option A, ADR 0256): which people built each room, a room at a time, on
the piece store. The rules stay bake/inputs/folk.py build_people(); this step runs them for the woken rooms only and exports people.json.

    python3 -m bake.people.transform_people --map=M --out=FILE [--store=P]

Call = a room key. Reach (PROOF.md finding 4: people read nothing of another room): a changed `room.rr` wakes its room; a changed entry of
a per-room section (`rooms` of layout_hand, readings_materials, readings.json, place_culture) wakes that room; any other changed entry
(instances_hand `spaces`, readings_instances `rows`, regions.json, folk_sizes.json, found `spaces`, layout_hand's other sections) wakes
every room. Output kind `people` keyed by room: {people, by, id}; a woken room no source names is removed.
"""
from __future__ import annotations

import collections
import json
import os
import sys

from bake.inputs import folk
from bake.people import people_pieces
from bake.shared import godot_variant
from bake.inputs.transform import PER_CALL

NAME = "people"
REACH = PER_CALL
POOLED = True
INPUTS = ("room.rr", "entry")
OUTPUT = people_pieces.KIND
## the sections whose entries are keyed by the room they speak for
PER_ROOM = tuple("%s#rooms#" % rel for rel in (folk.INPUTS[0], "data/overlays/readings_materials.json", folk.INPUTS[2],
                                               "data/overlays/place_culture.json"))


def all_calls(got):
    return set(got.keys.values())


def wakes(changed, tx, got):
    calls = set()
    for kind, key in changed:
        if kind == "room.rr":
            calls.add(key)
            continue
        room = next((key[len(p):] for p in PER_ROOM if key.startswith(p)), None)
        if room is None:
            return all_calls(got) | calls
        calls.add(room)
    return calls


def docs_of(got):
    return folk.layers(got.project)


def compute(calls, tx, got):
    sub = {got.by_key[k]: got.mm_rr[got.by_key[k]] for k in calls if k in got.by_key}
    built = folk.build_people(sub, docs_of(got), keys=got.keys)
    return {(OUTPUT, k): {"people": v, "by": built["by"][k], "id": str(got.by_key[k])} for k, v in built["people"].items()}


def makers(kind, key, value):
    return (key,)


WHAT = ("which people built each room (facts.json place.people, ADR 0231), decided before the edge bake from stage 0-2 inputs; `ids`: "
        "the same by this map's MMapper id; `by`: the chain's level that named each room")


def document(people, unseated):
    """people.json's document from {room key: {people, by, id}} (the pieces) and the hand lines no room takes (a hand line no room
    takes is listed and said, never dropped silently: the Coordinator's condition 2)."""
    ids, census, by = {}, collections.Counter(), {}
    for key, v in people.items():
        ids[v["id"]] = v["people"]
        by[key] = v["by"]
        census[v["by"]] += 1
    out = {"schema": folk.SCHEMA, "tool": "bake/inputs/folk.py", "what": WHAT}
    out.update({"people": {k: v["people"] for k, v in sorted(people.items())}, "ids": ids, "by": dict(sorted(by.items())),
                "census": dict(census), "unseated": unseated})
    return out


def dump(document, path):
    """people.json: one line, keys sorted. The one writer of the file (tests/test_transform_rules.py)."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
        handle.write("\n")
    godot_variant.write_twin(path)      # people.var, the record the game and the Godot steps read (FEAT.519)


RUN = {"out": None}


def export(tx, got, say=print):
    doc = document(tx.all(OUTPUT), folk.unseated(docs_of(got), got.keys))
    if RUN["out"]:
        dump(doc, RUN["out"])
    say("people: %d rooms (%s)" % (len(doc["people"]), ", ".join("%s %d" % kv for kv in sorted(doc["census"].items(), key=lambda kv: -kv[1]))))
    for line in doc["unseated"]:
        say("people: NOT SEATED: " + line)
    return len(doc["people"])


def main(argv=None):
    from bake.inputs import transform
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    parser = transform.arguments("The people of every room (facts.json place.people) on the piece store: people.json.")
    parser.add_argument("--out", required=True)
    a = parser.parse_args(argv)
    RUN["out"] = a.out
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, a.map or paths.map_path(), a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
