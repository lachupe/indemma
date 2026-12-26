"""Transformer `people` (facts.json place.people, O1, ADR 0231; option A, ADR 0256): which people built each room, a room at a time, on
the piece store. The rules stay bake/inputs/folk.py build_people(); this step runs them for the woken rooms only and exports people.json.

    python3 -m bake.people.transform_people --map=M --out=FILE [--store=P]

Call = a room key. Reach: a changed `room.rr` wakes its room (and, when it is a named-area room or an empty-area room, any empty-area
rooms that reach it through empty-area links, including one-way links); a changed entry of a per-room section (`rooms` of layout_hand,
readings_materials, readings.json, place_culture) wakes that room; any other changed entry (instances_hand `spaces`, readings_instances
`rows`, regions.json, folk_sizes.json, found `spaces`, layout_hand's other sections) wakes every room. Output kind `people` keyed by room:
{people, by, id}; a woken room no source names is removed.
"""
from __future__ import annotations

import collections
import json
import os
import sys

from bake.inputs import folk, input_view
from bake.people import people_pieces
from bake.shared import godot_variant
from bake.inputs.transform import Step, PER_CALL

NAME = people_pieces.NAME
REACH = PER_CALL
POOLED = True
INPUTS = ("room.rr", "entry")
OUTPUT = people_pieces.KIND
READ_FILES = frozenset(folk.INPUTS)
RUN = {"out": None}


def reads_piece(kind, key):
    if kind != "entry":
        return True
    rel = key.split("#", 1)[0]
    if rel in READ_FILES:
        return True
    return rel == input_view.FOUND and input_view.space_named(key) is not None


def all_calls(got):
    return set(got.keys.values())


def _empty_area_closure(mm_rr, rids):
    adj = {}
    for i, room in mm_rr.items():
        s = adj.setdefault(i, set())
        for targets in (room.get("exs") or {}).values():
            for t in targets or ():
                if t in mm_rr:
                    s.add(t)
                    adj.setdefault(t, set()).add(i)
    seen = {i for i in rids if i in mm_rr and not str(mm_rr[i].get("area") or "")}
    queue = list(seen)
    out = set(seen)
    while queue:
        cur = queue.pop()
        for nb in adj.get(cur, ()):
            out.add(nb)
            if nb not in seen and not str(mm_rr[nb].get("area") or ""):
                seen.add(nb)
                queue.append(nb)
    return out


def wakes(changed, tx, got):
    calls = set()
    rr_calls = set()
    for kind, key in changed:
        if kind == "room.rr":
            calls.add(key)
            rr_calls.add(key)
            continue
        room = input_view.room_named(key)
        if room is None:
            return all_calls(got) | calls
        calls.add(room)
    if calls:
        fronts = folk._legend_fronts(docs_of(got))
        calls.update(room for room, front in fronts.items() if front in calls)
    if rr_calls:
        seed_rids = set()
        named_woken = set()
        for k in rr_calls:
            rid = got.by_key.get(k)
            if rid is None:
                continue
            if not str(got.mm_rr[rid].get("area") or ""):
                seed_rids.add(rid)
            else:
                named_woken.add(rid)
                for targets in (got.mm_rr[rid].get("exs") or {}).values():
                    for t in targets or ():
                        if t in got.mm_rr and not str(got.mm_rr[t].get("area") or ""):
                            seed_rids.add(t)
        if named_woken:
            for erid, room in got.mm_rr.items():
                if str(room.get("area") or ""):
                    continue
                if any(t in named_woken for targets in (room.get("exs") or {}).values() for t in (targets or ())):
                    seed_rids.add(erid)
        if seed_rids:
            for rid in _empty_area_closure(got.mm_rr, seed_rids):
                if not str(got.mm_rr[rid].get("area") or "") and rid in got.keys:
                    calls.add(got.keys[rid])
    return calls


def docs_of(got):
    return folk.layers(got.project)


def compute(calls, tx, got):
    docs = docs_of(got)
    fronts = folk._legend_fronts(docs)
    need = set(calls) | {fronts[k] for k in calls if k in fronts}
    rids = {got.by_key[k] for k in need if k in got.by_key}
    rids |= _empty_area_closure(got.mm_rr, rids)
    sub = {rid: got.mm_rr[rid] for rid in rids if rid in got.mm_rr}
    built = folk.build_people(sub, docs, keys=got.keys)
    return {(OUTPUT, k): {"people": v, "by": built["by"][k], "id": str(got.by_key[k])}
            for k, v in built["people"].items() if k in calls}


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


def export(tx, got, say=print):
    out = RUN["out"]
    if not out:
        raise ValueError("people: RUN['out'] is not set")
    doc = document(tx.all(OUTPUT), folk.unseated(docs_of(got), got.keys))
    dump(doc, out)
    say("people: %d rooms (%s)" % (len(doc["people"]), ", ".join("%s %d" % kv for kv in sorted(doc["census"].items(), key=lambda kv: -kv[1]))))
    for line in doc["unseated"]:
        say("people: NOT SEATED: " + line)
    return len(doc["people"])


layout_fields = ("culture", "materials")
STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export,
            wakes=wakes, reads_piece=reads_piece, layout_fields=layout_fields, POOLED=POOLED)


def main(argv=None):
    from bake.inputs import transform
    return transform.main(
        STEP,
        "The people of every room (facts.json place.people) on the piece store: people.json.",
        argv,
        extra=lambda p: p.add_argument("--out", required=True),
        configure=lambda a, _m: RUN.update(out=a.out),
    )


if __name__ == "__main__":
    sys.exit(main())
