"""A release step run once, or kept (PERF.91 B4, ADR 0314): the one wrapper every step of bake/release.sh goes through.

    python3 -m bake.step_run run --tag TAG --work DIR --log FILE -- COMMAND...

A step's record (kind `<step>.run`, key `run`, in the piece store) holds what its last run read and ran: its arguments, its static code (its Godot
reach and files, and for a step with no Python entry that records, its Python graph), the files it was handed by content, and, for a step with a
Python entry (recipe Code.entry), launched through bake/shared/step_record.py (launched()), the data it read (bake/shared/reads.py), the code it ran
(bake/shared/code_ran.py) and the piece kinds it read and wrote with their seqs (bake/shared/store.py), its Python children's included. When every
part is as it was, the step runs nothing: the files its last run changed in the release's folder come back from bake/shared/step_keep.py (written
to MARKER). Otherwise it runs as its own process and, if it ends well, its record and its changed files are kept. recipe.RELEASE_STEPS says which
steps always run (Code.always, with the reason). Either way WHY holds the step's one line: "kept" or the reason it ran."""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time

from bake import recipe, release_resume
from bake.shared import code_ran, manifest, paths, reads, step_keep, step_record, store

KEY = "run"
MARKER = ".store/kept-%s"
WHY = ".store/why-%s"
LAUNCHER = ["-m", "bake.shared.step_record"]
CODE_FILES = (".py", ".sh", ".gd")
SUFFIX = ".run"


def step_name(tag):
    return "release_" + tag


def kind_of(tag):
    return step_name(tag) + SUFFIX


def normalize(text, work):
    return re.sub(r"<work>/runs/[^/\s]+", "<work>/runs/<run>", text.replace(work, "<work>"))


def launched(words, entry):
    """`words` with the Python process that runs `entry` (`python -m ENTRY`, `python path/ENTRY.py`) started through bake/shared/step_record.py.
    ValueError when no word starts it: a step whose record could never begin."""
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


def _said(work, tag, line):
    path = os.path.join(work, WHY % tag)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(line + "\n")


def handed(words, work):
    """{name: sha256} of the files and folders the command was handed (its words or the value of a `--name=value` word) that are no code; of a
    folder inside the work folder only the files a kept copy restores (step_keep.wanted(): of a snapshot run, what a later stage loads)."""
    out, machinery = {}, reads.machinery()
    for word in words:
        for candidate in (word, word.partition("=")[2]):
            full = os.path.realpath(candidate) if candidate else ""
            if not full or full.endswith(CODE_FILES) or not os.path.exists(full) or reads.ignored(full, "f", machinery):
                continue
            if os.path.isdir(full):
                for base, dirs, files in os.walk(full):
                    dirs.sort()
                    for name in sorted(files):
                        path = os.path.join(base, name)
                        inside = os.path.relpath(path, work).replace(os.sep, "/")
                        if inside.startswith("../") or step_keep.wanted(inside):
                            out[normalize(path, work)] = reads.file_sha(path)
            else:
                out[normalize(full, work)] = reads.file_sha(full)
    return out


def identity(tag, code, words, work):
    return {"argv": [normalize(word, work) for word in words], "knobs": manifest.knobs(),
            "static": release_resume.step_sums(tag, python=not code.entry), "handed": handed(words, work)}


def differs(held, now):
    """The names that differ between two {name: value} maps, sorted."""
    return sorted(name for name in set(held) | set(now) if held.get(name) != now.get(name))


def current(row, now, code, work, reader):
    """(whether the step may be kept, why not): the record of its last run against what is now."""
    if not row:
        return False, "no record"
    old = row["now"]
    if old["argv"] != now["argv"]:
        return False, "its arguments changed"
    if old["knobs"] != now["knobs"]:
        return False, "a knob changed: %s" % ", ".join(differs(old["knobs"], now["knobs"]))
    if old["static"] != now["static"]:
        return False, "its static code changed: %s" % ", ".join(differs(old["static"], now["static"])[:4])
    written = set(row.get("written", ()))
    given = {name: sha for name, sha in now["handed"].items() if name not in written}
    if old["handed"] != given:
        return False, "a file it was handed changed: %s" % ", ".join(differs(old["handed"], given)[:4])
    return _recorded(row, code, work, reader)


