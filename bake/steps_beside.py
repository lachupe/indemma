"""What changes outside a release step's folder, and which of two steps that ran at once changed it (bake/step_folders.py, the folder rule).

world() lists what a step may not change: the work folder but its own, data/, the store's folder, Godot's .godot and the kept caches. A step
that ran alone is judged by it as it is. When bake/step_schedule.py runs steps at once it keeps a ledger, one JSON line for each step's start and
end, and names it in MUME_STEPS_RUNNING; near() reads from it the steps that ran at some time beside this one. changed() and wrote() then leave out what
is theirs, and only that: a near step's own folder, the kinds it declares, Godot's caches when it runs Godot, half-written cache entries, and what
its own processes said they wrote (bake/shared/write_claims.py), for which its own check fails. What this step's processes said they wrote is
this step's, wherever it is. A change nobody claims (a shell, a C kernel, Godot) is this step's when every near step ended well, else
the message names both. A file that goes while it is listed is taken as gone."""
from __future__ import annotations

import hashlib
import json
import os
import re

from bake.shared import write_claims

ENV = "MUME_STEPS_RUNNING"
CLAIMS = "claims"
SOURCE_SUMS = re.compile(r"^source-sums\.json(\.[0-9]+\.tmp)?$")
CACHE_PART = re.compile(r"^.+\.(pkl|so)\.[0-9]+\.part$")
GODOT_CACHE_FILES = frozenset((
    ".gdignore", "extension_list.cfg", "global_script_class_cache.cfg", "import.lock",
    "run-import.log", "scene_groups_cache.cfg", "uid_cache.bin",
))
GODOT_CACHE_DIRS = frozenset(("editor", "imported", "shader_cache"))
GODOT_IMPORTED_FILE = re.compile(r"^.+-[0-9a-f]{32}\.[A-Za-z0-9_.]+$")
CACHE_KINDS = ("native", "bake-calls", "bake-tasks")
CALL_CACHES = CACHE_KINDS[1:]
FLAT_CACHES = {
    "bake-arda": re.compile(r"(?:pictures-)?[0-9a-f]{64}\.(?:pkl|code\.json)"),
    "bake-story": re.compile(r"[0-9a-f]{64}\.(?:pkl|(?:parts|reads)\.json)"),
}
CACHE_LEFTOVER = re.compile(r"^.+\.pkl\.[0-9]+\.part$")


def entry(path):
    st = os.lstat(path)
    if os.path.islink(path):
        return ["l", os.readlink(path)]
    return ["f", st.st_size, st.st_mtime_ns, st.st_ino]


def _held(path):
    try:
        return entry(path)
    except (FileNotFoundError, NotADirectoryError):
        return None


def _put(out, path, folder=False):
    held = ["d"] if folder else _held(path)
    if held is not None:
        out[path] = held
    return out


def listing(root, skip=None):
    """{path: [type, ...]} of every file, link and folder under `root` (not following links), `skip` (a folder) left out."""
    out = {}
    if not os.path.lexists(root):
        return out
    if not os.path.isdir(root) or os.path.islink(root):
        return _put({}, root)
    for base, dirs, files in os.walk(root):
        if skip is not None:
            dirs[:] = [d for d in dirs if os.path.join(base, d) != skip]
        for name in dirs:
            full = os.path.join(base, name)
            _put(out, full, folder=not os.path.islink(full))
        for name in files:
            full = os.path.join(base, name)
            _put(out, full)
    return out


def _store_listing(store_file, skip=None):
    store_dir = os.path.dirname(store_file)
    if not os.path.isdir(store_dir):
        return {}
    ignored = {store_file, store_file + "-wal", store_file + "-shm", store_file + "-journal"}
    return {path: held for path, held in listing(store_dir, skip=skip).items() if path not in ignored}


def _tree_digest(folder_path):
    hasher = hashlib.sha256()
    for base, dirs, files in os.walk(folder_path):
        dirs.sort()
        files.sort()
        rel_base = os.path.relpath(base, folder_path)
        for name in dirs:
            full = os.path.join(base, name)
            rel = name if rel_base == "." else os.path.join(rel_base, name)
            kind = ["d"] if not os.path.islink(full) else _held(full)
            hasher.update(("%s\0%s\n" % (rel, json.dumps(kind))).encode())
        for name in files:
            full = os.path.join(base, name)
            rel = name if rel_base == "." else os.path.join(rel_base, name)
            hasher.update(("%s\0%s\n" % (rel, json.dumps(_held(full)))).encode())
    return ["tree", hasher.hexdigest()]


def godot_listing(godot_dir, strict=False):
    if not godot_dir or not os.path.lexists(godot_dir):
        return {}
    if os.path.islink(godot_dir) or not os.path.isdir(godot_dir):
        return _put({}, godot_dir)
    out = {godot_dir: ["d"]} if strict else {}
    with os.scandir(godot_dir) as entries:
        sorted_entries = sorted(entries, key=lambda e: e.name)
    for found in sorted_entries:
        name, full = found.name, found.path
        if found.is_symlink():
            _put(out, full)
        elif found.is_dir(follow_symlinks=False):
            if strict:
                if name == "imported":
                    out[full] = _tree_digest(full)
                else:
                    out[full] = ["d"]
                    out.update(listing(full))
            elif name not in GODOT_CACHE_DIRS:
                out[full] = ["d"]
                out.update(listing(full))
            elif name == "imported":
                with os.scandir(full) as sub_entries:
                    for sub in sub_entries:
                        if sub.is_symlink():
                            _put(out, sub.path)
                        elif sub.is_dir(follow_symlinks=False):
                            out[sub.path] = ["d"]
                            out.update(listing(sub.path))
                        elif not GODOT_IMPORTED_FILE.match(sub.name):
                            _put(out, sub.path)
            else:
                for base, dirs, files in os.walk(full):
                    for child in dirs + files:
                        path = os.path.join(base, child)
                        if os.path.islink(path):
                            _put(out, path)
        elif strict or name not in GODOT_CACHE_FILES:
            _put(out, full)
    return out


