#!/usr/bin/env python3
from __future__ import annotations

import argparse
import gzip
import json
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT]
from bake import paths, way_records, ways  # noqa: E402
from bake.ways import shape  # noqa: E402

EDGES = "bake/steps/bake_edges.gd"
PRODUCER = "bake/steps/bake_ways.gd"
STAIRS = "front_stairs.json"
NAMED_APART = ("tool",)
SAMPLES = 5
RULE = "placed_by"


def folder_of(name):
    folder = os.path.join(paths.scratch(), "ways_parity", name)
    os.makedirs(folder, exist_ok=True)
    return folder


def land_of(name):
    folder = os.path.join(folder_of(name), "land")
    os.makedirs(folder, exist_ok=True)
    return folder


def empty_of(name):
    folder = os.path.join(folder_of(name), "no_land")
    os.makedirs(folder, exist_ok=True)
    if os.listdir(folder):
        raise SystemExit("ways_parity: %s is not empty" % folder)
    return folder


def edges_path(name):
    return os.path.join(folder_of(name), "edges.json.gz")


def stairs_path(name):
    return os.path.join(land_of(name), STAIRS)


def shell_path(name):
    return os.path.join(folder_of(name), "shell_rooms.json")


def reference_path(name):
    return os.path.join(folder_of(name), "godot.json.gz")


def godot(name, log, land, script, arguments):
    cmd = ["env", "MUME_WORLD_FINE=%s" % land, "INDEMMA_HEIGHTS=off", "tools/godot_slot.sh", "./run.sh", "--headless", "--script", script, "--"] + arguments
    path = os.path.join(folder_of(name), log)
    with open(path, "wb") as handle:
        status = subprocess.call(cmd, cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT)
    if status != 0:
        raise SystemExit("ways_parity: %s exited %d (%s)" % (script, status, path))


