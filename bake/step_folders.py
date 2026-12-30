#!/usr/bin/env python3
"""One folder a release step (the user, 2026-12-11: "Make it read from input folder of this step and write in output folder of this
step ... They NEVER read outside of them, they NEVER write outside of them"). The runner bake/release.sh calls for every step.

    <work>/<tag>/in/       relative symlinks to the declared files of earlier steps' out/ (bake/recipe.py Code.reads), read-only
    <work>/<tag>/out/      what the step writes (Code.writes), read-only once the step is checked
    <work>/<tag>/tmp/      the step's scratch (BAKE_STEP_SCRATCH, bake/shared/paths.py scratch()), removed when the step is checked
    <work>/<tag>/step.log  the step's output;  <work>/<tag>/done.json  written last, by rename, when the step held to its folder

prepare() empties the step's folder and links its in/; check() fails, naming the file, when the step changed anything under <work> outside its
folder or anything under data/, left an undeclared name in out/ or missed a declared one, wrote a piece kind it does not declare (the store's
journal since prepare), or (a Python step, from its record, bake/shared/step_record.py) opened the map or a hand layer that nothing it declares
watches (watches()), or read a file of <work> outside its folder or a release output under data/world. done() says whether a step's done.json still
holds: the code it ran (its record's per-file sums, ADR 0355) and what no run records (static_sums(): its Godot reach, its files) have their sums,
every data/ and assets/ file it read its bytes, its knobs are today's, its arguments the same, the steps it reads are the runs it read, the piece
kinds it read are at the seqs it read, its sources (Code.sources: bake_inputs.INPUTS, the inputs its command names and the map; Code.data: more
files) the bytes it read. When only the code of a question the step asks moved (bake/step_asks.py), run() asks it again and the step stays done on the same
answer. A step done is not run again; --from=TAG removes TAG's folder and every later one (forget()); the store keeps what those
steps' transformers recorded, so their next run reuses every piece whose inputs did not change; --cold forgets that too (a cold rebuild). Steps 11
and 12 are outside the rule (OUTSIDE): they place the release (11, the one copy) or push the store (12); they run in their folder, unchecked.
waits_for() is the one answer to what a step stands on, by which bake/step_schedule.py runs steps at once; bake/steps_beside.py then tells whose a
change outside a folder is.

    python3 -m bake.step_folders run TAG --work=DIR -- COMMAND...                     one step as bake/release.sh runs it
    python3 -m bake.step_folders recalculate --work=DIR (--step TAG | --from TAG) [--map=MAP]
    python3 -m bake.step_folders try TAG --work=DIR [--map=MAP]                       one step alone, its command release.sh's
    python3 -m bake.step_folders try-all --work=DIR [--map=MAP] [--from=TAG [--cold]] [--to=TAG]    the steps in recipe order, done ones kept, stop at the first failure
    python3 -m bake.step_folders forget --work=DIR --from=TAG [--cold]                TAG's folder and every later one removed
    python3 -m bake.step_folders keep --work=DIR --tag=T --title=S --label=L [--record=FILE] -- ARGV...
    python3 -m bake.step_folders sweep [--except=DIR]

`try` takes the step's command from `bake/release.sh --dry-run --work=DIR`; in/ links come from DIR's earlier steps."""
from __future__ import annotations

import argparse
import contextlib
import fcntl
import fnmatch
import glob
import hashlib
import json
import os
import shlex
import shutil
import signal
import subprocess
import sys
import time

from bake import recipe, step_asks, steps_beside
from bake.shared import common, fault, found_layer, manifest, overlay_defaults, paths, pool_size, reads, write_claims

STORE = "store"
DATA = "data"
MAP = "map"
DONE_SOURCE = "done"
DONE_LINKS = "done"
FORMAT = 4
RAN = ("code", "static", "data", "reads")
OUTSIDE = ("11", "12")
VERIFY = "bake.tools.verify"
DONE = "done.json"
BEFORE = ".before.json"
LOG = "step.log"
RECORD = "record.json"
FAILED = "failed.json"
RUN_FOLDER = "release-bake."
LAUNCHER = ["-m", "bake.shared.step_record"]
KEEP_DAYS = 3
KEEP_RUNS = 3
KEEP_GOOD = 1
WORLD = os.path.join(manifest.PROJECT, "data", "world")
ASSETS = os.path.join(manifest.PROJECT, "assets")
GODOT_RUN = "run.sh"



class Broke(RuntimeError):
    """A step that did not hold to its folder."""


def order():
    return list(recipe.RELEASE_STEPS)


def folder(work, tag):
    return os.path.join(work, tag)


def _code(tag):
    return recipe.RELEASE_STEPS[tag]


def kind_reads(tag):
    return sorted({name for source, name in _code(tag).reads if source == STORE})


def file_writes(tag):
    return [entry for entry in _code(tag).writes if isinstance(entry, str)]


def kind_writes(tag):
    return sorted({entry[1] for entry in _code(tag).writes if not isinstance(entry, str) and entry[0] == STORE})


def _done_producers(tag):
    """The steps before `tag` that make a part of the release: a verify step only judges it, and `release.sh --no-verify` leaves it out."""
    steps = order()
    return [step for step in steps[:steps.index(tag)] if step not in OUTSIDE and _code(step).entry != VERIFY]


def recorded_steps():
    """The steps whose records of the code they ran the release's manifest holds: those the step reading (DONE_SOURCE, ...) links."""
    for tag in order():
        if any(source == DONE_SOURCE for source, _name in _code(tag).reads):
            return _done_producers(tag)
    return []


def links(tag):
    """{name: producer tag} of step `tag`'s in/: its file reads, a name a glob over the producer's declared file writes; a later entry wins
    a name. A (DONE_SOURCE, ...) read links the done.json of every step of _done_producers() as DONE_LINKS/<tag>.json."""
    steps = order()
    out = {}
    for source, pattern in _code(tag).reads:
        if source == STORE:
            continue
        if source == DATA:
            out[os.path.basename(pattern)] = DATA
            continue
        if source == DONE_SOURCE:
            out.update(("%s/%s.json" % (DONE_LINKS, producer), producer) for producer in _done_producers(tag))
            continue
        if source not in steps or steps.index(source) >= steps.index(tag):
            raise Broke("step %s reads %s of step %s, which is no earlier step" % (tag, pattern, source))
        names = [name for name in file_writes(source) if fnmatch.fnmatchcase(name, pattern)]
        if not names:
            raise Broke("step %s reads %s of step %s, which declares no such output (its writes: %s)"
                        % (tag, pattern, source, " ".join(file_writes(source)) or "none"))
        for name in names:
            out[name] = source
    return out


def sources(tag):
    """The steps before `tag` whose files, done.json or piece kinds it reads."""
    steps, kinds = order(), set(kind_reads(tag))
    found = {producer for producer in links(tag).values() if producer != DATA}
    return found | {before for before in steps[:steps.index(tag)] if kinds & set(kind_writes(before))}


def waits_for(tag):
    """The steps before `tag` that must have ended before it starts: those it reads (sources()), those that write a piece kind it writes and
    those that read one. The first step that reads the others' done.json, every one after it and the OUTSIDE steps wait for all before them."""
    steps = order()
    earlier = steps[:steps.index(tag)]
    if tag in OUTSIDE or any(source == DONE_SOURCE for name in (*earlier, tag) for source, _name in _code(name).reads):
        return set(earlier)
    made = set(kind_writes(tag))
    return sources(tag) | {before for before in earlier if made & (set(kind_writes(before)) | set(kind_reads(before)))}


def file_sha(path):
    """A file's sum as a step's key holds it: the found layer by found_layer.sum_of(), any other file by its bytes."""
    if found_layer.is_found(path):
        return found_layer.sum_of(path)
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def static_sums(tag):
    """The code no run records: the Godot reach and declared code files. Tables live beside it in static_data()."""
    code = _code(tag)
    rows = [manifest.step_row(name) for name in code.rows]
    godot = tuple(code.godot) + tuple(script for row in rows for script in row.godot)
    sums = manifest.godot_sums(godot) if godot else {}
    for rel in code.files:
        if rel.startswith(("data/", "assets/")):
            continue
        full = os.path.join(manifest.PROJECT, rel)
        if os.path.isdir(full):
            sums.update((rel.rstrip("/") + "/" + name, sha) for name, sha in _tree_sums(full).items())
        else:
            sums[rel] = file_sha(full) if os.path.isfile(full) else "missing"
    return sums


def static_data(tag):
    """The declared tables, excluding the overlay layers and map supplied by per-room ingest."""
    code = _code(tag)
    rows = [manifest.step_row(name) for name in code.rows]
    godot = tuple(code.godot) + tuple(script for row in rows for script in row.godot)
    named = set(code.data) | {rel for row in rows for rel in row.data}
    named.update(rel for rel in code.files if rel.startswith(("data/", "assets/")))
    named.update(manifest.gd_data(*godot) if godot else ())
    return manifest.table_sums(named)


