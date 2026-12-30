"""The package preflight's rules (FEAT.357; the user, 2026-11-25: "preflight ~30 s after the merge in land_package: cheap tests + every
map-bound file made from the landing's map"). tools/preflight.sh runs them; tools/land_package.sh runs that right after the found step,
before tools/land.sh and its bake, so a red that needs no bake costs a minute, not a bake and a resume (s1126a, 2026-11-26: after a
33-min bake its gate failed on test_house_walls and test_place_reading, neither of which reads a baked file).

    python3 tools/preflight.py modules [--why] [--bake]      the preflight tier: the Python test modules it runs, one a line (--why: every module
                                                       and its class; --bake: a bake follows, every module that needs no baked world)
    python3 tools/preflight.py concerned [--bake] FILE ...   the modules of the tier that a change of these files concerns: a changed module, and
                                                       one that imports or names a changed file (an early look; what it leaves out is owed)
    python3 tools/preflight.py map-bound [--map=PATH]   every map-bound file made from this map (exit 1 when one is not)
    python3 tools/preflight.py map-lineage [--map=PATH]   refuse a map of another lineage before a bake
    python3 tools/preflight.py sides [--map=PATH] [--world=DIR] [--scratch=DIR]   the side rules with this tree's code on the shipped world
                                                       (exit 0 hold, 1 red, 2 not run)
    python3 tools/preflight.py checks [--map=PATH] [--world=DIR] [--scratch=DIR]   the bake's checks with this tree's code on the shipped world
                                                       (exit 0 hold, 1 red, 2 not run, 3 layout changed)
    python3 tools/preflight.py sides-save [DIR]          keep DIR's bake-only files for the probe (release.sh, after its verify)

THE TIER is chosen by rule, not by a list (tests/test_preflight.py holds the rule):
  A module declaring # reads: world waits for the baked world. A fixture or full audit that mentions data but tests the
  machinery can declare # preflight: change-only. The ordinary change picker and verifier still apply.
  Otherwise a tests/test_*.py module is in it when its code names committed data (data/..., tools/place_by_hand, docs/tasks), names no file the
  bake writes (bake/shared/manifest.py OUTPUTS, RELEASE_COMMITS' readings_sides.json, PACK_EXTRAS) and runs none of the gate or
  landing scripts (those test the machinery that is running, and the branch's own gate ran them). A module with a check of the baked world
  beside checks of committed files is split in two (tests/test_house_walls.py and tests/test_house_walls_baked.py).

  When a bake follows, the tier is every module that neither declares # reads: world nor tests the machinery (--bake): minutes beside a
  bake of an hour, which a red test of the code it runs would otherwise waste.

MAP-BOUND FILES (made from one map; a new map needs each made again, COORDINATOR-TODO "The new map", 2026-11-25):
  the area masks (pieces) and the terrain facts are the release's steps 1m and 1t, made from the map in every bake, and the relief reading
  is step 1r's; checked here: data/world/relief.json against this map as step 1r checks it (knowledge.relief_area_problem() and relief_problem(): its area one of pandora_areas.json's,
  bake.json's relief_with, every room it read a room of this map, read at its cell with its name and terrain);
  keyed by room (every key a room of this map): data/door_reads.json, data/sides/barrier_words.json, data/overlays/readings_places.json;
  checked by a test of the tier: the props registry (test_props_registry), barrier
  words as the tool builds them (test_barrier_words), the readings_places layers (test_readings_places). `map-bound` fails when one of
  those modules has left the tier.
"""
import argparse
import ast
import contextlib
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

DATA = re.compile(r"""data/|["']data["']|place_by_hand|docs/tasks|["']tasks["']""")
MACHINERY = ("quick_gate.sh", "land.sh", "land_package.sh", "run_all.sh", "godot_slot.sh", "py_tests.sh", "preflight.sh",
             "remote_gate", "handover_check", "worktree_setup")
