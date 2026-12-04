#!/usr/bin/env python3
"""The bake's one freshness answer (BAKE.17): a bake folder's manifest.json (bake/manifest.py write()) held against the tree, or
against another bake's manifest, says exactly which inputs, code files and knobs changed and so the earliest stage that must run again.

    python3 bake/stale.py [DIR] [--map M] [--json]       DIR (default data/world) against the tree: fresh, or what changed and
                                                               the earliest stale stage. Exit 0 fresh, 1 stale, 2 no manifest,
                                                               3 only the Godot code changed: unknown until probed
    python3 bake/stale.py --decide [--map M]             the same for data/world, and where only the Godot code changed the probe
                                                               (bake/release.sh --probe, a minute) decides: exit 0 fresh (a passed probe
                                                               is remembered), 1 stale, 3 unknown (no kept release, or a package runs:
                                                               75), 4 the probe FAILED (a Godot step of the bake fails with this code).
                                                               land.sh and quick_gate.sh's NEEDS BAKE ask this, one answer
    python3 bake/stale.py --against OTHER DIR [--json]   two bakes' manifests: what differs between their inputs, code and knobs
    python3 bake/stale.py trial-keep DIR | seed KEEP OUT | prune-trials [N]   kept trials (release.sh --out): see "Kept trials"
    python3 bake/stale.py probe DIR --keep K NAME=PATH...  the Godot outputs a probe made (bake/release.sh --probe) held by
                                                               content against DIR's bake: `probe: unchanged` or `probe: stale: ...`
                                                               with where each stage would start (exit 0 unchanged, 1 stale)
    python3 bake/stale.py probed-ok [DIR]                 remember that a probe found DIR's bake unchanged under the Godot code now
                                                               (land.sh after a passed probe): the next status() of the same bake and code is
                                                               fresh, no second probe (FIX.574)
    python3 bake/stale.py plan DIR --keep K [ARG=PATH...] the release's start (bake/release.sh): one line `stage1 S1 RUN1`,
                                                               `ledges yes|no`, `stage2 S2 RUN2` (S `full`, `skip` or a stage)

    python3 bake/stale.py keep DIR                       the keep folder a release into DIR continues in (resume_keep(): DIR's bake's,
                                                               or a failed release's into DIR, the newer), empty when none
    python3 bake/stale.py attempt KEEP DIR STEP RUN1|- RUN2|- ARG=PATH...   a release into DIR failed at STEP: its state, so the
                                                               next release continues from its stages (FIX.880; bake/release.sh)

    python3 bake/stale.py reach DIR --keep K [ARG=PATH...] [--json]  what the change since the kept release reaches: `reach: N rooms, M rects
                                                               (...)` or `reach: unbounded (...)` (bake/reach.py, FEAT.207)

Every consumer asks here: world_bake.py --status and --from-stage's held inputs, quick_gate.sh's bake line, land.sh's advisory,
compare.py's header, release.sh's incremental start. Nothing else compares a bake with its inputs.

The stages, in the order a release runs them (snapshots.ORDER for the world bake's own):
  facts   tools/terrain_facts.py (release step 2): its output is world_bake.py's --readings
  godot   bake_facts.gd and the found tool that writes it (step 3): its outputs are --settle and --census
  read .. planes                   the world bake's stages; an input is tagged with the first that opens it (manifest.INPUTS)
  ledges  ledge_input.gd on stage 1's land (step 6): its output is --ledges, first counted in fine_field
The land objects (FEAT.226: landform_groups.json, room_land.json.gz) are compiled by tools/land_compile.py at the start of every
bake run into its folder (world_bake.py land_objects()): their inputs (the map, data/world/readings/, readings_ceilings.json,
readings_places.json, data/vocab/landform_words.json) are tagged `read` in manifest.INPUTS and the land_*.py modules are the
world step's code, so a change of any of them counts from `read`; the two files are world-pack outputs.
A changed input or code step names its stage; the earliest is where a bake must start. The story passes (a release's
--story-passes 3) bake read..fine_field twice before the bake and hand it their floor shifts from `read` on, and a bake from a
snapshot keeps the snapshot's shifts: so an input first opened in read..fine_field counts from `read` (count_from()), and only an
input of write or planes, the census (write) and the ledges (stage 2 bakes no story pass) count later. The tags stay the truth of
where a file is opened (manifest.INPUTS), for the day the shifts are keyed by their own inputs (FEAT.163 step 3). A release always runs facts, godot and ledges
again (a minute) and holds their outputs by content, so a change of their code or inputs costs a later start only when the
outputs it makes changed (plan())."""
from __future__ import annotations

import argparse
import ast
import glob
import hashlib
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)

from bake import manifest  # noqa: E402
from bake.snapshot_retention import resumable  # noqa: E402  (no numpy: the planner stays light)

WORLD = ("read", "fit", "solve", "land", "fine_field", "write", "planes")   # snapshots.ORDER (that module needs numpy)
ORDER = ("facts", "godot") + WORLD
# a code step -> the stage it runs as (manifest.CODE, GODOT_CODE)
CODE_STAGE = {"facts": "facts", "people": "facts", "world": "read", "planes": "planes", "settle": "godot", "census": "godot", "edges": "godot", "ledges": "ledges", "ways": "ledges"}
# The knobs that change how a bake runs, not what it makes (manifest.RUN_KNOBS, not recorded since BAKE.17; an older manifest's are
# skipped here). PYTHONHASHSEED is pinned to 0 by every entry (world_bake.py, surface_bake.py, planes_faces_stage.py).
RUN_KNOBS = manifest.RUN_KNOBS + ("PYTHONHASHSEED",)


GODOT_STEPS = tuple(manifest.GODOT_CODE)                           # settle, census, ledges, edges
GODOT_CODE_NAMES = {"code:" + step for step in GODOT_STEPS}      # a change of these alone is judged by a probe, not a bake
STORY_THROUGH = "fine_field"         # the story passes bake read..fine_field (world_bake.py --story-passes: they stop after it)
NO_STORY = ("arg:ledges", "arg:ways")            # read only by stage 2, which bakes from a snapshot without story passes