def _tree_sums(root):
    out = {}
    for base, dirs, files in os.walk(root):
        dirs.sort()
        for name in sorted(files):
            full = os.path.join(base, name)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            out[rel] = "link:" + os.readlink(full) if os.path.islink(full) else file_sha(full)
    return out


def _output_files(out, sums):
    return {name: steps_beside.entry(os.path.join(out, name)) for name in sums}


def _output_change(work, tag, held):
    out = os.path.join(folder(work, tag), "out")
    files = held.get("output_files", {})
    for name, digest in held["out"].items():
        path = os.path.join(out, name)
        if not os.path.lexists(path):
            return "its out/ lost " + name
        current = steps_beside.entry(path)
        if files.get(name) != current:
            value = "link:" + current[1] if current[0] == "l" else file_sha(path) if os.path.isfile(path) else None
            if value != digest:
                return "its out/ changed " + name
    return ""


def _store_seq():
    from bake.shared import store
    if not os.path.isfile(paths.bake_store()):
        return 0
    held = store.Store(paths.bake_store(), create=False)
    try:
        return held.reader().seq_now()
    finally:
        held.close()


def _kinds_since(seq):
    """The piece kinds written since the store's seq `seq`, by the store's journal."""
    from bake.shared import store
    if not os.path.isfile(paths.bake_store()):
        return []
    held = store.Store(paths.bake_store(), create=False)
    try:
        return held.reader().kinds_since(seq)
    finally:
        held.close()


def _seqs(kinds, single_keys=()):
    from bake.shared import store
    if not kinds or not os.path.isfile(paths.bake_store()):
        return {kind: 0 for kind in kinds}
    held = store.Store(paths.bake_store(), create=False)
    try:
        return held.reader().seqs(kinds, single_keys)
    finally:
        held.close()


def _normalized(argv, work):
    real = os.path.realpath(work)
    return [word.replace(real, "<work>").replace(work, "<work>") for word in argv]


def _asked_args(args, work):
    return [word.replace(manifest.PROJECT, "<project>") for word in _normalized(args, work)]


def _placed_args(args, work):
    return [word.replace("<work>", work).replace("<project>", manifest.PROJECT) for word in args]


def _writable(root):
    for base, dirs, _files in os.walk(root):
        for name in dirs:
            full = os.path.join(base, name)
            if not os.path.islink(full):
                os.chmod(full, os.stat(full).st_mode | 0o700)
    if os.path.isdir(root) and not os.path.islink(root):
        os.chmod(root, os.stat(root).st_mode | 0o700)


def _read_only(root):
    for base, dirs, files in os.walk(root, topdown=False):
        for name in files + dirs:
            full = os.path.join(base, name)
            if not os.path.islink(full):
                os.chmod(full, os.stat(full).st_mode & ~0o222)
    os.chmod(root, os.stat(root).st_mode & ~0o222)


def remove(work, tag):
    base = folder(work, tag)
    if os.path.lexists(base):
        _writable(base)
        shutil.rmtree(base)


def _world(work, base, before):
    return steps_beside.world(work, base, os.path.join(manifest.PROJECT, "data"), before.get("store"), before.get("godot"),
                              before.get("godot_strict", False), before.get("caches", ()))


def prepare(work, tag, argv=()):
    """Step `tag`'s folder made anew: out/, tmp/, in/ linked (read-only), and what the work folder, data/ and the store folder hold now,
    for check(). A step outside the rule (the place) links nothing of a step release.sh left out (the verify of a trial --no-verify)."""
    work = os.path.abspath(work)
    base = folder(work, tag)
    into = os.path.join(base, "in")
    remove(work, tag)
    for name in ("out", "tmp", "in"):
        os.makedirs(os.path.join(base, name))
    committed = data_links(tag)
    for name, producer in sorted(links(tag).items()):
        if producer == DATA:
            target = committed[name]
        elif name.startswith(DONE_LINKS + "/"):
            target = os.path.join(work, producer, DONE)
        else:
            target = os.path.join(work, producer, "out", name)
        if not os.path.lexists(target) and tag in OUTSIDE and not os.path.isdir(folder(work, producer)):
            continue
        if not os.path.lexists(target):
            raise Broke("step %s reads %s of step %s: there is none at %s" % (tag, name, producer, target))
        link = os.path.join(into, name)
        os.makedirs(os.path.dirname(link), exist_ok=True)
        os.symlink(os.path.relpath(target, os.path.dirname(link)), link)
    for linked, _dirs, _files in os.walk(into):
        os.chmod(linked, 0o555)
    code = _code(tag)
    godot = tag not in OUTSIDE and uses_godot(code, argv)
    godot_dir = os.path.join(os.path.realpath(manifest.PROJECT), ".godot") if tag not in OUTSIDE else None
    cache_dirs = []
    if godot:
        os.makedirs(godot_dir, exist_ok=True)
        slot_dir = os.environ.get("GODOT_SLOT_DIR")
        if slot_dir:
            os.makedirs(slot_dir, exist_ok=True)
        else:
            common = paths.common_dir()
            if common:
                os.makedirs(os.path.join(common, "godot-slots"), exist_ok=True)
        if code.entry:
            cache_dirs = [[kind, os.path.abspath(paths.cache(kind, create=True))] for kind in steps_beside.CACHE_KINDS]
    elif tag not in OUTSIDE:
        cache_dirs = [[kind, os.path.abspath(paths.cache(kind, create=False))] for kind in (*steps_beside.CACHE_KINDS, *steps_beside.FLAT_CACHES)]
    store_file = os.path.abspath(paths.bake_store())
    before = {"argv": _normalized(argv, work), "seq": _store_seq(), "store": store_file, "godot": godot_dir, "godot_strict": not godot,
              "caches": cache_dirs}
    before["listing"] = _world(work, base, before)
    if os.environ.get(steps_beside.ENV) and not godot:
        before["godot_loose"] = steps_beside.godot_listing(godot_dir)
    with open(os.path.join(base, BEFORE), "w") as handle:
        json.dump(before, handle)
    return before


def step_data(tag):
    """The data files step `tag` names: its Code.data and the data of its code rows (bake/folders.json), the one list of each row."""
    code = _code(tag)
    return tuple(code.data) + tuple(rel for name in code.rows for rel in manifest.step_row(name).data)


def opened_layers(record, selected_map=None):
    """The per-room inputs (manifest.per_room_data()) the step's record says it read, itself or through a kept result: a hand layer by its
    file, the map as MAP."""
    names = [row[1] for row in record.get("reads", ())] + list(record.get("layers", ()))
    return sorted({name if name in overlay_defaults.DEFAULTS else MAP for name in dict.fromkeys(names)
                   if name == MAP or manifest.per_room_data(name, selected_map=selected_map)})


def watches(tag, layer):
    """Whether step `tag` declares the per-room input `layer` (opened_layers()) in a way that wakes it when it changes: by the ingest's pieces,
    a file read, its Code.data or its Code.sources, which _sources() sums, but not for a transformer. No done.json row holds such a file."""
    from bake import bake_inputs
    from bake.inputs import ingest
    code, kinds = _code(tag), set(kind_reads(tag))
    if kinds.intersection(ingest.MAP_KINDS if layer == MAP else ("entry",)):
        return True
    if layer in code.data or (DATA, layer) in code.reads:
        return True
    if not code.sources or code.entry in recipe.TRANSFORMERS:
        return False
    named = code.sources if isinstance(code.sources, tuple) else bake_inputs.INPUTS
    return layer == MAP or layer in named


def _record_problems(tag, record):
    problems = []
    for _kind, name, _seen in record.get("reads", ()):
        if name.startswith("work/") and name != "work/" + tag and not name.startswith("work/%s/" % tag):
            problems.append("read %s, outside its folder" % name)
        if name.startswith("data/world/") and name[len("data/world/"):] in manifest.OUTPUTS:
            problems.append("read the last release's %s (a release output: read it from in/)" % name)
    return problems


def touched(tag, record):
    """What of its row one run of step `tag` used, by its Python record: {"opened": files of in/, "asked": files of in/ it only looked for,
    "kinds": piece kinds it read}. A script in Godot leaves no record, and a result kept from an earlier run opens nothing."""
    inside, seen = "work/%s/in/" % tag, {}
    for how, name, _sum in record.get("reads", ()):
        if name.startswith(inside):
            seen.setdefault(name[len(inside):], set()).add(how)
    named = [name for name in sorted(seen) if name in links(tag)]
    return {"opened": [name for name in named if seen[name] != {"s"}], "asked": [name for name in named if seen[name] == {"s"}],
            "kinds": sorted(set(record.get("kinds", {})) & set(kind_reads(tag)))}