def still(tag, row, work, reader):
    """(whether the last run of step `tag` still holds, why not) where its command is not at hand (a resume, bake/release_resume.py check()):
    current()'s rule but the arguments, the files it was handed inside the work folder (the run's own folder) and the snapshot run's name."""
    code = recipe.RELEASE_STEPS[tag]
    old = row["now"]
    knobs = manifest.knobs()
    if old["knobs"] != knobs:
        return False, "a knob changed: %s" % ", ".join(differs(old["knobs"], knobs))
    static = release_resume.step_sums(tag, python=not code.entry)
    if old["static"] != static:
        return False, "its static code changed: %s" % ", ".join(differs(old["static"], static)[:4])
    moved = sorted(name for name, held in old["handed"].items() if not name.startswith("<work>") and reads.file_sha(name) != held)
    if moved:
        return False, "a file it was handed changed: %s" % ", ".join(moved[:4])
    return _recorded(row, code, work, reader)


def _recorded(row, code, work, reader):
    record = row.get("record")
    if code.entry:
        if not record or not record["code"]:
            return False, "its run wrote no record"
        if record["rewritten"]:
            return False, "it reads what it rewrites: %s" % ", ".join(record["rewritten"][:3])
        if not code_ran.unchanged(record["code"]):
            return False, "code it ran changed: %s" % ", ".join(code_ran.changed_files(record["code"])[:4])
        if not reads.unchanged(record["reads"], {"work": work}):
            return False, "data it read changed"
        now_seqs = reader.seqs(record["kinds"]) if reader is not None else {}
        if now_seqs != record["kinds"]:
            return False, "piece kinds it read or wrote changed: %s" % ", ".join(differs(record["kinds"], now_seqs)[:4])
    return True, ""


def resumed(work, tag, key=None):
    """Why step `tag` may be neither restored nor kept in `work`: a failed run's folder (a resume) where it is the step that failed, or a step
    that finished there whose output in the folder is not the output it kept at its finish under `key` (step_keep.holds(): its leftovers
    are not told from its output, "Steps start clean"); "" otherwise. A finished step whose kept output the folder still holds is done."""
    path = os.path.join(work, release_resume.FAILED)
    if not os.path.isfile(path):
        return ""
    with open(path) as handle:
        failed = json.load(handle)
    if tag == failed.get("tag"):
        return "it failed in the run kept in this folder: its leftovers are not told from its output"
    if tag in failed.get("done", []):
        why = step_keep.holds(step_name(tag), key, work) if key else "it has no record of its finish"
        if why:
            return "it ran in the failed run kept in this folder and " + why
    return ""


def finished(work, tag):
    """Whether step `tag` finished in the failed run kept in `work` (a resume's folder): the failed run's `done` holds it. Such a step whose output
    the folder still holds (resumed()) and whose record still holds (still(), the rule of release_resume.check()) is done: it runs not again."""
    path = os.path.join(work, release_resume.FAILED)
    if not os.path.isfile(path):
        return False
    with open(path) as handle:
        return tag in json.load(handle).get("done", [])


def _marked(work, tag):
    marker = os.path.join(work, MARKER % tag)
    os.makedirs(os.path.dirname(marker), exist_ok=True)
    open(marker, "w").close()


def say(text):
    print("step_run: " + text, flush=True)


def _log(path):
    try:
        with open(path) as handle:
            return "".join(line for line in handle if not line.startswith("step_run: "))
    except OSError:
        return ""


