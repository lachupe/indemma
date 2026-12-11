#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import edges_per_room as tool  # noqa: E402
from bake.edges import per_room  # noqa: E402
from bake.room_rules.room_facts import catalogue as catalogue_mod, reads  # noqa: E402

READERS = ("reads.py", "catalogue.py", "layout.py", "people.py", "overlay.py", "words.py", os.path.basename(__file__))
OF_A_RECORD = ("Records.", "row_of", "land_of", "Doors.")
PATCHED = ("touch", "touch_all", "begin", "end", "apart", "unread", "memo")


class Traced:
    def __init__(self):
        self.frames, self.asking, self.last = [], [], {}
        self.kept = {}

    def rule(self):
        if self.asking:
            return self.asking[0]
        frame = sys._getframe(2)
        while frame is not None:
            name = os.path.basename(frame.f_code.co_filename)
            if name not in READERS:
                return "%s.%s" % (name[:-3], frame.f_code.co_name)
            frame = frame.f_back
        return "?"

    def touch(self, token):
        if self.frames:
            self.frames[-1].setdefault(token, set()).add(self.rule())

    def touch_all(self, tokens):
        if self.frames:
            rule = self.rule()
            for token in tokens:
                self.frames[-1].setdefault(token, set()).add(rule)

    def begin(self):
        self.frames.append({})

    def pour(self, found):
        if not self.frames:
            return
        for token, rules in found.items():
            self.frames[-1].setdefault(token, set()).update((self.asking[0],) if self.asking else rules)

    def end(self):
        found = self.frames.pop()
        self.pour(found)
        self.last = found
        return set(found)

    def apart(self, fn):
        self.frames.append({})
        asking, self.asking = self.asking, []
        try:
            value = fn()
        finally:
            self.asking = asking
            found = self.frames.pop()
        return value, set(found)

    def unread(self, fn):
        return self.apart(fn)[0]

    def memo(self, table, key, fn):
        at = (id(table), key)
        if key in table:
            self.pour(self.kept[at])
            return table[key][0]
        name = fn.__qualname__.split(".<locals>")[0]
        named = not name.startswith(OF_A_RECORD)
        self.frames.append({})
        if named:
            self.asking.append(name)
        try:
            value = fn()
        finally:
            if named:
                self.asking.pop()
            found = self.frames.pop()
        table[key] = (value, frozenset(found))
        self.kept[at] = found
        self.pour(found)
        return value

    def __enter__(self):
        self.real = {name: getattr(reads, name) for name in PATCHED}
        self.imported = {name: getattr(catalogue_mod, name) for name in ("touch", "unread")}
        self.unit, self.record = per_room.room_unit, per_room.record_unit
        self.by_room, self.by_record = {}, {}
        for name in PATCHED:
            setattr(reads, name, getattr(self, name))
        for name in self.imported:
            setattr(catalogue_mod, name, getattr(self, name))

        def room_unit(held, rid):
            out = self.unit(held, rid)
            self.by_room[rid] = self.last
            return out

        def record_unit(held, made):
            out = self.record(held, made)
            self.by_record[per_room.edge_key(held.step, made)] = self.last
            return out
        per_room.room_unit, per_room.record_unit = room_unit, record_unit
        return self

    def __exit__(self, *failed):
        for name, real in self.real.items():
            setattr(reads, name, real)
        for name, real in self.imported.items():
            setattr(catalogue_mod, name, real)
        per_room.room_unit, per_room.record_unit = self.unit, self.record
        return False


def records_of(pieces, key):
    return {edge for kind, edge in pieces if kind == "edge" and key in per_room.rooms_of_edge(edge)}


def cause(step, token, rules, edited):
    if token.startswith(per_room.FACT_TOKENS):
        rid, _subject, name = per_room.fact_of(step, token)
        return "fact %s moved (%s)" % (name, "the edited room's" if rid == edited else "another room's")
    kind = token.split(":", 1)[0] if token.split(":", 1)[0] in ("cell", "space", "street", "pairing", "table") else "room"
    return "%s read by %s" % (kind, ", ".join(sorted(rules)))


def hit(step, found, only, edited):
    return {cause(step, per_room.token_of(step, token), rules, edited) for token, rules in found.items() if per_room.token_of(step, token) in only.tokens}


def said(say, counted):
    for line, count in sorted(counted.items(), key=lambda kv: (-kv[1], kv[0])):
        say("    %3d  %s" % (count, line))


def causes(map_folder, layout, people, say=print):
    inputs = tool.read(map_folder, layout, people)
    with Traced() as traced:
        step = tool.step_of(inputs)
        base = per_room.run(step)
        by_room, by_record = dict(traced.by_room), dict(traced.by_record)
    keys = step.catalogue.keys
    held = base.counts()["records_held"]
    for name, rid, after in tool.edits_of(inputs):
        only = per_room.run(tool.step_of(after), base.pieces, tool.changed(inputs, after))
        own = records_of(base.pieces, keys[rid])
        further = sorted(only.records - own)
        rooms = sorted(only.rooms - {rid}, key=int)
        say("%-5s room %s: %d records of %d decided = %d with a face on the room + %d further (%d made with those looked up); %d rooms beside it" % (
            name, rid, len(only.records), held, len(only.records & own), len(further), only.emitted, len(rooms)))
        say("  records further, by what woke them:")
        said(say, collections.Counter(line for edge in further for line in hit(step, by_record.get(edge, {}), only, rid)))
        say("  rooms (doors, exits, house, world), by what woke them:")
        said(say, collections.Counter(line for room in rooms for line in hit(step, by_room.get(room, {}), only, rid)))


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("map")
    parser.add_argument("--layout", required=True)
    parser.add_argument("--people", required=True)
    a = parser.parse_args(argv)
    with open(a.layout, encoding="utf-8") as handle:
        causes(a.map, json.load(handle), a.people)
    return 0


if __name__ == "__main__":
    sys.exit(main())
