"""Warm edits with unchanged face ownership. Read only the saved pairings and facts requested by the queue."""
from __future__ import annotations

from bake.edges import per_room as units, records
from bake.room_rules.room_facts import reads


def dependencies(facts):
    return {token for value, found in facts.values() for token in found}


class Saved(records.Records):
    def __init__(self, step, previous):
        super().__init__(step)
        self.previous = previous
        self.entries = {}
        self.place = {rid: i for i, rid in enumerate(self.catalogue.rooms)}

    def restore(self, fact):
        key, how, args, partner, beside, rank, listed = fact
        if key not in self.entries:
            if how == records.WAY:
                made = self.way_entry(tuple(args))
            elif how == records.SINGLE:
                made = self.single_entry(*args)
            else:
                made = self.pair_entry(*args, partner, beside)
            made.update(rank=rank, listed=listed)
            self.entries[key] = made
        return self.entries[key]

    def pairing_of(self, rid):
        return self.previous.get((units.KEPT, self.catalogue.keys[rid]))["pairing"]

    def of(self, rid):
        reads.touch(reads.room_token(records.PAIRING, rid))
        return [self.restore(fact) for fact in self.pairing_of(rid)["records"]]

    def at(self, rid, direction):
        reads.touch(reads.room_token(records.PAIRING, rid))
        fact = self.pairing_of(rid)["faces"].get(direction)
        return self.restore(fact) if fact else None

    def listed_entry(self, key):
        first = key.split("|", 1)[0].rsplit(":", 1)[0]
        rid = self.catalogue.ids[first]
        for made in self.of(rid):
            if units.edge_key(self.step, made) == key:
                return made
        raise units.ReadsHole("no saved pairing for " + key)


def decide(step, previous, tokens):
    pending, seen = tokens.copy(), set()
    while pending:
        subjects = previous.tx.readers(units.FACTS, pending)
        pending = set()
        for subject in subjects:
            for name, (value, found) in previous.get((units.FACTS, subject)).items():
                token = reads.fact_token(subject, name)
                if token in seen or tokens.isdisjoint(found):
                    continue
                seen.add(token)
                rid, _, _ = units.fact_of(step, token)
                if rid is None or not units.same_value(units.asked(step, rid, name), value):
                    pending.add(token)
        tokens.update(pending)
    return seen


def links(value):
    return {token for token in value or () if token.startswith(units.FACT_TOKENS)}


def changed_facts(step, previous, again, made, owners):
    roots, affected = set(), set(again)
    for piece in owners:
        if piece[0] == units.READS:
            roots.update(links(made.get(piece)))
            affected.update(links(previous.get(piece)))
    fresh = {units.token_of(step, token): links(units.read_of(step, found)) for token, (_, found) in step.facts.held.items()}
    pending = affected | roots | fresh.keys()
    scope, kept, untouched = set(), {}, {}
    while pending:
        token = pending.pop()
        if token in scope:
            continue
        scope.add(token)
        _, subject, name = units.fact_of(step, token)
        piece = units.FACTS, subject
        if piece not in untouched:
            untouched[piece] = dict(previous.get(piece) or {})
        old = untouched[piece].pop(name, None)
        if old is not None:
            kept[token] = old
            pending.update(links(old[1]))
        pending.update(fresh.get(token, ()))
    changed = {key for kind, key in owners if kind == units.READS}
    for token in scope - roots:
        if previous.readers((token,)) - changed:
            roots.add(token)
    for key in previous.tx.readers(units.FACTS, scope):
        for name, (_, found) in previous.get((units.FACTS, key)).items():
            if reads.fact_token(key, name) not in scope:
                roots.update(scope.intersection(found))
    updates = units.reached_facts(step, kept, again, roots)
    for piece, row in untouched.items():
        owners.add(piece)
        if row:
            updates.setdefault(piece, {}).update(row)
    return updates


