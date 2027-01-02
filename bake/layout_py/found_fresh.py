"""Read-only freshness check for authored layers before a release bake (FEAT.605, ADR 0352): refuses to start a bake when
data/overlays/found.json or data/overlays/readings_sides.json is missing or stale relative to the committed inputs. found.json's
header stamps (the rules hash, `layers.rule_inputs`, `layers.layout_inputs`) and its `bake` section's stamp are compared with the
same fingerprints taken now of the code's rules and the shipped layers (current_stamps()). Never writes any file.

`--status` is the found tool's status: found.json's header and counts, whether it is fresh for the map (check_found()), and the
last found run's diff (.found/found.diff.json: its entries, the open ones by type, and whether it was made against this found.json).
readings_sides.json is not read then.

    python3 -m bake.layout_py.found_fresh [--map=MAP] [--found=FILE] [--sides=FILE]
    python3 -m bake.layout_py.found_fresh --status [--map=MAP] [--found=FILE] [--dir=.found]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys

from bake.inputs import readings_sides, spaces
from bake.layout_py import layout_found, map_catalogue, overlay_check, overlay_load, room_positions, rule_settings, space_rules_load
from bake.shared import found_layer, paths
from bake.shared.common import PROJECT

FOUND_PATH = found_layer.PATH
WORK_DIR = os.path.join(PROJECT, ".found")
SIDES_PATH = os.path.join(PROJECT, "data", "overlays", "readings_sides.json")
AUTHORING_DIRS = ("data/overlays", "tools/place_by_hand", "tools/found_gd")
AUTHORING_FILES = ("tools/found.gd", "bake/shared/found_facts.json", "data/model_doors.json", "data/cave_shell_pilot.json", "data/map", "data/house_kit/land_plots.json")
AUTHORING_MODULES = ("bake.layout_py.found_review", "bake.layout_py.found_fresh")


def authoring_paths():
    from bake.shared import manifest
    found = set(AUTHORING_DIRS) | set(AUTHORING_FILES)
    found.update(manifest.gd_files("tools/found.gd"))
    found.update(manifest.gd_data("tools/found.gd"))
    found.update(manifest.module_trigger_paths(*AUTHORING_MODULES))
    return sorted(found)


class StaleAuthoring(RuntimeError):
    pass


def current_stamps(map_path, project=PROJECT, layer_paths=None):
    """{"rules", "rule_inputs", "layout_inputs"}: the code's rules hash and the shipped layers' fingerprints now, as found.gd stamps them."""
    catalogue = map_catalogue.Catalogue(project)
    catalogue.load_map(map_path)
    data = overlay_load.load_files(catalogue, project, layers=layer_paths).props["data"]
    return {"rules": rule_settings.stamp(rule_settings.load_file(project), project),
            "rule_inputs": space_rules_load.fingerprint_of(data),
            "layout_inputs": room_positions.inputs_fingerprint(data)}


def format_error(found):
    """Why this code does not read the parsed found layer `found` by its header's format number, "" where it does."""
    header = found.get("found")
    form = header.get("format", layout_found.FORMAT) if isinstance(header, dict) else layout_found.FORMAT
    if overlay_check.finite_number(form) and int(form) <= layout_found.FORMAT:
        return ""
    return "Found layer format %s is newer than %d" % (form, layout_found.FORMAT)


