from __future__ import annotations

import itertools

from bake.shared import piece_runner
from bake.shared.data_sums import parted
from bake.edges import step as edges
from bake.edges import edge_pieces
from bake.edges import accents, checks, exits, frames, houses, kit_face, plots, portals, records, runs, way_sides
from bake.room_rules.room_facts import presentation as p, reads, wear
from bake.room_rules.room_facts.catalogue import STREET
from bake.room_rules.room_facts.layout import SPACE, WORLD
from bake.room_rules.side_records import door_models

ROOM = "edge_room"
READS = "edge_reads"
KEPT = "edge_kept"
FACTS = "edge_fact"
KINDS = edge_pieces.KINDS + (ROOM, READS, KEPT, FACTS)
BY_EDGE = ("edge", "side_row", edge_pieces.LAND)
BY_FACE = ("door", "exit_door")
BY_ROOM = ("world_moved", ROOM, KEPT)
FRAME = "frame"
FRAME_READS = "frame:"
RECORD_READS = "record:"
UNKNOWN_ROOM = "room:"
ROOM_TOKENS = (records.PAIRING, STREET)
KIT_TABLE = "table:wall_kits"
ALL = "*"
POOL = "edges"
FACT_TOKENS = reads.FACT + ":"
ASKED = {
    "sky": lambda step, rid: step.sky.sky(rid),
    "look_sky": lambda step, rid: step.sky.look_sky(rid),
    "indoor": lambda step, rid: step.sky.indoor(rid),
    "under_rock": lambda step, rid: step.sky.under_rock(rid),
    "roofed_words": lambda step, rid: step.sky.roofed_words(rid),
    "floor_terrain": lambda step, rid: step.floors.terrain_of(rid),
    "natural_terrain": lambda step, rid: step.floors.natural_terrain(rid),
    "maze": lambda step, rid: step.maze.is_maze(rid),
    "in_ruins": lambda step, rid: runs.in_ruins(step, rid),
    "mountain_hills": lambda step, rid: accents.mountain_hills_of(step, rid),
    "region_around": lambda step, rid: p.region_around(step, [rid]),
    "palisaded": lambda step, rid: door_models.palisaded_round(step, rid),
    kit_face.UNDER_MODEL: lambda step, rid: step.facts.of(kit_face.UNDER_MODEL, rid, lambda: houses.under_model(step, rid)),
    wear.WALL_VOTE: lambda step, rid, group: wear.voted(step, rid, group.partition(".")[0], group.endswith(".1")),
    wear.STONE_PLACE: lambda step, rid: wear.stone_place(step, rid),
    wear.BUILDING_FIRST: lambda step, rid: wear.building_first(step, rid),
    wear.PLACE_SAID: lambda step, rid: wear.place_words(step, rid),
    wear.BUILDING_WEAR: lambda step, rid: wear.building_voted(step, rid),
    portals.ENTERED: lambda step, rid, at: portals.Portals(step).of_entered(rid, int(at)),
}


def asked(step, rid, name):
    rule, _, more = name.partition(".")
    return ASKED[rule](step, rid, *((more,) if more else ()))


class ReadsHole(ValueError):
    pass


class Run:
    def __init__(self, pieces, rooms, frames_made, records_made, tokens, facts_made, emitted):
        self.pieces, self.rooms, self.frames, self.records, self.tokens, self.facts = pieces, rooms, frames_made, records_made, tokens, facts_made
        self.emitted = emitted

    def counts(self):
        return {"rooms": len(self.rooms), "frames": len(self.frames), "records": len(self.records), "emitted": self.emitted, "facts": self.facts,
                "records_held": sum(1 for kind, _key in self.pieces if kind == "edge"),
                "facts_held": sum(len(held) for (kind, _key), held in self.pieces.items() if kind == FACTS)}


def room_key(step, rid):
    return step.catalogue.keys[rid]


def token_of(step, token):
    keys = step.catalogue.keys
    if token in keys:
        return keys[token]
    if parted(token):
        return token
    kind, _, rest = token.partition(":")
    if kind in ROOM_TOKENS:
        return "%s:%s" % (kind, keys.get(rest, UNKNOWN_ROOM + rest))
    if kind in ("cell", SPACE, "table"):
        return token
    if kind == reads.FACT:
        rid, _, name = rest.rpartition(":")
        return reads.fact_token(keys.get(rid, UNKNOWN_ROOM + rid), name)
    return UNKNOWN_ROOM + token


def fact_of(step, token):
    subject, _, name = token[len(FACT_TOKENS):].rpartition(":")
    c = step.catalogue
    if subject in c.ids:
        return c.ids[subject], subject, name
    rid = subject[len(UNKNOWN_ROOM):]
    return (rid if subject.startswith(UNKNOWN_ROOM) and rid not in c.keys else None), subject, name


