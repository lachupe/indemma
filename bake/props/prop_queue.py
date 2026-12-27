from __future__ import annotations

from bake.props import decide, word_rules
from bake.props.kinds import REPORT, REPORT_KEY, ROOM, WHY
from bake.shared import piece_runner
from bake.shared import store as store_mod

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


def merge_totals(totals, part, empty):
    for name, value in part.items():
        shape = empty.get(name) if isinstance(empty, dict) else None
        if isinstance(shape, list):
            totals.setdefault(name, {}).update(value)
        elif isinstance(value, dict):
            merge_totals(totals.setdefault(name, {}), value, shape)
        else:
            count, uses = totals.get(name, (0, 0))
            totals[name] = [count + value[0], uses + value[1]]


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


def produce(baker, contexts, totals, previous, catalogue=None, book=None, pooled=False):
    output, pending, owners = {}, [], {}
    empty = baker.report(0)

    def finish(key, entry, why, contribution):
        context = contexts[key]
        if key in previous:
            adjust(totals, previous[key]["counts"], context["id"], -1)
        adjust(totals, contribution, context["id"], 1)
        output[ROOM, key] = entry
        output[WHY, key] = why
        output[CONTEXT, key] = dict(context, counts=contribution)

    def why_of(key, room):
        why = {"records": room.records, "dropped": [list(d) for d in room.dropped]}
        hand = {k: v for k, v in baker.hand.get(key, {}).items() if v}
        if hand:
            why["hand"] = hand
        return why

    def run_part(part):
        finished, delayed = [], []
        batch_totals = {}
        for key in part:
            context = contexts[key]
            rid = context["id"]
            answer = context["answer"] if "answer" in context else word_rules.answer(catalogue, str(rid), book)
            baker.reset_counts()
            entry, room = baker.room(key, rid, answer)
            own = baker.landmarks(room)
            sides = {side for values in own.values() for side in values if side}
            exits = baker.mm[rid].get("exs") or {}
            targets = {far for side in sides for far in exits.get(decide.SIDE_EXIT[side], ()) if far != rid}
            target_keys = sorted(baker.keys[t] for t in targets if t in baker.keys)
            if target_keys:
                delayed.append((key, own, target_keys, answer, entry, room, baker.take_counts()))
            else:
                contribution = {k: v for k, v in baker.report(1).items() if v}
                adjust(batch_totals, contribution, rid, 1)
                ctx_row = dict(context, answer=answer, own=own, targets=target_keys, counts=contribution)
                finished.append((key, own, target_keys, answer,
                                 store_mod.Encoded(store_mod.canon(entry)),
                                 store_mod.Encoded(store_mod.canon(why_of(key, room))),
                                 store_mod.Encoded(store_mod.canon(ctx_row))))
        return finished, delayed, batch_totals

    batches = ([made for _, made in piece_runner.parts("props", contexts, run_part)]
               if pooled and len(contexts) >= piece_runner.MIN_KEYS else [run_part(sorted(contexts))])

    for finished, delayed, batch_totals in batches:
        for key, own, target_keys, answer, entry, why, ctx_row in finished:
            context = contexts[key]
            context["answer"] = answer
            context["own"] = own
            context["targets"] = target_keys
            owners[context["id"]] = own
            if key in previous:
                adjust(totals, previous[key]["counts"], context["id"], -1)
            output[ROOM, key] = entry
            output[WHY, key] = why
            output[CONTEXT, key] = ctx_row
        merge_totals(totals, batch_totals, empty)
        for key, own, target_keys, answer, entry, room, counts in delayed:
            context = contexts[key]
            context["answer"] = answer
            context["own"] = own
            context["targets"] = target_keys
            owners[context["id"]] = own
            pending.append((key, entry, room, counts))

    for key, entry, room, counts in pending:
        context = contexts[key]
        rid = context["id"]
        for target in context["targets"]:
            if target not in contexts:
                kept = previous[target]
                owners[kept["id"]] = kept["own"]
        baker.set_counts(counts)
        baker.drop_seen_beyond({key: entry}, {rid: room}, owners)
        contribution = {k: v for k, v in baker.report(1).items() if v}
        finish(key, entry, why_of(key, room), contribution)

    output[TOTALS, REPORT_KEY] = totals
    output[REPORT, REPORT_KEY] = report(totals, empty)
    return output
