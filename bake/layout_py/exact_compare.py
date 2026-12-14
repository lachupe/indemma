from __future__ import annotations

import math
import sys
from collections import Counter

from bake.layout_py import boundary_dump
from bake.layout_py.godot_values import GodotObject, Opaque, dumped

MISSING = object()
NAMED_UP_TO = 64


class Field:
    __slots__ = ("count", "kinds", "worst", "sizes")

    def __init__(self):
        self.count = 0
        self.kinds = Counter()
        self.worst = 0.0
        self.sizes = []


class Report:
    def __init__(self, boundary, limit):
        self.boundary = boundary
        self.limit = limit
        self.count = 0
        self.fields = {}
        self.shown = []

    @property
    def same(self):
        return self.count == 0

    def add(self, field, path, kind, mine, theirs):
        self.count += 1
        record = self.fields.get(field)
        if record is None:
            record = self.fields[field] = Field()
        record.count += 1
        record.kinds[kind] += 1
        if kind == "float":
            record.worst = max(record.worst, abs(mine - theirs))
        elif kind == "len" and len(record.sizes) < 3:
            record.sizes.append((mine, theirs))
        if len(self.shown) < self.limit:
            self.shown.append((path_text(path), kind, _short(mine), _short(theirs)))

    def __str__(self):
        lines = ["%s: %d differences in %d fields" % (self.boundary, self.count, len(self.fields))]
        for field, record in sorted(self.fields.items(), key=lambda item: -item[1].count):
            extra = []
            if record.worst:
                extra.append("worst float %.9g" % record.worst)
            if record.sizes:
                extra.append("sizes mine/dump %s" % ", ".join("%d/%d" % size for size in record.sizes))
            lines.append("  %s: %d (%s)%s" % (field, record.count, ", ".join("%s %d" % kv for kv in record.kinds.most_common()),
                                              "; " + "; ".join(extra) if extra else ""))
        for shown in self.shown:
            lines.append("  %s %s: mine %s, dump %s" % shown)
        return "\n".join(lines)


def _short(value):
    if value is MISSING:
        return "missing"
    text = repr(value)
    return text if len(text) <= 100 else text[:97] + "..."


def path_text(path):
    segments = []
    while path is not None:
        path, segment = path
        segments.append(segment)
    return "".join(reversed(segments))


def _is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _named(key, size):
    return isinstance(key, str) and size < NAMED_UP_TO and key.isidentifier()


def _get(holder, name):
    if isinstance(holder, GodotObject):
        return holder.meta if name == "meta" and "meta" not in holder.props else holder.props.get(name, MISSING)
    if isinstance(holder, dict):
        return holder.get(name, MISSING)
    return getattr(holder, name, MISSING)


