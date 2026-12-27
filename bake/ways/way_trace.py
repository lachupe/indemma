"""Which rooms' ways a run of the ways step decides again (ADR 0328: "all steps support per-edit processing"): the store's one per-piece
mechanism, as the rooms and edges steps run it (bake/rooms/transform_rooms.py, bake/edges/per_room.py). Each room's records and heights are
decided inside one reads unit (bake/room_rules/room_facts/reads.py); its `way_reads` piece keeps the tokens read and, for what no piece
holds yet (the land's files, slices of the layout's whole-map fields, the front stairs, the streets), the digest of
each value read (reads.Checked). A run wakes a room when a piece it read changed since the step's cursor, a checked value it read moved,
a room whose end it read was decided other than before, it has no reads kept, or the step's code moved; every other room keeps its pieces.

    traced(tx, ways, stage, whole) -> Traced(ends, woken, held)"""
from __future__ import annotations

import copy

from bake.layout import baked_layout, land_layout
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import reads
from bake.ways import placed_ways, way_heights, way_pieces

END = "end:"
ROOM = "room:"
CELL = "cell:"
SPACE = "space:"
ANSWER = "land_answer:"
STREET = "street"
TABLE = "table"
WHOLE = None
META = "meta"
POOL = "way_ends"


class ReadsHole(ValueError):
    pass


class Traced:
    def __init__(self, ends, woken, held, gone=(), whole=True):
        self.ends, self.woken, self.held = ends, woken, held
        self.gone, self.whole = set(gone), whole


def inputs(stage):
    from bake.cave_shell import shell_members
    from bake.props import kinds
    return ("room", "exit", "cell", "entry", "people", kinds.ROOM, "layout_room", "layout_space", baked_layout.kind_of(baked_layout.ROOM, stage),
            baked_layout.kind_of(baked_layout.GROUND, stage), "land_answer", shell_members.ROOM)


def piece_prefixes(stage):
    return (CELL, SPACE, END, ROOM, ANSWER, placed_ways.SHELL, land_layout.token_prefix(baked_layout.ROOM, stage),
            land_layout.token_prefix(baked_layout.GROUND, stage))


def sources(ways):
    held = ways.laid.sources()
    held[STREET] = ways.w.catalogue.city_street
    held[placed_ways.FRONT] = lambda rid: ways.front.get(rid)
    held[TABLE] = wall_kits.read_back
    return held


def tokens_of(changed, catalogue, stage, tx=None):
    from bake.inputs import input_view
    land = {baked_layout.kind_of(kind, stage) for kind in (baked_layout.ROOM, baked_layout.GROUND)}
    found = set()
    for kind, key in changed:
        if kind in land or kind in ("land_answer", "shell_room"):
            found.add("%s:%s" % (kind, key))
        elif kind == "cell":
            found.add(CELL + key)
        elif kind == "layout_space":
            found.add(SPACE + key)
        elif kind == "entry":
            rooms, space = input_view.entry_targets(tx, key, catalogue)
            if rooms is None:
                return WHOLE
            if space is not None:
                found.add(SPACE + space)
            for member in rooms:
                found.update(room_tokens(catalogue, member))
        elif kind == "layout_room" and key == META:
            return WHOLE
        else:
            found.update(room_tokens(catalogue, key.rsplit(":", 2)[0] if kind == "exit" else key))
    return found


def room_tokens(catalogue, key):
    rid = catalogue.ids.get(key)
    return {key} | ({ROOM + rid} if rid is not None else set())


def kept_reads(catalogue, found, checked, prefixes):
    held = set()
    for token in found:
        if checked.holds(token):
            continue
        if token in catalogue.keys:
            held.add(catalogue.keys[token])
        elif token.startswith(prefixes):
            held.add(token)
        elif ":" not in token:
            held.add(ROOM + token)
        else:
            raise ReadsHole("ways: the read %s is of no piece the step's changes name and of no checked source" % token)
    return {"read": sorted(held), "checked": checked.digests(found)}