RELIEF = "data/world/relief.json"
AREAS = "data/world/pandora_areas.json"
KEYED = (("data/door_reads.json", "tools/readings_exits.py"),
         ("data/sides/barrier_words.json", "tools/barrier_words.py"),
         ("data/overlays/readings_places.json", "tools/readings_places.py"))
COVERED = (("the props registry", "test_props_registry.py"),
           ("barrier words", "test_barrier_words.py"), ("the readings_places layers", "test_readings_places.py"))


def baked_names():
    """The base names of every file the bake (or a release) writes: what a preflight module may not name."""
    from bake.shared import found_layer, manifest
    names = set(manifest.OUTPUTS) | {os.path.basename(p) for p in manifest.RELEASE_COMMITS if p != found_layer.REL}
    names |= {n for extras in manifest.PACK_EXTRAS.values() for n in extras}
    names.discard("store.json")
    return sorted(names)


def classify(source, names):
    if "# reads: world" in source.splitlines():
        return "baked: declared"
    if "# preflight: change-only" in source.splitlines():
        return "change-only"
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


def declared_in_vain(folder=TESTS, names=None):
    """The modules that say they read the baked world and name nothing of it: they would wait for a bake they do not need."""
    named = re.compile(r"""(?<![\w.])(%s)(?!\w)|data/world|["']world["']|MUME_WORLD""" % "|".join(re.escape(n) for n in (baked_names() if names is None else names)))
    found = []
    for name, why in classes(folder, names).items():
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            if why == "baked: declared" and not named.search(handle.read()):
                found.append(name)
    return found


def modules(folder=TESTS, names=None, bake=False):
    waits = ("baked: declared", "change-only", "machinery")
    return [name for name, why in classes(folder, names).items() if (not why.startswith(waits) if bake else why == "preflight")]


def map_bound(map_path, root=ROOT, tier=None):
    """[(file, problem)] for every map-bound file not made from `map_path`; [] when all are."""
    from bake.shared import keys as room_keys
    try:
        room_keys.require_map_lineage(map_path, os.path.join(root, room_keys.LINEAGE_PATH))
    except SystemExit as refusal:
        return [(room_keys.LINEAGE_PATH, str(refusal.code))]
    from bake.land import knowledge
    from bake.inputs import pandora_survey
    problems = []

    def load(rel):
        try:
            with open(os.path.join(root, rel), encoding="utf-8") as handle:
                return json.load(handle)
        except (OSError, ValueError) as error:
            problems.append((rel, "cannot be read: %s" % error))
            return None

    mm = pandora_survey.load_mmapper(map_path)
    keys = room_keys.overlay_keys(mm)
    id_of = {key: i for i, key in keys.items()}
    relief, recipe, areas = load(RELIEF), load("data/world/bake.json"), load(AREAS)
    if relief is not None and recipe is not None and areas is not None:
        area = relief.get("area")
        problem = (knowledge.relief_area_problem(relief, RELIEF, [config["name"] for config in areas.get("areas", [])], AREAS)
                   or knowledge.relief_problem(relief, RELIEF, area, {key: mm[i] for key, i in id_of.items()}, knowledge.layer_settings(recipe, area)["relief_with"]))
        if problem:
            problems.append((RELIEF, problem))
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


NOT_RUN = 2
LAYOUT = 3
SIDES_KEYS = 2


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
    shutil.copytree(world, out, copy_function=shutil.copyfile, ignore=shutil.ignore_patterns("*.before-pull", "*.part"))
    record = needs.record(world) or {}
    store = store or sides_store()
    missing = sorted(n for n in record.get("outputs", {}) if not os.path.exists(os.path.join(out, n)))
    folder = os.path.join(store, record["key"]) if missing and record.get("key") else None
    left = []
    for name in missing:
        want = (record["outputs"].get(name) or {}).get("sha256")
        path = os.path.join(folder, name) if folder else ""
        if want and os.path.isfile(path) and _sha(path) == want:
            shutil.copyfile(path, os.path.join(out, name))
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
    from bake.side_pieces import side_frames
    from bake.side_pieces import side_pieces
    with gzip.open(os.path.join(folder, "rooms.json.gz"), "rt", encoding="utf-8") as handle:
        facts = json.load(handle)["rooms"]
    shell = shell_members.shell_record(os.path.join(folder, "edges.json.gz"), map_path)
    result, framed, text = side_pieces.stage(map_path, folder, overlays or os.path.join(ROOT, "data", "overlays"), shell, facts=facts)
    failures = {rule: len(rows) for rule, rows in result["failures"].items() if rows}
    return failures, len(side_frames.failures(framed)), text