def check_found(found_path, current):
    try:
        found = found_layer.load(found_path, part=found_layer.document)
    except (OSError, ValueError) as error:
        raise StaleAuthoring("cannot read %s (%s); run tools/found_refresh.sh" % (found_path, error))
    refused = format_error(found)
    if refused:
        raise StaleAuthoring("%s: %s; run tools/found_refresh.sh with this code, or bring the code up to date" % (found_path, refused))
    bake = spaces.found_read(found)["bake"]
    if not bake.get("spaces") and not bake.get("positions"):
        raise StaleAuthoring("%s has no `bake` section; run tools/found_refresh.sh" % found_path)
    stamps = found_layer.stamps(found)
    layers = dict(stamps.get("layers") or {})
    stamp = stamps["bake"]
    expected = layers.get("layout_inputs", "")
    if not stamp or stamp != expected:
        raise StaleAuthoring(
            "%s `bake` section is stale (stamped %r, header layout_inputs %r); run tools/found_refresh.sh"
            % (found_path, stamp, expected)
        )
    said = {"rules": str(stamps.get("rules", "")), "rule_inputs": str(layers.get("rule_inputs", "")), "layout_inputs": expected}
    moved = [name for name in ("rules", "rule_inputs", "layout_inputs") if said[name] != current[name]]
    if moved:
        raise StaleAuthoring(
            "%s was made from other inputs than the code's and the shipped layers' now (%s); run tools/found_refresh.sh"
            % (found_path, ", ".join("%s %r, now %r" % (name, said[name], current[name]) for name in moved))
        )
    if "land" in layers:
        raise StaleAuthoring("%s carries a `land` stamp (%r); refresh found.json without baked land" % (found_path, layers["land"]))
    placed = [sid for sid, entry in (found.get("spaces") or {}).items() if isinstance(entry, dict) and "placed" in entry]
    if placed:
        raise StaleAuthoring("%s carries %d placement answers (e.g. %s); refresh found.json without baked land" % (found_path, len(placed), placed[0]))
    return {"spaces": len(found.get("spaces") or {}), "layers": stamp}


def check_readings_sides(map_path, sides_path=SIDES_PATH):
    try:
        with open(sides_path, encoding="utf-8") as handle:
            shipped = json.load(handle).get("rooms")
    except (OSError, ValueError) as error:
        raise StaleAuthoring("cannot read %s (%s); run tools/readings_sides.py" % (sides_path, error))
    if not isinstance(shipped, dict):
        raise StaleAuthoring("%s holds no `rooms` object; run tools/readings_sides.py" % sides_path)
    built_raw, _report = readings_sides.build(map_path)
    built = json.loads(json.dumps(built_raw))
    added = sorted(set(built) - set(shipped))
    gone = sorted(set(shipped) - set(built))
    changed = sorted(k for k in set(built) & set(shipped) if built[k] != shipped[k])
    if added or gone or changed:
        sample = (added[:2] + gone[:2] + changed[:2])[:4]
        raise StaleAuthoring(
            "%s is stale (+%d -%d ~%d rooms, e.g. %s); run tools/readings_sides.py"
            % (sides_path, len(added), len(gone), len(changed), ", ".join(sample))
        )
    return {"rooms": len(shipped)}


def check(map_path=None, found_path=FOUND_PATH, sides_path=SIDES_PATH):
    resolved_map = map_path or paths.map_path()
    found_info = check_found(found_path, current_stamps(resolved_map))
    sides_info = check_readings_sides(resolved_map, sides_path)
    return {"found": found_info, "readings_sides": sides_info}


def counts_text(counts):
    """`{"a": 2, "b": 1}` as "a 2, b 1", the keys sorted; "none" for none."""
    return ", ".join("%s %s" % (name, counts[name]) for name in sorted(counts)) or "none"


def project_path(path):
    return os.path.join(PROJECT, path[len("res://"):]) if path.startswith("res://") else path


def file_md5(path):
    if not os.path.isfile(path):
        return ""
    with open(path, "rb") as handle:
        return hashlib.md5(handle.read()).hexdigest()


def stale_reason(found_path, work_dir):
    """Why the last run's diff no longer applies to `found_path`, or ""."""
    record_path = os.path.join(work_dir, "found.run.json")
    try:
        with open(record_path, encoding="utf-8") as handle:
            record = json.load(handle)
    except OSError:
        return "no record of the last run at %s: run again" % record_path
    except ValueError:
        return "the record of the last run does not read: run again"
    if not isinstance(record, dict):
        return "the record of the last run does not read: run again"
    against = project_path(str(record.get("found", "")))
    if os.path.realpath(against) != os.path.realpath(found_path):
        return "the last run was made against %s, not %s: run again" % (record.get("found", ""), found_path)
    if str(record.get("md5", "")) != file_md5(found_path):
        return "%s changed since the last run: run again" % found_path
    return ""