def _outside_problems(work, tag, record=None):
    """([problems], the step's BEFORE record): what changed outside the step's folder and the piece kinds written without a declaration;
    the kinds the step's record says it wrote count whether or not the journal saw a change. What a step that ran at the same time owns is
    left out (bake/steps_beside.py)."""
    base = folder(work, tag)
    with open(os.path.join(base, BEFORE)) as handle:
        before = json.load(handle)
    now, journal = _world(work, base, before), _kinds_since(before["seq"])
    beside = steps_beside.near(tag)
    problems = steps_beside.changed(work, tag, before, now, beside)
    problems += steps_beside.wrote(work, tag, journal, (record or {}).get("written", ()), beside,
                                   {name: kind_writes(name) for name in (tag, *beside)})
    return problems, before


def check(work, tag, record=None, ran=None):
    """The step held to its folder, or Broke naming every file it broke the rule with; then out/ read-only, tmp/ gone, done.json written.
    `record`: the step's record (bake/shared/step_record.py) when it has a Python entry."""
    work = os.path.abspath(work)
    base = folder(work, tag)
    problems, before = _outside_problems(work, tag, record)
    out = os.path.join(base, "out")
    left = set(os.listdir(out))
    declared = set(file_writes(tag))
    problems += ["left %s in out/, which it does not declare" % os.path.join(out, name) for name in sorted(left - declared)]
    problems += ["made no %s, which it declares" % os.path.join(out, name) for name in sorted(declared - left)]
    written = sorted(set(kind_writes(tag)))
    transformers = sorted((record or {}).get("transformers", ()))
    read_kinds = set(kind_reads(tag))
    selected_map = _selected_map(before["argv"], work)
    layers = opened_layers(record, selected_map) if record is not None else []
    problems += ["opened %s, which nothing it declares watches: a change of it would leave the step asleep (bake/recipe.py: `entry` or map pieces, "
                 "Code.sources or Code.data, or take its parts through bake/shared/keyed_table.py)" % ("the map" if layer == MAP else layer) for layer in layers if not watches(tag, layer)]
    if record is not None:
        problems += _record_problems(tag, record)
        problems += ["read piece kind %s, which it does not declare" % kind for kind in sorted(set(record.get("kinds", {})) - set(record.get("written", ())) - set(written) - read_kinds)]
    if problems:
        raise Broke("step %s broke its folder rule:\n  %s" % (tag, "\n  ".join(problems)))
    _read_only(out)
    shutil.rmtree(os.path.join(base, "tmp"), ignore_errors=True)
    done = {"format": FORMAT, "tag": tag, "store": _store_id(work), "code": (record or {}).get("code", {}), "static": static_sums(tag),
            "data": dict(static_data(tag), **(record or {}).get("data", {})), "knobs": manifest.knobs(),
            "argv": before["argv"], "sources": _sources(tag, before["argv"], work), "layers": layers, "inputs": _inputs(work, tag),
            "kinds": _seqs(sorted(read_kinds), _code(tag).single_keys), "single_keys": dict(_code(tag).single_keys),
            "written": _seqs(written), "transformers": transformers, "seq": before["seq"],
            "reads": _held_reads(record or {}, selected_map), "out": _tree_sums(out)}
    done["output_files"] = _output_files(out, done["out"])
    if (record or {}).get("asked"):
        done["asked"] = [dict(row, args=_asked_args(row["args"], work)) for row in record["asked"]]
    if record is not None:
        done["touched"] = touched(tag, record)
    if ran is not None:
        done["ran_s"] = round(ran, 1)
    done["key"] = hashlib.sha256(json.dumps({"out": done["out"], "written": done["written"]}, sort_keys=True).encode()).hexdigest()
    paths.write_json(os.path.join(base, DONE), done, sort_keys=True)
    os.remove(os.path.join(base, BEFORE))
    return done


READ_ROOTS = ("data", "assets")


def _held_reads(record, selected_map):
    """The rows of a record's reads that done.json holds: the checkout's files, less the per-room inputs, which `layers` holds."""
    return [row for row in record.get("reads", ()) if row[1].split("/", 1)[0] in READ_ROOTS and not manifest.per_room_data(row[1], selected_map=selected_map)]


def read_paths():
    """{name: path} of the checkout's folders a step's record names its reads under (step_names()): data/ (the release folder data/world
    among it) and assets/."""
    return {"data": os.path.dirname(WORLD), "data/world": WORLD, "assets": ASSETS}


def step_names(work):
    """{path: name} the step's read record names a file by: the real path of the work folder (a symlinked one must not escape the read
    check), the checkout's data/ with the release folder data/world, and its assets."""
    names = {}
    for label, path in [("work", work)] + sorted(read_paths().items()):
        names[os.path.abspath(path)] = label
        names[os.path.realpath(path)] = label
    return names


def _flags(argv, work, names):
    """{name: value} of the --name=VALUE or --name VALUE flags of `argv` among `names` (the last one given; `<work>` for the work folder)."""
    words = [word.replace("<work>", os.path.realpath(work)) for word in argv or ()]
    given = {}
    for at, word in enumerate(words):
        if not word.startswith("--"):
            continue
        flag, equals, value = word[2:].partition("=")
        name = flag.replace("-", "_")
        if name not in names:
            continue
        if not equals:
            if at + 1 >= len(words):
                continue
            value = words[at + 1]
        given[name] = value
    return given


def _in_project(value):
    return value if value in (os.devnull, "off") or os.path.isabs(value) else os.path.join(manifest.PROJECT, value)


def _command_arguments(argv, work):
    """{name: path} of the inputs step `argv` (held, `<work>` for the work folder) names (bake_inputs.ARGUMENT_INPUTS, --name=VALUE or
    --name VALUE, the last one given, relative to the project) and the map (default paths.map_path()) filled."""
    from bake import bake_inputs
    given = _flags(argv, work, bake_inputs.ARGUMENT_INPUTS)
    out = bake_inputs.source_arguments(given.pop("map", None) or None)
    out.update(given)
    return {name: _in_project(value) for name, value in out.items() if value}


def _selected_map(argv, work):
    """The map step `argv` reads: its --map, else paths.map_path(); the runner's own reading of the command, no step module's."""
    from bake.shared import paths
    return _in_project(_flags(argv, work, ("map",)).get("map") or paths.map_path())


def _sources(tag, argv, work):
    """{name: sum} of what a step with `Code.sources` reads outside the store and its in/ (_command_arguments() and bake_inputs.INPUTS but the
    keyed tables its record holds by the parts it read, bake_inputs.VIEWED) and of its Code.data (None for a step with neither)."""
    code = _code(tag)
    if not (code.sources or code.data):
        return None
    sums = {}
    if code.sources and code.entry not in recipe.TRANSFORMERS:
        from bake import bake_inputs
        arguments = _command_arguments(argv, work)
        names = [name for name in code.sources if name != "map"] if isinstance(code.sources, tuple) else bake_inputs.INPUTS
        sums = bake_inputs.input_sums(arguments, names=[name for name in names if name not in bake_inputs.VIEWED])
    for rel in code.data:
        path = rel if os.path.isabs(rel) else os.path.join(manifest.PROJECT, rel)
        if os.path.isdir(path):
            sums["data:" + rel] = hashlib.sha256(json.dumps(_tree_sums(path), sort_keys=True).encode()).hexdigest()
        else:
            sums["data:" + rel] = file_sha(path) if os.path.isfile(path) else "missing"
    return sums


def _done_record(work, tag):
    try:
        with open(os.path.join(folder(work, tag), DONE)) as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return None


def data_links(tag):
    """{name: path} of the committed files step `tag` reads through its in/ (a ("data", repo path) read), each linked from the checkout."""
    return {os.path.basename(path): os.path.join(manifest.PROJECT, path) for source, path in _code(tag).reads if source == DATA}


def ran_of(done):
    """{part: value} of a done.json's record of what its step ran (RAN, and `asked` when it asks a question, bake/step_asks.py): what the release's manifest holds of the step (step 9,
    bake/bake_inputs.py write_release()) and ran_moved() checks."""
    return dict({part: done.get(part) for part in RAN}, **({"asked": done["asked"]} if done.get("asked") else {}))


def sources_of(folder, tag):
    """{name: sum} of what step `tag` read outside the store and its in/ (_sources()), from its done.json a step's in/ links (DONE_LINKS/<tag>.json in
    `folder`): the inputs the release's manifest holds are the land step's."""
    with open(os.path.join(folder, tag + ".json")) as handle:
        return json.load(handle)["sources"]


