"""Compute the height facts touched by changed map rooms and readings."""
from __future__ import annotations

import collections
import sys

from bake.facts import reading_queue, terrain_facts as T
from bake.inputs.transform import Step, PER_CALL

BY = 'bake/facts/terrain_facts.py reading_facts(), every room the mask, area "*"'
WHAT = ('The room readings\' height facts of every room of the map (TODO Y.1 option A): read by '
        'tools/world_bake.py --readings into its first map-wide solve, only where bake.json\'s '
        'heights.readings.mode is not "off". Generated, never edited by hand.')
NAME = "facts"
INPUTS = ("room.pm", "reading", "reading.order")
REACH = PER_CALL
SKIPPABLE = True
OUTPUT = "fact"


def all_calls(got):
    return set(got.keys.values())


wakes = reading_queue.wakes


def compute(calls, tx, got):
    if got.notes.get("reading_delta"):
        inputs = reading_queue.inputs(tx, calls)
    else:
        tx.refresh_index("room.pm", reading_queue.memberships, rebuild=True)
        by_key = got.by_key
        orders = tx.all("reading.order")
        readings = {by_key[key]: reading_queue.ordered(row, orders.get(key)) for key, row in tx.all("reading").items() if key in by_key}
        inputs = set(by_key), got.mm_pm, got.keys, readings
    facts, info = T.reading_facts(*inputs, "", T.EVERYWHERE)
    got.notes[NAME] = info
    return {(OUTPUT, f["id"]): f for f in unstamped(facts) if f["a"] in calls or f.get("b") in calls}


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
    """The reading facts' document from the facts sorted by id."""
    return {"schema": T.SCHEMA, "generated_by": BY, "area": T.EVERYWHERE, "what": WHAT, "counts": counts_of(facts), "facts": facts}


def makers(kind, key, value):
    return tuple(k for k in (value.get("a"), value.get("b")) if k)


def export(tx, got, say=print):
    info = got.notes.get(NAME)
    if info:
        for line, n in sorted(info["counts"].items()):
            say("reading: %-40s %d" % (line, n))
        say("%d contradictions in evaluated readings" % len(info["contradictions"]))
    return tx.puts["changed"]


input_fields = {"reading": ("key", "features", "verdicts", "rises"),
                "room.pm": ("id", "name", "terrain", "x", "y", "z", "exs", "xf")}
STEP = Step(NAME, INPUTS, REACH, all_calls, compute, makers, export, wakes=wakes,
            SKIPPABLE=SKIPPABLE, input_fields=input_fields)


def main(argv=None):
    from bake.inputs import transform
    return transform.main(STEP, "The room readings' height facts of every room on the piece store.", argv)


if __name__ == "__main__":
    sys.exit(main())