def edge_schema(world):
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        return json.load(handle).get("schema")


def side_schema(world):
    with open(os.path.join(world, "sides.json"), encoding="utf-8") as handle:
        return json.load(handle).get("schema")


def layout_changes(world, record):
    from bake.edges import edge_pieces
    from bake.side_pieces import side_compose
    from bake.shared import manifest
    held = set(record.get("outputs") or {})
    changes = ["%s (this code's bake writes it)" % name for name in sorted(manifest.OUTPUTS)
               if name not in held and name != "manifest.json" and name not in manifest.CHECK_ONLY]
    schema = edge_schema(world)
    if schema != edge_pieces.SCHEMA:
        changes.append("edges.json.gz of schema %r (this code's edge stage writes %d)" % (schema, edge_pieces.SCHEMA))
    plan = side_schema(world)
    if plan != side_compose.SCHEMA:
        changes.append("sides.json of schema %r (this code's side plan writes %d)" % (plan, side_compose.SCHEMA))
    return changes


def checked_changes(world):
    """layout_changes() of the files the bake's checks read and its side stage does not."""
    from bake.side_pieces import side_pieces_file
    from bake.shared import paths as store_paths
    from bake.ways import way_records
    changes = []
    pieces = os.path.join(world, "side_pieces.bin")
    if os.path.exists(pieces):
        schema = side_pieces_file.read_header(pieces).get("schema")
        if schema != side_pieces_file.SCHEMA:
            changes.append("side_pieces.bin of schema %r (this code's side stage writes %d)" % (schema, side_pieces_file.SCHEMA))
    ways = way_records.path_in(world)
    if os.path.exists(ways):
        schema = store_paths.read_json(ways).get("schema")
        if schema != way_records.SCHEMA:
            changes.append("%s of schema %r (this code's way steps write %d)" % (way_records.NAME, schema, way_records.SCHEMA))
    return changes


KIT_FILES = ("file", "drawn", "arch")


def renew_kits(world, table=None):
    """Writes this code's kit table into the probe's copy of edges.json.gz, and into each way's record the kit file that table gives its
    piece, as the bake's edge stage writes both: the kept world's names are the table's of its own bake, and T11 judges by this code's.
    Returns (kits whose row differs, files renewed); a copy that holds this code's table is left as it is."""
    from bake.edges import kit_face, step
    from bake.room_rules import wall_kits
    from bake.shared.gzip_io import gzip_writer
    path = os.path.join(world, "edges.json.gz")
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    now = json.loads(json.dumps(table if table is not None else step.kit_table()))
    was = doc.get("kit_table") or {}
    differ = sorted(kit for kit in set(now) | set(was) if now.get(kit) != was.get(kit))
    if not differ:
        return 0, 0

    def named(own):
        return kit_face.model_file(wall_kits.kit_path(own))

    moved = {}
    for kit in differ:
        fresh = (now.get(kit) or {}).get("files", {})
        for piece, own in (was.get(kit) or {}).get("files", {}).items():
            if fresh.get(piece, own) != own:
                moved[(kit, piece, named(own))] = named(fresh[piece])
    renewed, waiting = 0, [doc["edges"]]
    while waiting:
        held = waiting.pop()
        if isinstance(held, dict):
            for key in KIT_FILES:
                if isinstance(held.get(key), str):
                    file = moved.get((held.get("kit"), held.get("of") or held.get("piece"), held[key]))
                    if file:
                        held[key] = file
                        renewed += 1
            waiting.extend(held.values())
        elif isinstance(held, list):
            waiting.extend(held)
    doc["kit_table"] = now
    with gzip_writer(path, "wt", compresslevel=1) as handle:
        json.dump(doc, handle)
    return len(differ), renewed