def ran_records(folder):
    """{tag: ran_of()} of the done.json files a step's in/ links (DONE_LINKS/<tag>.json in `folder`): one for every step of recorded_steps(),
    each with its record, else Broke."""
    want = recorded_steps()
    if not os.path.isdir(folder):
        raise Broke("no folder %s of the steps' done.json (a (%s, ...) read)" % (folder, DONE_SOURCE))
    found = sorted(name[:-len(".json")] for name in os.listdir(folder) if name.endswith(".json"))
    if found != sorted(want):
        raise Broke("%s holds the done.json of %s, not of %s" % (folder, " ".join(found) or "no step", " ".join(sorted(want))))
    out = {}
    for tag in want:
        with open(os.path.join(folder, tag + ".json")) as handle:
            held = json.load(handle)
        if held.get("format") != FORMAT or not isinstance(held.get("code"), dict) or not isinstance(held.get("static"), dict) or not isinstance(held.get("data"), dict):
            raise Broke("%s: the done.json of step %s holds no record of format %d" % (folder, tag, FORMAT))
        out[tag] = ran_of(held)
    return out


def _ran_sum(done):
    return hashlib.sha256(json.dumps(ran_of(done), sort_keys=True).encode()).hexdigest() if done else None


def moved_parts(tag, held, machine=True):
    """[(what moved, the names)] of every part of `held` (a step's ran_of()) that does not hold now, in the order code, data, reads: the files of the code it ran whose sum
    moved (bake/shared/code_ran.py changed_files(); its interpreter unit only with `machine`), of the code its questions ran (`asked`) and the files no run records (static_sums()), the data tables,
    or the data/ or assets/ files it read. [] when every part holds."""
    from bake.shared import code_ran
    parts = []
    files = code_ran.changed_files(held.get("code") or {}, machine=machine)
    files += [name for name in step_asks.moved(held.get("asked"), machine) if name not in files]
    static, kept = static_sums(tag), held.get("static") or {}
    files += sorted(name for name in set(static) | set(kept) if static.get(name) != kept.get(name))
    if files:
        parts.append(("its code changed", files))
    tables, declared = held.get("data") or {}, static_data(tag)
    now = dict(code_ran.tables_now({name: sha for name, sha in tables.items() if name not in declared}), **declared)
    moved = sorted(name for name in set(tables) | set(now) if tables.get(name) != now.get(name))
    if moved:
        parts.append(("its data changed", moved))
    paths = read_paths()
    read = [row[1] for row in held.get("reads") or () if not reads.unchanged([row], paths)]
    if read:
        parts.append(("a file it read changed", read))
    return parts


def ran_moved_names(tag, held, machine=True):
    """(what moved, the names) of the first part moved_parts() gives; ("", []) when every part holds."""
    return (moved_parts(tag, held, machine) or [("", [])])[0]


def ran_moved(tag, held, machine=True):
    """"" when every part of `held` holds now, else why not (ran_moved_names()). The one check of a step's code and reads, for its done.json
    (why_not()) and for the release's manifest (bake/needs.py)."""
    what, names = ran_moved_names(tag, held, machine)
    if what == "its code changed":
        return "%s: %s" % (what, ", ".join(names[:4]) + (" and %d more" % (len(names) - 4) if len(names) > 4 else ""))
    if what == "its data changed":
        return "%s: %s" % (what, ", ".join(names[:4]))
    return "%s: %s" % (what, names[0]) if names else ""


def _inputs(work, tag):
    out, records = {}, {}
    for name, producer in sorted(links(tag).items()):
        if producer == DATA:
            continue
        if producer not in records:
            records[producer] = _done_record(work, producer)
        held = records[producer]
        if name.startswith(DONE_LINKS + "/"):
            out[DONE_SOURCE + ":" + producer] = _ran_sum(held)
        else:
            out[producer + ":" + name] = held["out"].get(name) if held else None
    for name, path in sorted(data_links(tag).items()):
        out[DATA + ":" + name] = file_sha(path) if os.path.isfile(path) else None
    return out


def linked_sums(work, tag):
    sums = {}
    for link, value in _inputs(work, tag).items():
        source, name = link.split(":", 1)
        if source == DONE_SOURCE:
            continue
        if not value or value.startswith("link:"):
            return None
        sums[name] = value
    return sums


def _changed_inputs(tag, previous, advance=None):
    now = _seqs(sorted(previous), _code(tag).single_keys)
    moved = {kind for kind in now if now[kind] != previous[kind]}
    transformer = recipe.TRANSFORMERS.get(_code(tag).entry)
    reads_piece = getattr(transformer, "reads_piece", None)
    filters = reads_piece or getattr(transformer, "input_fields", None) or _code(tag).queued
    if moved and filters and os.path.isfile(paths.bake_store()):
        from bake.inputs.transform import affected
        from bake.shared.store import Store
        store = Store(paths.bake_store(), create=False)
        try:
            tx = store.reader()
            if _code(tag).queued:
                from importlib import import_module
                reads_change = import_module(_code(tag).entry).reads_change
            else:
                def reads_change(tx, kind, key, since):
                    return affected(transformer, tx, kind, key, since)
            moved = {kind for kind in moved if now[kind] < previous[kind] or
                     any(reads_change(tx, kind, key, previous[kind]) for key in tx.moved(kind, previous[kind], now[kind]))}
        finally:
            store.close()
    if not moved and now != previous and advance is not None:
        advance["kinds"] = now
    return sorted(moved)


def why_not(work, tag, argv=None, *, consume=False):
    """"" when step `tag`'s done.json in `work` still holds (module doc), else why it runs. `consume` (run()): a question whose code alone moved is
    asked again, and what the check found unchanged under a new seq or new code is written to done.json; without it such a step reads as one that runs."""
    work = os.path.abspath(work)
    held = _done_record(work, tag)
    if held is None:
        return "not done in this folder"
    if held.get("format") != FORMAT:
        return "its done.json is of format %s, not %d" % (held.get("format", 1), FORMAT)
    if held.get("store") != _store_id(work):
        return "another piece store"
    if held.get("single_keys", {}) != dict(_code(tag).single_keys):
        return "its declared input keys changed"
    if set(held["kinds"]) != set(kind_reads(tag)) or set(held["written"]) != set(kind_writes(tag)) or set(held["out"]) != set(file_writes(tag)):
        return "its declared inputs or outputs changed"
    if _code(tag).always:
        return "it always runs: " + _code(tag).always
    if argv is not None and held["argv"] != _normalized(argv, work):
        return "its arguments changed"
    if held["knobs"] != manifest.knobs():
        return "a knob changed"
    before, now = held.get("sources"), _sources(tag, _normalized(argv, work) if argv is not None else held["argv"], work)
    if before != now:
        return "its sources changed: %s" % ", ".join(sorted(name for name in set(before or {}) | set(now or {}) if (before or {}).get(name) != (now or {}).get(name))[:4])
    advance = {} if consume else None
    problem = _reuse_problem(work, tag, held, advance=advance) or _asked_problem(work, tag, held, advance)
    if not problem and advance:
        paths.write_json(os.path.join(folder(work, tag), DONE), dict(held, **advance), sort_keys=True)
    return problem


def _reuse_problem(work, tag, held, *, advance=None):
    moved = ran_moved(tag, dict(held, asked=()))
    if moved:
        return moved
    now = _inputs(work, tag)
    if held["inputs"] != now:
        return "a step it reads ran again: %s" % ", ".join(sorted(t for t in set(now) | set(held["inputs"]) if now.get(t) != held["inputs"].get(t))[:4])
    wrote = _seqs(sorted(held["written"]))
    if held["written"] != wrote:
        return "piece kinds it wrote changed: %s" % ", ".join(sorted(k for k in wrote if wrote[k] != held["written"][k])[:4])
    moved = _changed_inputs(tag, held["kinds"], advance)
    if moved:
        return "piece kinds it read changed: %s" % ", ".join(moved[:4])
    return _output_change(work, tag, held)


def _asked_problem(work, tag, held, advance=None):
    """"" when no code of step `tag`'s questions moved, or, with `advance`, when each whose code moved gives the same answer asked again; the new
    rows go into `advance`. Asked last: every other part of done.json holds, so the store and the inputs are those the step asked over."""
    rows = held.get("asked") or []
    files = step_asks.moved(rows)
    if not files:
        return ""
    why = "a question it asks runs other code: %s" % ", ".join(files[:4])
    if advance is None:
        return why
    now = []
    for row in rows:
        if step_asks.moved([row]):
            row, problem = _ask_again(work, tag, held, row)
            if problem:
                return "%s; asked again, %s" % (why, problem)
        now.append(row)
    advance["asked"] = now
    return ""


