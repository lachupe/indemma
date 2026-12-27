"""What a release step's own processes wrote outside the step's folder, noted before each write, for bake/steps_beside.py.

With two steps at once a file that changed outside both folders does not say who changed it. bake/step_folders.py names a file inside the
step's tmp/ in MUME_STEP_CLAIMS when another step may run beside it; every Python process of the step (bake/shared/step_record.py) and every
worker it forks appends a line there: a path it opens to write, moves, makes or removes outside the step's folder, and a piece kind it writes
first. Without the variable nothing is noted. A shell's, a C kernel's or Godot's write is in no line."""
from __future__ import annotations

import os

ENV = "MUME_STEP_CLAIMS"
PATHS = {
    "os.rename": ((0, 1), (2, 3)), "os.mkdir": ((0,), (2,)), "os.remove": ((0,), (1,)), "os.rmdir": ((0,), (1,)),
    "os.symlink": ((1,), (2,)), "os.link": ((1,), (2, 3)), "os.truncate": ((0,), ()),
    "shutil.rmtree": ((0,), (1,)),
}
TREES = ("os.rename", "shutil.rmtree")


def _note(claims, how, name):
    handle = os.open(claims, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o644)
    try:
        os.write(handle, ("%s\t%s\n" % (how, name)).encode("utf-8", "surrogateescape"))
    finally:
        os.close(handle)


def wrote(path, how="path"):
    claims = os.environ.get(ENV)
    if not claims or isinstance(path, int):
        return
    path = os.path.abspath(os.fsdecode(path))
    inside = os.path.dirname(os.path.dirname(claims)) + os.sep
    if not path.startswith(inside) and not path.startswith("/dev/"):
        _note(claims, how, path)


def moved(event, args):
    """The paths of an audit event of PATHS; a name relative to an open folder (a dir_fd) is left out."""
    names, folders = PATHS[event]
    if os.environ.get(ENV) and all(args[at] in (-1, None) for at in folders if at < len(args)):
        for at in names:
            wrote(args[at], "tree" if event in TREES else "path")


def wrote_kind(kind):
    claims = os.environ.get(ENV)
    if claims:
        _note(claims, "kind", kind)


class Claims:
    """The lines of a claims file, none when there is no file. A path moved or removed as a tree claims all below it."""

    def __init__(self, claims):
        held = {"path": set(), "tree": set(), "kind": set()}
        try:
            with open(claims, "rb") as handle:
                lines = handle.read().split(b"\n")[:-1]
        except OSError:
            lines = []
        for line in lines:
            how, _tab, name = line.decode("utf-8", "surrogateescape").partition("\t")
            held[how].add(name)
        self.paths, self.trees, self.kinds = held["path"], tuple(held["tree"]), held["kind"]

    def holds(self, path):
        return path in self.paths or any(path == tree or path.startswith(tree + os.sep) for tree in self.trees)