def probe_copy(part, rules, world, scratch):
    """(the probe's copy of `world` under `scratch`, the check-only outputs it lacks, 0), or NOT_RUN or LAYOUT for the 0 after the line
    `PART: NOT RUN: why` or `PART: LAYOUT CHANGED: ...`: the kept world cannot be asked."""
    copy = os.path.join(scratch, "world")
    left = kept_world(world, copy)
    from bake import needs
    from bake.shared import manifest
    needed = sorted(set(left) - manifest.CHECK_ONLY)
    if needed:
        print("%s: NOT RUN: the world lacks %s (%s does not hold the recorded bytes)" % (part, ", ".join(needed), sides_store()))
        return copy, left, NOT_RUN
    changes = layout_changes(copy, needs.record(world) or {}) + (checked_changes(copy) if part == "checks" else [])
    if changes:
        print("%s: LAYOUT CHANGED: the kept world predates %s; %s run in the bake, on the world it lays out" % (part, "; ".join(changes), rules))
        return copy, left, LAYOUT
    return copy, left, 0


def checks_probe(map_path, world, scratch):
    """Prints the probe's lines; 0 when the bake's checks hold on the shipped world, 1 when one fails (or the verify stops), NOT_RUN and
    LAYOUT as probe_copy(). The verify's own output goes to SCRATCH/check-report.txt; its piece store is SCRATCH's, never the checkout's."""
    began = time.time()
    copy, left, code = probe_copy("checks", "the bake checks", world, scratch)
    if code:
        return code
    from bake import needs
    from bake.shared import paths as store_paths
    from bake.verification import shipped_checks
    record = needs.record(world) or {}
    named = world_named(copy, record)
    report = os.path.join(scratch, "check-report.txt")
    held_environment = dict(os.environ)
    os.environ.update({store_paths.STORE_ENV: os.path.join(scratch, "store.sqlite"), "MUME_MAP": map_path})
    try:
        renew_kits(copy)
        with open(report, "w", encoding="utf-8") as handle, contextlib.redirect_stdout(handle):
            held, red, unjudged, excused = shipped_checks.judge(copy, left, shipped_checks.moved_inputs(record, map_path))
    except Exception:   # noqa: BLE001  (the bake's verify would stop on it too: a red, with its traceback)
        import traceback
        print("checks: FAILED: the verify stopped with this code on %s:" % named)
        for line in traceback.format_exc().splitlines()[-8:]:
            print("checks:   " + line)
        return 1
    finally:
        os.environ.clear()
        os.environ.update(held_environment)
    reasons = {}
    for name, why in unjudged.items():
        reasons.setdefault(why, []).append(name)
    for why, names in reasons.items():
        print("checks: note: not judged: %s: %s" % (", ".join(names), why))
    for name, (why, line) in excused.items():
        print("checks: WARN: red but excused: %s: %s: %s" % (name, why, line[:240]))
    if red:
        print("checks: FAILED: %s with this code on %s (the bake's verify would stop; %s)" % (", ".join(red), named, report))
        for name, lines in red.items():
            for line in lines:
                print("checks:   %s: %s" % (name, line[:240]))
        return 1
    if not held:
        print("checks: LAYOUT CHANGED: no check can be judged on the kept world; the bake checks run in the bake")
        return LAYOUT
    print("checks: %d checks hold with this code on %s, %d not judged, %d red but excused (%.0f s)" % (
        len(held), named, len(unjudged), len(excused), time.time() - began))
    return 0


def sides_probe(map_path, world, scratch):
    """Prints the probe's lines; 0 when the side rules hold, 1 when one fails (or the stage stops), NOT_RUN when it could not run (a line
    `sides: NOT RUN: why`)."""
    began = time.time()
    copy, left, code = probe_copy("sides", "the side rules", world, scratch)
    if code:
        return code
    from bake import needs
    if left:
        print("sides: note: %d check-only outputs not in the world nor the keep (the side stage reads none): %s" % (len(left), ", ".join(left)))
    named = world_named(copy, needs.record(world) or {})
    try:
        kits, files = renew_kits(copy)
        if kits:
            print("sides: note: %d kits' rows changed since the kept world's bake: this code's kit table and %d way files stand in its copy" % (kits, files))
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