def _ask_again(work, tag, held, row):
    """(the question's new row, "" or what differs, bake/step_asks.py difference()): the process alone, in the step's tmp/ and environment."""
    from bake.shared import step_record
    began = time.time()
    tmp = os.path.join(folder(work, tag), "tmp")
    argv = [word.replace("<work>", work) for word in held["argv"]]
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp)
    try:
        answer, record_file, log_file = (os.path.join(tmp, name) for name in ("answer", RECORD, LOG))
        env = _step_env(tag, work, argv, tmp, recalculate=True)
        env[step_record.ENV] = record_file
        env[step_record.NAMES] = json.dumps(step_names(work))
        command = step_asks.command(dict(row, args=_placed_args(row["args"], work)), answer)
        with open(log_file, "w") as log:
            returncode = wait_stopping(start_step(command, env=env, stdout=log, stderr=subprocess.STDOUT, cwd=manifest.PROJECT))
        if returncode != 0 or not os.path.isfile(answer) or not os.path.isfile(record_file):
            with open(log_file, errors="replace") as log:
                last = (log.read().strip().splitlines() or [""])[-1]
            return row, "it failed (exit %d): %s" % (returncode, last[:200])
        with open(record_file) as handle:
            record = json.load(handle)
        selected_map = _selected_map(argv, work)
        problems = _record_problems(tag, record)
        problem = problems[0] if problems else step_asks.difference(tag, held, row, reads.file_sha(answer), record, opened_layers(record, selected_map),
                                                                    _held_reads(record, selected_map))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if not problem:
        say("asked %s again in %.1f s: the same answer, the step stays done" % (row["entry"], time.time() - began))
    return dict(row, code=record["code"]), problem


def done(work, tag, argv=None):
    return not why_not(work, tag, argv)


def forget(work, start, cold=False, stop=None):
    """Remove step `start`'s folder and every later step's; `cold`: forget in the store the transformers they ran too (their next run
    starts from nothing), but not the verdicts of a verify step before `start`: step 10 reads them back, and that step stays done. The
    tags removed."""
    from bake.shared import store
    steps = order()
    if start not in steps:
        raise Broke("no step %s (the steps: %s)" % (start, " ".join(steps)))
    later = steps[steps.index(start):steps.index(stop) + 1 if stop else None]
    names = set()
    for tag in later:
        held = _done_record(work, tag)
        if held is not None:
            names.update(held["transformers"])
            continue
        try:
            with open(os.path.join(folder(work, tag), "tmp", RECORD)) as handle:
                names.update(json.load(handle).get("transformers", ()))
        except (OSError, ValueError):
            pass
    if cold and os.path.isfile(paths.bake_store()):
        held = store.Store(paths.bake_store())
        try:
            with held.tx() as tx:
                names.update(owner for tag in later for kind in kind_writes(tag) for owner in [tx._owner(kind)] if owner)
                names.difference_update([tx._owner(kind) for tag in steps[:steps.index(start)] if _code(tag).entry == VERIFY for kind in kind_writes(tag)])
                if names:
                    tx.forget(sorted(names))
        finally:
            held.close()
    removed = [tag for tag in later if os.path.lexists(folder(work, tag))]
    for tag in removed:
        remove(work, tag)
    return removed


def launched(words, entry):
    """`words` with the Python process that runs `entry` (`python -m ENTRY`, `python path/ENTRY.py`) started through bake/shared/step_record.py.
    ValueError when no word starts it."""
    words = list(words)
    for at, word in enumerate(words):
        if not os.path.basename(word).startswith("python"):
            continue
        rest = words[at + 1:]
        if rest[:3] == LAUNCHER + [entry]:
            return words
        if rest[:2] == ["-m", entry]:
            return words[:at + 1] + LAUNCHER + [entry] + rest[2:]
        if rest and rest[0].endswith(".py") and manifest.module_name(os.path.realpath(rest[0]))[:-3].replace("/", ".") == entry:
            return words[:at + 1] + LAUNCHER + [entry] + rest[1:]
    raise ValueError("no Python process of `%s` runs the step's entry %s" % (" ".join(words[:6]), entry))


def _starts_godot(command):
    skip = False
    for word in command:
        if skip:
            skip = False
            continue
        if word == "--":
            return False
        if word in ("env", "-i", "--ignore-environment") or ("=" in word and not word.startswith("/")):
            continue
        if word in ("-u", "--unset"):
            skip = True
            continue
        if word.startswith("-") or os.path.basename(word) == "godot_slot.sh":
            continue
        return os.path.basename(word) == GODOT_RUN
    return False


def uses_godot(code, command):
    """Whether `command` or `code` runs Godot (run.sh in Code.files, or a command starting run.sh)."""
    return GODOT_RUN in code.files or _starts_godot(command)


def _under(path, root):
    path, root = os.path.realpath(path), os.path.realpath(root)
    return path == root or path.startswith(root + os.sep)


def _lexical_under(path, root):
    path, root = os.path.abspath(path), os.path.abspath(root)
    return path == root or path.startswith(root + os.sep)


def _map_paths(command, project_real):
    found = []
    take = False
    for word in command:
        if take:
            found.append(word)
            take = False
        elif word.startswith("--map="):
            found.append(word[6:])
        elif word == "--map":
            take = True
    default = paths.map_path()
    if default:
        found.append(default)
    resolved = []
    for raw in found:
        if not raw:
            continue
        full = raw if os.path.isabs(raw) else os.path.join(project_real, raw)
        if full not in resolved:
            resolved.append(full)
    return resolved


def _readonly_binds(command, project_real, parent_real, work_real, world_real):
    seen = [(project_real, project_real)] if os.path.exists(project_real) else []

    def add(src, dst=None):
        if not src:
            return
        real = os.path.realpath(src)
        target = os.path.abspath(dst or real)
        if not os.path.exists(real):
            return
        if _under(work_real, real) or _under(world_real, real) or _under(real, work_real) or _under(real, world_real):
            return
        if parent_real and (_under(parent_real, real) or _under(parent_real, target)):
            return
        if (real, target) not in seen:
            seen.append((real, target))

    common = paths.common_dir()
    if common and not _under(common, project_real):
        add(common)
    for raw in _map_paths(command, project_real):
        real = os.path.realpath(raw)
        if not _under(real, project_real):
            add(real)
            if os.path.abspath(raw) != real and not _under(os.path.abspath(raw), project_real):
                add(real, os.path.abspath(raw))
    arda = paths.arda()
    if arda and not _under(arda, project_real):
        add(arda)
    engine = paths.machine("GODOT_BIN")
    if engine and parent_real and _under(engine, parent_real) and not _under(engine, project_real):
        add(engine)
    return seen


def _writable_binds(work_real, world_real, project_real, parent_real, code, env):
    seen = []

    def blocked(candidate, check, allow_project):
        if check(work_real, candidate) or check(world_real, candidate) or check(candidate, work_real) or check(candidate, world_real):
            return True
        if check(project_real, candidate) or (not allow_project and check(candidate, project_real)):
            return True
        if parent_real and check(parent_real, candidate):
            return True
        return False

    def add(path, allow_project=False):
        if not path:
            return
        real = os.path.realpath(path)
        if not os.path.exists(real):
            return
        if blocked(real, _under, allow_project):
            return
        if (real, real) not in seen:
            seen.append((real, real))
        target = os.path.abspath(path)
        if target != real and not blocked(target, _lexical_under, allow_project) and (real, target) not in seen:
            seen.append((real, target))

    godot_dir = os.path.join(project_real, ".godot")
    if os.path.isdir(godot_dir) and not os.path.islink(godot_dir):
        add(godot_dir, allow_project=True)
    common = paths.common_dir()
    common_slots = os.path.join(common, "godot-slots") if common else ""
    slot_dir = env.get("GODOT_SLOT_DIR")
    if slot_dir:
        allow_slot = bool(common_slots) and os.path.abspath(slot_dir) == os.path.abspath(common_slots)
        add(slot_dir, allow_project=allow_slot)
    if common_slots:
        add(common_slots, allow_project=True)
    peaks = env.get(pool_size.RECORD_ENV)
    if peaks:
        add(os.path.dirname(os.path.abspath(peaks)), allow_project=bool(common) and _under(os.path.dirname(peaks), common))
    if code is not None:
        reads_store = any(source == STORE for source, _name in code.reads)
        writes_store = any(not isinstance(entry, str) and entry[0] == STORE for entry in code.writes)
        if code.entry or reads_store or writes_store:
            add(os.path.dirname(os.path.abspath(paths.bake_store())))
        if code.entry:
            cache_root = env.get("MUME_CACHE") or paths.cache(create=False)
            for kind in steps_beside.CACHE_KINDS:
                add(os.path.join(cache_root, kind))
    return seen


SANDBOX_BASE = ("--die-with-parent", "--ro-bind", "/", "/", "--proc", "/proc", "--dev", "/dev")
STEP_SANDBOX_EXTRA = ("--tmpfs", "/dev/shm")
SANDBOX_PROBE_TIMEOUT = 15


