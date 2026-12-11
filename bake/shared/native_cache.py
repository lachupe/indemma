#!/usr/bin/env python3
"""One native cache for every library this project builds (BAKE.22): the bake's C kernels (bake/shared/native.py) and the godot-cpp
libraries (tools/native_libs.py). One home, store_paths.cache("native"); one key: the sources' sha256, the flags, the compiler's own
`--version` text (a toolchain upgrade misses the cache) and, where the build uses one, the godot-cpp tag. One logged fallback: a build
that fails prints the compiler's stderr once and is recorded (status()), so a kernel that did not run says why instead of silently
running its Python loop.

    library(name, sources, flags, kind) -> path of the built .so, or None (kind: "c" or "c++")
    status(name)                        -> {"path", "why"} of the last library(name) call
    key(files, flags, compiler, tag)    -> the key (files: [(label, bytes)])
    PARITY_FLAGS                        the one definition of the flags that keep a native float result the bytes of GDScript's and Python's:
                                        no fused multiply-add, no fast math (native/band_body/CMakeLists.txt takes them from
                                        `native_cache.py flags`, passed in by tools/build_native.sh)

    tools/native_cache.py flags         print the parity flags, with semicolons (a CMake list)
"""
from __future__ import annotations

import hashlib
import os
import shutil
import subprocess
import sys

PARITY_FLAGS = ["-O2", "-ffp-contract=off", "-fno-fast-math"]
_STATUS = {}
_VERSIONS = {}
_WARNED = set()


def home():
    from bake.shared import paths as store_paths
    return store_paths.cache("native")


def compiler_for(kind="c"):
    """The compiler a kind of library is built with: CC (c) or CXX (c++), else the system's."""
    if kind == "c++":
        return os.environ.get("CXX") or shutil.which("g++") or shutil.which("c++")
    return os.environ.get("CC") or shutil.which("cc") or shutil.which("gcc")


def compiler_version(compiler):
    """`compiler --version`'s text (what the key holds), or "" where it cannot be run."""
    if compiler not in _VERSIONS:
        try:
            done = subprocess.run([compiler, "--version"], capture_output=True, text=True, timeout=30)
            _VERSIONS[compiler] = (done.stdout + done.stderr).strip()
        except (OSError, subprocess.SubprocessError):
            _VERSIONS[compiler] = ""
    return _VERSIONS[compiler]


def key(files, flags, compiler_text, tag=""):
    """The sha256 of the sources (label and bytes), the flags, the compiler's version text and the godot-cpp tag."""
    digest = hashlib.sha256(("flags %s\ncompiler %s\ntag %s\n" % (" ".join(flags), compiler_text, tag)).encode())
    for label, data in sorted(files):
        digest.update(("%s %s\n" % (label, hashlib.sha256(data).hexdigest())).encode())
    return digest.hexdigest()


def status(name):
    return _STATUS.get(name, {"path": None, "why": "not built yet"})


def _fail(name, why, stderr=""):
    _STATUS[name] = {"path": None, "why": why}
    if (name, why) not in _WARNED:
        _WARNED.add((name, why))
        print("native: %s: %s%s; its Python/GDScript fallback runs" % (name, why, ("\n" + stderr.strip()) if stderr.strip() else ""),
              file=sys.stderr)
    return None


def library(name, sources, flags=None, kind="c"):
    """`sources` (paths) built into a shared library named `name` in the cache, by the key; its path, or None with status(name)["why"]
    and the compiler's stderr said once. A build is made once per key."""
    flags = list(PARITY_FLAGS if flags is None else flags)
    compiler = compiler_for(kind)
    if not compiler:
        return _fail(name, "no %s compiler" % kind)
    files = []
    for path in sources:
        with open(path, "rb") as handle:
            files.append((os.path.basename(path), handle.read()))
    target = os.path.join(home(), "%s-%s.so" % (name, key(files, flags, compiler_version(compiler))[:16]))
    if not os.path.exists(target):
        partial = "%s.%d.part" % (target, os.getpid())
        command = [compiler, "-fPIC", "-shared"] + (["-std=c++17"] if kind == "c++" else []) + flags + ["-o", partial] + list(sources) + ["-lm"]
        try:
            subprocess.run(command, check=True, capture_output=True, text=True, timeout=120)
            os.replace(partial, target)
        except subprocess.CalledProcessError as error:
            return _fail(name, "the build failed (%s, exit %d)" % (os.path.basename(compiler), error.returncode), error.stderr or "")
        except (OSError, subprocess.SubprocessError) as error:
            return _fail(name, "the build could not run: %s" % error)
    _STATUS[name] = {"path": target, "why": None}
    return target


def main(argv):
    if argv == ["flags"]:
        print(";".join(PARITY_FLAGS))
    else:
        sys.exit(__doc__)