def make_inputs(map_folder, name):
    """The ways step's inputs as the edge step of this tree makes them with no land: the edge table, the front stairs, the shell's rooms."""
    view = os.path.join(folder_of(name), "edges.view.json")
    for path in (edges_path(name), view):
        if os.path.exists(path):
            os.remove(path)
    godot(name, "edges.log", empty_of(name), EDGES, ["--map=%s" % os.path.abspath(map_folder), "--emit=%s" % edges_path(name), "--view=%s" % view])
    with open(view, encoding="utf-8") as handle:
        stairs = json.load(handle)["front_stairs"]
    with open(stairs_path(name), "w", encoding="utf-8") as handle:
        json.dump(stairs, handle, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
    with open(shell_path(name), "w", encoding="utf-8") as handle:
        json.dump(way_records.shell_members(edges_path(name), os.path.abspath(map_folder)), handle)


def make_reference(map_folder, name):
    out = reference_path(name)
    if os.path.exists(out):
        os.remove(out)
    make_inputs(map_folder, name)
    godot(name, "godot.log", land_of(name), PRODUCER, ["--map=%s" % os.path.abspath(map_folder), "--out=%s" % out, "--edges=%s" % edges_path(name),
                                                       "--shell-rooms=%s" % shell_path(name)])
    if not os.path.isfile(out):
        raise SystemExit("ways_parity: the producer wrote no %s" % out)
    return out


def read_reference(name):
    path = reference_path(name)
    if not os.path.isfile(path):
        raise SystemExit("ways_parity: no reference for %s: run `ref` first" % name)
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def text(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def rows_of(doc):
    """{section: {row key: row}} of a way records file: every end is a row of its rule's section ("ends RULE", the row "ROOM DIRECTION"),
    every side way a row of "sides", every other value a section of its own."""
    sections = {}
    for key, value in doc.items():
        if key == "ends":
            continue
        if key == "sides" and isinstance(value, dict):
            sections[key] = dict(value.get("rows", {}))
            for field, held in value.items():
                if field != "rows":
                    sections[key + "." + field] = held
            continue
        sections[key] = value
    return sections


def ends_of(doc):
    return {"%s %s" % (room, direction): end for room, own in doc.get("ends", {}).items() for direction, end in own.items()}


def compare_rows(mine, ref):
    fields, samples = {}, []
    for key in ref:
        if key not in mine or text(mine[key]) == text(ref[key]):
            continue
        a, b = mine[key], ref[key]
        if isinstance(a, dict) and isinstance(b, dict):
            for field in sorted(set(a) | set(b)):
                if text(a.get(field)) != text(b.get(field)):
                    fields[field] = fields.get(field, 0) + 1
                    if len(samples) < SAMPLES:
                        samples.append("%s.%s: %s against %s" % (key, field, text(a.get(field))[:60], text(b.get(field))[:60]))
        else:
            fields[""] = fields.get("", 0) + 1
            if len(samples) < SAMPLES:
                samples.append("%s: %s against %s" % (key, text(a)[:60], text(b)[:60]))
    missing = [key for key in ref if key not in mine]
    extra = [key for key in mine if key not in ref]
    if not fields and not missing and not extra:
        return {"state": "EQUAL", "rows": len(ref)}
    return {"state": "DIFFERENT", "rows": len(ref), "missing": len(missing), "extra": len(extra), "fields": fields,
            "samples": samples + ["missing %s" % key for key in missing[:SAMPLES]] + ["extra %s" % key for key in extra[:SAMPLES]]}


def compare_ends(ours, theirs):
    """The ends by the rule that placed them in the reference: a rule none of whose ends we hold is NOT PORTED, an end we hold that the
    reference has not is DIFFERENT under "ends (none)"."""
    mine, ref = ends_of(ours), ends_of(theirs)
    report = {}
    rules = sorted({str(end.get(RULE, "")) for end in ref.values()})
    for rule in rules:
        wanted = {key: end for key, end in ref.items() if str(end.get(RULE, "")) == rule}
        held = {key: mine[key] for key in wanted if key in mine}
        report["ends " + rule] = {"state": "NOT PORTED", "rows": len(wanted)} if not held else compare_rows(held, wanted)
    extra = [key for key in mine if key not in ref]
    if extra:
        report["ends (none)"] = {"state": "DIFFERENT", "rows": 0, "missing": 0, "extra": len(extra), "fields": {},
                                 "samples": ["extra %s" % key for key in extra[:SAMPLES]]}
    return report


def order_differs(ours, theirs):
    return list(ours) != list(theirs) and sorted(ours) == sorted(theirs)


def compare(ours, theirs):
    report = {}
    mine, ref = rows_of(ours), rows_of(theirs)
    for section in sorted(set(mine) | set(ref)):
        if section in NAMED_APART:
            report[section] = {"state": "NAMED APART", "detail": "%s against %s" % (text(mine.get(section)), text(ref.get(section)))}
        elif section not in mine:
            report[section] = {"state": "NOT PORTED"}
        elif section not in ref:
            report[section] = {"state": "DIFFERENT", "detail": "the reference has no such section"}
        elif isinstance(mine[section], dict) and isinstance(ref[section], dict):
            report[section] = compare_rows(mine[section], ref[section])
        elif text(mine[section]) == text(ref[section]):
            report[section] = {"state": "EQUAL"}
        else:
            report[section] = {"state": "DIFFERENT", "detail": "%s against %s" % (text(mine[section])[:80], text(ref[section])[:80])}
    if "ends" not in ours:
        report["ends"] = {"state": "NOT PORTED", "rows": len(ends_of(theirs))}
    else:
        report.update(compare_ends(ours, theirs))
        if order_differs(ours["ends"], theirs.get("ends", {})):
            report["ends order"] = {"state": "DIFFERENT", "detail": "the same rooms in another order"}
    return report


def say(report):
    for section, found in report.items():
        line = "%-28s %s" % (section, found["state"])
        if "rows" in found:
            line += "  %d rows" % found["rows"]
        if found.get("detail"):
            line += "  " + found["detail"]
        if found.get("missing") or found.get("extra"):
            line += "  missing %d, extra %d" % (found.get("missing", 0), found.get("extra", 0))
        if found.get("fields"):
            line += "  " + ", ".join("%s %d" % (field or "value", count) for field, count in sorted(found["fields"].items()))
        print(line)
        for sample in found.get("samples", ()):
            print("    " + sample)


def passes(report, whole):
    wanted = ("EQUAL", "NAMED APART") if whole else ("EQUAL", "NAMED APART", "NOT PORTED")
    return all(found["state"] in wanted for found in report.values())


LOCAL = (1.0, 0.5, -2.0)
OFFSETS = (0.3, 0.1, 1.7, 0.9)


def bits(numbers):
    return struct.pack("<%dd" % len(numbers), *numbers).hex()


def shape_values(anchor):
    """What tests/way_shape_parity_smoke.gd asks of one made-up anchor, each answer the bits of its numbers."""
    out = {"arrow_only": bits([1.0 if shape.arrow_only(anchor) else 0.0]), "size_of": bits(shape.size_of(anchor)),
           "footprint": bits(shape.footprint(anchor)), "hole": bits(shape.hole(anchor)), "mouth": bits(shape.mouth(anchor)),
           "point": bits(shape.point(anchor))}
    for direction in ("up", "down"):
        turn = shape.exit_turn(direction, anchor)
        out["exit_turn " + direction] = bits([turn])
        out["in_room " + direction] = bits(shape.in_room(direction, anchor, LOCAL))
        out["stairwell_rect " + direction] = bits(shape.stairwell_rect(direction, anchor))
        out["turned_rect " + direction] = bits(shape.turned_rect(shape.rect(OFFSETS), shape.point(anchor), turn))
    return out


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("what", choices=("ref", "compare", "shapes"))
    parser.add_argument("map")
    parser.add_argument("--name", default=None)
    parser.add_argument("--whole", action="store_true")
    a = parser.parse_args(argv)
    name = a.name or os.path.basename(os.path.normpath(a.map))
    if a.what == "shapes":
        with open(a.map, encoding="utf-8") as handle:
            print(json.dumps([shape_values(anchor) for anchor in json.load(handle)]))
        return 0
    if a.what == "ref":
        print(make_reference(a.map, name))
        return 0
    report = compare(ways.records(a.map, edges_path(name), stairs_path(name)), read_reference(name))
    say(report)
    return 0 if passes(report, a.whole) else 1


if __name__ == "__main__":
    sys.exit(main())
