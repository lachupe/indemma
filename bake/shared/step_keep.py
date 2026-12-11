"""What a release step made, kept beside the piece store so that a run of the step whose record is unchanged runs nothing (PERF.91 B4, ADR 0314).

One folder a step under paths.bake_steps(): the files the step changed in the release's work folder (a copy with `cp --reflink=auto`, never a hard
link: a later step rewrites files in place), its log, and a manifest of sizes and sums. Keeping a step replaces its folder, so a step holds its latest
copy only. A copy over LIMIT_BYTES or LIMIT_SECONDS is not kept (the step then runs every release) and says so."""
from __future__ import annotations

import fnmatch
import hashlib
import json
import os
import shutil
import subprocess
import time

from bake.shared import paths

LIMIT_BYTES = 3 << 30
LIMIT_SECONDS = 60
MANIFEST = "manifest.json"
LOG = "step.log"
FILES = "files"
SKIP = ("step*.log", ".store/*", ".step-*", "failed.json")
RUNS = ("runs/*/run.json", "runs/*/*-land/*")
CHUNK = 400


def notes(rel):
    """Whether `rel` is one of the release's own notes in its work folder (SKIP): its step logs, its records, failed.json. No step's output."""
    return any(fnmatch.fnmatch(rel, pattern) for pattern in SKIP)


def wanted(rel):
    if rel.startswith("runs/"):
        return any(fnmatch.fnmatch(rel, pattern) for pattern in RUNS)
    return not notes(rel)


def snapshot(work):
    """{relative path: (size, mtime_ns, inode)} of the files of `work` a step's copy may hold."""
    out = {}
    for base, dirs, files in os.walk(work):
        dirs.sort()
        for name in files:
            full = os.path.join(base, name)
            rel = os.path.relpath(full, work).replace(os.sep, "/")
            if wanted(rel) and not os.path.islink(full):
                st = os.lstat(full)
                out[rel] = (st.st_size, st.st_mtime_ns, st.st_ino)
    return out


def changes(before, after):
    """(changed or new, removed) relative paths between two snapshots."""
    changed = sorted(rel for rel, stamp in after.items() if before.get(rel) != stamp)
    return changed, sorted(set(before) - set(after))


def _sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def _copy(names, source, target):
    for at in range(0, len(names), CHUNK):
        part = names[at:at + CHUNK]
        subprocess.run(["cp", "--reflink=auto", "--parents", "-t", target] + part, cwd=source, check=True)


def folder(step, project=None):
    return os.path.join(paths.bake_steps(project), step)


def drop(step, project=None):
    shutil.rmtree(folder(step, project), ignore_errors=True)


def keep(step, key, work, changed, removed, log_text, project=None):
    """Keep the files of `changed` (relative to `work`) and the names in `removed` as the step's copy under `key`. Returns {"bytes", "seconds",
    "files"}, or {"refused": why} when the copy is over the limits (nothing is kept then)."""
    size = sum(os.path.getsize(os.path.join(work, rel)) for rel in changed)
    if size > LIMIT_BYTES:
        drop(step, project)
        return {"refused": "%.2f GB is over the limit of %.1f GB" % (size / 2 ** 30, LIMIT_BYTES / 2 ** 30), "bytes": size}
    base = folder(step, project)
    fresh = base + ".new"
    shutil.rmtree(fresh, ignore_errors=True)
    os.makedirs(os.path.join(fresh, FILES))
    began = time.time()
    _copy(changed, work, os.path.join(fresh, FILES))
    seconds = time.time() - began
    if seconds > LIMIT_SECONDS:
        shutil.rmtree(fresh, ignore_errors=True)
        drop(step, project)
        return {"refused": "the copy took %.0f s, over the limit of %d s" % (seconds, LIMIT_SECONDS), "bytes": size, "seconds": seconds}
    with open(os.path.join(fresh, LOG), "w") as handle:
        handle.write(log_text)
    record = {"key": key, "removed": removed, "work": os.path.realpath(work),
              "files": {rel: [os.path.getsize(os.path.join(fresh, FILES, rel)), _sha(os.path.join(fresh, FILES, rel))] for rel in changed}}
    with open(os.path.join(fresh, MANIFEST), "w") as handle:
        json.dump(record, handle, sort_keys=True)
    shutil.rmtree(base, ignore_errors=True)
    os.replace(fresh, base)
    return {"bytes": size, "seconds": seconds, "files": len(changed)}


def held(step, key, project=None):
    """(the manifest of the step's copy, "") when it is the copy of `key` and every file of it is there with its size and sum, else (None, why)."""
    base = folder(step, project)
    try:
        with open(os.path.join(base, MANIFEST)) as handle:
            record = json.load(handle)
    except (OSError, ValueError):
        return None, "its kept files are gone"
    if record.get("key") != key:
        return None, "its kept files are another run's"
    for rel, (size, want) in sorted(record["files"].items()):
        path = os.path.join(base, FILES, rel)
        if not os.path.isfile(path) or os.path.getsize(path) != size or _sha(path) != want:
            return None, "its kept copy is damaged: %s" % rel
    return record, ""


def holds(step, key, work, project=None):
    """Why `work` does not hold the output the step's copy of `key` kept (held()): a kept file there with another size or sum, or a name the run
    removed there again; "" when it holds it, file for file."""
    record, why = held(step, key, project)
    if record is None:
        return why
    for rel, (size, want) in sorted(record["files"].items()):
        path = os.path.join(work, rel)
        if not os.path.isfile(path) or os.path.getsize(path) != size or _sha(path) != want:
            return "its output in this folder is not what it kept: %s" % rel
    for rel in record["removed"]:
        if os.path.lexists(os.path.join(work, rel)):
            return "a file it removed is back in this folder: %s" % rel
    return ""


def bring(step, names, work, project=None):
    """Put the files `names` of the step's copy (held(): its sums checked) into `work`, as the step made them. A plain copy: each file's
    modification time is the copy's, never the kept one's, so the folder's note (bake/step_run.py state()) sees it as written now."""
    _copy(sorted(names), os.path.join(folder(step, project), FILES), work)


def restore(step, record, work, project=None):
    """Put the step's copy (held(): its sums checked) into `work`: its files copied, its removals made; the log text, with the folder the copy was
    made in named as `work`."""
    base = folder(step, project)
    for rel in record["removed"]:
        try:
            os.remove(os.path.join(work, rel))
        except OSError:
            pass
    _copy(sorted(record["files"]), os.path.join(base, FILES), work)
    with open(os.path.join(base, LOG)) as handle:
        return handle.read().replace(record["work"], os.path.realpath(work))
