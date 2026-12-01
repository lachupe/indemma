"""The package preflight's rules (FEAT.357; the user, 2026-11-25: "preflight ~30 s after the merge in land_package: cheap tests + every
map-bound file made from the landing's map"). tools/preflight.sh runs them; tools/land_package.sh runs that right after the found step,
before tools/land.sh and its bake, so a red that needs no bake costs a minute, not a bake and a resume (s1126a, 2026-11-26: after a
33-min bake its gate failed on test_house_walls and test_place_reading, neither of which reads a baked file).

    python3 tools/preflight.py modules [--why]      the preflight tier: the Python test modules it runs, one a line (--why: every module and its class)
    python3 tools/preflight.py map-bound [--map=PATH]   every map-bound file made from this map (exit 1 when one is not)

THE TIER is chosen by rule, not by a list (tests/test_preflight.py holds the rule):
  a tests/test_*.py module is in it when its code names committed data (data/..., tools/place_by_hand, docs/tasks), names no file the
  bake writes (bake/manifest.py OUTPUTS, RELEASE_COMMITS' readings_sides.json, PACK_EXTRAS, props.json.gz) and runs none of the gate or
  landing scripts (those test the machinery that is running, and the branch's own gate ran them). A module with a check of the baked world
  beside checks of committed files is split in two (tests/test_house_walls.py and tests/test_house_walls_baked.py).

MAP-BOUND FILES (made from one map; a new map needs each made again, COORDINATOR-TODO "The new map", 2026-11-25):
  stamped with the map's sha1: data/world/pandora_match.json, data/world/terrain_facts.json (the bake's own refusals, bake/knowledge.py
  and bake/readings.py, read the same field), data/world/relief.json (bake/knowledge.load_relief() itself: the map, bake.json's
  relief_with, every room a room of this map);
  keyed by room (every key a room of this map): data/door_reads.json, data/sides/barrier_words.json, data/overlays/readings_places.json;
  checked by a test of the tier: the place readings' restamp (test_place_reading), the props registry (test_props_registry), barrier
  words as the tool builds them (test_barrier_words), the readings_places layers (test_readings_places). `map-bound` fails when one of
  those modules has left the tier.
"""
import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths  # noqa: E402  (the repo root and the store's map)

ROOT = paths.ROOT
TESTS = os.path.join(ROOT, "tests")

# Committed data a module names: the hand layers, overlays, specs, tickets, readings.
DATA = re.compile(r"""data/|["']data["']|place_by_hand|docs/tasks|["']tasks["']""")
# The gate and landing machinery: a module that runs it tests the tools, not the package's data.
MACHINERY = ("quick_gate.sh", "land.sh", "land_package.sh", "run_all.sh", "godot_slot.sh", "py_tests.sh", "preflight.sh",
             "remote_gate", "handover_check", "worktree_setup")
STAMPED = (("data/world/pandora_match.json", ("map", "sha1"), "tools/pandora_match.py"),
           ("data/world/terrain_facts.json", ("map", "sha1"), "tools/terrain_facts.py --readings-everywhere"))
RELIEF = "data/world/relief.json"
KEYED = (("data/door_reads.json", "tools/readings_exits.py"),
         ("data/sides/barrier_words.json", "tools/barrier_words.py"),
         ("data/overlays/readings_places.json", "tools/readings_places.py"))
COVERED = (("the place readings' restamp", "test_place_reading.py"), ("the props registry", "test_props_registry.py"),
           ("barrier words", "test_barrier_words.py"), ("the readings_places layers", "test_readings_places.py"))


def baked_names():
    """The base names of every file the bake (or a release) writes: what a preflight module may not name."""
    from bake import manifest
    names = set(manifest.OUTPUTS) | {os.path.basename(p) for p in manifest.RELEASE_COMMITS if "found.json" not in p}
    names |= {n for extras in manifest.PACK_EXTRAS.values() for n in extras}
    names.add("props.json.gz")
    names.discard("store.json")   # data/store.json: the store's record, not a baked file a test reads
    return sorted(names)