def diff_status(found_path, work_dir):
    diff_path = os.path.join(work_dir, "found.diff.json")
    if not os.path.isfile(diff_path):
        return "no run's diff at %s" % diff_path, 0
    try:
        with open(diff_path, encoding="utf-8") as handle:
            entries = json.load(handle)
    except ValueError:
        entries = None
    if not isinstance(entries, list):
        return "the last run's diff at %s does not read: run again" % diff_path, None
    entries = [entry for entry in entries if isinstance(entry, dict)]
    counts = {}
    for entry in entries:
        if "done" not in entry:
            counts[entry.get("type")] = counts.get(entry.get("type"), 0) + 1
    stale = stale_reason(found_path, work_dir)
    opened = sum(counts.values())
    return "the last run's diff: %d entries, %d open (%s)%s" % (len(entries), opened, counts_text(counts), "; " + stale if stale else ""), opened


def diff_line(found_path, work_dir):
    return diff_status(found_path, work_dir)[0]


def status(map_path, found_path=FOUND_PATH, work_dir=WORK_DIR, allow_open=True, layer_paths=None):
    """(exit code, lines): found.json's header and counts, fresh for `map_path` or why not (check_found()), the last run's diff.
    0 fresh; 1 missing, stale, or (with allow_open=False) open/unreadable diff entries."""
    lines = []
    code = 0
    try:
        found = found_layer.load(found_path, part=found_layer.document)
    except OSError:
        return 1, ["%s: none; run tools/found_refresh.sh" % found_path, diff_line(found_path, work_dir)]
    except ValueError as error:
        return 1, ["%s does not read (%s); run tools/found_refresh.sh" % (found_path, error)]
    top = found.get("found") or {}
    lines.append("%s: made %s by tool %s, steps %s; %d spaces, %d skies, %d retired, %d held" % (
        found_path, top.get("made", "?"), top.get("tool", "?"), top.get("steps", "?"), len(found.get("spaces") or {}),
        len((found.get("facts") or {}).get("sky") or {}), len(found.get("retired") or []), len(found.get("held") or {})))
    try:
        check_found(found_path, current_stamps(map_path, layer_paths=layer_paths))
        lines.append("against %s: fresh" % map_path)
    except StaleAuthoring as error:
        lines.append("against %s: stale: %s" % (map_path, error))
        code = 1
    line, opened = diff_status(found_path, work_dir)
    lines.append(line)
    if not allow_open and (opened is None or opened > 0):
        code = 1
    return code, lines


def main(argv=None):
    parser = argparse.ArgumentParser(description="Read-only freshness check for found.json and readings_sides.json before a release bake.")
    parser.add_argument("--map", default=None)
    parser.add_argument("--found", default=FOUND_PATH)
    parser.add_argument("--sides", default=SIDES_PATH)
    parser.add_argument("--layers", default=None)
    parser.add_argument("--status", action="store_true", help="the found tool's status: found.json's header, fresh or why not, the last run's diff")
    parser.add_argument("--no-open", action="store_true", help="with --status, exit 1 when the last run's diff holds open or unreadable entries")
    parser.add_argument("--authoring-paths", action="store_true", help="print the paths whose change triggers an authoring refresh, one a line")
    parser.add_argument("--dir", default=WORK_DIR, help="the found run's work folder (.found)")
    args = parser.parse_args(argv)
    if args.authoring_paths:
        print("\n".join(authoring_paths()))
        return 0
    if args.status:
        layer_paths = [p for p in args.layers.split(",") if p] if args.layers else None
        code, lines = status(args.map or paths.map_path(), args.found, args.dir, allow_open=not args.no_open, layer_paths=layer_paths)
        print("\n".join(lines))
        return code
    try:
        info = check(args.map, args.found, args.sides)
    except StaleAuthoring as error:
        print("found_fresh: %s" % error, file=sys.stderr)
        return 1
    print("found_fresh: ok (%d found spaces, %d readings_sides rooms)" % (info["found"]["spaces"], info["readings_sides"]["rooms"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