def _cache_listing(cache_dirs):
    out = {}
    for kind, folder_path in cache_dirs:
        if not os.path.lexists(folder_path):
            continue
        if os.path.islink(folder_path) or not os.path.isdir(folder_path):
            _put(out, folder_path)
            continue
        for base, dirs, files in os.walk(folder_path):
            rel = os.path.relpath(base, folder_path)
            depth = 0 if rel == "." else rel.count(os.sep) + 1
            for name in dirs:
                full = os.path.join(base, name)
                if os.path.islink(full) or kind not in CALL_CACHES or depth >= 1:
                    _put(out, full, folder=not os.path.islink(full))
            for name in files:
                full = os.path.join(base, name)
                allowed = (kind == "native" and depth == 0 and name.endswith(".so")) or (
                    kind in CALL_CACHES and depth == 1 and name.endswith(".pkl")) or (
                    kind in FLAT_CACHES and depth == 0 and FLAT_CACHES[kind].fullmatch(name) and os.path.isfile(full))
                if os.path.islink(full) or not allowed:
                    _put(out, full)
    return out


def _swept(path, now, cache_dirs):
    """Whether `path` is a killed run's half-written cache entry that the step removed during call or story cache pruning: gone, never new."""
    base, name = os.path.split(path)
    if path in now:
        return False
    if ("bake-story", base) in map(tuple, cache_dirs):
        parts = name.rsplit(".", 2)
        return len(parts) == 3 and parts[2] == "part" and parts[1].isdigit() and bool(FLAT_CACHES["bake-story"].fullmatch(parts[0]))
    return bool(CACHE_LEFTOVER.match(name)) and any(kind in CALL_CACHES and os.path.dirname(base) == at for kind, at in cache_dirs)


def world(work, base, data, store_file, godot, strict, caches):
    """{path: [type, ...]} of all a step with the folder `base` may not change."""
    out = listing(work, skip=base)
    out.update(listing(data))
    if store_file:
        out.update(_store_listing(store_file, skip=base))
    out.update(godot_listing(godot, strict=strict))
    out.update(_cache_listing(caches))
    return out


def note(ledger, **line):
    with open(ledger, "a") as handle:
        handle.write(json.dumps(line, sort_keys=True) + "\n")


def near(tag):
    """{step: {"godot": it runs Godot, "well": it ended with 0}} of the steps that ran while `tag` did, by the ledger; {} without one."""
    ledger = os.environ.get(ENV)
    if not ledger:
        return {}
    with open(ledger) as handle:
        lines = [json.loads(line) for line in handle]
    running, found, seen = {}, {}, False
    for line in lines:
        if line.get("start") == tag:
            seen = True
            found = dict(running)
        elif "start" in line:
            running[line["start"]] = {"godot": line["godot"], "well": False}
            if seen:
                found[line["start"]] = running[line["start"]]
        elif line["end"] in running:
            running.pop(line["end"])["well"] = line["code"] == 0
    return found


def claims(work, tag):
    return write_claims.Claims(os.path.join(work, tag, "tmp", CLAIMS))


def _or_near(problem, beside):
    unsure = sorted(tag for tag, row in beside.items() if not row["well"])
    return problem + (", or step %s did, which ran at the same time" % " or ".join(unsure) if unsure else "")


def changed(work, tag, before, now, beside):
    """What of `before` (a step's BEFORE record) and `now` (world()) differs by step `tag`'s doing, a line a path."""
    then, caches, godot = before["listing"], before.get("caches", ()), before.get("godot")
    if godot and before.get("godot_strict") and any(row["godot"] for row in beside.values()):
        inside = lambda path: path == godot or path.startswith(godot + os.sep)
        then = dict({path: row for path, row in then.items() if not inside(path)}, **before["godot_loose"])
        now = dict({path: row for path, row in now.items() if not inside(path)}, **godot_listing(godot))
    own = claims(work, tag)
    theirs = [claims(work, other) for other in beside]
    folders = [os.path.join(work, other) for other in beside]
    problems = []
    for path in sorted(path for path in set(then) | set(now) if then.get(path) != now.get(path)):
        if _swept(path, now, caches):
            continue
        problem = "changed %s, outside its folder" % path
        if not beside or own.holds(path):
            problems.append(problem)
            continue
        at, name = os.path.split(path)
        shared = path == os.environ.get(ENV) or (at == work and SOURCE_SUMS.match(name)) or (
            CACHE_PART.match(name) and any(path.startswith(root + os.sep) for _kind, root in caches))
        if not shared and not any(path == root or path.startswith(root + os.sep) for root in folders) and not any(held.holds(path) for held in theirs):
            problems.append(_or_near(problem, beside))
    return problems


def wrote(work, tag, journal, recorded, beside, declared):
    """The piece kinds step `tag` wrote without declaring them, a line a kind: `journal` the kinds written since it began, `recorded` those
    of its record, `declared` {step: its Code.writes kinds}."""
    own = set(recorded) | claims(work, tag).kinds
    theirs = set().union(*(set(declared[other]) | claims(work, other).kinds for other in beside))
    problems = []
    for kind in sorted((set(journal) | own) - set(declared[tag])):
        problem = "wrote piece kind %s, which it does not declare" % kind
        if not beside or kind in own:
            problems.append(problem)
        elif kind not in theirs:
            problems.append(_or_near(problem, beside))
    return problems