def same_faces(step, rid, held):
    previous = held.get("beside", [])
    current = step.layout.of(rid).get("beside", [])
    if previous == current:
        return True
    if len(previous) != len(records.SIDES) or len(current) != len(records.SIDES):
        return False
    for direction, old, new in zip(records.SIDES, previous, current):
        if old == new:
            continue
        face = held["pairing"]["faces"].get(direction)
        if not face or face[1] != records.WAY or len(face[2]) != 4:
            return False
        a, da, b, db = face[2]
        if (rid, direction) not in ((a, da), (b, db)) or (set(old) | set(new)) - {b if a == rid else a}:
            return False
        if not (records.p.visible_exit(step.catalogue.exits_of(a).get(da)) and records.p.visible_exit(step.catalogue.exits_of(b).get(db))):
            return False
        if records.p.far_end(step, a, da) != b or records.p.far_end(step, b, db) != a:
            return False
    return True


def same_summary(step, previous, made, rooms):
    checked = {}
    for rid in rooms:
        piece = units.ROOM, step.catalogue.keys[rid]
        old, new = previous.get(piece), made[piece]
        if units.same_value(new, old):
            continue
        if not old or not units.same_value(old["unplaced"], new["unplaced"]) or not units.same_value(old.get("shell"), new["shell"]):
            return False
        frame = step.layout.frame_of(rid)
        if frame in checked:
            if rid not in checked[frame]:
                return False
            continue
        before = previous.get((units.FRAME, frame))
        after = made.get((units.FRAME, frame), before)
        if not before or not after or before["kind"] != "portal" or after["kind"] != "portal":
            return False
        if before["rooms"].keys() != after["rooms"].keys() or rid not in before["rooms"]:
            return False
        for member in before["rooms"]:
            key = units.ROOM, step.catalogue.keys[member]
            row = previous.get(key)
            for value in (row, made.get(key, row)):
                if not value:
                    return False
                house = value["house"]
                if house and (house["record"] or house["inside"] or house["key"] not in before["rooms"]):
                    return False
        checked[frame] = before["rooms"]
    return True


def run(step, previous, changed):
    c = step.catalogue
    direct = {c.ids[key] for key in changed if key in c.ids}
    for rid in direct:
        held = previous.get((units.KEPT, c.keys[rid]))
        if held is None or not same_faces(step, rid, held):
            return None
    saved = Saved(step, previous)
    tokens, made, frames = set(changed), {}, set()
    for rid in direct:
        key = c.keys[rid]
        old = previous.get((units.KEPT, key))
        fact = units.kept_of(step, saved, rid)
        tokens.update(units.moved_tokens(step, key, old, fact))
        if old["frame"] != fact["frame"]:
            frames.update(frame for frame in (old["frame"], fact["frame"]) if frame)
        made[units.KEPT, key] = fact
    again = decide(step, previous, tokens)
    rooms, edges = direct.copy(), {}
    for key in sorted(previous.readers(tokens)):
        if key.startswith(units.FRAME_READS):
            frames.add(key[len(units.FRAME_READS):])
        elif key.startswith(units.RECORD_READS):
            edge = key[len(units.RECORD_READS):]
            edges[edge] = saved.listed_entry(edge)
        else:
            rooms.add(c.ids[key])
    for rid in direct:
        for record in saved.of(rid):
            edges[units.edge_key(step, record)] = record
    updates, emitted = units.woken_units(step, saved, edges, rooms)
    made.update(updates)
    units.checked(step, saved, edges, direct)
    owners = {(kind, edge) for edge in edges for kind in units.BY_EDGE}
    for rid in rooms:
        key = c.keys[rid]
        owners.add(("world_moved", key))
        owners.update((kind, key + ":" + direction) for direction in records.DIRECTIONS for kind in units.BY_FACE)
    for frame in sorted(frames):
        made.update(units.frame_unit(step, frame))
        owners.update(((units.FRAME, frame), (units.READS, units.FRAME_READS + frame)))
    owners.update(made)
    made.update(changed_facts(step, previous, again, made, owners))
    if not same_summary(step, previous, made, rooms):
        return None
    result = units.Run(made, rooms, frames, set(edges), tokens, len(step.facts.held), emitted)
    result.removed = {piece for piece in owners - made.keys() if previous.get(piece) is not None}
    result.updates = {piece: value for piece, value in made.items() if not units.same_value(value, previous.get(piece))}
    return result
