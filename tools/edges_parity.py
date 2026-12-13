#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT]
from bake.layout_rooms import transform_layout_rooms
from bake.edges import step as edges
from bake.edges import edge_pieces
from bake.shared import map_seed, paths  # noqa: E402
from bake.edges import checks  # noqa: E402

KEYED_LISTS = {"edges": "key"}
SAMPLES = 5
REPORT_FIRST = re.compile(r"^edges: \d+$")
REPORT_LINES = 8
LAST_LINE = re.compile(r"^bake_edges: (\d+ edges, \d+ doors, \d+ asking the land) -> ")
STOPPED = re.compile(r"bake_edges: (\d+ problems, nothing written)")


def folder_of(name):
    folder = os.path.join(paths.scratch(), "edges_parity", name)
    os.makedirs(folder, exist_ok=True)
    return folder


def reference_path(name):
    return os.path.join(folder_of(name), "godot.json.gz")


def layout_path(name):
    return os.path.join(folder_of(name), "rooms_layout.emit.json")


def looks_path(name):
    return os.path.join(folder_of(name), "looks.json")


def make_layout(map_folder, name):
    out = layout_path(name)
    for old in (out, looks_path(name)):
        if os.path.exists(old):
            os.remove(old)
    log = os.path.join(folder_of(name), "layout.log")
    with open(log, "wb") as handle:
        status = subprocess.call(transform_layout_rooms.producer(os.path.abspath(map_folder), out, looks_path(name)), cwd=ROOT, stdout=handle,
                                 stderr=subprocess.STDOUT)
    if status != 0 or not os.path.isfile(out):
        raise SystemExit("edges_parity: the layout producer exited %d (%s)" % (status, log))
    return out


def read_layout(name):
    path = layout_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no layout for %s: run `layout` first" % name)
    with open(path, encoding="utf-8") as handle:
        layout = json.load(handle)
    if layout.get("schema") != transform_layout_rooms.SCHEMA:
        raise SystemExit("edges_parity: the layout of %s has schema %r, not %d: run `layout` again" % (name, layout.get("schema"), transform_layout_rooms.SCHEMA))
    return layout


def read_reference(name):
    path = reference_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no stored Godot reference for %s" % name)
    with open(path, "rb") as handle:
        return json.loads(edge_pieces.ungz(handle.read()))


def log_path(name):
    return os.path.join(folder_of(name), "godot.log")


def said_by_godot(lines):
    starts = [n for n, line in enumerate(lines) if REPORT_FIRST.match(line)]
    last = [found.group(1) for found in map(LAST_LINE.match, lines) if found]
    stopped = [found.group(1) for found in map(STOPPED.search, lines) if found]
    return {"report": "\n".join(lines[starts[-1]:starts[-1] + REPORT_LINES]) if starts else None, "last": last[-1] if last else None,
            "problems": stopped[-1] if stopped else "none"}


def read_said(name):
    path = log_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no stored Godot log for %s" % name)
    with open(path, encoding="utf-8", errors="replace") as handle:
        return said_by_godot(handle.read().splitlines())


def said_by_python(map_folder, layout, people):
    try:
        table, report = edges.run(map_folder, layout, people)
    except checks.Problems as stopped:
        return None, {"report": None, "last": None, "problems": str(stopped), "lines": stopped.said()}
    return table, {"report": report, "last": checks.summary(table), "problems": "none"}


def compare_said(ours, theirs):
    found = {}
    for part in ("report", "last", "problems"):
        mine, ref = ours[part], theirs[part]
        if mine == ref:
            found["said." + part] = {"state": "EQUAL"}
            continue
        pairs = list(zip((mine or "").split("\n"), (ref or "").split("\n")))
        samples = ["%s against %s" % (a[:90], b[:90]) for a, b in pairs if a != b][:SAMPLES]
        found["said." + part] = {"state": "DIFFERENT", "samples": samples + list(ours.get("lines", ()))[:SAMPLES]}
    return found


def read_table(path):
    with open(path, "rb") as handle:
        return json.loads(edge_pieces.ungz(handle.read()))


def read_looks(name):
    path = looks_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no layout-time looks for %s: run `layout` first" % name)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["looks"]


def looks_census(looks, table):
    doors = table.get("doors", {})
    differ = []
    for face in sorted(looks):
        want = str(doors.get(face, {}).get("look", ""))
        for said in looks[face]:
            if said != want:
                differ.append((face, said, want))
    return {"faces": len(looks), "answers": sum(len(said) for said in looks.values()), "differ": differ}


def say_looks(found):
    print("door looks at layout time: %d faces, %d answers, %d differ from the edge table" % (found["faces"], found["answers"], len(found["differ"])))
    for face, said, want in found["differ"][:SAMPLES * 4]:
        print("    %s: layout %r, table %r" % (face, said, want))


def rooms_near(seed, centre, steps):
    by_id = seed.by_id()
    if centre not in by_id:
        raise SystemExit("edges_parity: room %d is not on the map" % centre)
    back = {}
    for room in seed.rooms:
        for way in room.exits:
            for target in way.to:
                back.setdefault(int(target), []).append(room.id)
    found, edge = {centre}, [centre]
    for _ in range(steps):
        reached = []
        for rid in edge:
            near = [int(target) for way in by_id[rid].exits for target in way.to] + back.get(rid, [])
            for other in near:
                if other in by_id and other not in found:
                    found.add(other)
                    reached.append(other)
        edge = reached
    return found


