from __future__ import annotations

import copy

from bake.props import decide
from bake.props.kinds import REPORT, REPORT_KEY, ROOM, WHY

CONTEXT = "props_context"
TOTALS = "props_totals"
PRIVATE = (CONTEXT, TOTALS)


def memberships(row):
    yield "id:" + str(row["id"])
    yield "area:" + row["area"]
    if row["at"]:
        yield "at:" + str(tuple(row["at"]))
    for key in row["targets"]:
        yield "sees:" + key


class Neighbours(dict):
    def __init__(self, tx):
        super().__init__()
        self.tx = tx
        self.keys_by_id = {}

    def key(self, rid):
        if rid not in self.keys_by_id:
            keys = self.tx.readers(CONTEXT, ("id:" + str(rid),))
            self.keys_by_id[rid] = next(iter(keys), None)
        return self.keys_by_id[rid]

    def get(self, rid, default=None):
        if not super().__contains__(rid):
            key = self.key(rid)
            if not key:
                return default
            self[rid] = self.tx.get("room.rr", key)
        return self[rid]

    def __contains__(self, rid):
        return self.get(rid) is not None

    def city(self, rid):
        return self.tx.get(CONTEXT, self.key(rid))["city"]


class Cells:
    def __init__(self, tx):
        self.tx = tx

    def get(self, at, default):
        keys = self.tx.readers(CONTEXT, ("at:" + str(at),))
        rooms = [self.tx.get("room.rr", key) for key in keys]
        return [room.get("name", "") for room in sorted(rooms, key=lambda r: r["id"])] or default


def adjust(totals, contribution, rid, sign):
    for name, value in contribution.items():
        if isinstance(value, dict):
            table = totals.setdefault(name, {})
            adjust(table, value, rid, sign)
            if not table:
                del totals[name]
        elif isinstance(value, list):
            rows = totals.setdefault(name, {})
            if sign > 0:
                rows[str(rid)] = value
            else:
                del rows[str(rid)]
                if not rows:
                    del totals[name]
        else:
            count, uses = totals.get(name, (0, 0))
            if uses + sign:
                totals[name] = [count + sign * value, uses + sign]
            else:
                del totals[name]


def counts(table):
    return {name: counts(row) if isinstance(row, dict) else row[0] for name, row in table.items()}


def report(totals, empty):
    result = {}
    for name, value in empty.items():
        table = totals.get(name)
        if not table:
            result[name] = value
        elif isinstance(value, list):
            result[name] = [row for rid in sorted(table, key=int) for row in table[rid]]
        elif isinstance(value, dict):
            result[name] = counts(table)
        else:
            result[name] = table[0]
    decide.unregistered(result["reading kinds with no registry row (drawn nothing)"])
    return result


def produce(baker, contexts, totals, previous):
    output, pending, owners = {}, {}, {}
    empty = baker.report(0)

    def finish(key, entry, room, worker):
        context = contexts[key]
        contribution = {k: v for k, v in worker.report(1).items() if v}
        if key in previous:
            adjust(totals, previous[key]["counts"], context["id"], -1)
        adjust(totals, contribution, context["id"], 1)
        why = {"records": room.records, "dropped": [list(d) for d in room.dropped]}
        hand = {k: v for k, v in worker.hand.get(key, {}).items() if v}
        if hand:
            why["hand"] = hand
        output[ROOM, key] = entry
        output[WHY, key] = why
        output[CONTEXT, key] = dict(context, counts=contribution)

    for key, context in contexts.items():
        rid = context["id"]
        baker.reset_counts()
        entry, room = baker.room(key, rid, context["answer"])
        own = owners[rid] = context["own"] = baker.landmarks(room)
        sides = {side for values in own.values() for side in values if side}
        exits = baker.mm[rid].get("exs") or {}
        targets = {far for side in sides for far in exits.get(decide.SIDE_EXIT[side], ()) if far != rid}
        context["targets"] = sorted(baker.keys[t] for t in targets if t in baker.keys)
        if context["targets"]:
            pending[key] = copy.copy(baker), entry, room
        else:
            finish(key, entry, room, baker)
    for key, (worker, entry, room) in pending.items():
        rid = contexts[key]["id"]
        for target in contexts[key]["targets"]:
            if target not in contexts:
                kept = previous[target]
                owners[kept["id"]] = kept["own"]
        worker.drop_seen_beyond({key: entry}, {rid: room}, owners)
        finish(key, entry, room, worker)
    output[TOTALS, REPORT_KEY] = totals
    output[REPORT, REPORT_KEY] = report(totals, empty)
    return output