class Walk:
    def __init__(self, report, ignore, unchecked=frozenset()):
        self.report = report
        self.unchecked = unchecked
        self.ignore = frozenset(ignore)
        self.seen = set()
        self.kept = []
        self.theirs_of = {}
        self.mine_of = {}

    def walk(self, mine, theirs, field, path):
        if field in self.ignore:
            return
        if isinstance(theirs, GodotObject):
            self.object(mine, theirs, field, path)
        elif isinstance(theirs, dict):
            self.dictionary(mine, theirs, field, path)
        elif isinstance(theirs, Opaque):
            mine = dumped(mine)
            if mine != theirs or not isinstance(mine, Opaque):
                self.report.add(field, path, "missing" if mine is MISSING else "value", mine, theirs)
        elif isinstance(theirs, tuple):
            self.vector(mine, theirs, field, path)
        elif isinstance(theirs, list):
            self.sequence(mine, theirs, field, path)
        elif isinstance(theirs, bool) or isinstance(mine, bool):
            if mine is not theirs:
                both = isinstance(mine, bool) and isinstance(theirs, bool)
                self.report.add(field, path, "value" if both else "missing" if mine is MISSING else "type", mine, theirs)
        elif _is_number(theirs):
            self.number(mine, theirs, field, path)
        elif mine != theirs or type(mine) is not type(theirs):
            self.report.add(field, path, "value" if type(mine) is type(theirs) else "type", mine, theirs)

    def number(self, mine, theirs, field, path):
        if not _is_number(mine):
            self.report.add(field, path, "type", mine, theirs)
        elif mine == theirs == 0 and math.copysign(1.0, mine) != math.copysign(1.0, theirs):
            self.report.add(field, path, "value", mine, theirs)
        elif mine != theirs and not (mine != mine and theirs != theirs):
            if isinstance(mine, float) or isinstance(theirs, float):
                if math.isfinite(mine) and math.isfinite(theirs):
                    self.report.add(field, path, "float", mine, theirs)
                else:
                    self.report.add(field, path, "value", mine, theirs)
            else:
                self.report.add(field, path, "value", mine, theirs)

    def _once(self, mine, theirs, field, path):
        key = (id(mine), id(theirs))
        if key in self.seen:
            return False
        self.seen.add(key)
        self.kept.append((mine, theirs))
        if (theirs or isinstance(theirs, GodotObject)) and id(theirs) not in self.unchecked:
            paired = self.theirs_of.setdefault(id(mine), id(theirs))
            partner = self.mine_of.setdefault(id(theirs), id(mine))
            if paired != id(theirs) or partner != id(mine):
                self.report.add(field, path, "sharing", "shared" if paired != id(theirs) else "a copy",
                                "a copy" if paired != id(theirs) else "shared")
        return True

    def object(self, mine, theirs, field, path):
        if mine is MISSING or mine is None:
            self.report.add(field, path, "missing", mine, theirs)
            return
        if isinstance(mine, (bool, int, float, str, bytes, list, tuple)):
            self.report.add(field, path, "type", mine, theirs)
            return
        if not self._once(mine, theirs, field, path):
            return
        if isinstance(mine, GodotObject) and mine.cls != theirs.cls:
            self.report.add(field, path, "class", mine.cls, theirs.cls)
        for name, value in theirs.props.items():
            self.walk(_get(mine, name), value, field + "." + name, (path, "." + name))
        if isinstance(mine, GodotObject):
            for name in mine.props:
                if name not in theirs.props and field + "." + name not in self.ignore:
                    self.report.add(field + "." + name, (path, "." + name), "extra", mine.props[name], MISSING)
        meta = _get(mine, "meta")
        meta = {} if meta is MISSING or meta is None else meta
        if theirs.meta or meta:
            self.dictionary(meta, theirs.meta, field + ".@meta", (path, ".@meta"))

    def dictionary(self, mine, theirs, field, path):
        if not isinstance(mine, dict):
            self.report.add(field, path, "missing" if mine is MISSING else "type", mine, theirs)
            return
        if not self._once(mine, theirs, field, path):
            return
        size = len(theirs)
        for key, value in theirs.items():
            child = field + "." + key if _named(key, size) else field + ".*"
            here = (path, "[%r]" % (key,))
            if key in mine:
                self.walk(mine[key], value, child, here)
            elif child not in self.ignore:
                self.report.add(child, here, "missing", MISSING, value)
        extra = [key for key in mine if key not in theirs]
        for key in extra:
            child = field + "." + key if _named(key, size) else field + ".*"
            if child not in self.ignore:
                self.report.add(child, (path, "[%r]" % (key,)), "extra", mine[key], MISSING)
        if not extra and len(mine) == size and list(mine) != list(theirs):
            at = next(i for i, (p, q) in enumerate(zip(mine, theirs)) if p != q)
            self.report.add(field, path, "order", "#%d %r" % (at, list(mine)[at]), "#%d %r" % (at, list(theirs)[at]))

    def vector(self, mine, theirs, field, path):
        if mine is MISSING:
            self.report.add(field, path, "missing", mine, theirs)
            return
        if not isinstance(mine, (tuple, list)) or len(mine) != len(theirs):
            self.report.add(field, path, "type", mine, theirs)
            return
        if isinstance(mine, tuple) and hasattr(mine, "_fields") and type(mine).__name__ != type(theirs).__name__:
            self.report.add(field, path, "type", type(mine).__name__, type(theirs).__name__)
            return
        for index, (p, q) in enumerate(zip(mine, theirs)):
            self.walk(p, q, field, (path, "." + theirs._fields[index] if hasattr(theirs, "_fields") else "[%d]" % index))

    def sequence(self, mine, theirs, field, path):
        if not isinstance(mine, (list, tuple)):
            self.report.add(field, path, "missing" if mine is MISSING else "type", mine, theirs)
            return
        tag = getattr(type(mine), "tag", None)
        if tag is not None and tag != getattr(type(theirs), "tag", None):
            self.report.add(field, path, "type", type(mine).__name__, type(theirs).__name__)
            return
        if len(mine) != len(theirs):
            self.report.add(field, path, "len", len(mine), len(theirs))
            return
        if not self._once(mine, theirs, field, path):
            return
        child = field + "[]"
        for index, (p, q) in enumerate(zip(mine, theirs)):
            self.walk(p, q, child, (path, "[%d]" % index))


def _parts(state):
    if isinstance(state, boundary_dump.Boundary):
        return state.parts
    if isinstance(state, dict):
        return state
    return {name: getattr(state, name) for name in boundary_dump.STATE if hasattr(state, name)}


def compare(boundary, python_state, dump, ignore=(), parts=None, limit=40):
    if isinstance(dump, str):
        dump = boundary_dump.load(dump)
    report = Report(boundary, limit)
    walk = Walk(report, ignore, getattr(dump, "unchecked", frozenset()))
    mine = _parts(python_state)
    theirs = _parts(dump)
    for name in parts or list(theirs):
        walk.walk(mine.get(name, MISSING), theirs[name], name, (None, name))
    return report


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description="Compare two layout boundary dumps exactly, field by field.")
    parser.add_argument("mine")
    parser.add_argument("dump")
    parser.add_argument("--part", action="append", default=None, help="compare only this part (layout, catalogue, overlay, rules, extra, emit)")
    parser.add_argument("--ignore", action="append", default=[], help="a field to skip, as the report names it")
    parser.add_argument("--limit", type=int, default=40)
    a = parser.parse_args(argv)
    dump = boundary_dump.load(a.dump)
    report = compare(dump.name, boundary_dump.load(a.mine), dump, a.ignore, a.part, a.limit)
    print(report)
    return 0 if report.same else 1


if __name__ == "__main__":
    sys.exit(main())