def count_from(name, tag):
    """The stage a change of `name`, first opened at `tag`, counts from: `read` for a world stage the story passes run."""
    if name not in NO_STORY and tag in WORLD and WORLD.index(tag) <= WORLD.index(STORY_THROUGH):
        return "read"
    return tag


def stage_of(name):
    """The stage a changed name first counts in: an input's (count_from() its tag), a code step's, `read` for a knob."""
    if name.startswith("code:"):
        return CODE_STAGE.get(name[5:], "read")
    if name.startswith("knob:"):
        return "read"
    if name.startswith("arg:"):
        return count_from(name, manifest.ARGUMENT_INPUTS.get(name[4:], "read"))
    return count_from(name, manifest.INPUTS.get(name, "read"))


def code_stage(step, files, stages):
    """The stage a changed `step` (world, planes) starts: the earliest stage that runs one of its changed `files` (`stages`: file -> first
    stage, bake/code_stages.py), the step's own (CODE_STAGE) when the files or the map are not known (an older manifest, a new file)."""
    default = CODE_STAGE.get(step, "read")
    if not files or not stages:
        return default
    return min((stages.get(f, default) for f in files), key=WORLD.index)


def code_stage_map(record, now):
    """{file: stage} from a bake's record and the tree's (current()): the earlier stage of the two, so a moved import counts from both."""
    out = dict(now.get("code_stages") or {})
    for f, s in (record.get("code_stages") or {}).items():
        out[f] = min(s, out.get(f, s), key=WORLD.index)
    return out


def earliest(names, regenerated=(), code=None, stages=None):
    """The earliest world stage of `names` (None when none). Names of the steps before the world bake (facts, godot, ledges) do not
    count when `regenerated` says those steps ran again: their outputs (arg:readings, arg:settle, arg:census, arg:ledges) are held
    by content instead."""
    code = code or {}
    first = [code_stage(n[5:], code.get(n[5:]), stages) if n[5:] in ("world", "planes") and n.startswith("code:") else stage_of(n) for n in names]
    stages = [s for s in first if s not in regenerated]
    feed = {"facts": "read", "godot": "read", "ledges": "fine_field"}
    stages = [feed.get(s, s) for s in stages]
    return min(stages, key=WORLD.index) if stages else None


def read_before(stage):
    """The input names (INPUTS and arg:*) a bake from `stage` takes from the snapshot: those first read by a stage before it, and the
    ones the steps before the bake read (facts, godot)."""
    at = WORLD.index(stage)
    names = list(manifest.INPUTS) + ["arg:" + name for name in manifest.ARGUMENT_INPUTS]
    held = []
    for name in names:
        first = stage_of(name)
        if first in ("facts", "godot") or (first in WORLD and WORLD.index(first) < at):
            held.append(name)
    return held


def moved_before(stage, kept, now):
    """The inputs read before `stage` whose sums differ between a snapshot's run (`kept`) and now (`now`): world_bake.py --from-stage
    refuses on them."""
    return [name for name in read_before(stage) if kept.get(name) != now.get(name)]


def bake_knobs(environ=None):
    """{name: value} of the knobs set that can change what a bake makes (not RUN_KNOBS)."""
    return {k: v for k, v in manifest.knobs(environ).items() if k not in RUN_KNOBS}


def load(folder):
    path = os.path.join(folder, "manifest.json")
    if not os.path.exists(path):
        return None
    with open(path) as handle:
        return json.load(handle)


def current(arguments=None, project=None, environ=None):
    """What a bake of the tree now would record: {inputs, code, code_files, knobs}."""
    project = project or manifest.PROJECT
    from bake import code_stages
    return {"inputs": manifest.input_sums(arguments, project), "code": manifest.code_keys(), "code_files": manifest.code_file_sums(),
            "code_stages": code_stages.stages(), "knobs": manifest.knobs(environ)}


def _git_files_since(record_path, files):
    """The files among `files` (paths under the project) changed in git since the commit that last wrote `record_path`: a guess for a
    manifest that kept no code_files (baked before BAKE.17)."""
    try:
        rel = os.path.relpath(os.path.realpath(record_path), PROJECT)
        commit = subprocess.run(["git", "log", "-1", "--format=%H", "--", rel], cwd=PROJECT, capture_output=True, text=True).stdout.strip()
        if not commit:
            return None
        out = subprocess.run(["git", "diff", "--name-only", commit, "--"] + sorted(files), cwd=PROJECT, capture_output=True, text=True)
        return sorted(set(out.stdout.split()))
    except OSError:
        return None


def diff(old, new, old_path=None):
    """What differs from bake record `old` to `new` (both manifest records, `new` maybe current()):
    {"inputs": [names], "code": {step: [files] or None (not recorded)}, "knobs": [names], "changed": [all names, code as code:step,
    knobs as knob:name], "versions": [steps]}. Inputs only one side records (an argument the other bake was not given) count as
    changed only when `new` names them. A step whose key differs while both sides recorded its files and every file's sum is the
    same differs only by what the key holds beside the files, the Python and numpy versions (manifest.code_key()): a checkout on
    another machine than the one that baked (the ThinkPad against arch, 2026-11-18, every landing refused as stale with no file
    named). It is not changed; it is named in `versions`."""
    inputs = [name for name, value in sorted(new["inputs"].items()) if old["inputs"].get(name) != value]
    code = {}
    versions = []
    for step, value in sorted(new["code"].items()):
        if old.get("code", {}).get(step) == value:
            continue
        before, after = old.get("code_files", {}).get(step), new.get("code_files", {}).get(step)
        if before is not None and after is not None:
            files = sorted(f for f in set(before) | set(after) if before.get(f) != after.get(f))
            if files:
                code[step] = files
            else:
                versions.append(step)
        elif after is not None and old_path:
            code[step] = _git_files_since(old_path, after)
        else:
            code[step] = None
    old_knobs = {k: v for k, v in old.get("knobs", {}).items() if k not in RUN_KNOBS}
    new_knobs = {k: v for k, v in new.get("knobs", {}).items() if k not in RUN_KNOBS}
    knobs = sorted(k for k in set(old_knobs) | set(new_knobs) if old_knobs.get(k) != new_knobs.get(k))
    changed = inputs + ["code:" + step for step in code] + ["knob:" + k for k in knobs]
    return {"inputs": inputs, "code": code, "knobs": knobs, "changed": changed, "versions": versions}