def sandbox_reason(extra=STEP_SANDBOX_EXTRA):
    bwrap = shutil.which("bwrap")
    if not bwrap:
        return "bwrap is not on PATH"
    try:
        tried = subprocess.run(
            [bwrap, *SANDBOX_BASE, *extra, "--", sys.executable, "-c", ""],
            capture_output=True, text=True, timeout=SANDBOX_PROBE_TIMEOUT,
        )
    except subprocess.TimeoutExpired:
        return "bwrap timed out after %d s" % SANDBOX_PROBE_TIMEOUT
    if tried.returncode:
        why = " ".join(tried.stderr.split()) or ("exit %d" % tried.returncode)
        return "bwrap cannot start namespaces: %s" % why
    return ""


def sandbox_available(extra=STEP_SANDBOX_EXTRA):
    return not sandbox_reason(extra)


def isolated(tag, work, command, code=None, env=None):
    """`command` wrapped in `bwrap`: filesystem read-only, fresh tmpfs for the system temp dir and XDG_RUNTIME_DIR, the checkout's parent
    hidden except the checkout and declared sources (map, Arda, store), `<work>` hidden except `<work>/<tag>/` (`in/` read-only from its
    resolved link targets, `out/` and `tmp/` writable), and `data/world` without the release outputs of manifest.OUTPUTS."""
    bwrap = shutil.which("bwrap")
    if not bwrap:
        raise Broke("step %s needs bwrap to isolate Godot reads (not on PATH)" % tag)
    env = os.environ if env is None else env
    project_real = os.path.realpath(manifest.PROJECT)
    parent_real = os.path.dirname(project_real)
    work_real = os.path.realpath(work)
    base = folder(work_real, tag)
    into = os.path.join(base, "in")
    out = os.path.join(base, "out")
    tmp = os.path.join(base, "tmp")
    world_real = os.path.realpath(WORLD)
    sys_tmp = os.path.realpath(os.path.join(os.sep, "tmp"))
    args = [bwrap, *SANDBOX_BASE, *STEP_SANDBOX_EXTRA, "--tmpfs", sys_tmp]
    runtime = env.get("XDG_RUNTIME_DIR")
    if runtime:
        args += ["--perms", "0700", "--tmpfs", os.path.realpath(runtime)]
    for dev in (["/dev/dri"] if os.path.exists("/dev/dri") else []) + sorted(glob.glob("/dev/nvidia*")):
        args += ["--dev-bind", dev, dev]
    hide_parent = bool(parent_real and parent_real != os.sep and not _under(parent_real, work_real) and not _under(parent_real, world_real))
    if hide_parent:
        args += ["--tmpfs", parent_real]
    for src, dst in _readonly_binds(command, project_real, parent_real if hide_parent else "", work_real, world_real):
        args += ["--ro-bind", src, dst]
    for src, dst in _writable_binds(work_real, world_real, project_real, parent_real if hide_parent else "", code, env):
        args += ["--bind", src, dst]
    args += ["--tmpfs", work_real, "--bind", out, out, "--bind", tmp, tmp, "--tmpfs", into]
    if os.path.isdir(into):
        for name in sorted(os.listdir(into)):
            dst = os.path.join(into, name)
            src = os.path.realpath(dst)
            if os.path.exists(src):
                args += ["--ro-bind", src, dst]
    args += ["--remount-ro", into, "--remount-ro", work_real]
    if os.path.isdir(world_real):
        args += ["--tmpfs", world_real]
        for name in sorted(os.listdir(world_real)):
            if name in manifest.OUTPUTS:
                continue
            full = os.path.join(world_real, name)
            if os.path.exists(full):
                args += ["--ro-bind", full, full]
        args += ["--remount-ro", world_real]
    if hide_parent:
        args += ["--remount-ro", parent_real]
    return args + ["--"] + list(command)


def say(text):
    print(text, flush=True)


FAIL_PREFIX = "FAIL: "
CRASH_MARK = "Traceback (most recent call last):"
LOG_TAIL = 25


def failure_report(log_path, tail=LOG_TAIL):
    """The lines that say why a failed step failed: every FAIL line of its log with their number, else the end of the log; the end too when the log holds a traceback."""
    try:
        with open(log_path, encoding="utf-8", errors="replace") as handle:
            lines = handle.read().splitlines()
    except OSError:
        return ["no log at %s" % log_path]
    failed = [line for line in lines if line.startswith(FAIL_PREFIX)]
    if failed:
        shown = ["%d %s failed, every FAIL line of %s:" % (len(failed), "check" if len(failed) == 1 else "checks", log_path), *failed]
        if any(line.startswith(CRASH_MARK) for line in lines):
            shown += ["the step also crashed (a traceback is in its log); the end of its log:", *lines[-tail:]]
        return shown
    return ["the end of its log %s:" % log_path, *lines[-tail:]]


def lock_path():
    """The shared bake lock's file: BAKE_LOCK, else <storage>/bake.lock (bake/release.sh, tools/package_locks.sh take the same)."""
    return common.env("BAKE_LOCK") or os.path.join(paths.storage(), "bake.lock")


def lock_fds():
    """The descriptors of this process open on the bake lock: the lock release.sh, package_locks.sh or bake_lock() holds, as inherited."""
    try:
        lock = os.stat(lock_path())
    except OSError:
        return ()
    held = []
    for name in os.listdir("/proc/self/fd"):
        try:
            seen = os.fstat(int(name))
        except OSError:
            continue
        if (seen.st_dev, seen.st_ino) == (lock.st_dev, lock.st_ino):
            held.append(int(name))
    return tuple(sorted(held))


def start_step(command, **popen):
    """The step's process: in its own session (a stop reaches its whole group, and only through the runner), holding the bake lock the
    runner holds (lock_fds(): the lock stays held until the step has ended, even when the runner dies first), and sent SIGTERM the moment
    the runner dies (the step commits what it finished and ends)."""
    from bake.shared.dirty import die_with_parent
    runner = os.getpid()
    return subprocess.Popen(command, start_new_session=True, pass_fds=lock_fds(),
                            preexec_fn=lambda: die_with_parent(signal.SIGTERM, runner), **popen)


def wait_stopping(child, ready=None):
    """The step's exit code. Stopped (SIGINT, SIGTERM or SIGHUP, whatever disposition the runner inherited), the runner hands SIGTERM to
    the step's process group and waits, so the step commits what it finished (bake/shared/dirty.py close()); a second stop kills it."""
    from bake.shared.dirty import stop_on
    stop_on((signal.SIGINT, signal.SIGTERM, signal.SIGHUP))

    def stop_group(number):
        with contextlib.suppress(ProcessLookupError):
            os.killpg(child.pid, number)
        child.wait()

    try:
        if ready is not None:
            ready()
        return child.wait()
    except KeyboardInterrupt:
        try:
            stop_group(signal.SIGTERM)
        except KeyboardInterrupt:
            stop_group(signal.SIGKILL)
        raise


def _step_env(tag, work, command, tmp, recalculate=False):
    """The environment step `tag`'s processes run in, `tmp` their scratch; without the step's record, whose file the caller names."""
    from bake.shared import step_record
    env = dict(os.environ, BAKE_STEP_SCRATCH=tmp, MUME_MAP=_selected_map(command, work))
    if recalculate:
        env["MUME_BAKE_CALL_CACHE"] = "off"
    if tag not in OUTSIDE:
        env["TMPDIR"] = tmp
        env["SCRATCH"] = tmp
    for name in (step_record.PARENT, step_record.INPUT_SUMS, write_claims.ENV):
        env.pop(name, None)
    if env.pop(steps_beside.ENV, None):
        env[write_claims.ENV] = os.path.join(tmp, steps_beside.CLAIMS)
    if _code(tag).entry and tag not in OUTSIDE:
        sums = linked_sums(work, tag)
        if sums is not None:
            env[step_record.INPUT_SUMS] = json.dumps(sums, sort_keys=True)
    return env


