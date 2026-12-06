"""What a computation read: every file it opened, stat'ed or listed while recording, with what each held then.

A memo whose key is what its computation really read cannot miss an input. recording() traces the opens (the audit hook), stats and
listings of this process and of the processes it forks while recording; touch() names a file a loader hands from memory. fingerprint()
gives the reads with their digests, unchanged() says whether every one still holds the same. A file rewritten after it was read
fingerprints as REWRITTEN, which nothing equals: a result made from a file this run replaced is never taken as current.
"""
from __future__ import annotations

import contextlib
import hashlib
import os
import sys

IGNORED_SUFFIXES = (".py", ".pyc", ".pyi", ".so")
SYSTEM = ("/proc/", "/sys/", "/dev/")
REWRITTEN = "rewritten during the run"

_ACTIVE = []
_HOOKED = []
_REAL_STAT = os.stat
_SHA = {}


class Recording:
    def __init__(self):
        self.reads = {}

    def add(self, kind, path):
        path = os.path.abspath(os.fsdecode(path))
        if (kind, path) not in self.reads:
            self.reads[(kind, path)] = _stamp(path)

    def merge(self, other):
        for key, stamp in other.items():
            self.reads.setdefault(key, stamp)

    def fingerprint(self, names=None, leave=()):
        return fingerprint(self.reads, names, leave)


def _stamp(path):
    try:
        st = _REAL_STAT(path)
    except OSError:
        return None
    return (st.st_size, st.st_mtime_ns, st.st_ino)


def _ignored(path):
    if path.endswith(IGNORED_SUFFIXES) or "__pycache__" in path or path.startswith(SYSTEM):
        return True
    return any(path.startswith(p + os.sep) for p in {sys.prefix, sys.base_prefix, sys.exec_prefix} if p)


def _add(kind, path):
    for rec in _ACTIVE:
        rec.add(kind, path)


def touch(path):
    """A read of `path` served from memory (a loader's cache): every recording running now holds it."""
    if _ACTIVE:
        _add("f", path)


def _audit(event, args):
    if not _ACTIVE:
        return
    if event == "open":
        path, mode, flags = args
        if path is None or isinstance(path, int):
            return
        if mode is not None:
            if any(c in str(mode) for c in "wax+"):
                return
        elif flags is not None and flags & (os.O_WRONLY | os.O_RDWR | os.O_CREAT):
            return
        _add("f", path)
    elif event in ("os.listdir", "os.scandir"):
        path = args[0] if args else "."
        if path is None or isinstance(path, int):
            path = "."
        _add("l", path)


def _stat(path, *a, **k):
    if _ACTIVE and not isinstance(path, int) and k.get("dir_fd") is None:
        _add("s", path)
    return _REAL_STAT(path, *a, **k)


def start():
    """A Recording of every read from now until stop() (nested recordings each hold the inner reads too)."""
    if not _HOOKED:
        sys.addaudithook(_audit)
        _HOOKED.append(True)
    rec = Recording()
    _ACTIVE.append(rec)
    os.stat = _stat
    return rec


def stop(rec):
    if rec in _ACTIVE:
        _ACTIVE.remove(rec)
    if not _ACTIVE:
        os.stat = _REAL_STAT


@contextlib.contextmanager
def recording():
    rec = start()
    try:
        yield rec
    finally:
        stop(rec)


def file_sha(path):
    """The sha256 of a file's bytes, made once a process for one (size, mtime, inode)."""
    stamp = _stamp(path)
    if stamp is None:
        return "none"
    key = (path, stamp)
    if key not in _SHA:
        digest = hashlib.sha256()
        with open(path, "rb") as handle:
            for chunk in iter(lambda: handle.read(1 << 20), b""):
                digest.update(chunk)
        _SHA[key] = digest.hexdigest()
    return _SHA[key]


def digest(kind, path):
    """What a read sees now: a file's sha256, a path's kind and size, a folder's names; "none" where nothing is."""
    if kind == "f":
        return file_sha(path) if os.path.isfile(path) else "none"
    if kind == "s":
        stamp = _stamp(path)
        if stamp is None:
            return "none"
        return "dir" if os.path.isdir(path) else "file %d" % stamp[0]
    try:
        return hashlib.sha256("\0".join(sorted(os.listdir(path))).encode()).hexdigest()
    except OSError:
        return "none"


def _under(path, roots):
    return any(path == r or path.startswith(r + os.sep) for r in roots)


def fingerprint(reads, names=None, leave=()):
    """[[kind, name, digest]] of the reads ({(kind, path): stamp at the read}), sorted; code and system files and the paths under
    `leave` (inputs keyed by value) left out. `names` ({path: name}): a path the run was handed (a scratch file) goes by its name."""
    names = {os.path.abspath(p): n for p, n in (names or {}).items()}
    leave = [os.path.abspath(p) for p in leave]
    out = []
    for (kind, path), stamp in sorted(reads.items()):
        if _ignored(path) or _under(path, leave):
            continue
        now = digest(kind, path)
        if kind == "f" and stamp != _stamp(path):
            now = REWRITTEN
        out.append([kind, names.get(path, path), now])
    return sorted(out)


def unchanged(fingerprint_, paths=None):
    """Whether every read of a fingerprint sees what it saw; `paths` ({name: path}) resolves the reads fingerprint() named."""
    paths = paths or {}
    for kind, name, seen in fingerprint_:
        path = paths.get(name, name)
        if seen == REWRITTEN or path is None or digest(kind, os.path.abspath(path)) != seen:
            return False
    return True