def status(world=None, arguments=None, project=None, environ=None):
    """{fresh, key, changed, inputs, code, knobs, earliest, reason} of WORLD's manifest.json (default data/world) against the tree. The
    argument inputs (the map, the scratch files) are held only where `arguments` names them; knobs are this process's environment's."""
    project = project or manifest.PROJECT
    world = world or os.path.join(project, "data", "world")
    record = load(world)
    if record is None:
        return {"fresh": False, "key": None, "changed": [], "inputs": [], "code": {}, "knobs": [], "earliest": "read", "probe": False,
                "reason": "no manifest.json in %s (baked before BAKE.2)" % world}
    now = current(arguments, project, environ)
    # an argument input the bake recorded but this question does not name is not held (the map, the release's scratch files)
    now["inputs"] = {k: v for k, v in now["inputs"].items() if not k.startswith("arg:") or k in record["inputs"]}
    found = diff(record, now, os.path.join(world, "manifest.json"))
    stage = earliest(found["changed"], code=found["code"], stages=code_stage_map(record, now))
    result = dict(found, fresh=not found["changed"], key=record.get("key"), earliest=stage, reason=reason(found, stage), probe=False)
    if found["changed"] and set(found["changed"]) <= GODOT_CODE_NAMES:
        # BAKE.10 G1/G2: only the Godot steps' code changed. Whether a bake is stale is what they write, which only a run tells
        when = probed_unchanged(probe_signature(record, now))
        if when:
            # FIX.574: a probe already found this bake unchanged under this very Godot code: no second probe (each was a trial bake)
            result.update(fresh=True, changed=[], earliest=None,
                          reason="fresh (the Godot code change was probed: outputs unchanged, %s)" % when)
        else:
            result.update(probe=True, earliest=None, reason=probe_reason(found))
    mixed = mixed_outputs(record, world)
    if mixed:
        result.update(fresh=False, probe=False, earliest="read", changed=list(result["changed"]) + ["output:height_fine.bin"],
                      reason="not one bake (FIX.671): %s" % ", ".join(mixed))
    return result


# FIX.574: a passed probe is remembered on this machine (beside the release keeps), keyed by the bake's key and the Godot steps'
# code keys, so the next landing on the same bake and code needs none. A new bake (new key) or any change of that code is a new
# signature: the memory never says fresh for anything the probe did not run.
PROBE_MEMORY = "probed.json"


def probe_signature(record, now):
    """The bake `record` (its manifest key) with the Godot steps' code keys of the tree `now` (current())."""
    code = {step: (now.get("code") or {}).get(step) for step in GODOT_STEPS}
    return "%s %s" % (record.get("key"), json.dumps(code, sort_keys=True))


def probed_path(root=None):
    return os.path.join(root or keep_root(), PROBE_MEMORY)


def probed_unchanged(signature, root=None):
    """When a probe found the bake of `signature` unchanged (an ISO time), or None."""
    try:
        with open(probed_path(root)) as handle:
            return (json.load(handle) or {}).get(signature)
    except (OSError, ValueError):
        return None


def remember_probe(world=None, root=None, project=None, keep_last=20):
    """Records that a probe found WORLD's bake (default data/world) unchanged under the tree's Godot code now. Returns the signature."""
    import datetime
    project = project or manifest.PROJECT
    world = world or os.path.join(project, "data", "world")
    record = load(world)
    if record is None:
        return None
    signature = probe_signature(record, current(None, project))
    path = probed_path(root)
    try:
        with open(path) as handle:
            seen = json.load(handle) or {}
    except (OSError, ValueError):
        seen = {}
    seen[signature] = datetime.datetime.now().isoformat(timespec="seconds")
    seen = dict(sorted(seen.items(), key=lambda item: item[1])[-keep_last:])
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".part", "w") as handle:
        json.dump(seen, handle, indent=1, sort_keys=True)
        handle.write("\n")
    os.replace(path + ".part", path)
    return signature


def decide(arguments=None, prober=None, world=None, project=None, keeps=None):
    """(code, line) of data/world against the tree, the probe deciding a change of the Godot steps' code alone (BAKE.10 G2): status()
    first; where it says `probe` (no probe remembered for this bake and code) and a release keep holds this bake (keep_for(): without one
    bake/release.sh --probe would bake a whole trial, and its exit 0 is no probe), `prober()` (default: run_release_probe()) runs and its
    exit decides: 0 fresh (remembered, FIX.574), 3 stale (an output changed), 75 unknown (a package runs), anything else FAILED (a Godot
    step of the bake fails with this code: the branch's own red). Codes: 0 fresh, 1 stale, 2 no manifest, 3 unknown (no keep, or the probe
    could not run), 4 the probe failed (the line names its log). The one place that turns "unknown until probed" into an answer for
    land.sh and quick_gate.sh (a change of src/shared/rooms/way_sides.gd, an edges script, said 3 to quick_gate.sh, which then could not
    class the bake's reds, 2026-12-04); tools/gate_auto.py still runs its own probe (ADR 0241)."""
    result = status(world, arguments, project)
    line = "bake data/world: %s" % result["reason"]
    if result["key"] is None:
        return 2, line
    if result["fresh"]:
        return 0, line
    if not result["probe"]:
        return 1, line
    if not keep_for(result["key"], keeps):
        return 3, "bake data/world: %s; no kept release to probe against (a bake answers it)" % result["reason"]
    code, log = (prober or run_release_probe)()
    if code == 0:
        remember_probe(world, project=project)
        return 0, "bake data/world: fresh (the Godot code change was probed now: outputs unchanged)"
    if code == 3:
        return 1, "bake data/world: stale: the probe says a Godot step's output changed (%s)" % result["reason"]
    if code == 75:
        return 3, "bake data/world: %s; the probe could not run (a package runs: exit 75; %s)" % (result["reason"], log)
    return 4, "bake data/world: FAILED: a Godot step of the bake fails with this code (bake/release.sh --probe exit %s; %s)" % (code, log)


