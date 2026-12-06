#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT]
from bake import edge_pieces, edges, map_seed, paths, transform_layout_rooms  # noqa: E402

PRODUCER = "bake/steps/bake_edges.gd"
KEYED_LISTS = {"edges": "key"}
SAMPLES = 5


def folder_of(name):
    folder = os.path.join(paths.scratch(), "edges_parity", name)
    os.makedirs(folder, exist_ok=True)
    return folder


def empty_folder(name):
    folder = os.path.join(folder_of(name), "no_land")
    os.makedirs(folder, exist_ok=True)
    if os.listdir(folder):
        raise SystemExit("edges_parity: %s is not empty" % folder)
    return folder


def reference_path(name):
    return os.path.join(folder_of(name), "godot.json.gz")


def make_reference(map_folder, name):
    out = reference_path(name)
    if os.path.exists(out):
        os.remove(out)
    log = os.path.join(folder_of(name), "godot.log")
    cmd = ["env", "MUME_WORLD_FINE=%s" % empty_folder(name), "INDEMMA_HEIGHTS=off", "tools/godot_slot.sh", "./run.sh", "--headless",
           "--script", PRODUCER, "--", "--map=%s" % os.path.abspath(map_folder), "--emit=%s" % out]
    with open(log, "wb") as handle:
        status = subprocess.call(cmd, cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT)
    if status != 0 or not os.path.isfile(out):
        raise SystemExit("edges_parity: the producer exited %d (%s)" % (status, log))
    return out


def layout_path(name):
    return os.path.join(folder_of(name), "layout.json")


def make_layout(map_folder, name):
    out = layout_path(name)
    if os.path.exists(out):
        os.remove(out)
    log = os.path.join(folder_of(name), "layout.log")
    with open(log, "wb") as handle:
        status = subprocess.call(transform_layout_rooms.producer(os.path.abspath(map_folder), out), cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT)
    if status != 0 or not os.path.isfile(out):
        raise SystemExit("edges_parity: the layout producer exited %d (%s)" % (status, log))
    return out


def read_layout(name):
    path = layout_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no layout for %s: run `ref` first" % name)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def read_reference(name):
    path = reference_path(name)
    if not os.path.isfile(path):
        raise SystemExit("edges_parity: no reference for %s: run `ref` first" % name)
    with open(path, "rb") as handle:
        return json.loads(edge_pieces.ungz(handle.read()))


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
    parser.add_argument("what", choices=("ref", "layout", "compare", "cut"))
    parser.add_argument("map")
    parser.add_argument("--name", default=None)
    parser.add_argument("--whole", action="store_true")
    parser.add_argument("--room", type=int, default=None)
    parser.add_argument("--steps", type=int, default=8)
    a = parser.parse_args(argv)
    name = a.name or os.path.basename(os.path.normpath(a.map))
    if a.what == "cut":
        if a.room is None or not a.name:
            raise SystemExit("edges_parity: cut needs --room=ID and --name=NAME")
        print("%s (%d rooms)" % cut(a.map, a.room, a.steps, name))
        return 0
    if a.what == "ref":
        print(make_reference(a.map, name))
        print(make_layout(a.map, name))
        return 0
    if a.what == "layout":
        print(make_layout(a.map, name))
        return 0
    report = compare(edges.table(a.map, read_layout(name)), read_reference(name))
    say(report)
    wanted = ("EQUAL",) if a.whole else ("EQUAL", "NOT PORTED")
    return 0 if all(found["state"] in wanted for found in report.values()) else 1


if __name__ == "__main__":
    sys.exit(main())
