#!/usr/bin/env python3
"""A failed release bake kept and resumed at its failed step (the user, 2026-12-09: "Every step is SINGLE, every step is RESUMABLE").

bake/release.sh --run calls it: a failed run's work folder (its inputs/, world/, runs/ and step logs) leaves the release-bake.* sweep for
bake_failed()/<when>-<label>/ with failed.json beside it; `release.sh --run --resume=DIR [--from=TAG]` continues there. The steps
are bake/recipe.py RELEASE_STEPS (tag: the code its command runs); failed.json holds the sha256 of every file of every step's code
and of the inputs (data/ but data/world, and the map), so a resume whose earlier steps' code or inputs changed is refused, naming the
earliest step it must start from. File level: a changed file refuses every step whose code holds it (PERF.91 makes it exact).
Runs as `python3 -m bake.release_resume VERB` from the project (bake/release.sh).

    keep   --work DIR --tag T --title S --done "T ..." --map MAP --label L --left-out "T ..." [--record FILE] -- ARGV...
           the failed run kept (moved out of the scratch unless it is a kept run already) and failed.json written; prints the folder
    check  --work DIR [--from T] --map MAP --left-out "T ..."
           exit 0 and two lines (the tag to start from, the folder the run began in) when every step before it ran with today's
           code and inputs and the folder can be made what it was at that step's start; exit 4 and the step to start from otherwise
    check ... --manual
           the operator's override: every reason it would refuse printed and kept in failed.json "overrides"; exit 0 and the same two lines
    rewind --work DIR --from T [--manual]
           the folder made what it was at step T's start (bake/step_run.py begun()): the files and folders made since removed, the files
           changed since brought back from the kept copy of the step that made them. The steps from T then run as in any run
    sweep  [--except DIR]
           kept runs older than KEEP_DAYS, and all but the newest KEEP_RUNS, removed
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time

from bake import recipe
from bake.shared import manifest, paths

FAILED = "failed.json"
WORLD = os.path.join("data", "world")
KEEP_DAYS = 3
KEEP_RUNS = 3
REFUSED = 4


def bake_failed(name=""):
    """Where a failed release bake's work folder is kept for its resume: <scratch>/bake-failed[/<name>], out of the release-bake.* folders
    release.sh sweeps and inside paths.scratch(), so the bake's reads treat a resumed folder as the run's own (bake/shared/reads.py) and keeping
    it is a rename."""
    base = os.path.join(paths.scratch(), "bake-failed")
    os.makedirs(base, exist_ok=True)
    return os.path.join(base, name) if name else base


def _file_sha(path):
    if not os.path.isfile(path):
        return "missing"
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def step_sums(tag, python=True):
    """{file: sha256} of the code of one step of recipe.RELEASE_STEPS: its Python entries' import graph (`python`), its Godot scripts' reach (with
    those of its manifest.STEP_CODE rows) with the engine and the native libraries (manifest.godot_sums()), its files."""
    code = recipe.RELEASE_STEPS[tag]
    rows = [manifest.step_row(name) for name in code.rows]
    entries = tuple(code.python) + tuple(entry for row in rows for entry in row.python)
    godot = tuple(code.godot) + tuple(script for row in rows for script in row.godot)
    sums = manifest.python_file_sums(*entries, stop=manifest.STOP) if entries and python else {}
    if godot:
        sums.update(manifest.godot_sums(godot))
    for rel in code.files:
        sums[rel] = _file_sha(os.path.join(manifest.PROJECT, rel))
    return sums


def code_sums():
    """{tag: {file: sha256}} of every step of recipe.RELEASE_STEPS (step_sums())."""
    return {tag: step_sums(tag) for tag in recipe.RELEASE_STEPS}


def _tree(folder, name):
    out = {}
    for base, dirs, files in os.walk(folder):
        dirs.sort()
        for file in sorted(files):
            full = os.path.join(base, file)
            out[name(full)] = _file_sha(full)
    return out


def input_sums(map_path):
    """{file: sha256} of the bake's inputs: data/ but data/world (the release's own outputs), and the map when it is not under data/."""
    project = manifest.PROJECT
    world = os.path.join(project, WORLD)
    out = {}
    for base, dirs, files in os.walk(os.path.join(project, "data")):
        dirs[:] = sorted(d for d in dirs if os.path.join(base, d) != world)
        for file in sorted(files):
            full = os.path.join(base, file)
            out[os.path.relpath(full, project)] = _file_sha(full)
    held = os.path.realpath(map_path)
    if not held.startswith(os.path.realpath(os.path.join(project, "data")) + os.sep):
        if os.path.isdir(held):
            out.update(_tree(held, lambda full: "map:" + os.path.relpath(full, held)))
        else:
            out["map:" + os.path.basename(held)] = _file_sha(held)
    return out


def _commit():
    try:
        return subprocess.run(["git", "rev-parse", "HEAD"], cwd=manifest.PROJECT, capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def _kept(work):
    return os.path.realpath(work).startswith(os.path.realpath(bake_failed()) + os.sep)


def _record(work):
    with open(os.path.join(work, FAILED)) as handle:
        return json.load(handle)


def _words(text):
    return (text or "").split()


def _rows(tags):
    from bake import step_run
    from bake.shared import store
    if not os.path.isfile(paths.bake_store()):
        return {}
    held = store.Store(paths.bake_store(), create=False)
    try:
        reader = held.reader()
        return {tag: reader.get(step_run.kind_of(tag), step_run.KEY) for tag in tags}
    finally:
        held.close()


def step_records(tags):
    """{tag: the key of its record (bake/step_run.py)} of the steps of `tags` that have one: which run each record is."""
    return {tag: row["key"] for tag, row in _rows(tags).items() if row}


def keep(work, tag, title, done, map_path, label, left_out, argv, record=None):
    """Keep the failed run `work` for its resume and write its failed.json; the kept folder. Everything failed.json holds is worked out
    before the folder moves."""
    kept = _kept(work)
    began_in = _record(work).get("began_in", os.path.realpath(work)) if kept else os.path.realpath(work)
    try:
        code, code_error = code_sums(), ""
    except (SyntaxError, ValueError, OSError) as error:
        code, code_error = {}, "%s: %s" % (type(error).__name__, error)
    failed = {"tag": tag, "title": title, "when": time.strftime("%Y-%m-%dT%H:%M:%S"), "commit": _commit(), "argv": argv,
              "done": done, "left_out": left_out, "map": os.path.realpath(map_path), "began_in": began_in,
              "code": code, "code_error": code_error, "inputs": input_sums(map_path), "records": step_records(done)}
    if kept:
        dest = os.path.realpath(work)
    else:
        name = "%s-%s" % (time.strftime("%Y%m%d-%H%M%S"), label)
        dest = bake_failed(name)
        count = 1
        while os.path.exists(dest):
            count += 1
            dest = bake_failed("%s-%d" % (name, count))
        shutil.move(work, dest)
    paths.write_json(os.path.join(dest, FAILED), failed, sort_keys=True)
    if record:
        with open(record, "w") as handle:
            handle.write(dest + "\n")
    return dest


def rewound(work, start, manual=False):
    """What makes `work` the folder step `start` began in (bake/step_run.py begun()): {"remove": the files made since, "folders": the folders made
    since, deepest first, "missing": the folders gone since, "back": {file changed or gone since: the step that made it, whose kept copy holds
    it}}, or {"refused": (the step to start from, why)}: the folder has no note of that start, or a file a step before `start` made was changed
    since and that step kept no copy of it, so only its maker can make it again. With `manual` nothing is refused: what cannot be rewound
    stays as the kept folder holds it and is listed under "refusals" [(step, why), ...]."""
    from bake import step_run
    from bake.shared import step_keep
    note = step_run.begun(work)
    order = note["order"]
    refusals = []
    if start not in note["files"]:
        first = order[0] if order else list(recipe.RELEASE_STEPS)[0]
        if not order:
            refusal = (first, "the kept run has no note of its folder at its steps' starts (%s): it cannot be resumed, run the bake anew"
                       % step_run.BEGUN)
        else:
            refusal = (order[-1], "step %s never began in the kept run" % start)
        if not manual:
            return {"refused": refusal}
        return {"remove": [], "folders": [], "missing": [], "back": {}, "refusals": [refusal]}
    then, folders_then = note["files"][start], note["folders"][start]
    now, folders_now = step_run.state(work)
    at = order.index(start)
    back, copies = {}, {}
    for rel in sorted(rel for rel, stamp in then.items() if now.get(rel) != stamp):
        maker = next((order[i - 1] for i in range(at, 0, -1) if note["files"][order[i]].get(rel) != note["files"][order[i - 1]].get(rel)), None)
        if maker is None:
            refusal = (order[0], "%s, in the folder before its first step, was changed since: it cannot be resumed, run the bake anew" % rel)
        else:
            if maker not in copies:
                key = note["kept"].get(maker)
                copies[maker] = step_keep.held(step_run.step_name(maker), key)[0] if key else None
            if copies[maker] is not None and rel in copies[maker]["files"]:
                back[rel] = maker
                continue
            refusal = (maker, "a later step changed %s, which step %s made, and no kept copy of step %s holds it" % (rel, maker, maker))
        if not manual:
            return {"refused": refusal}
        refusals.append(refusal)
    plan = {"remove": sorted(set(now) - set(then)), "folders": sorted(set(folders_now) - set(folders_then), key=lambda rel: (-rel.count("/"), rel)),
            "missing": sorted(set(folders_then) - set(folders_now)), "back": back}
    if manual:
        plan["refusals"] = refusals
    return plan


def rewind(work, start, manual=False):
    """Make `work` the folder step `start` began in (rewound()); the lines saying what was done. ValueError where it cannot be, unless `manual`:
    then what cannot be rewound is left as the kept folder holds it."""
    from bake import step_run
    from bake.shared import step_keep
    work = os.path.realpath(work)
    plan = rewound(work, start, manual)
    if "refused" in plan:
        raise ValueError("start from %s: %s" % plan["refused"])
    for rel in plan["remove"]:
        os.remove(os.path.join(work, rel))
    for rel in plan["folders"]:
        os.rmdir(os.path.join(work, rel))
    for rel in plan["missing"]:
        os.makedirs(os.path.join(work, rel), exist_ok=True)
    makers = {}
    for rel, maker in plan["back"].items():
        makers.setdefault(maker, []).append(rel)
    for maker, names in sorted(makers.items()):
        step_keep.bring(step_run.step_name(maker), names, work)
    said = ["release resume: the folder is as step %s found it: %d files and %d folders made since removed" % (start, len(plan["remove"]),
                                                                                                           len(plan["folders"]))]
    said += ["release resume: %s back from the kept copy of step %s" % (", ".join(sorted(names)[:6]) + (" and %d more" % (len(names) - 6)
                                                                                                    if len(names) > 6 else ""), maker)
             for maker, names in sorted(makers.items())]
    return said


def check(work, start, map_path, left_out):
    """(start tag, None) when a resume of `work` from `start` (default: its failed step) is safe, else (the step to start from, why): every step
    before the start still holds (steps_hold()) and the folder can be made what it was at the start (rewound())."""
    start, why = steps_hold(work, start, map_path, left_out)
    if why:
        return start, why
    return rewound(os.path.realpath(work), start).get("refused") or (start, None)


def steps_hold(work, start, map_path, left_out):
    """(start tag, None) when every step before `start` (default: the failed step of `work`) ran with today's code and inputs, else (the step to
    start from, why): the first of step_reasons()."""
    start, reasons = step_reasons(work, start, map_path, left_out)
    return reasons[0] if reasons else (start, None)


def step_reasons(work, start, map_path, left_out):
    """(start tag, [(the step to start from, why), ...]): every reason a resume of `work` from `start` (default: its failed step) would be
    refused for a step before it, in step order. A step whose record (bake/step_run.py) is the failed run's own is checked by that record's
    rule (step_run.still()); a step with none by its code sums and the bake's inputs as the failed run kept them."""
    failed = _record(work)
    order = list(recipe.RELEASE_STEPS)
    tag = failed.get("tag") or ""
    start = start or tag or order[0]
    if start not in order:
        return start, [(order[0], "no step %s (the steps: %s)" % (start, " ".join(order)))]
    reasons = []
    if tag in order and order.index(start) > order.index(tag):
        reasons.append((tag, "--from=%s is after the failed step %s" % (start, tag)))
    while start in left_out and order.index(start) + 1 < len(order):
        start = order[order.index(start) + 1]
    if sorted(left_out) != sorted(failed.get("left_out", [])):
        reasons.append((order[0], "the failed run left out %s, this one %s: resume with the same options" % (
            " ".join(failed.get("left_out", [])) or "nothing", " ".join(left_out) or "nothing")))
    before = [t for t in order[:order.index(start)] if t not in left_out]
    reasons += [(t, "step %s did not finish in the failed run" % t) for t in before if t not in failed.get("done", [])]
    before = [t for t in before if t in failed.get("done", [])]
    if not before:
        return start, reasons
    from bake import step_run
    from bake.shared import store
    kept = failed.get("records", {})
    rows = _rows(before)
    static = []
    held = store.Store(paths.bake_store(), create=False) if os.path.isfile(paths.bake_store()) else None
    try:
        reader = held.reader() if held is not None else None
        for step in before:
            row = rows.get(step)
            if row and kept.get(step) == row["key"]:
                ok, why = step_run.still(step, row, os.path.realpath(work), reader)
                if not ok:
                    reasons.append((step, why))
            else:
                static.append(step)
    finally:
        if held is not None:
            held.close()
    if not static:
        return start, reasons
    if failed.get("code_error") or not failed.get("code"):
        reasons.append((static[0], "the failed run's code was not recorded (%s)" % (failed.get("code_error") or "no code sums")))
        return start, reasons
    held_inputs, now_inputs = failed.get("inputs", {}), input_sums(map_path)
    moved = sorted(f for f in set(held_inputs) | set(now_inputs) if held_inputs.get(f) != now_inputs.get(f))
    if moved:
        reasons.append((static[0], "an input changed: %s" % ", ".join(moved[:5]) + (" and %d more" % (len(moved) - 5) if len(moved) > 5 else "")))
    now = code_sums()
    for step in static:
        held_sums, sums = failed["code"].get(step, {}), now.get(step, {})
        changed = sorted(f for f in set(held_sums) | set(sums) if held_sums.get(f) != sums.get(f))
        if changed:
            reasons.append((step, "%s changed" % ", ".join(changed[:5]) + (" and %d more" % (len(changed) - 5) if len(changed) > 5 else "")))
    return start, reasons