def run_release_probe():
    """(bake/release.sh --probe's exit code, its log): 0 unchanged, 3 changed, 75 a package runs, else failed. The log is removed on 0."""
    from bake import paths as store_paths
    log = os.path.join(os.environ.get("TMPDIR") or store_paths.storage(), "release-probe.%d.log" % os.getpid())
    with open(log, "w") as handle:
        code = subprocess.call([os.path.join(PROJECT, "bake", "release.sh"), "--probe"], cwd=PROJECT, stdout=handle, stderr=subprocess.STDOUT)
    if code == 0:
        os.remove(log)
    return code, log


def probe_reason(found):
    """`godot code changed (N scripts): run release.sh --probe` for a change of the Godot steps' code alone (unknown until probed)."""
    files = {f for step in found["code"] if step in GODOT_STEPS for f in (found["code"][step] or ())}
    count = "%d scripts" % len(files) if files else "scripts"
    return "godot code changed (%s): unknown until probed, run bake/release.sh --probe" % count


def reason(found, stage):
    if not found["changed"]:
        steps = found.get("versions") or []
        return "fresh (the code of %s the same file for file; only the Python/numpy versions differ from the baking machine's)" \
            % ", ".join(steps) if steps else "fresh"
    parts = list(found["inputs"])
    for step, files in found["code"].items():
        if files is None:
            parts.append("code:%s" % step)
        else:
            shown = [os.path.relpath(f, PROJECT) if os.path.isabs(f) else f for f in files]
            parts.append("code:%s (%s)" % (step, ", ".join(shown[:4]) + (" and %d more" % (len(shown) - 4) if len(shown) > 4 else "")))
    parts += ["knob:" + k for k in found["knobs"]]
    return "stale from %s: %s" % (stage, "; ".join(parts))


# =============================================================================================================================
# The release's incremental start (FEAT.163 step 2)
# =============================================================================================================================
def _heights_statements():
    """The hand's height statements as the manifest names them (hand_layers "heights", relative to the project)."""
    from bake import hand_layers
    return os.path.relpath(hand_layers.path_of("heights"), PROJECT)


def keep_root():
    from bake import paths as store_paths
    return os.path.join(store_paths.storage(), "release-keep")


def keep_for(key, root=None):
    """The keep folder (release.sh) whose state.json names the bake `key`, or None."""
    for path in sorted(glob.glob(os.path.join(root or keep_root(), "*", "state.json"))):
        try:
            with open(path) as handle:
                state = json.load(handle)
        except (OSError, ValueError):
            continue
        if state.get("key") == key:
            return os.path.dirname(path)
    return None


def _run_ok(path):
    """A kept run is usable when its run.json is there and every snapshot folder it names resolves (a trial's run links its parent's:
    a release keep pruned since leaves them dangling)."""
    try:
        with open(os.path.join(path, "run.json")) as handle:
            record = json.load(handle)
    except (OSError, ValueError):
        return False
    return all(os.path.exists(os.path.join(path, entry["folder"])) for entry in record.get("snapshots", []))


def _runs_ok(state, *names):
    return all(state.get(n) and _run_ok(state[n]) for n in names)


# The outputs only the planes stage writes that a fresh worktree lacks (not in the store's pack): see plan()
PLANES_OUTPUTS = frozenset(manifest.CHECK_ONLY | {"side_kinds.json"})


def missing_outputs(record, folder):
    """The outputs `record` (a bake's manifest) names that are not in `folder`."""
    return sorted(n for n in record.get("outputs", {}) if not os.path.exists(os.path.join(folder, n)))


def mixed_outputs(record, folder):
    """FIX.671: [why] when `folder` is not one bake: its fine grid is not the one its world.json names. A store pull after a failed
    push put the store's older pack under this bake's world.json (s1127b: main's height_fine.bin under the new grid). Freshness is
    still the inputs' (an edited output alone is no change); this is two bakes' files in one folder. `record` is unused: the check
    holds world.json, an output of the same bake, to the grid."""
    try:
        with open(os.path.join(folder, "world.json")) as handle:
            grid = (json.load(handle).get("height_fine") or {}).get("sha256")
    except (OSError, ValueError):
        return []
    fine = os.path.join(folder, "height_fine.bin")
    if not grid or not os.path.exists(fine):
        return []
    digest = hashlib.sha256()
    with open(fine, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 22), b""):
            digest.update(block)
    return [] if digest.hexdigest() == grid else ["height_fine.bin is not the grid world.json names"]


# =============================================================================================================================
# FIX.880: a release that fails after its stage 1 (a Godot step, the world bake's own rule checks, found land, verify) keeps its
# stages. Before, its keep folder had no state (state.json moved aside while it ran and never written back), data/world held part of
# the new bake under the old manifest (FIX.671's "not one bake"), and the resume baked the whole world again from read in a new keep
# folder (bake1204, 2026-12-04: a one-function side-rule fix cost a second 34-minute bake). Now release.sh writes the failed run's
# state (save_attempt(): the record of what it baked from, its stage-1 run when stage 1 finished, its stage-2 run as far as it got)
# and the next release into the same world continues there (resume_keep()); plan() is the one answer of where it restarts.
# =============================================================================================================================
def kept_record(world, state):
    """The bake a keep's `state` holds against: a failed release's own record (state["attempt"], for the same world folder), else
    data/world's manifest when the state names its key. None: nothing kept to continue."""
    if not state:
        return None
    attempt = state.get("attempt")
    if attempt:
        return attempt.get("record") if state.get("world") == os.path.realpath(world) else None
    record = load(world)
    return record if record is not None and state.get("key") == record.get("key") else None


