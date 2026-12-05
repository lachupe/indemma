"""Transformer `facts`: the room readings' height facts of the whole map (data/world/reading_facts.json, read by the bake's first solve
through bake/readings.py), a room at a time on the piece store (option A, ADR 0256). The rules stay tools/terrain_facts.py
reading_facts(); this step runs them for the woken rooms only and exports the file.

    python3 tools/transform_facts.py --map=M [--out=FILE] [--readings=DIR] [--store=P]

In tools/ beside its rules (bake/ imports no tools/ module: tests/test_bake_layering.py).

Call = a room key. Reach (PROOF.md proof 1, finding 3): a changed `room.pm` or `reading` wakes the room itself, the rooms across its exits
both ways (as it stood and stands), the rooms whose exits lead into it, and every room within terrain_facts.LONG_RADIUS cells of its old
and new cell (a reading names a place that far). Compute (D5): for the woken set W, one reading_facts() over W and its ring (the same reach
again around W: exit targets, rooms leading in, rooms within LONG_RADIUS), so both rooms of every fact touching W are read; the facts with
`a` or `b` in W are kept (all of them, and only those). Output kind `fact` keyed by fact id, no `rev`; the outputs index lists a fact
under its `a` and its `b`, so a woken room's facts not made again are removed.
"""
from __future__ import annotations

import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]  # the project (the package bake), then tools/
import terrain_facts as T  # noqa: E402  (the rules: reading_facts(), LONG_RADIUS, the file's form)
from bake.common import PROJECT  # noqa: E402

BY = 'tools/terrain_facts.py reading_facts(), every room the mask, area "*"'
WHAT = ('The room readings\' height facts of every room of the map (TODO Y.1 option A): read by '
        'tools/world_bake.py --readings into its first map-wide solve, only where bake.json\'s '
        'heights.readings.mode is not "off". Generated, never edited by hand.')
NAME = "facts"
INPUTS = ("room.pm", "reading")
OUTPUT = "fact"
OUT = os.path.join(PROJECT, "data", "world", "reading_facts.json")


def code():
    from bake import manifest
    return manifest.code_key("transform_facts", stop=manifest.CODE_STOP["facts"])


def all_calls(got):
    return set(got.keys.values())


def _targets(record):
    return {t for targets in (record.get("exs") or {}).values() for t in targets}


class Reach:
    """The map's indexes for the declared reach: the rooms leading into a room, and the rooms by cell column (x, y)."""

    def __init__(self, got):
        self.got = got
        self.into = collections.defaultdict(set)
        self.columns = collections.defaultdict(set)
        for i, r in got.mm_pm.items():
            for t in _targets(r):
                self.into[t].add(i)
            self.columns[(r["x"], r["y"])].add(i)

    def near(self, x, y, radius):
        out = set()
        for dx in range(-radius, radius + 1):
            for dy in range(-radius, radius + 1):
                out |= self.columns.get((x + dx, y + dy), set())
        return out

    def around(self, key, records):
        """The map ids the reach names for room `key`, from its records (as it stood and stands)."""
        got, out = self.got, set()
        i = got.by_key.get(key)
        if i is not None:
            out.add(i)
            out |= self.into.get(i, set())
        for r in records:
            if not r:
                continue
            out |= _targets(r)
            out |= self.near(r["x"], r["y"], T.LONG_RADIUS)
        return {j for j in out if j in got.mm_pm}


def wakes(changed, tx, got):
    reach, calls = Reach(got), set()
    for _kind, key in changed:
        calls.add(key)
        i = got.by_key.get(key)
        calls |= {got.keys[j] for j in reach.around(key, [got.before.get(("room.pm", key)), got.mm_pm.get(i) if i is not None else None])}
        old = got.before.get(("room.pm", key))
        if old is not None:                      # the rooms its old exits reached, by their keys now (an id may name another room)
            calls |= {got.keys[t] for t in _targets(old) if t in got.keys}
    return calls


def compute(calls, tx, got):
    reach = Reach(got)
    woken = {k for k in calls if k in got.by_key}
    mask = set(woken)
    if len(woken) < len(got.by_key):             # every room woken (a cold store, a new code key): the mask is the map
        for k in woken:
            mask |= {got.keys[j] for j in reach.around(k, [got.mm_pm[got.by_key[k]]])}
    facts, _info = T.reading_facts(mask, got.mm_pm, got.keys, got.readings, "", T.EVERYWHERE)
    return {(OUTPUT, f["id"]): f for f in unstamped(facts) if f["a"] in woken or f.get("b") in woken}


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
    write(document(facts), out)
    say("reading facts: %d -> %s" % (len(facts), out))
    return len(facts)


def main(argv=None):
    from bake import transform
    return transform.main(sys.modules[__name__], "The room readings' height facts of every room on the piece store: reading_facts.json.",
                          OUT, argv)


if __name__ == "__main__":
    sys.exit(main())