def cut(map_folder, centre, steps, name):
    seed = map_seed.read(map_folder)
    kept = rooms_near(seed, centre, steps)
    out = os.path.join(folder_of(name), "map")
    map_seed.write(out, map_seed.Seed(seed.info, [room for room in seed.rooms if room.id in kept], []))
    return out, len(kept)


def text(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def rows_of(section, value):
    if section in KEYED_LISTS and isinstance(value, list):
        return {row[KEYED_LISTS[section]]: row for row in value}, [row[KEYED_LISTS[section]] for row in value]
    if isinstance(value, dict):
        return value, None
    return None, None


def parts_of(field, ours, theirs):
    if not isinstance(ours, dict) or not isinstance(theirs, dict) or not ours or not theirs:
        return []
    return ["%s.%s" % (field, part) for part in sorted(set(ours) | set(theirs)) if text(ours.get(part)) != text(theirs.get(part))]


def compare_section(section, ours, theirs):
    if text(ours) == text(theirs):
        return {"state": "EQUAL"}
    mine, my_order = rows_of(section, ours)
    ref, ref_order = rows_of(section, theirs)
    if mine is None or ref is None:
        return {"state": "DIFFERENT", "detail": "%s against %s" % (text(ours)[:80], text(theirs)[:80])}
    fields, samples = {}, []
    for key in ref:
        if key not in mine:
            continue
        a, b = mine[key], ref[key]
        if text(a) == text(b):
            continue
        if isinstance(a, dict) and isinstance(b, dict):
            for field in sorted(set(a) | set(b)):
                if text(a.get(field)) != text(b.get(field)):
                    fields[field] = fields.get(field, 0) + 1
                    for part in parts_of(field, a.get(field), b.get(field)):
                        fields[part] = fields.get(part, 0) + 1
                    if len(samples) < SAMPLES:
                        samples.append("%s.%s: %s against %s" % (key, field, text(a.get(field))[:60], text(b.get(field))[:60]))
        else:
            fields[""] = fields.get("", 0) + 1
            if len(samples) < SAMPLES:
                samples.append("%s: %s against %s" % (key, text(a)[:60], text(b)[:60]))
    missing = [key for key in ref if key not in mine]
    extra = [key for key in mine if key not in ref]
    order = my_order is not None and not missing and not extra and my_order != ref_order
    return {"state": "DIFFERENT", "missing": len(missing), "extra": len(extra), "fields": fields, "order": order,
            "samples": samples + ["missing %s" % key for key in missing[:SAMPLES]] + ["extra %s" % key for key in extra[:SAMPLES]]}


def compare(ours, theirs):
    report = {}
    for section in sorted(set(ours) | set(theirs)):
        if section not in ours:
            report[section] = {"state": "NOT PORTED"}
        elif section not in theirs:
            report[section] = {"state": "DIFFERENT", "detail": "the reference has no such section"}
        else:
            report[section] = compare_section(section, ours[section], theirs[section])
    return report


def say(report):
    for section, found in report.items():
        line = "%-14s %s" % (section, found["state"])
        if found.get("detail"):
            line += "  " + found["detail"]
        if found.get("missing") or found.get("extra"):
            line += "  missing %d, extra %d" % (found.get("missing", 0), found.get("extra", 0))
        if found.get("order"):
            line += "  order differs"
        if found.get("fields"):
            line += "  " + ", ".join("%s %d" % (field or "value", count) for field, count in sorted(found["fields"].items()))
        print(line)
        for sample in found.get("samples", ()):
            print("    " + sample)


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("what", choices=("layout", "compare", "cut", "looks"))
    parser.add_argument("map")
    parser.add_argument("--name", default=None)
    parser.add_argument("--whole", action="store_true")
    parser.add_argument("--room", type=int, default=None)
    parser.add_argument("--steps", type=int, default=8)
    parser.add_argument("--table", default=None)
    parser.add_argument("--people", default=None)
    a = parser.parse_args(argv)
    name = a.name or os.path.basename(os.path.normpath(a.map))
    if a.what == "cut":
        if a.room is None or not a.name:
            raise SystemExit("edges_parity: cut needs --room=ID and --name=NAME")
        print("%s (%d rooms)" % cut(a.map, a.room, a.steps, name))
        return 0
    if a.what in ("looks", "compare") and not a.people and not (a.what == "looks" and a.table):
        parser.error("--people is required: the people file of the run (2p/out/people.json)")
    if a.what == "layout":
        print(make_layout(a.map, name))
        return 0
    if a.what == "looks":
        table = read_table(a.table) if a.table else said_by_python(a.map, read_layout(name), a.people)[0]
        if table is None:
            raise SystemExit("edges_parity: the edge step stopped on %s: no table to hold the looks to" % name)
        found = looks_census(read_looks(name), table)
        say_looks(found)
        return 1 if found["differ"] else 0
    table, said = said_by_python(a.map, read_layout(name), a.people)
    report = compare(table, read_reference(name)) if table is not None else {}
    report.update(compare_said(said, read_said(name)))
    say(report)
    wanted = ("EQUAL",) if a.whole else ("EQUAL", "NOT PORTED")
    return 0 if all(found["state"] in wanted for found in report.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