def unfinished(run):
    """The first stage from fine_field on (stage 2's own) that the run's run.json names no snapshot of, or None (it finished)."""
    try:
        with open(os.path.join(run, "run.json")) as handle:
            done = {e.get("name") for e in json.load(handle).get("snapshots", []) if e.get("kind", "stage") == "stage"}
    except (OSError, ValueError, TypeError):
        return "fine_field"
    return next((s for s in WORLD[WORLD.index("fine_field"):] if s not in done), None)


def _world_holds_attempt(world, attempt):
    record = load(world)
    return bool(record and attempt.get("world_key") and record.get("key") == attempt["world_key"]
                and not manifest.outputs_off(world, record.get("outputs", {})) and not mixed_outputs(record, world))


def attempt_record(arguments, project=None, environ=None):
    """What a release baked from (current() with its scratch files), its key, and the commit it ran at (finer_stages() reads that)."""
    record = current(arguments, project, environ)
    record["key"] = manifest.key({"inputs": record["inputs"], "code": record["code"]})
    try:
        record["commit"] = subprocess.run(["git", "rev-parse", "HEAD"], cwd=project or PROJECT, capture_output=True, text=True).stdout.strip() or None
    except OSError:
        record["commit"] = None
    return record


def save_attempt(keep, world, step, stage1, stage2, record):
    """FIX.880: the state of a release into `world` that failed at step `step`: `record` (attempt_record()), the stage-1 run (None when
    stage 1 did not finish) and the stage-2 run as far as it got (None when it made no snapshot). It replaces state.json.running."""
    held = load(world) if int(step) >= 8 else None          # stage 2 finished: data/world's manifest is this release's
    state = {"key": None, "world": os.path.realpath(world), "stage1": stage1 or None, "stage2": stage2 or None,
             "attempt": {"step": int(step), "record": record, "world_key": held and held.get("key")}}
    path = os.path.join(keep, "state.json")
    with open(path + ".part", "w") as handle:
        json.dump(state, handle, indent=1, sort_keys=True)
        handle.write("\n")
    os.replace(path + ".part", path)
    try:
        os.remove(os.path.join(keep, "state.json.running"))
    except OSError:
        pass
    return state


def resume_keep(world, root=None):
    """The keep folder a release into `world` continues in: the newest of the keep of world's bake (keep_for()) and a failed release's
    keep for the same world folder (save_attempt()). None: none, the release bakes in full in a new folder."""
    record = load(world)
    found = [keep_for(record.get("key"), root)] if record and record.get("key") else []
    for path in glob.glob(os.path.join(root or keep_root(), "*", "state.json")):
        try:
            with open(path) as handle:
                state = json.load(handle)
        except (OSError, ValueError):
            continue
        if isinstance(state, dict) and state.get("attempt") and kept_record(world, state) is not None:
            found.append(os.path.dirname(path))
    found = [f for f in found if f]
    return max(found, key=lambda f: os.path.getmtime(os.path.join(f, "state.json"))) if found else None


def _old_source(commit, rel, project=None):
    """`git show COMMIT:rel` as text, or None."""
    if not commit:
        return None
    try:
        shown = subprocess.run(["git", "show", "%s:%s" % (commit, rel)], cwd=project or PROJECT, capture_output=True, text=True)
    except OSError:
        return None
    return shown.stdout if shown.returncode == 0 else None


FINER = ("write", "planes")       # the stages a per-symbol answer may name (finer_stages()): after the story passes' fine_field


def finer_stages(code, record, state, project=None):
    """{file: stage} for the changed Python files of the world and planes steps whose bake-time source is known (the commit the bake
    recorded, or its runs' run.json, and its sum the one the bake recorded): the first stage that runs a changed symbol
    (code_stages.changed_stage()), kept only when it is one of FINER (write, planes). An earlier answer counts the whole file: a stage
    1 from fit..fine_field would start on the snapshot's story shifts, made by the old code (inputs there count from read for that,
    count_from(); code has no such rule yet). A file not known stays at its whole-file stage (code_stage_map())."""
    from bake import code_stages
    commits = [record.get("commit")]
    for run in ("stage2", "stage1"):
        try:
            with open(os.path.join((state or {}).get(run) or "", "run.json")) as handle:
                commits.append(json.load(handle).get("commit"))
        except (OSError, ValueError):
            pass
    commits = [c for i, c in enumerate(commits) if c and c not in commits[:i]]
    out = {}
    for step in ("world", "planes"):
        for rel in (code.get(step) or ()):
            kept = (record.get("code_files", {}).get(step) or {}).get(rel)
            if not rel.endswith(".py") or not kept:
                continue
            for commit in commits:
                text = _old_source(commit, rel, project)
                try:
                    same = text is not None and hashlib.sha256(manifest.normal_tree(ast.parse(text))).hexdigest() == kept
                except SyntaxError:
                    same = False
                if same:
                    stage = code_stages.changed_stage(rel, text)
                    if stage in FINER:
                        out[rel] = stage
                    break
    return out