def words_of(source):
    """The last names of everything a Python source imports."""
    try:
        tree = ast.parse(source)
    except SyntaxError:
        return set()
    words = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            words |= {alias.name.split(".")[-1] for alias in node.names}
        elif isinstance(node, ast.ImportFrom):
            words |= {alias.name for alias in node.names} | {(node.module or "").split(".")[-1]}
    return words


def concerned(changed, chosen, folder=TESTS):
    """The modules of `chosen` that a change of the files `changed` concerns: changed themselves, or importing or naming one of them."""
    own = {os.path.basename(path) for path in changed if os.path.dirname(path) == "tests"}
    named, stems = set(), set()
    for path in changed:
        base = os.path.basename(path)
        if base == "__init__.py":
            named.add(path)
            continue
        named.add(base)
        if base.endswith(".py"):
            stems.add(base[:-3])
            named.add(path[:-3].replace("/", "."))
    spelled = re.compile(r"(?<![\w.-])(?:%s)(?![\w-])" % "|".join(re.escape(name) for name in sorted(named, key=len, reverse=True))) if named else None
    found = []
    for name in chosen:
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            source = handle.read()
        if name in own or (spelled and spelled.search(source)) or (any(stem in source for stem in stems) and stems & words_of(source)):
            found.append(name)
    return found


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    listing = sub.add_parser("modules")
    listing.add_argument("--why", action="store_true")
    listing.add_argument("--bake", action="store_true")
    touched = sub.add_parser("concerned")
    touched.add_argument("--bake", action="store_true")
    touched.add_argument("changed", nargs="*")
    bound = sub.add_parser("map-bound")
    bound.add_argument("--map", default="")
    lineage = sub.add_parser("map-lineage")
    lineage.add_argument("--map", default="")
    sides = sub.add_parser("sides")
    sides.add_argument("--map", default="")
    sides.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    sides.add_argument("--scratch", default="")
    judged = sub.add_parser("checks")
    judged.add_argument("--map", default="")
    judged.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    judged.add_argument("--scratch", default="")
    saving = sub.add_parser("sides-save")
    saving.add_argument("world", nargs="?", default=os.path.join(ROOT, "data", "world"))
    args = parser.parse_args(argv)
    if args.command == "sides-save":
        print("sides-save: %d bake-only files of %s kept in %s" % (save_sides(args.world), args.world, sides_store()))
        return 0
    if args.command == "modules":
        chosen = set(modules(bake=args.bake))
        for name, why in classes().items():
            if args.why:
                print("%-44s %s" % (name, why))
            elif name in chosen:
                print(name)
        return 0
    if args.command == "concerned":
        for name in concerned(args.changed, modules(bake=args.bake)):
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
    if args.command in ("sides", "checks"):
        if not os.path.isfile(os.path.join(args.world, "side_pieces.bin")):
            print("%s: NOT RUN: %s holds no baked world (no side_pieces.bin): run tools/sync_checkout.sh" % (args.command, args.world))
            return NOT_RUN
        scratch = args.scratch or tempfile.mkdtemp(prefix="indemma-%s-probe-" % args.command)
        os.makedirs(scratch, exist_ok=True)
        try:
            return {"sides": sides_probe, "checks": checks_probe}[args.command](map_path, args.world, scratch)
        finally:
            shutil.rmtree(os.path.join(scratch, "world"), ignore_errors=True)
    problems = map_bound(map_path)
    for rel, problem in problems:
        print("map-bound: STALE %s: %s" % (rel, problem))
    count = 1 + len(KEYED) + len(COVERED)
    print("map-bound: %s (%d checks against %s)" % ("ok" if not problems else "%d not made from this map" % len(problems), count,
                                                    os.path.basename(map_path)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