def run(tag, work, command, manual_from=None, recalculate=False):
    """Step `tag` in `work`: nothing when it is done, else prepare(), its command (its output into step.log), check(). The exit code.
    `manual_from` (release.sh --manual): a step before it that finished in this folder is taken as it is, the reason it would run printed."""
    work = os.path.abspath(work)
    code = _code(tag)
    why = why_not(work, tag, command, consume=True)
    if not why:
        say("done in this folder, not run")
        return 0
    steps = order()
    if manual_from in steps and steps.index(tag) < steps.index(manual_from) and _done_record(work, tag) is not None:
        say("taken as the kept folder holds it (--manual), though it would run: %s" % why)
        return 0
    godot = tag not in OUTSIDE and uses_godot(code, command)
    if godot and not shutil.which("bwrap"):
        base = folder(work, tag)
        os.makedirs(base, exist_ok=True)
        message = "step %s needs bwrap to isolate Godot reads (not on PATH)" % tag
        with open(os.path.join(base, LOG), "w") as log:
            log.write(message + "\n")
        say(message)
        return 1
    try:
        prepare(work, tag, command)
    except Broke as error:
        say(str(error))
        return 1
    base = folder(work, tag)
    tmp = os.path.join(base, "tmp")
    from bake.shared import step_record
    env = _step_env(tag, work, command, tmp, recalculate)
    record_file = os.path.join(tmp, RECORD)
    if godot:
        xdg = os.path.join(tmp, "xdg")
        for var, sub in (("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache"),
                         ("INDEMMA_TOOL_LOGS", "logs"), ("MESA_SHADER_CACHE_DIR", os.path.join("cache", "mesa")),
                         ("__GL_SHADER_DISK_CACHE_PATH", os.path.join("cache", "nv"))):
            target = os.path.join(xdg, sub)
            os.makedirs(target, exist_ok=True)
            env[var] = target
        if not env.get("GODOT_SLOT_DIR") and not paths.common_dir():
            slots = os.path.join(tmp, "godot-slots")
            os.makedirs(slots, exist_ok=True)
            env["GODOT_SLOT_DIR"] = slots
    if code.entry and tag not in OUTSIDE:
        command = launched(command, code.entry)
        env[step_record.ENV] = record_file
        env[step_record.NAMES] = json.dumps(step_names(work))
    if godot:
        try:
            command = isolated(tag, work, command, code, env)
        except Broke as error:
            with open(os.path.join(base, LOG), "w") as log:
                log.write(str(error) + "\n")
            say(str(error))
            return 1
    say("runs: %s" % why)
    began = time.time()
    with open(os.path.join(base, LOG), "w") as log:
        returncode = wait_stopping(start_step(command, env=env, stdout=log, stderr=subprocess.STDOUT, cwd=manifest.PROJECT))
    ran = time.time() - began
    if returncode != 0:
        if tag not in OUTSIDE and os.path.isfile(os.path.join(base, BEFORE)):
            problems, _before = _outside_problems(work, tag)
            if problems:
                text = "step %s failed (exit %d) and also broke its folder rule:\n  %s" % (tag, returncode, "\n  ".join(problems))
                with open(os.path.join(base, LOG), "a") as log:
                    log.write(text + "\n")
                say(text)
        return returncode
    if tag in OUTSIDE:
        shutil.rmtree(os.path.join(base, "tmp"), ignore_errors=True)
        return 0
    record = None
    if code.entry:
        if not os.path.isfile(record_file):
            say("step %s wrote no record of its reads (%s)" % (tag, record_file))
            return 1
        with open(record_file) as handle:
            record = json.load(handle)
    try:
        check(work, tag, record, ran)
    except Broke as error:
        with open(os.path.join(base, LOG), "a") as log:
            log.write(str(error) + "\n")
        say(str(error))
        return 1
    say("ran in %.1f s, checked in %.1f s" % (ran, time.time() - began - ran))
    return 0


def release_commands(work, map_path=None):
    """The commands for a release, obtained with one dry run."""
    argv = ["bash", os.path.join(manifest.PROJECT, "bake", "release.sh"), "--dry-run", "--work=" + work, "--no-push"]
    argv += ["--map=" + map_path] if map_path else []
    printed = subprocess.run(argv, cwd=manifest.PROJECT, capture_output=True, text=True, check=True).stdout.splitlines()
    return {line[1:line.index("]")]: shlex.split(printed[at + 1])[3:] for at, line in enumerate(printed[:-1])
            if line.startswith("[") and "] " in line and printed[at + 1].startswith("    nice -n")}


def release_command(tag, work, map_path=None):
    command = release_commands(work, map_path).get(tag)
    if command:
        return command
    raise Broke("bake/release.sh --dry-run prints no command for step %s" % tag)


def _preflight():
    command = 'source tools/machine.sh && ready_or_stop "$SCRATCH/step-folders-ready-$$.txt" step_folders'
    return subprocess.run(["bash", "-c", command], cwd=manifest.PROJECT).returncode


def _begin(work, map_path=None):
    os.makedirs(work, exist_ok=True)
    from bake import bake_store_driver
    bake_store_driver.begin(map_path or paths.map_path(), work, work)


def _out_size(work, tag):
    files, size = 0, 0
    for here, _dirs, names in os.walk(os.path.join(folder(work, tag), "out")):
        for name in names:
            path = os.path.join(here, name)
            if not os.path.islink(path):
                files += 1
                size += os.path.getsize(path)
    return files, size