def classify(source, names):
    """Why a module is in the tier or not: "preflight", "baked: NAME", "machinery: NAME" or "no data"."""
    baked = re.search(r"(?<![\w.])(%s)(?!\w)" % "|".join(re.escape(n) for n in names), source)
    if baked:
        return "baked: " + baked.group(1)
    machinery = next((m for m in MACHINERY if m in source), None)
    if machinery:
        return "machinery: " + machinery
    return "preflight" if DATA.search(source) else "no data"


def classes(folder=TESTS, names=None):
    names = baked_names() if names is None else names
    out = {}
    for name in sorted(os.listdir(folder)):
        if name.startswith("test_") and name.endswith(".py"):
            with open(os.path.join(folder, name), encoding="utf-8") as handle:
                out[name] = classify(handle.read(), names)
    return out


def modules(folder=TESTS, names=None):
    return [name for name, why in classes(folder, names).items() if why == "preflight"]


def field(data, path):
    for key in path:
        data = data.get(key) if isinstance(data, dict) else None
    return data


def map_bound(map_path, root=ROOT, tier=None):
    """[(file, problem)] for every map-bound file not made from `map_path`; [] when all are."""
    from bake import keys as room_keys
    from bake import knowledge, pandora_match
    from bake.common import sha1_of
    problems = []
    sha1 = sha1_of(map_path)

    def load(rel):
        try:
            with open(os.path.join(root, rel), encoding="utf-8") as handle:
                return json.load(handle)
        except (OSError, ValueError) as error:
            problems.append((rel, "cannot be read: %s" % error))
            return None

    for rel, path, tool in STAMPED:
        data = load(rel)
        if data is not None and field(data, path) != sha1:
            problems.append((rel, "made from map sha1 %s, not this map's %s: run %s again" % (str(field(data, path))[:12], sha1[:12], tool)))
    keys = room_keys.overlay_keys(pandora_match.load_mmapper(map_path), room_keys.file_hash(map_path, "sha256"))
    id_of = {key: i for i, key in keys.items()}
    relief, recipe = load(RELIEF), load("data/world/bake.json")
    if relief is not None and recipe is not None:
        area = relief.get("area")
        try:
            knowledge.load_relief(os.path.join(root, RELIEF), area, sha1, id_of, knowledge.layer_settings(recipe, area)["relief_with"])
        except SystemExit as refusal:   # the bake's own refusal, said here minutes before the bake would
            problems.append((RELIEF, str(refusal.code)))
    for rel, tool in KEYED:
        data = load(rel)
        if data is None:
            continue
        lost = sorted(key for key in (data.get("rooms") or {}) if key not in id_of)
        if lost:
            problems.append((rel, "%d room keys not of this map (%s%s): run %s again" % (
                len(lost), ", ".join(lost[:4]), " ..." if len(lost) > 4 else "", tool)))
    tier = set(modules() if tier is None else tier)
    for what, module in COVERED:
        if module not in tier:
            problems.append((module, "checks %s but is not in the preflight tier any more (tools/preflight.py modules --why)" % what))
    return problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    listing = sub.add_parser("modules")
    listing.add_argument("--why", action="store_true")
    bound = sub.add_parser("map-bound")
    bound.add_argument("--map", default="")
    args = parser.parse_args(argv)
    if args.command == "modules":
        for name, why in classes().items():
            if args.why:
                print("%-44s %s" % (name, why))
            elif why == "preflight":
                print(name)
        return 0
    map_path = args.map or paths.map_path()
    if not os.path.isfile(map_path):
        print("map-bound: no map at %s" % map_path)
        return 1
    problems = map_bound(map_path)
    for rel, problem in problems:
        print("map-bound: STALE %s: %s" % (rel, problem))
    count = len(STAMPED) + 1 + len(KEYED) + len(COVERED)
    print("map-bound: %s (%d checks against %s)" % ("ok" if not problems else "%d not made from this map" % len(problems), count,
                                                    os.path.basename(map_path)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