def run(tag, work, log, command):
    code = recipe.RELEASE_STEPS[tag]
    work = os.path.realpath(work)
    if code.always:
        _said(work, tag, "always: " + code.always)
        return subprocess.run(command).returncode
    now = identity(tag, code, command, work)
    path = paths.bake_store()
    held = store.Store(path, create=False) if os.path.isfile(path) else None
    reader = held.reader() if held is not None else None
    row = reader.get(kind_of(tag), KEY) if reader is not None else None
    ok, why = current(row, now, code, work, reader)
    again = resumed(work, tag, row["key"] if row else None)
    done = not again and finished(work, tag) and row is not None and still(tag, row, work, reader)[0]
    if held is not None:
        held.close()
    if again:
        ok, why = False, again
    elif done:
        _marked(work, tag)
        say("%s kept: it finished in the failed run kept in this folder and its output there is what it kept" % tag)
        _said(work, tag, "kept")
        return 0
    if ok:
        kept, why = step_keep.held(step_name(tag), row["key"])
        if kept is not None:
            began = time.time()
            text = step_keep.restore(step_name(tag), kept, work)
            print(text, end="", flush=True)
            _marked(work, tag)
            say("%s kept: nothing it read or ran changed (%d files back in %.1f s)" % (tag, len(kept["files"]), time.time() - began))
            _said(work, tag, "kept")
            return 0
    say("%s runs: %s" % (tag, why))
    _said(work, tag, why)
    before = step_keep.snapshot(work)
    env = dict(os.environ)
    record_file = os.path.join(work, ".store", "record-%s.json" % tag)
    os.makedirs(os.path.dirname(record_file), exist_ok=True)
    for old in (record_file, record_file + step_record.CHILDREN):
        if os.path.exists(old):
            os.remove(old)
    env.pop(step_record.PARENT, None)
    if code.entry:
        command = launched(command, code.entry)
        env[step_record.ENV] = record_file
        env[step_record.NAMES] = json.dumps({work: "work"})
    result = subprocess.run(command, env=env)
    if result.returncode != 0:
        return result.returncode
    record = None
    if code.entry and os.path.isfile(record_file):
        with open(record_file) as handle:
            record = json.load(handle)
    changed, removed = step_keep.changes(before, step_keep.snapshot(work))
    written = {normalize(os.path.join(work, rel), work) for rel in changed + removed}
    now["handed"] = {name: sha for name, sha in now["handed"].items() if name not in written}
    key = code_ran.set_key({"now": now, "record": record})
    row = {"key": key, "now": now, "record": record, "written": sorted(written)}
    if again:
        refused = again
    elif code.entry and (record is None or not record["code"]):
        refused = "its run wrote no record"
    elif code.entry and record["rewritten"]:
        refused = "it reads what it rewrites: " + ", ".join(record["rewritten"][:3])
    else:
        refused = ""
    if not refused:
        kept = step_keep.keep(step_name(tag), key, work, changed, removed, _log(log))
        if "refused" in kept:
            say("%s is not kept: %s" % (tag, kept["refused"]))
            step_keep.drop(step_name(tag))
        else:
            say("%s kept: %d files, %.0f MB, copied in %.1f s" % (tag, kept["files"], kept["bytes"] / 2 ** 20, kept["seconds"]))
    else:
        step_keep.drop(step_name(tag))
        say("%s cannot be kept: %s" % (tag, refused))
    kept_in = store.Store(path)
    try:
        with kept_in.tx() as tx:
            tx.put(kind_of(tag), KEY, row, step_name(tag))
    finally:
        kept_in.close()
    return 0


def main(argv=None):
    arguments = argv if argv is not None else sys.argv[1:]
    cut = arguments.index("--")
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("verb", choices=("run",))
    parser.add_argument("--tag", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--log", required=True)
    args = parser.parse_args(arguments[:cut])
    return run(args.tag, args.work, args.log, arguments[cut + 1:])


if __name__ == "__main__":
    sys.exit(main())