def kept_facts(before):
    return {reads.fact_token(key, name): (value, read) for (kind, key), held in before.items() if kind == FACTS
            for name, (value, read) in held.items()}


def same_value(one, other):
    return edge_pieces.text(one) == edge_pieces.text(other)


def decided_again(step, kept, tokens):
    seen = set()
    grew = True
    while grew:
        grew = False
        for token, (value, read) in kept.items():
            if token in seen or tokens.isdisjoint(read):
                continue
            seen.add(token)
            rid, _subject, name = fact_of(step, token)
            if rid is None or not same_value(asked(step, rid, name), value):
                tokens.add(token)
                grew = True
    return seen


def facts_of(step, kept, again, pieces):
    roots = (token for (kind, _key), read in pieces.items() if kind == READS for token in read if token.startswith(FACT_TOKENS))
    return reached_facts(step, kept, again, roots)


def reached_facts(step, kept, again, roots):
    held = {token: fact for token, fact in kept.items() if token not in again}
    for token, (value, found) in step.facts.held.items():
        held[token_of(step, token)] = (value, read_of(step, found))
    reached = set()
    ahead = list(roots)
    while ahead:
        token = ahead.pop()
        if token in reached:
            continue
        if token not in held:
            raise ReadsHole("edges: %s is read and no run kept it" % token)
        reached.add(token)
        ahead.extend(inner for inner in held[token][1] if inner.startswith(FACT_TOKENS))
    out = {}
    for token in reached:
        _rid, subject, name = fact_of(step, token)
        if name.partition(".")[0] not in ASKED:
            raise ReadsHole("edges: the fact %s cannot be decided again: per_room.ASKED has no such name" % name)
        out.setdefault((FACTS, subject), {})[name] = list(held[token])
    return out


def read_of(step, found):
    return sorted({token_of(step, token) for token in found})


def face_key(step, face):
    room, direction = face.rsplit(":", 1)
    return "%s:%s" % (room_key(step, room), direction)


def edge_key(step, made):
    return edge_pieces.edge_key(made, lambda room: room_key(step, room))


def rooms_of_edge(key):
    return [face.rsplit(":", 1)[0] for face in key.split("|") if face]


def record_unit(held, made):
    step = held.step
    key = edge_key(step, made)
    out = {}
    reads.begin()
    try:
        reads.touch_all(reads.room_token(records.PAIRING, room) for room in (made["a"], made["b"]) if room)
        out[("edge", key)] = held.emitted(made)
        row = edges.row_of(held, made)
        if row:
            out[("side_row", key)] = row
        land = edges.land_of(held, made)
        if land is not None:
            out[(edge_pieces.LAND, key)] = land
    finally:
        found = reads.end()
    out[(READS, RECORD_READS + key)] = read_of(step, found)
    return out


def room_unit(held, rid):
    step = held.step
    own = room_key(step, rid)
    out = {}
    reads.begin()
    try:
        for face, door in held.doors.of_room(rid).items():
            out[("door", face_key(step, face))] = door
        for face, facts in exits.exit_doors_of(step, rid).items():
            out[("exit_door", face_key(step, face))] = facts
        moved = frames.moved(step, rid)
        if moved is not None:
            out[("world_moved", own)] = moved
        out[(ROOM, own)] = {"unplaced": exits.unplaced_of(step, rid), "house": houses.part(step, rid), "shell": houses.miniature_shell(step, rid)}
    finally:
        found = reads.end()
    out[(READS, own)] = read_of(step, found)
    return out


def frame_unit(step, frame):
    out = {}
    reads.begin()
    try:
        made = frames.frame(step, frame)
    finally:
        found = reads.end()
    if made:
        out[(FRAME, frame)] = made
        out[(READS, FRAME_READS + frame)] = read_of(step, found)
    return out


def kept_of(step, held, rid):
    c, layout = step.catalogue, step.layout
    return {"beside": layout.of(rid).get("beside", []), "pairing": held.pairing_of(rid), "street": rid in c.streets(), "space": layout.space_of(rid), "frame": layout.frame_of(rid),
            "family": str(layout.of(rid).get("family", "")),
            "ways": {direction: [list(entry.get("outgoing", ())), p.visible_exit(entry)] for direction, entry in c.exits_of(rid).items()}}


def led_to(fact):
    return {target for way in fact["ways"].values() for target in way[0]}


