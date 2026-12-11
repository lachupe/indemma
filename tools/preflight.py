"""The package preflight's rules (FEAT.357; the user, 2026-11-25: "preflight ~30 s after the merge in land_package: cheap tests + every
map-bound file made from the landing's map"). tools/preflight.sh runs them; tools/land_package.sh runs that right after the found step,
before tools/land.sh and its bake, so a red that needs no bake costs a minute, not a bake and a resume (s1126a, 2026-11-26: after a
33-min bake its gate failed on test_house_walls and test_place_reading, neither of which reads a baked file).

    python3 tools/preflight.py modules [--why]      the preflight tier: the Python test modules it runs, one a line (--why: every module and its class)
    python3 tools/preflight.py map-bound [--map=PATH]   every map-bound file made from this map (exit 1 when one is not)
    python3 tools/preflight.py map-lineage [--map=PATH]   refuse a map of another lineage before a bake
    python3 tools/preflight.py sides [--map=PATH] [--world=DIR] [--scratch=DIR]   the side rules with this tree's code on the shipped world
                                                       (exit 0 hold, 1 red, 2 not run)
    python3 tools/preflight.py sides-save [DIR]          keep DIR's bake-only files for the probe (release.sh, after its verify)

THE TIER is chosen by rule, not by a list (tests/test_preflight.py holds the rule):
  a tests/test_*.py module is in it when its code names committed data (data/..., tools/place_by_hand, docs/tasks), names no file the
  bake writes (bake/shared/manifest.py OUTPUTS, RELEASE_COMMITS' readings_sides.json, PACK_EXTRAS, props.json.gz) and runs none of the gate or
  landing scripts (those test the machinery that is running, and the branch's own gate ran them). A module with a check of the baked world
  beside checks of committed files is split in two (tests/test_house_walls.py and tests/test_house_walls_baked.py).

MAP-BOUND FILES (made from one map; a new map needs each made again, COORDINATOR-TODO "The new map", 2026-11-25):
  stamped with the map's sha1: data/world/pandora_match.json, data/world/terrain_facts.json (the bake's own refusals, bake/land/knowledge.py
  and bake/land/readings.py, read the same field), data/world/relief.json (bake/knowledge.load_relief() itself: the map, bake.json's
  relief_with, every room a room of this map);
  keyed by room (every key a room of this map): data/door_reads.json, data/sides/barrier_words.json, data/overlays/readings_places.json;
  checked by a test of the tier: the place readings' restamp (test_place_reading), the props registry (test_props_registry), barrier
  words as the tool builds them (test_barrier_words), the readings_places layers (test_readings_places). `map-bound` fails when one of
  those modules has left the tier.
"""
import argparse
import glob
import gzip
import json
import os
import re
import shutil
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402  (the repo root and the store's map)
from bake.shared import map_seed  # noqa: E402

ROOT = paths.ROOT
TESTS = os.path.join(ROOT, "tests")

# Committed data a module names: the hand layers, overlays, specs, tickets, readings.
DATA = re.compile(r"""data/|["']data["']|place_by_hand|docs/tasks|["']tasks["']""")
# The gate and landing machinery: a module that runs it tests the tools, not the package's data.
MACHINERY = ("quick_gate.sh", "land.sh", "land_package.sh", "run_all.sh", "godot_slot.sh", "py_tests.sh", "preflight.sh",
             "remote_gate", "handover_check", "worktree_setup")
STAMPED = (("data/world/pandora_match.json", ("map", "sha1"), "tools/pandora_match.py"),
           ("data/world/terrain_facts.json", ("map", "sha1"), "python3 -m bake.facts.terrain_facts --all"))
RELIEF = "data/world/relief.json"
KEYED = (("data/door_reads.json", "tools/readings_exits.py"),
         ("data/sides/barrier_words.json", "tools/barrier_words.py"),
         ("data/overlays/readings_places.json", "tools/readings_places.py"))
COVERED = (("the place readings' restamp", "test_place_reading.py"), ("the props registry", "test_props_registry.py"),
           ("barrier words", "test_barrier_words.py"), ("the readings_places layers", "test_readings_places.py"))


def baked_names():
    """The base names of every file the bake (or a release) writes: what a preflight module may not name."""
    from bake.shared import manifest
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
    from bake.shared import keys as room_keys
    try:
        room_keys.require_map_lineage(map_path, os.path.join(root, room_keys.LINEAGE_PATH))
    except SystemExit as refusal:
        return [(room_keys.LINEAGE_PATH, str(refusal.code))]
    from bake.land import knowledge
    from bake.inputs import pandora_match
    from bake.shared.common import sha1_of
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
    mm = pandora_match.load_mmapper(map_path)
    keys = room_keys.overlay_keys(mm)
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


# The side rules on the shipped world (Fable's exits3 review R4 (b), 2026-12-04): exits3's first attempt failed T10 (90 doubled sides) 33
# minutes in, in the bake's side stage; the stage's own path (bake/side_pieces.stage(), the bake's extras() runs it) with the package's code on
# the world data/world holds (the kept release's) says the same in about three minutes. A rule failure is a red before the bake. Rest risk:
# a branch that changes the land itself (stage 1 and the planes) can still fail only in the bake, on land this probe has not got.
# The release verify's other rules (bake/tools/verify.py verify_fine()) are not run here: they read the check-only files (rock.bin, corridors.bin)
# that the planes stage rewrites and neither the store's pack nor the keep holds as the release's verify read them.


NOT_RUN = 2      # sides_probe(): the probe could not run (preflight.sh says SIDES PROBE NOT RUN on its last line)
LAYOUT = 3
SIDES_KEYS = 2   # the bake keys whose bake-only files the probe keeps (<storage>/preflight-sides/<key>/)


def sides_store():
    """The probe's own copies of the bake-only files, by manifest key: <storage>/preflight-sides/ (release.sh writes the newest after its
    verify, `preflight.py sides-save`; a release keep is a folder the next bake rewrites, so the probe cannot rely on it)."""
    from bake.shared import paths as store_paths
    return os.path.join(store_paths.storage(), "preflight-sides")


def bake_only(record):
    """The outputs of manifest `record` that are in neither the store's world pack nor git (manifest.OUTPUTS "bake"), but the check-only
    ones (rock.bin, corridors.bin, far_rivers.bin: no input of the side stage): sides.json, side_land.json, side_kinds.json, masses.json, ..."""
    from bake.shared import manifest
    return sorted(n for n in (record.get("outputs") or {}) if manifest.OUTPUTS.get(n, ("", False))[0] == "bake"
                  and n not in manifest.CHECK_ONLY)


def _sha(path):
    import hashlib
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def _keep_sides(key, folder, names, store):
    """Copies `names` from `folder` into the store's folder of bake `key`, then keeps only the newest SIDES_KEYS keys."""
    target = os.path.join(store, key)
    os.makedirs(target, exist_ok=True)
    for name in names:
        shutil.copy2(os.path.join(folder, name), os.path.join(target, name + ".part"))
        os.replace(os.path.join(target, name + ".part"), os.path.join(target, name))
    os.utime(target)
    folders = sorted((f for f in glob.glob(os.path.join(store, "*")) if os.path.isdir(f)), key=os.path.getmtime, reverse=True)
    for old in folders[SIDES_KEYS:]:
        shutil.rmtree(old, ignore_errors=True)


def save_sides(world, store=None):
    """release.sh after a verified release (and kept_world() when it completed a world from a keep): the bake-only files of `world`'s bake
    that `world` holds with the recorded bytes, into the store's folder of its key. Returns how many."""
    from bake import needs
    record = needs.record(world) or {}
    outputs = record.get("outputs") or {}
    names = [n for n in bake_only(record) if os.path.isfile(os.path.join(world, n)) and _sha(os.path.join(world, n)) == outputs[n]["sha256"]]
    if record.get("key") and names:
        _keep_sides(record["key"], world, names, store or sides_store())
    return len(names)


def kept_world(world, out, store=None):
    """Copies the world `world` holds into `out`, with every output its manifest records that it lacks (the bake-only files: sides.json,
    side_land.json, side_kinds.json, ...; not in the store's pack) taken from the probe's own store (sides_store(), `store`) where a file
    has the recorded sha256. Returns the outputs still missing."""
    from bake import needs
    shutil.copytree(world, out, ignore=shutil.ignore_patterns("*.before-pull", "*.part"))
    record = needs.record(world) or {}
    store = store or sides_store()
    missing = sorted(n for n in record.get("outputs", {}) if not os.path.exists(os.path.join(out, n)))
    folder = os.path.join(store, record["key"]) if missing and record.get("key") else None
    left = []
    for name in missing:
        want = (record["outputs"].get(name) or {}).get("sha256")
        path = os.path.join(folder, name) if folder else ""
        if want and os.path.isfile(path) and _sha(path) == want:
            shutil.copy2(path, os.path.join(out, name))
        else:
            left.append(name)
    return left


def world_named(folder, record):
    """What the probe ran on: "the release KEY" when `folder` holds every output the side stage reads as the manifest records it, else
    "data/world as the failed bake left it (N files not the manifest's)" (a resume after a late failure: no bake's world)."""
    from bake.shared import manifest
    outputs = {n: e for n, e in (record.get("outputs") or {}).items() if n not in manifest.CHECK_ONLY}
    off = manifest.outputs_off(folder, outputs)
    if not off:
        return "the release %s" % str(record.get("key"))[:12]
    return "data/world as the failed bake left it (%d files not the manifest's: %s)" % (len(off), ", ".join(off[:4]))


def side_rules(map_path, folder, overlays=None):
    """(rule failures {rule: count}, frame failures, the stage's report) of bake/side_pieces.stage() over the world folder `folder` (a
    kept_world() copy: the stage writes the frames' land into it)."""
    from bake.cave_shell import shell_members
    from bake.shared.store import store_path
    from bake.side_pieces import side_frames
    from bake.side_pieces import side_pieces
    shell = shell_members.read(store_path())
    result, framed, text = side_pieces.stage(map_path, folder, overlays or os.path.join(ROOT, "data", "overlays"), shell)
    failures = {rule: len(rows) for rule, rows in result["failures"].items() if rows}
    return failures, len(side_frames.failures(framed)), text


def edge_schema(world):
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        return json.load(handle).get("schema")


def layout_changes(world, record):
    from bake.edges import edge_pieces
    from bake.shared import manifest
    held = set(record.get("outputs") or {})
    changes = ["%s (this code's bake writes it)" % name for name in sorted(manifest.OUTPUTS)
               if name not in held and name != "manifest.json" and name not in manifest.CHECK_ONLY]
    schema = edge_schema(world)
    if schema != edge_pieces.SCHEMA:
        changes.append("edges.json.gz of schema %r (this code's edge stage writes %d)" % (schema, edge_pieces.SCHEMA))
    return changes


def sides_probe(map_path, world, scratch):
    """Prints the probe's lines; 0 when the side rules hold, 1 when one fails (or the stage stops), NOT_RUN when it could not run (a line
    `sides: NOT RUN: why`)."""
    began = time.time()
    copy = os.path.join(scratch, "world")
    left = kept_world(world, copy)
    from bake import needs
    from bake.shared import manifest
    needed = sorted(set(left) - manifest.CHECK_ONLY)      # the check-only files (rock.bin, corridors.bin) are no input of the side stage
    if needed:
        print("sides: NOT RUN: the world lacks %s (%s does not hold the recorded bytes)" % (", ".join(needed), sides_store()))
        return NOT_RUN
    changes = layout_changes(copy, needs.record(world) or {})
    if changes:
        print("sides: LAYOUT CHANGED: the kept world predates %s; the side rules run in the bake, on the world it lays out" % "; ".join(changes))
        return LAYOUT
    if left:
        print("sides: note: %d check-only outputs not in the world nor the keep (the side stage reads none): %s" % (len(left), ", ".join(left)))
    named = world_named(copy, needs.record(world) or {})
    try:
        failures, frames, text = side_rules(map_path, copy)
    except Exception:   # noqa: BLE001  (the bake's side stage would stop on it too: a red, with its traceback)
        import traceback
        print("sides: FAILED: the side stage stopped with this code on %s:" % named)
        for line in traceback.format_exc().splitlines()[-8:]:
            print("sides:   " + line)
        return 1
    took = time.time() - began
    if failures or frames:
        with open(os.path.join(scratch, "side-report.txt"), "w", encoding="utf-8") as handle:
            handle.write(text)
        print("sides: FAILED: %s, %d in frames on %s (the bake's side stage would stop; %s)" % (
            ", ".join("%s %d" % kv for kv in sorted(failures.items())) or "no rule", frames, named, os.path.join(scratch, "side-report.txt")))
        for line in text.splitlines():
            if re.match(r"\s*T\d+ failures: [1-9]", line):
                print("sides:   " + line.strip()[:240])
    else:
        print("sides: T0-T10 hold with this code on %s (%.0f s)" % (named, took))
    return 1 if failures or frames else 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    listing = sub.add_parser("modules")
    listing.add_argument("--why", action="store_true")
    bound = sub.add_parser("map-bound")
    bound.add_argument("--map", default="")
    lineage = sub.add_parser("map-lineage")
    lineage.add_argument("--map", default="")
    sides = sub.add_parser("sides")
    sides.add_argument("--map", default="")
    sides.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    sides.add_argument("--scratch", default="")
    saving = sub.add_parser("sides-save")
    saving.add_argument("world", nargs="?", default=os.path.join(ROOT, "data", "world"))
    args = parser.parse_args(argv)
    if args.command == "sides-save":
        print("sides-save: %d bake-only files of %s kept in %s" % (save_sides(args.world), args.world, sides_store()))
        return 0
    if args.command == "modules":
        for name, why in classes().items():
            if args.why:
                print("%-44s %s" % (name, why))
            elif why == "preflight":
                print(name)
        return 0
    map_path = args.map or paths.map_path()
    if not map_seed.is_seed(map_path):
        print("%s: no map at %s" % (args.command, map_path))
        return 1
    if args.command == "map-lineage":
        from bake.shared import keys
        keys.require_map_lineage(map_path)
        return 0
    if args.command == "sides":
        if not os.path.isfile(os.path.join(args.world, "side_pieces.bin")):
            print("sides: NOT RUN: %s holds no baked world (no side_pieces.bin): run tools/sync_checkout.sh" % args.world)
            return NOT_RUN
        scratch = args.scratch or tempfile.mkdtemp(prefix="indemma-sides-probe-")
        os.makedirs(scratch, exist_ok=True)
        try:
            return sides_probe(map_path, args.world, scratch)
        finally:
            shutil.rmtree(os.path.join(scratch, "world"), ignore_errors=True)
    problems = map_bound(map_path)
    for rel, problem in problems:
        print("map-bound: STALE %s: %s" % (rel, problem))
    count = len(STAMPED) + 1 + len(KEYED) + len(COVERED)
    print("map-bound: %s (%d checks against %s)" % ("ok" if not problems else "%d not made from this map" % len(problems), count,
                                                    os.path.basename(map_path)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