def plan(world, keep, arguments, stage=1, environ=None, project=None, state_path=None):
    """Where a release into `world` starts, given the keep folder of world's last release (its snapshots and scratch inputs) and the
    arguments the new run passes (the scratch inputs made again: readings, settle, census, and for stage 2 the ledges).
    Stage 1 (the land, no ledges): ("full", None) when the bake must start at read..land or nothing is kept, ("skip", run) when nothing it
    reads changed, else (stage, the kept stage-1 run) to run --from-stage. Stage 2 (the ledges notched): the same against the kept
    stage-2 run, never earlier than fine_field (it starts from stage 1's land snapshot)."""
    state = None
    state_path = state_path or (os.path.join(keep, "state.json") if keep else None)
    if state_path and os.path.exists(state_path):
        with open(state_path) as handle:
            state = json.load(handle)
    record = kept_record(world, state)
    if record is None:
        return ("full", None, "no kept release for %s's bake" % world)
    attempt = state.get("attempt")
    now = current(arguments, project, environ)
    held = {k: v for k, v in now["inputs"].items() if not k.startswith("arg:") or k in record["inputs"]}
    found = diff(record, dict(now, inputs=held), os.path.join(world, "manifest.json"))
    names = found["changed"]
    if stage == 1:
        names = [n for n in names if n != "arg:ledges" and n != "code:ledges"]
    stages = code_stage_map(record, now)
    if attempt:     # per symbol only where a failed release is resumed (FIX.880); every other plan stages code by file
        stages.update(finer_stages(found["code"], record, state, project))
    start = earliest(names, regenerated=("facts", "godot", "ledges"), code=found["code"], stages=stages)
    why = reason(found, start) if names else "fresh"
    run = "stage1" if stage == 1 else "stage2"
    # stage 2's own start is fine_field on stage 1's land snapshot (release.sh's usual stage 2): "full" for it
    if not _runs_ok(state, run):
        return ("full", None, why + "; the kept %s run is gone" % run)
    if stage == 2 and attempt:
        # FIX.880: a failed release's stage 2 stopped part way: never later than the first stage its run did not finish. A run that
        # finished (the failure came after it: found land, manifest, verify) is skipped only while data/world still holds what it wrote
        left = unfinished(state[run])
        if left:
            why += "; the failed release's stage 2 stopped in %s" % left
        elif not _world_holds_attempt(world, attempt):
            left = "planes"
            why += "; data/world no longer holds the failed release's outputs"
        if left and (start is None or WORLD.index(start) > WORLD.index(left)):
            start = left
    elif stage == 2:
        # fresh only if every output the bake records is on disk (FIX.358): rock.bin and corridors.bin are gitignored check-only outputs
        # a fresh worktree lacks. The planes stage writes them (and side_kinds.json), so it alone reruns for them; any other missing
        # output has no known stage: the whole stage 2.
        mixed = mixed_outputs(record, world)
        if mixed:
            return ("full", None, why + "; not one bake: %s" % ", ".join(mixed))
        missing = missing_outputs(record, world)
        if missing:
            why = "outputs missing: %s" % ", ".join(missing)
            if not set(missing) <= PLANES_OUTPUTS:
                return ("full", None, why)
            if start is None or WORLD.index(start) > WORLD.index("planes"):
                start = "planes"
    if start is None:
        return ("skip", state[run], why)
    # --from-stage=S loads the snapshot of the stage before S: where that one cannot be loaded (its ctx.pkl gone), start earlier,
    # on the same readiness check snapshots.find() makes (the Codex review, 2026-11-28)
    while WORLD.index(start) >= WORLD.index("fine_field") + (stage == 2) and not resumable(state[run], WORLD[WORLD.index(start) - 1]):
        why += "; no resumable %s snapshot" % WORLD[WORLD.index(start) - 1]
        start = WORLD[WORLD.index(start) - 1]
    if WORLD.index(start) < WORLD.index("fine_field") + (stage == 2):
        return ("full", None, why)
    return (start, state[run], why)


def heights_only(world, keep, arguments, state_path=None, environ=None, project=None):
    """True when the only change since the kept release of `world` is the hand's height statements (FEAT.163 step 3): no other input, no
    code, no knob. Then stage 1's surface solves only the tiles the edit touches (bake/touched.py, world_bake.py --surface-tiles)."""
    record = load(world)
    state_path = state_path or (os.path.join(keep, "state.json") if keep else None)
    if record is None or not state_path or not os.path.exists(state_path):
        return False
    with open(state_path) as handle:
        state = json.load(handle)
    if state.get("key") != record.get("key"):
        return False
    now = current(arguments, project, environ)
    held = {k: v for k, v in now["inputs"].items() if not k.startswith("arg:") or k in record["inputs"]}
    found = diff(record, dict(now, inputs=held), os.path.join(world, "manifest.json"))
    # the Godot steps' code is judged by what they write (arg:settle, arg:census stay): a client edit leaves the fast path on
    names = [n for n in found["changed"] if n not in GODOT_CODE_NAMES and n != "arg:ledges"]
    return names == [_heights_statements()]


# Every output a Godot step of the bake writes (manifest.CODE's godot steps): a probe that leaves one out lets a change of that step's
# code land with no bake (FIX.428: the edge step's door looks landed unbaked, 2026-11-09). tests/test_bake_stale.py holds the two lists equal.
PROBED = (("settle", "settle_input.json"), ("census", "census_storyoff.json"), ("edges", "edges.json.gz"), ("ledges", "ledges.json"),
          ("ways", "ways.json.gz"))   # name, file in a keep folder


def probe(world, keep, arguments, state_path=None, environ=None, project=None):
    """BAKE.10 G2: the Godot outputs a probe made (`arguments`: settle, census, ledges -> path; release.sh --probe) held by content against
    the bake in `world` (its manifest's recorded sums, else the keep's file of the same name). Returns {changed: [arg:names],
    probed: [names], stage1: (start, run, why), stage2: ...}: the outputs that differ, and where each stage would start (plan()) with
    them. No output differs: nothing is stale on the Godot side, however the code changed."""
    record = load(world) or {}
    held = record.get("inputs", {})
    changed, probed = [], []
    for name, filename in PROBED:
        path = (arguments or {}).get(name)
        if not path or not os.path.exists(path):
            continue
        probed.append(name)
        mine = manifest._file_sha(path)
        kept = held.get("arg:" + name)
        if kept is None and keep and os.path.exists(os.path.join(keep, filename)):
            kept = manifest._file_sha(os.path.join(keep, filename))
        if kept != mine:
            changed.append("arg:" + name)
    plans = {stage: plan(world, keep, arguments, stage, environ, project, state_path) for stage in (1, 2)}
    return {"changed": changed, "probed": probed, "stage1": plans[1], "stage2": plans[2]}


def save_state(keep, world, stage1, stage2):
    record = load(world)
    save_state_as(keep, world, record and record.get("key"), stage1, stage2)