def moved_tokens(step, key, kept, fact):
    keys = step.catalogue.keys
    tokens = set()
    none = {"pairing": None, "street": False, "space": None, "frame": None, "family": None, "ways": {}}
    kept, fact = kept or none, fact or none
    if kept["pairing"] != fact["pairing"]:
        tokens.add(reads.room_token(records.PAIRING, key))
    if kept["street"] != fact["street"]:
        tokens.add(reads.room_token(STREET, key))
    for part in ("space", "frame"):
        if kept[part] != fact[part] or kept["family"] != fact["family"]:
            tokens.update(reads.room_token(SPACE, space) for space in (kept[part], fact[part]) if space not in (None, WORLD))
    if kept["ways"] != fact["ways"]:
        tokens.update(keys[target] for target in led_to(kept) | led_to(fact) if target in keys)
    return tokens


def changed_tokens(step, facts, before, changed):
    c = step.catalogue
    tokens = set(changed)
    for rid, fact in facts.items():
        key = c.keys[rid]
        kept = before.get((KEPT, key))
        if kept is None:
            tokens.add(UNKNOWN_ROOM + rid)
        tokens.update(moved_tokens(step, key, kept, fact))
    for (kind, key), kept in before.items():
        if kind == KEPT and key not in c.ids:
            tokens.update(moved_tokens(step, key, kept, None))
    return tokens


def woken_records(step, held, before, tokens, readers=None):
    keys = step.catalogue.keys
    found = {}
    for made in held.paired():
        key = edge_key(step, made)
        read = before.get((READS, RECORD_READS + key))
        by_read = RECORD_READS + key in readers if readers is not None else not tokens.isdisjoint(read or ())
        if read is None or any(keys[room] in tokens for room in (made["a"], made["b"]) if room) or by_read:
            found[key] = made
    return found


def woken(step, before, tokens, readers=None):
    c = step.catalogue
    rooms, found = set(), set()
    for rid, key in c.keys.items():
        read = before.get((READS, key))
        by_read = key in readers if readers is not None else not tokens.isdisjoint(read or ())
        if read is None or key in tokens or by_read:
            rooms.add(rid)
    kept = {key[len(FRAME_READS):] for kind, key in before if kind == READS and key.startswith(FRAME_READS)}
    for frame in kept.union(step.layout.frames()):
        read = before.get((READS, FRAME_READS + frame))
        if read is None or tokens.intersection(read):
            found.add(frame)
    return rooms, found


def owner_gone(step, kind, key, rooms, frames_woken, listed, made_again):
    ids = step.catalogue.ids
    if kind in BY_EDGE:
        return key not in listed or key in made_again
    if kind in BY_FACE:
        room = key.rsplit(":", 1)[0]
        return room not in ids or ids[room] in rooms
    if kind in BY_ROOM:
        return key not in ids or ids[key] in rooms
    if kind == READS:
        if key.startswith(FRAME_READS):
            return key[len(FRAME_READS):] in frames_woken
        if key.startswith(RECORD_READS):
            return key[len(RECORD_READS):] not in listed or key[len(RECORD_READS):] in made_again
        return key not in ids or ids[key] in rooms
    if kind == FRAME:
        return key in frames_woken
    return True


def held_apart(step, held, pieces, made_again):
    for made in held.paired():
        key = edge_key(step, made)
        if key not in made_again and made["n"] in held._emitted and pieces.get(("edge", key)) != held.emitted(made):
            raise ReadsHole("edges: the record %s changed and was not woken: its reads do not hold what changed" % key)


def kit_table_of(before, tokens, whole):
    kept = None if whole else before.get((edge_pieces.TABLE, "kit_table"))
    if kept is None or any(token.startswith(KIT_TABLE) for token in tokens):
        return edges.kit_table()
    return kept


def sums(step, held, pieces, kit_table, lacking=None):
    c = step.catalogue
    rooms = {rid: pieces[(ROOM, key)] for rid, key in c.keys.items()}
    parts = {rid: found["house"] for rid, found in rooms.items() if found["house"]}
    stood = houses.joined(parts)
    standing = houses.models(stood)
    drawn = {key: value for (kind, key), value in pieces.items() if kind == FRAME}
    stood_plots = houses.plots(parts)
    if lacking is None:
        plots.every_look_worn(stood_plots)
    out = {(edge_pieces.TABLE, "order"): [edge_key(step, made) for made in held.paired()],
           (edge_pieces.TABLE, "kit_table"): kit_table,
           (edge_pieces.TABLE, "unplaced"): exits.unplaced_joined({rid: found["unplaced"] for rid, found in rooms.items()}),
           (edge_pieces.TABLE, "houses"): stood,
           (edge_pieces.TABLE, "plots"): plots.built(plots.table(stood_plots, drawn, [value for (kind, _key), value in sorted(pieces.items(), key=lambda at: at[0]) if kind == "side_row"],
                                                                 plots.sight_of(c, step.overlay, drawn, [value for (kind, _key), value in sorted(pieces.items(), key=lambda at: at[0]) if kind == "edge"])),
                                                     lacking=lacking),
           (edge_pieces.TABLE, "models_inside"): houses.models_inside(parts, standing),
           (edge_pieces.TABLE, "shells"): houses.shells({rid: found["shell"] for rid, found in rooms.items()}),
           (edge_pieces.TABLE, "meta"): {"schema": edge_pieces.SCHEMA, "rooms": len(c.rooms), "sides_schema": way_sides.SCHEMA}}
    for room, model in standing.items():
        out[("model", c.keys[room])] = model
    return out


