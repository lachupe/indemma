"""The installed runtime identity shared by story shifts and height windows."""
from __future__ import annotations

import hashlib
import json
import os
import sys
import sysconfig
from typing import NamedTuple

import numpy
import PIL

from bake.shared import native, reads


class Runtime(NamedTuple):
    key: str
    sources: frozenset
    extensions: frozenset
    linked: tuple
    complete: bool
    kernels: tuple

    def covers(self, path):
        return path in self.sources or path in self.extensions

    def covers_kernel(self, name, library):
        path = os.path.realpath(library._name) if library is not None and hasattr(library, "_name") else None
        return any(name == kernel and path == loaded and (library is None or symbols)
                   for kernel, loaded, symbols in self.kernels)

    def covers_native_call(self, target):
        return any(id(target) == identity for _, _, symbols in self.kernels for identity, _ in symbols)

    def covers_native_address(self, address):
        return any(address == pointer for _, _, symbols in self.kernels for _, pointer in symbols)

    def worker_holds(self):
        try:
            return self.complete and self.linked == _linked_code(self.extensions)
        except OSError:
            return False


def _linked_code(extensions):
    mapped = {}
    with open(os.path.join(os.sep, "proc", "self", "maps"), encoding="utf-8") as handle:
        for line in handle:
            fields = line.rstrip("\n").split(maxsplit=5)
            if len(fields) != 6 or "x" not in fields[1] or not os.path.isabs(fields[5]):
                continue
            path = os.path.realpath(fields[5])
            stat = os.stat(path)
            device = tuple(int(part, 16) for part in fields[3].split(":"))
            if device != (os.major(stat.st_dev), os.minor(stat.st_dev)) or int(fields[4]) != stat.st_ino:
                raise OSError("the mapped runtime no longer matches its file")
            if path not in extensions:
                mapped[path] = reads.file_sha(path)
    return tuple(sorted(mapped.items()))


def _installed(roots):
    sources, extensions = set(), set()
    for root in roots:
        for directory, children, names in os.walk(root, onerror=_raise):
            children[:] = [name for name in children if name not in ("__pycache__", "site-packages", "dist-packages")]
            for name in names:
                if name.endswith(".py"):
                    sources.add(os.path.realpath(os.path.join(directory, name)))
                elif name.endswith(".so"):
                    extensions.add(os.path.realpath(os.path.join(directory, name)))
    return sources, extensions


def _raise(error):
    raise error


def capture():
    from bake.shared import code_ran
    hooks = code_ran.import_hook_files()
    stdlib = {os.path.realpath(sysconfig.get_path(name)) for name in ("stdlib", "platstdlib")}
    packages = {os.path.dirname(os.path.realpath(module.__file__)) for module in (numpy, PIL)}
    try:
        sources, extensions = _installed(stdlib | packages)
        sources.update(hooks)
        linked = _linked_code(extensions)
        kernels = native.land_runtime()
        mapped = dict(linked)
        if any(path is not None and path not in mapped for _, path, _ in kernels):
            raise OSError("the land kernel has no mapped identity")
        interpreter = os.path.realpath(sys.executable)
        if not any(path == interpreter for path, _ in linked):
            raise OSError("the interpreter has no mapped identity")
        files = sorted((path, reads.file_sha(path)) for path in sources | extensions)
        if any(value == "none" for _, value in (*files, *linked)):
            raise OSError("a runtime file is missing")
        value = [sys.version, sys.path, files, linked, hooks, [(name, path) for name, path, _ in kernels]]
        key = hashlib.sha256(json.dumps(value, separators=(",", ":")).encode()).hexdigest()
        return Runtime(key, frozenset(sources), frozenset(extensions), linked, True, kernels)
    except OSError:
        return Runtime("", frozenset(), frozenset(), (), False, ())