def save_state_as(keep, world, key, stage1, stage2):
    state = {"key": key, "world": os.path.realpath(world), "stage1": stage1, "stage2": stage2}
    path = os.path.join(keep, "state.json")
    with open(path + ".part", "w") as handle:
        json.dump(state, handle, indent=1, sort_keys=True)
        handle.write("\n")
    os.replace(path + ".part", path)


def prune_keeps(keep_count, root=None, say=print):
    """Removes the keep folders beyond the newest `keep_count` (by state.json's time; a folder without one is a run that stopped)."""
    root = root or keep_root()
    folders = [f for f in glob.glob(os.path.join(root, "*")) if os.path.isdir(f) and os.path.basename(f) != TRIALS]
    def made(folder):
        state = os.path.join(folder, "state.json")
        return os.path.getmtime(state if os.path.exists(state) else folder)
    import shutil
    for folder in sorted(folders, key=made)[:-keep_count] if keep_count > 0 else folders:
        shutil.rmtree(folder, ignore_errors=True)
        say("release keep: pruned %s" % os.path.basename(folder))


# =============================================================================================================================
# Kept trials (C2 of the bake-speed plan)
# =============================================================================================================================
# A trial (release.sh --out=DIR) keeps by default in its own keep folder, <keep root>/trials/<DIR's name>, so that the next trial into
# DIR starts each stage where the change is. It never writes the release's keeps (seed() only reads one); at most TRIAL_KEEPS stay,
# the oldest pruned first, and a release's keeps are never pruned by a trial.
TRIALS = "trials"
TRIAL_KEEPS = 3                # three tracks preview in turn (bake/land: hills+canyons, Entrances, New Followups); with 2 a canyons
                               # preview was pruned by the next two before its snapshots were read (2026-11-12)
STOPPED_AFTER = 2 * 86400      # a trial keep without state.json (a run that stopped) is pruned after this many seconds, not before


def trials_root(root=None):
    return os.path.join(root or keep_root(), TRIALS)