def rooms_to_check(step, before, tokens):
    c = step.catalogue
    return {rid for rid, key in c.keys.items() if (READS, key) not in before or key in tokens or reads.room_token(records.PAIRING, key) in tokens}


def checked(step, held, made_again, rooms):
    listed = list(made_again.values())
    checks.stop(checks.found(step.catalogue, [held.raw(made) for made in listed], [held.emitted(made) for made in listed], held.clashes,
                             sorted(rooms, key=int)))


def woken_units(step, held, made_again, rooms):
    made = {}
    for found in made_again.values():
        made.update(record_unit(held, found))
    for rid in sorted(rooms, key=int):
        made.update(room_unit(held, rid))
    return made, len(held._emitted)


def room_whole(held, own, rid):
    step = held.step
    facts = step.facts.held
    count = len(facts)
    made = {}
    for found in own:
        made.update(record_unit(held, found))
    if rid in step.catalogue.rooms:
        made.update(room_unit(held, rid))
    raws = {edge_key(step, found): held.raw(found) for found in own}
    return made, raws, list(itertools.islice(reversed(facts.items()), len(facts) - count))


def whole_units(step, held):
    listed = held.paired()
    own = {}
    for found in listed:
        own.setdefault(found["a"], []).append(found)
    order = sorted(set(step.catalogue.rooms) | set(own), key=int)
    done = piece_runner.compute(POOL, order, lambda rid: room_whole(held, own.get(rid, ()), rid))
    made, raws, facts = {}, {}, step.facts.held
    for rid in order:
        pieces, raw, decided = done[rid]
        made.update(pieces)
        raws.update(raw)
        for token, fact in reversed(decided):
            facts.setdefault(token, fact)
    keys = [edge_key(step, found) for found in listed]
    checks.stop(checks.found(step.catalogue, [raws[key] for key in keys], [made[("edge", key)] for key in keys], held.clashes, None))
    return made, len(listed)


def report(step, pieces):
    order = pieces[(edge_pieces.TABLE, "order")]
    return checks.report([dict(records.new_edge(), **pieces[("edge", key)]) for key in order], pieces[(edge_pieces.TABLE, "unplaced")])


def run(step, before=None, changed=ALL, lacking=None):
    c = step.catalogue
    if hasattr(before, "local"):
        if before.local:
            from bake.edges import queued
            result = queued.run(step, before, changed)
            if result is not None:
                return result
        before.load()
    held = records.Records(step)
    held.paired()
    whole = before is None or changed == ALL
    before = {} if whole else before
    facts = {rid: kept_of(step, held, rid) for rid in c.rooms}
    tokens = set() if whole else changed_tokens(step, facts, before, changed)
    kept = kept_facts(before)
    again = decided_again(step, kept, tokens)
    readers = before.readers(tokens) if hasattr(before, "readers") else None
    rooms, frames_woken = woken(step, before, tokens, readers)
    made_again = woken_records(step, held, before, tokens, readers)
    listed = {edge_key(step, made) for made in held.paired()}
    pieces = {piece: value for piece, value in before.items()
              if piece[0] not in (edge_pieces.TABLE, "model") and not owner_gone(step, piece[0], piece[1], rooms, frames_woken, listed, made_again)}
    if whole:
        made, emitted = whole_units(step, held)
    else:
        made, emitted = woken_units(step, held, made_again, rooms)
        held_apart(step, held, pieces, made_again)
        checked(step, held, made_again, rooms_to_check(step, before, tokens))
    for frame in sorted(frames_woken):
        made.update(frame_unit(step, frame))
    pieces.update(made)
    for rid, fact in facts.items():
        pieces[(KEPT, c.keys[rid])] = fact
    pieces.update(facts_of(step, kept, again, pieces))
    pieces.update(sums(step, held, pieces, kit_table_of(before, tokens, whole), lacking))
    result = Run(pieces, rooms, frames_woken, set(made_again), tokens, len(step.facts.held), emitted)
    if not whole:
        result.updates = {piece: value for piece, value in pieces.items() if value is not before.get(piece)
                          and (piece not in before or not same_value(before[piece], value))}
    return result


def table_of(step, pieces):
    return edge_pieces.table_of({piece: value for piece, value in pieces.items() if piece[0] in edge_pieces.KINDS}, dict(step.catalogue.keys))


def table(step):
    return table_of(step, run(step).pieces)
