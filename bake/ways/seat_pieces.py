from __future__ import annotations

import argparse
import subprocess
import sys

from bake.ways import way_records

SEAT = "way_ground_seat"
HEIGHT = "way_height"
READS = "way_seat_reads"
KINDS = (SEAT, HEIGHT)
BY = "way_seat"
STEP = "8s"
ANCHOR = "end"


class Seated:
    def __init__(self, ground, heights, woken, held):
        self.ground, self.heights, self.woken, self.held = ground, heights, woken, held


def put(tx, shell_ends, seated):
    old, new = way_records.ground_ends(shell_ends), way_records.ground_ends(seated.ground)
    if old != new:
        raise ValueError("way records: over the ground on one land only: %s" % sorted(old ^ new)[:20])
    way_records.put_kind(tx, SEAT, {rid: ground_of(own) for rid, own in seated.ground.items() if ground_of(own)}, BY)
    way_records.put_kind(tx, HEIGHT, seated.heights, BY)
    way_records.put_kind(tx, READS, seated.held, BY)
    return sorted(new)


def lay(doc, tx):
    way_records.lay_seats(doc, tx.all(SEAT))
    way_records.put_heights(doc, tx.all(HEIGHT))


def ground_of(records):
    return {d: e for d, e in records.items() if e.get("ground")}


def unit(ways, rid):
    from bake.room_rules.room_facts import reads
    reads.begin()
    try:
        own = ground_of(ways.records(rid))
    finally:
        found = reads.end()
    return own, found


def laid_of(shell_ends, ground):
    laid = {k: dict(room) for k, room in shell_ends.items()}
    for rid, own in ground.items():
        laid.setdefault(rid, {}).update(own)
    return laid


def seated(tx, ways, shell_ends, whole):
    from bake.layout import baked_layout
    from bake.room_rules.room_facts import reads
    from bake.ways import placed_ways, way_pieces, way_trace
    catalogue = ways.w.catalogue
    state = tx.step(BY)
    kept = {} if whole else {rid: held for rid, held in tx.all(READS).items() if rid in catalogue.keys}
    ground = {rid: own for rid, own in tx.all(SEAT).items() if rid in catalogue.keys}
    laid = laid_of(shell_ends, ground)
    checked = reads.Checked(dict(way_trace.sources(ways), **{ANCHOR: laid.get}))
    decide = way_trace.woken(tx, catalogue, checked, kept, baked_layout.SEAT, state, whole or not kept)
    decide |= {rid for rid, _d in way_records.ground_ends(shell_ends) ^ way_records.ground_ends(ground) if rid in catalogue.keys}
    decide |= {key for _kind, key in tx.changed((way_pieces.END,), state["seen"]) if key in catalogue.keys}
    found = {}
    done = set()
    while decide - done:
        for rid in placed_ways.ordered(list(decide - done)):
            before = ground.pop(rid, {})
            own, found[rid] = unit(ways, rid)
            done.add(rid)
            if own:
                ground[rid] = own
            if before != own:
                decide |= {other for other, held in kept.items() if checked.token(ANCHOR, rid) in held["checked"]}
    laid = laid_of(shell_ends, ground)
    final = reads.Checked(dict(way_trace.sources(ways), **{ANCHOR: laid.get}))
    heights = {rid: rows for rid, rows in tx.all(HEIGHT).items() if rid in catalogue.keys and rid not in done}
    held = {rid: value for rid, value in kept.items() if rid not in done}
    prefixes = way_trace.piece_prefixes(baked_layout.SEAT)
    for rid in sorted(done):
        rows, heard = way_trace.heights_of(ways, rid, laid)
        if rows:
            heights[rid] = rows
        held[rid] = way_trace.kept_reads(catalogue, found[rid] | heard, final, prefixes)
    return Seated(ground, heights, done, held)


def decided(tx, ways, shell_ends, say=print):
    import collections
    from bake.shared import code_ran, manifest
    state = tx.step(BY)
    with code_ran.step(BY) as run:
        kept = code_ran.Kept(tx, BY, state["code"], manifest.static_code(BY))
        made = seated(tx, ways, shell_ends, not kept.current)
        before = dict(tx.puts)
        new = put(tx, shell_ends, made)
        after = dict(tx.puts)
    tx.set_step(BY, kept.settle(tx, run))
    kinds = collections.Counter(made.ground[k][d].get("way", "") for k, d in new)
    say("way records: %d ends over the ground seated on the final land (%s); %d rooms decided of %d (%s); pieces %d changed, %d the same, "
        "%d removed" % (len(new), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), len(made.woken), len(ways.w.catalogue.keys),
                        "code " + kept.why if not kept.current else "per edit", after["changed"] - before.get("changed", 0),
                        after["same"] - before.get("same", 0), after["removed"] - before.get("removed", 0)))
    return made


def seat(store, map_folder, world, edges, people=None, say=print, project=None):
    from bake.layout import baked_layout
    from bake.ways import land_ways
    land_ways.laid_out(store, map_folder, world, edges, people, say, step_tag=STEP, stage=baked_layout.SEAT)
    doc = way_records.taken(store, "shell")
    if doc is None:
        raise ValueError("way records: the way bake has not run in this store, nothing to seat")
    with store.tx() as tx:
        ways = land_ways.ways_of(tx, map_folder, world, project, baked_layout.SEAT)
        return len(decided(tx, ways, doc["ends"], say).ground)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.seat_pieces",
                                     description="The ground ends seated on the final land (its layout laid out by bake_ways.gd in the step's hand-over "
                                     "home and put as the seat stage's layout pieces, the ends decided in Python) and every end's heights over the "
                                     "records through the cave shell, put as pieces (way_ground_seat, way_height).")
    for name in ("map", "world", "edges"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--people", default=None)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        seat(store, a.map, a.world, a.edges, a.people)
    except (ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