def override(work, start, map_path, left_out):
    """A manual resume (release.sh --manual): (start tag, every reason check() would refuse it for). The reasons are written into failed.json
    as an operator override; the folder is rewound as far as it can be and the steps from `start` run whatever the reasons."""
    start, reasons = step_reasons(work, start, map_path, left_out)
    if start in recipe.RELEASE_STEPS:
        reasons += rewound(os.path.realpath(work), start, manual=True).get("refusals", [])
    failed = _record(work)
    failed.setdefault("overrides", []).append({"from": start, "when": time.strftime("%Y-%m-%dT%H:%M:%S"), "commit": _commit(),
                                               "reasons": [{"step": step, "why": why} for step, why in reasons]})
    paths.write_json(os.path.join(work, FAILED), failed, sort_keys=True)
    return start, reasons


def sweep(keep_except=None):
    """Remove the kept runs older than KEEP_DAYS and all but the newest KEEP_RUNS (never `keep_except`); the removed folders."""
    root = bake_failed()
    spared = os.path.realpath(keep_except) if keep_except else ""
    runs = []
    for name in os.listdir(root):
        folder = os.path.join(root, name)
        if os.path.isdir(folder) and not os.path.islink(folder) and os.path.realpath(folder) != spared:
            runs.append((os.path.getmtime(folder), folder))
    runs.sort(reverse=True)
    removed = []
    for at, (when, folder) in enumerate(runs):
        if at >= KEEP_RUNS or time.time() - when > KEEP_DAYS * 86400:
            shutil.rmtree(folder, ignore_errors=True)
            removed.append(folder)
    return removed


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    rest = []
    if "--" in argv:
        at = argv.index("--")
        argv, rest = argv[:at], argv[at + 1:]
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("keep")
    for name in ("work", "tag", "title", "done", "map", "label", "left-out", "record"):
        one.add_argument("--" + name, default="")
    two = sub.add_parser("check")
    for name in ("work", "from", "map", "left-out"):
        two.add_argument("--" + name, default="")
    two.add_argument("--manual", action="store_true")
    four = sub.add_parser("rewind")
    for name in ("work", "from"):
        four.add_argument("--" + name, default="")
    four.add_argument("--manual", action="store_true")
    three = sub.add_parser("sweep")
    three.add_argument("--except", dest="spared", default="")
    a = parser.parse_args(argv)
    if a.what == "keep":
        print(keep(a.work, a.tag, a.title, _words(a.done), a.map, a.label, _words(a.left_out), rest, a.record or None))
        return 0
    if a.what == "check":
        if not os.path.isfile(os.path.join(a.work, FAILED)):
            print("release resume: %s holds no %s (a failed run kept by bake/release.sh)" % (a.work, FAILED), file=sys.stderr)
            return REFUSED
        if a.manual:
            start, reasons = override(a.work, getattr(a, "from"), a.map, _words(a.left_out))
            if start not in recipe.RELEASE_STEPS:
                print("release resume refused: no step %s" % start, file=sys.stderr)
                return REFUSED
            for step, why in reasons:
                print("release resume override (--manual): would start from %s: %s" % (step, why), file=sys.stderr)
            print(start)
            print(_record(a.work).get("began_in", ""))
            return 0
        start, why = check(a.work, getattr(a, "from"), a.map, _words(a.left_out))
        if why:
            print("release resume refused: start from %s: %s" % (start, why), file=sys.stderr)
            return REFUSED
        print(start)
        print(_record(a.work).get("began_in", ""))
        return 0
    if a.what == "rewind":
        try:
            print("\n".join(rewind(a.work, getattr(a, "from"), a.manual)))
        except ValueError as refusal:
            print("release resume refused: %s" % refusal, file=sys.stderr)
            return REFUSED
        return 0
    for folder in sweep(a.spared or None):
        print("release.sh: removed the kept failed run %s (older than %d days or past the newest %d)" % (folder, KEEP_DAYS, KEEP_RUNS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
