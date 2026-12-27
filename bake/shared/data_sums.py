"""The sums of data inputs, shared by read-time recording and cache validation."""
import hashlib
import json
import os
import sys

SYSTEM = ("/proc/", "/sys/", "/dev/")
PART = "#"


def parted(path):
    """(file, selector) of a part of a table file read in parts (bake/shared/keyed_table.py, `<file>#<selector>`), None for a whole file."""
    file, mark, selector = str(path).rpartition(PART)
    return (file, selector) if mark and file.endswith(".json") else None


def file_sha(path, viewed=False):
    from bake.shared import code_ran
    from bake.shared.found_layer import is_found
    viewed = viewed or is_found(path)
    code_ran._MAKING.append(True)
    try:
        return _file_sha(path, viewed)
    finally:
        code_ran._MAKING.pop()


def _file_sha(path, viewed):
    """The sum a call is keyed by for the file at `path`: the found layer's (bake/shared/found_layer.py sum_of(), its view of the data, ADR 0354)
    where `path` is the stack's found layer or the call read it as one (`viewed`), else the sha256 of its bytes; a folder (the map seed) by
    the names and sums of every file under it, so that a call keyed by the folder is keyed by its files even where it read them from a
    memo of this process and opened none; "missing" where there is none; a part of a keyed table by what it reads (keyed_table.sum_of())."""
    if parted(path):
        from bake.shared import keyed_table
        return keyed_table.sum_of(path)
    if viewed:
        from bake.shared import found_layer
        return found_layer.sum_of(path) if os.path.isfile(path) else "missing"
    if os.path.isdir(path):
        rows = [(os.path.relpath(p, path).replace(os.sep, "/"), file_sha(p)) for p in files_under(path)]
        return "folder:" + hashlib.sha256(json.dumps(rows).encode()).hexdigest()
    digest = hashlib.sha256()
    try:
        with open(path, "rb") as handle:
            for block in iter(lambda: handle.read(1 << 20), b""):
                digest.update(block)
    except OSError:
        return "missing"
    return digest.hexdigest()


def list_sha(path):
    from bake.shared import code_ran
    code_ran._MAKING.append(True)
    try:
        try:
            names = sorted(os.listdir(path))
        except OSError:
            return "missing"
        return "list:" + hashlib.sha256(json.dumps(names).encode()).hexdigest()
    finally:
        code_ran._MAKING.pop()


def holds(path, sha):
    """Whether the file at `path` still sums to `sha`, as file_sha() summed it: a view's sum ("read:") by the view, a folder listing ("list:") by its names."""
    if sha.startswith("list:"):
        return list_sha(path) == sha
    return file_sha(path, viewed=sha.startswith("read:")) == sha


def read_sha(path):
    """file_sha() of a file a call opened: by the view where the call read it through the found layer's accessor."""
    found = sys.modules.get("bake.shared.found_layer")
    return file_sha(path, viewed=os.path.abspath(path) in getattr(found, "VIEWED", ()))


def files_under(folder):
    """Every file under `folder`, dotfiles too, sorted."""
    return sorted(os.path.join(base, name) for base, _dirs, names in os.walk(folder) for name in names if os.path.isfile(os.path.join(base, name)))
