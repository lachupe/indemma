"""Decide and propagate changes to ground seats and heights."""
from __future__ import annotations

from bake.ways import way_records
from bake.ways.seat_pieces import ANCHOR, BY, READS, SEAT, HEIGHT, STEP, Seated, ground_of, inputs, put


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
    from bake.ways import way_pieces, way_trace
    catalogue = ways.w.catalogue
    state = tx.step(BY)
    kept_all = way_trace.kept_of(tx, ways, READS)
    kept_all = {} if whole else kept_all
    is_whole = whole or not kept_all
    gone = set() if is_whole else set(kept_all) - set(catalogue.keys)
    kept = {rid: held for rid, held in kept_all.items() if rid in catalogue.keys}
    ground = {rid: own for rid, own in tx.all(SEAT).items() if rid in catalogue.keys}
    laid = laid_of(shell_ends, ground)
    checked = reads.Checked(dict(way_trace.sources(ways), **{ANCHOR: laid.get}))
    decide = way_trace.woken(tx, catalogue, checked, kept, baked_layout.SEAT, state, is_whole)
    decide |= {rid for rid, _d in way_records.ground_ends(shell_ends) ^ way_records.ground_ends(ground) if rid in catalogue.keys}
    decide |= {key for _kind, key in tx.changed((way_pieces.END,), state["seen"]) if key in catalogue.keys}
    found = {}
    done = set()
    while decide - done:
        for rid, (own, found[rid]) in way_trace.units(ways, decide - done, unit).items():
            before = ground.pop(rid, {})
            done.add(rid)
            if own:
                ground[rid] = own
            if before != own:
                token = checked.token(ANCHOR, rid)
                decide |= {other for other, held in kept.items() if token in held["checked"]}
    laid = laid_of(shell_ends, ground)
    final = reads.Checked(dict(way_trace.sources(ways), **{ANCHOR: laid.get}))
    heights = {rid: rows for rid, rows in tx.all(HEIGHT).items() if rid in catalogue.keys and rid not in done} if is_whole else {}
    held = {rid: value for rid, value in kept.items() if rid not in done} if is_whole else {}
    prefixes = way_trace.piece_prefixes(baked_layout.SEAT)
    for rid in sorted(done):
        rows, heard = way_trace.heights_of(ways, rid, laid)
        if rows:
            heights[rid] = rows
        held[rid] = way_trace.kept_reads(catalogue, found[rid] | heard, final, prefixes)
    return Seated(ground, heights, done, held, gone, is_whole)


def decided(tx, ways, shell_ends, say=print, outer_run=None, land_stamp=None):
    import collections
    from bake.ways import land_ways
    from bake.layout import baked_layout
    from bake.shared import code_ran
    state = tx.step(BY)
    def run_body():
        kept = code_ran.Kept.of(tx, BY, state["code"])
        made = seated(tx, ways, shell_ends, not kept.fresh())
        before = dict(tx.puts)
        new = put(tx, shell_ends, made)
        after = dict(tx.puts)
        return kept, made, before, new, after
    if outer_run is None:
        with code_ran.step(BY) as run:
            kept, made, before, new, after = run_body()
        settle_run = run
    else:
        kept, made, before, new, after = run_body()
        settle_run = outer_run
    land_ways.commit_stamp(tx, baked_layout.SEAT, land_stamp)
    tx.set_step(BY, kept.settle(tx, settle_run))
    kinds = collections.Counter(made.ground[k][d].get("way", "") for k, d in new)
    say("way records: %d ends over the ground seated on the final land (%s); %d rooms decided of %d (%s); pieces %d changed, %d the same, "
        "%d removed" % (len(new), ", ".join("%s %d" % kv for kv in sorted(kinds.items())), len(made.woken), len(ways.w.catalogue.keys),
                        "code " + kept.why if not kept.fresh() else "per edit", after["changed"] - before.get("changed", 0),
                        after["same"] - before.get("same", 0), after["removed"] - before.get("removed", 0)))
    return made


def seat(store, map_folder, world, say=print):
    from bake.ways import land_ways, shell_pieces
    from bake.layout import baked_layout
    from bake.shared import code_ran
    stamp = land_ways.folder_stamp(world, land_ways.LAND_FILES)
    stage_kinds = tuple(baked_layout.kind_of(kind, baked_layout.SEAT) for kind in baked_layout.KINDS)
    kinds = inputs() + stage_kinds
    with store.tx() as tx:
        state = tx.step(BY)
        kept = code_ran.Kept.of(tx, BY, state["code"])
        top = baked_layout.Staged(tx, baked_layout.SEAT).get(baked_layout.FIELD, baked_layout.STATE)
        ready = kept.fresh() and top is not None and top.get("land_stamp") == stamp and tx.has_live(READS)
        changes = land_ways.relevant_changes(tx, kinds, state["seen"]) if ready else []
        if ready and not changes:
            tx.set_step(BY, state["code"])
            say("way records: 0 rooms decided (nothing changed); pieces 0 changed, 0 the same, 0 removed")
            return tx.live_counts((SEAT,))[SEAT]
    with code_ran.step(BY) as run:
        made = land_ways.laid_out(store, map_folder, world, say=say, stage=baked_layout.SEAT, mode=STEP)
        shell_ends = shell_pieces.ends_through(store.reader())
        with store.tx() as tx:
            ways = land_ways.ways_of(tx, made, baked_layout.SEAT)
            return len(decided(tx, ways, shell_ends, say, outer_run=run, land_stamp=stamp).ground)