def woken(tx, catalogue, checked, kept, stage, state, whole):
    from bake.inputs import input_view
    if whole:
        return set(catalogue.keys)
    changed = [(kind, key) for kind, key in tx.changed(inputs(stage), state["seen"]) if input_view.reads_way(tx, kind, key, state["seen"])]
    tokens = tokens_of(changed, catalogue, stage, tx=tx)
    if tokens is WHOLE:
        return set(catalogue.keys)
    found = set()
    for rid in catalogue.keys:
        held = kept.get(rid)
        if held is None or not tokens.isdisjoint(held["read"]) or checked.moved(held["checked"]):
            found.add(rid)
    return found


def unit(ways, rid):
    reads.begin()
    try:
        records = ways.records(rid)
    finally:
        found = reads.end()
    return records, found


def decided_on_pool(ways, rids, decide, say):
    """{room: decide(ways, room)} of `rids` in the placing order, on the bake's pool: no room's unit asks how another was decided. The land
    under every point they read is then sampled at once for the digests."""
    from bake.shared import piece_runner
    first_run = len(piece_runner.RUNS)
    made = piece_runner.compute(POOL, placed_ways.ordered(list(rids)), lambda rid: decide(ways, rid))
    for line in piece_runner.report(POOL, since=first_run):
        say(line)
    ways.laid.sample({token for _own, found in made.values() for token in found})
    return made


def heights_of(ways, rid, ends):
    def anchor(room, way):
        reads.touch(END + room)
        return way_heights.anchor_of(ends, room, way)
    rooms = ways.w.catalogue.keys
    reads.begin()
    try:
        reads.touch(END + rid)
        rows = {}
        for direction in ends.get(rid) or {}:
            row = way_heights.row_of(ways.laid, rooms, ways.far, rid, direction, anchor)
            if row:
                rows[direction] = row
    finally:
        found = reads.end()
    return rows, found


def kept_of(tx, ways, kind, whole):
    """Every room's reads kept in `kind`, the land under all their points sampled at once (LandLayout.sample()); none on a whole run, which
    decides every room and never reads what other code kept."""
    if whole:
        return {}
    kept = tx.all(kind)
    ways.laid.sample({token for held in kept.values() for token in held["checked"]})
    return kept


def ended(records):
    return {rid: copy.deepcopy(own) for rid, own in records.items() if own}


def traced(tx, ways, stage, whole, say=print):
    catalogue = ways.w.catalogue
    checked = reads.Checked(sources(ways))
    prefixes = piece_prefixes(stage)
    state = tx.step(way_pieces.BY)
    kept = kept_of(tx, ways, way_pieces.READS, whole)
    is_whole = whole or not kept
    gone = set() if is_whole else set(kept) - set(catalogue.keys)
    decide = woken(tx, catalogue, checked, kept, stage, state, is_whole)
    if not is_whole and not decide and not gone:
        return Traced({}, set(), {}, set(), False)
    records = {rid: held["records"] for rid, held in kept.items() if rid in catalogue.keys}
    found = {}
    done = set()
    while decide - done:
        for rid, (own, found[rid]) in decided_on_pool(ways, decide - done, unit, say).items():
            before = kept.get(rid, {}).get("records")
            records[rid] = own
            done.add(rid)
            if before != records[rid]:
                decide |= {other for other, held in kept.items() if END + rid in held["read"] and other in catalogue.keys}
    raw = ended(records)
    rows = {}
    for rid in sorted(done):
        rows[rid], heard = heights_of(ways, rid, raw)
        found[rid] = found[rid] | heard
    ends = {} if is_whole else tx.all(way_pieces.END)
    for rid in gone | done:
        ends.pop(rid, None)
    for rid in done:
        if rid in raw:
            ends[rid] = raw[rid]
            way_heights.put({rid: raw[rid]}, {rid: rows[rid]} if rows[rid] else {})
    held = {rid: dict(kept_reads(catalogue, found[rid], checked, prefixes), records=records[rid]) for rid in done}
    return Traced(ends, done, held, gone, is_whole)