@contextlib.contextmanager
def bake_lock():
    """The shared bake lock release.sh takes (lock_path()), non-blocking: raises Broke when another bake holds it. It is let go by closing,
    never unlocked: a step still running holds it on (start_step())."""
    if common.env("BAKE_LOCK_HELD") == "1":
        yield
        return
    path = lock_path()
    parent = os.path.dirname(os.path.abspath(path))
    if parent:
        os.makedirs(parent, exist_ok=True)
    try:
        handle = open(path, "a")
    except OSError as error:
        raise Broke("cannot open bake lock %s: %s" % (path, error))
    try:
        try:
            fcntl.flock(handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise Broke("bake lock %s is held by another bake" % path)
        previous = common.env("BAKE_LOCK_HELD")
        os.environ["BAKE_LOCK_HELD"] = "1"
        try:
            yield
        finally:
            if previous is None:
                os.environ.pop("BAKE_LOCK_HELD", None)
            else:
                os.environ["BAKE_LOCK_HELD"] = previous
    finally:
        handle.close()


def prerequisites(targets):
    """Earlier steps needed by the requested range, including transitive file and store inputs."""
    needed = set(targets)
    kinds = set()
    for tag in reversed(order()):
        if tag in OUTSIDE:
            continue
        if tag in needed or kinds.intersection(kind_writes(tag)):
            needed.add(tag)
            needed.update(links(tag).values())
            kinds.update(kind_reads(tag))
    return [tag for tag in order() if tag in needed and tag not in targets]


def try_all(work, command_of=None, start=None, stop=None, map_path=None, cold=False, recalculate=False):
    """The release steps from `start` to `stop` (recipe order) in `work`, each through run(): a done step is kept, the first failure or step
    without declared reads and writes stops it. `command_of(tag)` is a step's argv. One line a step; the exit code."""
    from bake.shared import code_ran
    try:
        with bake_lock(), code_ran.source_cache(work):
            if status := _preflight():
                return status
            work = os.path.abspath(work)
            steps = order()
            first = steps.index(start) if start else 0
            last = steps.index(stop) + 1 if stop else len(steps)
            if first >= last:
                raise Broke("the final step precedes the first step")
            if command_of is None:
                commands = release_commands(work, map_path)
                missing = [tag for tag in steps[:last] if tag not in OUTSIDE and tag not in commands]
                if missing:
                    raise Broke("no command for step " + missing[0])
                command_of = commands.__getitem__
                _begin(work, map_path)
            if recalculate:
                for tag in prerequisites(steps[first:last]):
                    why = why_not(work, tag, command_of(tag))
                    if why:
                        raise Broke("step %s needs a run first (%s). Recalculate --from %s" % (tag, why, tag))
            if start:
                forget(work, start, cold, stop if recalculate else None)
            for tag in steps[first:last]:
                if tag in OUTSIDE:
                    say("step %s: outside the folder rule, not run" % tag)
                    continue
                code = _code(tag)
                if not (code.reads or code.writes):
                    say("not converted: %s" % tag)
                    return 1
                command = command_of(tag)
                began = time.time()
                if done(work, tag, command):
                    result = "done, kept"
                    status = 0
                else:
                    status = run(tag, work, command, recalculate=recalculate)
                    result = "passed" if status == 0 else "failed"
                files, size = _out_size(work, tag)
                say("step %s: %s, %.0f s, %d files, %d bytes" % (tag, result, time.time() - began, files, size))
                if status:
                    return 1
            return 0
    except Broke as error:
        say(str(error))
        return 1


def try_step(tag, work, map_path=None):
    from bake.shared import code_ran
    try:
        with bake_lock(), code_ran.source_cache(work):
            if status := _preflight():
                return status
            work = os.path.abspath(work)
            _begin(work, map_path)
            command = release_command(tag, work, map_path)
            code = run(tag, work, command)
            say("step %s: exit %d; its log: %s" % (tag, code, os.path.join(folder(work, tag), LOG)))
            return code
    except Broke as error:
        say(str(error))
        return 1


def bake_failed(name=""):
    """Where a failed release bake's work folder is kept for its resume: <scratch>/bake-failed[/<name>]. Its in/ links are relative, so
    keeping it is a rename."""
    base = os.path.join(paths.scratch(), "bake-failed")
    os.makedirs(base, exist_ok=True)
    return os.path.join(base, name) if name else base


def bake_kept(name=""):
    """Where a finished release bake's work folder is kept so any of its steps can restart: <scratch>/bake-kept[/<name>]."""
    base = os.path.join(paths.scratch(), "bake-kept")
    os.makedirs(base, exist_ok=True)
    return os.path.join(base, name) if name else base


def begin_record(work):
    """The file the store's begin writes last, once the run has taken over what it can (inherit()): no step runs before it stands."""
    return os.path.join(work, ".store", "begin.json")


def begun(work):
    """Whether `work` holds a bake that began: the store's begin wrote its record, or a step has a folder."""
    return os.path.isfile(begin_record(work)) or any(os.path.isdir(folder(work, tag)) for tag in order())


def _store_id(work):
    try:
        with open(begin_record(work)) as handle:
            return json.load(handle).get("store")
    except FileNotFoundError:
        return None


def inherit(work, previous, identity):
    """Start an empty release on the store `identity` from the last successful run. The normal step checks still decide what runs."""
    from bake.shared import code_ran
    if not identity or identity != _store_id(previous):
        return
    sums = os.path.join(previous, code_ran.SOURCE_CACHE)
    if os.path.isfile(sums):
        shutil.copyfile(sums, os.path.join(work, code_ran.SOURCE_CACHE))
    for tag in order():
        if tag in OUTSIDE:
            continue
        held = _done_record(previous, tag)
        if not held or held.get("store") != identity:
            continue
        source, target = folder(previous, tag), folder(work, tag)
        if not os.path.isdir(os.path.join(source, "out")) or _output_change(previous, tag, held):
            continue
        shutil.copytree(os.path.join(source, "out"), os.path.join(target, "out"), symlinks=True)
        if os.path.isdir(os.path.join(source, "in")):
            into = os.path.join(target, "in")
            shutil.copytree(os.path.join(source, "in"), into, symlinks=True)
            for name, path in data_links(tag).items():
                link = os.path.join(into, name)
                if os.path.islink(link):
                    os.chmod(into, 0o755)
                    os.unlink(link)
                    os.symlink(os.path.relpath(path, into), link)
                    os.chmod(into, 0o555)
        with open(os.path.join(target, LOG), "w") as log:
            log.write("Inherited from %s\n" % source)
        held["output_files"] = _output_files(os.path.join(target, "out"), held["out"])
        paths.write_json(os.path.join(target, DONE), held, sort_keys=True)


def keep_good(work, label):
    """The finished run `work` moved (a rename: its in/ links are relative) to bake_kept(); its new path."""
    work = os.path.realpath(work)
    dest = bake_kept("%s-%s" % (time.strftime("%Y%m%d-%H%M%S"), label))
    count = 1
    while os.path.exists(dest):
        count += 1
        dest = "%s-%d" % (dest.rsplit("-", 1)[0] if count > 2 else dest, count)
    shutil.move(work, dest)
    with contextlib.suppress(FileNotFoundError):
        os.remove(os.path.join(dest, FAILED))
    identity = _store_id(dest)
    if identity and os.path.isfile(paths.bake_store()):
        from bake.shared.store import Store
        held = Store(paths.bake_store())
        try:
            held.db.execute("INSERT OR REPLACE INTO meta SELECT 'last_good', ? FROM meta WHERE name='store_id' AND value=?", (dest, identity))
        finally:
            held.close()
    return dest


def _commit():
    try:
        return subprocess.run(["git", "rev-parse", "HEAD"], cwd=manifest.PROJECT, capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def keep(work, tag, title, label, argv, record=None):
    """The failed run `work` kept for its resume (moved under bake_failed() unless it is there) with failed.json: the step that failed. A new
    run (RUN_FOLDER, the only folder ever removed here) that stopped before its begin_record() holds nothing of its own: it is removed, `record`
    still names the run before it, and None comes back. A resumed run no step of which failed stays where and as it was."""
    if not work:
        raise Broke("keep: no run folder is named")
    work = os.path.realpath(work)
    new = os.path.basename(work).startswith(RUN_FOLDER)
    if new and not os.path.isfile(begin_record(work)):
        _writable(work)
        shutil.rmtree(work)
        return None
    if not new and not tag:
        return work
    if work.startswith(os.path.realpath(bake_failed()) + os.sep):
        dest = work
    else:
        name = "%s-%s" % (time.strftime("%Y%m%d-%H%M%S"), label)
        dest, count = bake_failed(name), 1
        while os.path.exists(dest):
            count += 1
            dest = bake_failed("%s-%d" % (name, count))
        shutil.move(work, dest)
    failed = {"tag": tag, "title": title, "when": time.strftime("%Y-%m-%dT%H:%M:%S"), "commit": _commit(), "argv": argv}
    paths.write_json(os.path.join(dest, FAILED), failed, sort_keys=True)
    if record:
        with open(record, "w") as handle:
            handle.write(dest + "\n")
    return dest


def _sweep_folder(root, spared, most):
    runs = []
    for name in os.listdir(root):
        path = os.path.join(root, name)
        if os.path.isdir(path) and not os.path.islink(path) and os.path.realpath(path) != spared:
            runs.append((os.path.getmtime(path), path))
    runs.sort(reverse=True)
    removed = []
    for at, (when, path) in enumerate(runs):
        if at >= most or time.time() - when > KEEP_DAYS * 86400:
            _writable(path)
            shutil.rmtree(path, ignore_errors=True)
            removed.append(path)
    return removed


def sweep(spared=None):
    """Remove the kept failed runs older than KEEP_DAYS and all but the newest KEEP_RUNS, the kept good runs all but the newest KEEP_GOOD
    (never `spared`); the removed folders."""
    spared = os.path.realpath(spared) if spared else ""
    return _sweep_folder(bake_failed(), spared, KEEP_RUNS) + _sweep_folder(bake_kept(), spared, KEEP_GOOD)


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    rest = []
    if "--" in argv:
        at = argv.index("--")
        argv, rest = argv[:at], argv[at + 1:]
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    for verb in ("run", "try"):
        one = sub.add_parser(verb)
        one.add_argument("tag", choices=order())
        one.add_argument("--work", required=True)
        one.add_argument("--map", default=None)
        one.add_argument("--manual-from", default=None)
    again = sub.add_parser("recalculate")
    again.add_argument("--work", required=True)
    again.add_argument("--map")
    scope = again.add_mutually_exclusive_group(required=True)
    targets = [name for name in order() if name not in OUTSIDE]
    scope.add_argument("--step", choices=targets)
    scope.add_argument("--from", dest="start", choices=targets)
    every = sub.add_parser("try-all")
    every.add_argument("--work", required=True)
    every.add_argument("--map", default=None)
    every.add_argument("--from", dest="start", default=None, choices=order())
    every.add_argument("--to", dest="stop", default=None, choices=order())
    every.add_argument("--cold", action="store_true")
    two = sub.add_parser("forget")
    two.add_argument("--work", required=True)
    two.add_argument("--from", dest="start", required=True)
    two.add_argument("--cold", action="store_true")
    three = sub.add_parser("keep")
    for name in ("work", "tag", "title", "label", "record"):
        three.add_argument("--" + name, default="")
    five = sub.add_parser("keep-good")
    five.add_argument("--work", required=True)
    five.add_argument("--label", required=True)
    four = sub.add_parser("sweep")
    four.add_argument("--except", dest="spared", default="")
    a = parser.parse_args(argv)
    if a.what == "try-all" and a.cold and not a.start:
        parser.error("try-all --cold needs --from=TAG: the steps whose reuse records it forgets")
    if a.what in ("run", "try", "try-all", "recalculate") and os.environ.get(fault.ENV):
        print("step_folders: refused with %s set: only a look-ahead passes a fault, and it starts its steps itself" % fault.ENV, file=sys.stderr)
        return 5
    if a.what == "recalculate":
        return try_all(a.work, start=a.step or a.start, stop=a.step, map_path=a.map, cold=True, recalculate=True)
    if a.what == "run":
        from bake.shared import code_ran
        with code_ran.source_cache(a.work):
            return run(a.tag, a.work, rest, a.manual_from)
    if a.what == "try":
        return try_step(a.tag, a.work, a.map)
    if a.what == "try-all":
        return try_all(a.work, start=a.start, stop=a.stop, map_path=a.map, cold=a.cold)
    if a.what == "forget":
        try:
            removed = forget(a.work, a.start, a.cold)
        except Broke as error:
            print("release.sh: %s" % error, file=sys.stderr)
            return 5
        print("release bake: from step %s: removed %s" % (a.start, " ".join(removed) or "nothing"))
        return 0
    if a.what == "keep-good":
        print(keep_good(a.work, a.label))
        return 0
    if a.what == "keep":
        print(keep(a.work, a.tag, a.title, a.label, rest, a.record or None) or "")
        return 0
    for path in sweep(a.spared or None):
        print("release.sh: removed the kept run %s (a failed one older than %d days or past the newest %d, a good one past the newest %d)"
              % (path, KEEP_DAYS, KEEP_RUNS, KEEP_GOOD))
    return 0


if __name__ == "__main__":
    sys.exit(main())