def seed(trial_keep, out, base=None, root=None, say=print):
    """A first trial on a branch starts from the release data/world is, if the release's keep is still there: the keep's files but its
    runs (settle input, census, ledges, stage 1's land, the surface resume and tile folders) are copied into `trial_keep`, data/world's
    outputs and manifest.json into `out`, and a state.json names the same two kept runs, which stay in the release's keep and are only
    read (a trial run links their snapshots). True when seeded; False (nothing written) without a release keep, without both runs, or
    when `base` does not hold its outputs as its manifest says."""
    import shutil
    base = base or os.path.join(PROJECT, "data", "world")
    record = load(base)
    source = keep_for(record.get("key"), root) if record else None
    if source is None:
        return False
    with open(os.path.join(source, "state.json")) as handle:
        state = json.load(handle)
    if not _runs_ok(state, "stage1", "stage2") or manifest.outputs_off(base, record["outputs"]):
        return False
    shutil.rmtree(trial_keep, ignore_errors=True)
    os.makedirs(trial_keep)
    for name in sorted(os.listdir(source)):
        if name in ("runs", "state.json", "state.json.running") or (name.startswith("step") and name.endswith(".log")):
            continue
        path = os.path.join(source, name)
        if os.path.isdir(path):
            shutil.copytree(path, os.path.join(trial_keep, name), symlinks=True)
        else:
            shutil.copy2(path, os.path.join(trial_keep, name))
    os.makedirs(out, exist_ok=True)
    for name in sorted(record["outputs"]) + ["manifest.json"]:
        if os.path.exists(os.path.join(base, name)):
            shutil.copy2(os.path.join(base, name), os.path.join(out, name))
    save_state_as(trial_keep, out, record.get("key"), state["stage1"], state["stage2"])
    say("trial keep: seeded from %s (%d MB)" % (os.path.basename(source), _du(trial_keep) // 2 ** 20))
    return True


def _du(folder):
    return sum(os.path.getsize(os.path.join(b, f)) for b, _d, files in os.walk(folder) for f in files if os.path.isfile(os.path.join(b, f)))


def prune_trials(keep_count=TRIAL_KEEPS, root=None, say=print, now=None):
    """Removes the trial keeps beyond the newest `keep_count` that hold a state.json, oldest first; one without a state.json (running,
    or a run that stopped) goes only after STOPPED_AFTER seconds. The release's keeps are never touched."""
    import shutil
    import time
    now = time.time() if now is None else now
    folders = [f for f in glob.glob(os.path.join(trials_root(root), "*")) if os.path.isdir(f)]
    done = sorted((f for f in folders if os.path.exists(os.path.join(f, "state.json"))), key=lambda f: os.path.getmtime(os.path.join(f, "state.json")))
    doomed = done[:-keep_count] if keep_count > 0 else done
    doomed += [f for f in folders if f not in done and now - os.path.getmtime(f) > STOPPED_AFTER]
    for folder in doomed:
        shutil.rmtree(folder, ignore_errors=True)
        say("trial keep: pruned %s" % os.path.basename(folder))


# =============================================================================================================================
def _arguments(pairs):
    out = {}
    for pair in pairs or ():
        name, _, path = pair.partition("=")
        if name not in manifest.ARGUMENT_INPUTS:
            raise SystemExit("stale.py: %s is no argument input (%s)" % (name, ", ".join(sorted(manifest.ARGUMENT_INPUTS))))
        out[name] = path
    return out


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv[:1] == ["plan"]:
        parser = argparse.ArgumentParser(prog="stale.py plan")
        parser.add_argument("world")
        parser.add_argument("--keep", default=None)
        parser.add_argument("--stage", type=int, default=1, choices=(1, 2))
        parser.add_argument("--state", default=None, help="the keep folder's state (default KEEP/state.json; release.sh moves it aside while it runs)")
        parser.add_argument("arguments", nargs="*", metavar="NAME=PATH")
        args = parser.parse_args(argv[1:])
        start, run, why = plan(args.world, args.keep, _arguments(args.arguments), args.stage, state_path=args.state)
        print("stage%d %s %s" % (args.stage, start, run or "-"))
        print("why %s" % why)
        return 0
    if argv[:1] == ["probe"]:         # stale.py probe WORLD --keep K --state S NAME=PATH...: the verdict and where each stage would start
        parser = argparse.ArgumentParser(prog="stale.py probe")
        parser.add_argument("world")
        parser.add_argument("--keep", default=None)
        parser.add_argument("--state", default=None)
        parser.add_argument("arguments", nargs="*", metavar="NAME=PATH")
        args = parser.parse_args(argv[1:])
        found = probe(args.world, args.keep, _arguments(args.arguments), args.state)
        left = [n for n in ("settle", "census", "ledges") if n not in found["probed"]]
        print("probe: unchanged (%s written again, the same content as the bake's)%s" % (", ".join(found["probed"]), "; %s not probed" % ", ".join(left) if left else "")
              if not found["changed"] else "probe: stale: %s changed" % ", ".join(found["changed"]))
        for stage in (1, 2):
            start, run, why = found["stage%d" % stage]
            print("stage%d %s %s (%s)" % (stage, start, run or "-", why))
        return 1 if found["changed"] else 0
    if argv[:1] == ["probed-ok"]:     # stale.py probed-ok [DIR]: a probe found DIR's bake unchanged under this code (FIX.574)
        signature = remember_probe(argv[1] if len(argv) > 1 else None)
        print("probe remembered" if signature else "probe not remembered: no manifest.json")
        return 0 if signature else 2
    if argv[:1] == ["heights-only"]:      # stale.py heights-only WORLD --keep K --state S NAME=PATH...: yes or no
        parser = argparse.ArgumentParser(prog="stale.py heights-only")
        parser.add_argument("world")
        parser.add_argument("--keep", default=None)
        parser.add_argument("--state", default=None)
        parser.add_argument("arguments", nargs="*", metavar="NAME=PATH")
        args = parser.parse_args(argv[1:])
        print("yes" if heights_only(args.world, args.keep, _arguments(args.arguments), args.state) else "no")
        return 0
    if argv[:1] == ["reach"]:         # stale.py reach WORLD --keep K --state S NAME=PATH... [--json]: the rooms/rects the change reaches (bake/reach.py)
        parser = argparse.ArgumentParser(prog="stale.py reach")
        parser.add_argument("world")
        parser.add_argument("--keep", default=None)
        parser.add_argument("--state", default=None)
        parser.add_argument("--json", action="store_true")
        parser.add_argument("arguments", nargs="*", metavar="NAME=PATH")
        args = parser.parse_args(argv[1:])
        from bake import reach
        found = reach.reach(args.world, args.keep, _arguments(args.arguments), args.state)
        print(json.dumps(found, indent=1) if args.json else found["line"])
        return 0
    if argv[:1] == ["trial-keep"]:     # stale.py trial-keep OUT: the trial keep (trials/<name>) holding OUT's bake, or empty
        record = load(argv[1])
        print(keep_for(record.get("key"), trials_root()) or "" if record else "")
        return 0
    if argv[:1] == ["seed"]:          # stale.py seed TRIAL_KEEP OUT: exit 0 seeded from data/world's kept release, 1 not
        return 0 if seed(argv[1], argv[2]) else 1
    if argv[:1] == ["prune-trials"]:  # stale.py prune-trials [COUNT]
        prune_trials(int(argv[1]) if len(argv) > 1 else TRIAL_KEEPS)
        return 0
    if argv[:1] == ["keep"]:          # stale.py keep DIR: the keep folder a release into DIR continues in (empty when none; resume_keep())
        print(resume_keep(argv[1]) or "")
        return 0
    if argv[:1] == ["attempt"]:       # stale.py attempt KEEP DIR STEP STAGE1_RUN|- STAGE2_RUN|- NAME=PATH...: a failed release's state (FIX.880)
        keep, world, step, stage1, stage2 = argv[1:6]
        arguments = {k: v for k, v in _arguments(argv[6:]).items() if v and os.path.exists(v)}
        save_attempt(keep, world, int(step), None if stage1 == "-" else stage1, None if stage2 == "-" else stage2, attempt_record(arguments))
        print("release: failed at step %s; kept for the resume in %s (stage 1 %s, stage 2 %s)" % (
            step, keep, "kept" if stage1 != "-" else "not finished", "as far as it got" if stage2 != "-" else "not begun"))
        return 0
    if argv[:1] == ["save"]:          # stale.py save KEEP DIR STAGE1_RUN STAGE2_RUN [KEEP_COUNT]
        save_state(argv[1], argv[2], argv[3], argv[4])
        if len(argv) > 5:
            prune_keeps(int(argv[5]))
        return 0
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("dir", nargs="?", default=None)
    parser.add_argument("--map", default=None)
    parser.add_argument("--against", default=None, metavar="OTHER", help="another bake folder: what differs between their manifests")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--decide", action="store_true", help="data/world, the probe deciding a change of the Godot code alone")
    args = parser.parse_args(argv)
    if args.decide:
        code, line = decide({"map": args.map} if args.map else None)
        print(line)
        return code
    if args.against:
        a, b = load(args.against), load(args.dir or os.path.join(PROJECT, "data", "world"))
        if a is None or b is None:
            print("stale: no manifest.json in %s" % (args.against if a is None else args.dir))
            return 2
        found = diff(a, b)
        found["earliest"] = earliest(found["changed"])
        print(json.dumps(found, indent=1) if args.json else "bakes %s" % ("made of the same inputs, code and knobs" if not found["changed"]
                                                                         else "differ: " + reason(found, found["earliest"])))
        return 0 if not found["changed"] else 1
    result = status(args.dir, {"map": args.map} if args.map else None)
    if args.json:
        print(json.dumps(result, indent=1))
    else:
        print("bake %s: %s" % (args.dir or "data/world", result["reason"]))
    return 2 if result["key"] is None else 0 if result["fresh"] else 3 if result["probe"] else 1


if __name__ == "__main__":
    sys.exit(main())
