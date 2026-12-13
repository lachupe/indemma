"""Read-only freshness check for authored layers before a release bake (FEAT.605, ADR 0352): refuses to start a bake when
data/overlays/found.json or data/overlays/readings_sides.json is missing or stale relative to the committed inputs. found.json's
header stamps (the rules hash, `layers.rule_inputs`, `layers.layout_inputs`) and its `bake` section's stamp are compared with the
same fingerprints taken now of the code's rules and the shipped layers (current_stamps()). Never writes any file.

    python3 -m bake.layout_py.found_fresh [--map=MAP] [--found=FILE] [--sides=FILE]
"""
from __future__ import annotations

import argparse
import json
import os
import sys

from bake.inputs import readings_sides, spaces
from bake.layout_py import map_catalogue, overlay_load, room_positions, rule_settings, space_rules_load
from bake.shared import paths
from bake.shared.common import PROJECT

FOUND_PATH = os.path.join(PROJECT, "data", "overlays", "found.json")
SIDES_PATH = os.path.join(PROJECT, "data", "overlays", "readings_sides.json")


class StaleAuthoring(RuntimeError):
    pass


def current_stamps(map_path, project=PROJECT):
    """{"rules", "rule_inputs", "layout_inputs"}: the code's rules hash and the shipped layers' fingerprints now, as found.gd stamps them."""
    catalogue = map_catalogue.Catalogue(project)
    catalogue.load_map(map_path)
    data = overlay_load.load_files(catalogue, project).props["data"]
    return {"rules": rule_settings.stamp(rule_settings.load_file(project), project),
            "rule_inputs": space_rules_load.fingerprint_of(data),
            "layout_inputs": room_positions.inputs_fingerprint(data)}


def check_found(found_path, current):
    try:
        with open(found_path, encoding="utf-8") as handle:
            found = json.load(handle)
    except (OSError, ValueError) as error:
        raise StaleAuthoring("cannot read %s (%s); run tools/found_refresh.sh" % (found_path, error))
    read = spaces.found_read(found)
    bake = read["bake"]
    if not bake.get("spaces") and not bake.get("positions"):
        raise StaleAuthoring("%s has no `bake` section; run tools/found_refresh.sh" % found_path)
    layers = dict(read["layers"])
    stamp = bake.get("layers", "")
    expected = layers.get("layout_inputs", "")
    if not stamp or stamp != expected:
        raise StaleAuthoring(
            "%s `bake` section is stale (stamped %r, header layout_inputs %r); run tools/found_refresh.sh"
            % (found_path, stamp, expected)
        )
    said = {"rules": str(read["rules"]), "rule_inputs": str(layers.get("rule_inputs", "")), "layout_inputs": expected}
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


def main(argv=None):
    parser = argparse.ArgumentParser(description="Read-only freshness check for found.json and readings_sides.json before a release bake.")
    parser.add_argument("--map", default=None)
    parser.add_argument("--found", default=FOUND_PATH)
    parser.add_argument("--sides", default=SIDES_PATH)
    args = parser.parse_args(argv)
    try:
        info = check(args.map, args.found, args.sides)
    except StaleAuthoring as error:
        print("found_fresh: %s" % error, file=sys.stderr)
        return 1
    print("found_fresh: ok (%d found spaces, %d readings_sides rooms)" % (info["found"]["spaces"], info["readings_sides"]["rooms"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
