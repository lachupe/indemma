"""The bake's C kernels (FEAT.107): built once per source and key by tools/native_cache.py (BAKE.22: one cache, the compiler's version in
the key, a failed build said once with the compiler's stderr) and loaded with ctypes; None where there is no compiler or the build fails
(MUME_BAKE_NATIVE=off, the one switch: never), and the caller runs its Python loop, which gives the same bytes (each kernel's test holds
it to that loop). kernel_status() says which ran and why not. Built with the parity flags (native_cache.PARITY_FLAGS: no fused
multiply-add, no fast math): the doubles round as Python's floats do.

    story_sweeps()   bake/shared/story_sweeps.c, story.story_solve()'s Gauss-Seidel sweeps
    mountain()       bake/mountain_kernels.cpp (C++17, threads), the mountain field's flow, talus, pit-fill and bank loops
                     (mountain.py erode(), unpit(), bank_floor(), lake_reach()); the same bytes at any thread count
    surface()        bake/surface_kernels.cpp (C++17, threads), the surface's band passes' loops (surface_blades.py unblade(),
                     crag_all()'s distance to the blocked points); the same bytes at any thread count"""
from __future__ import annotations

import ctypes
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
from bake.shared import code_ran, native_cache  # noqa: E402
from bake.shared.common import env  # noqa: E402

_LOADED = {}
_WHY = {}
_LAND = ("story_sweeps", "mountain_kernels")


def library(name, kind="c"):
    """bake/<name>.c (kind "c") or <name>.cpp (kind "c++", built with -pthread) as a loaded ctypes library, or None
    (kernel_status(name) says why)."""
    if env("MUME_BAKE_NATIVE", "on") == "off":
        _WHY[name] = "MUME_BAKE_NATIVE=off"
        return None
    source = os.path.join(HERE, name + (".cpp" if kind == "c++" else ".c"))
    code_ran.kernel(source)
    code_ran.native_kernel(name, _LOADED.get(name))
    if name in _LOADED:
        return _LOADED[name]
    _LOADED[name] = None
    flags = native_cache.PARITY_FLAGS + (["-pthread"] if kind == "c++" else [])
    path = native_cache.library(name, [source], flags, kind)
    if path is None:
        _WHY[name] = native_cache.status(name)["why"]
        return None
    try:
        _LOADED[name] = ctypes.CDLL(path)
    except OSError as error:
        _WHY[name] = "the library did not load: %s" % error
        print("native: %s: %s; its Python loop runs" % (name, _WHY[name]), file=sys.stderr)
        return None
    _WHY[name] = None
    return _LOADED[name]


def kernel_status(name):
    """{"kernel": "c" | "python", "why": None | the reason the Python loop runs} of the last library(name)."""
    lib = _LOADED.get(name)
    if lib is not None and env("MUME_BAKE_NATIVE", "on") != "off":
        return {"kernel": "c", "why": None}
    return {"kernel": "python", "why": _WHY.get(name) or "not loaded"}


def story_sweeps():
    """story_sweeps.c's function with its argument types, or None."""
    lib = library("story_sweeps")
    if lib is None:
        return None
    fn = lib.story_sweeps
    p = ctypes.c_void_p
    fn.argtypes = [ctypes.c_int64, p, p, p, p, p, p, p, p, p, p, p, p, p, p, p, p, p, p, p, ctypes.c_int64, ctypes.c_double,
                   ctypes.c_double, ctypes.c_int64, p, p, p, p]
    fn.restype = ctypes.c_int64
    return fn


def mountain():
    """mountain_kernels.cpp's functions (mountain_area, mountain_talus, mountain_unpit, mountain_bank, mountain_lake) with their argument
    types as one object, or None."""
    lib = library("mountain_kernels", "c++")
    if lib is None:
        return None
    p, i64, f64 = ctypes.c_void_p, ctypes.c_int64, ctypes.c_double
    lib.mountain_area.argtypes = [i64, i64, p, p, p, i64, p, i64]
    lib.mountain_area.restype = None
    lib.mountain_talus.argtypes = [i64, i64, p, p, i64, f64, i64]
    lib.mountain_talus.restype = i64
    lib.mountain_unpit.argtypes = [i64, i64, p, p, p, p, i64, i64]
    lib.mountain_unpit.restype = i64
    lib.mountain_bank.argtypes = [i64, i64, p, p, p, p, i64, i64]
    lib.mountain_bank.restype = None
    lib.mountain_lake.argtypes = [i64, i64, p, p, p, i64, i64]
    lib.mountain_lake.restype = None
    lib.mountain_noise.argtypes = [i64, p, p, p, i64]
    lib.mountain_noise.restype = None
    return lib


def prepare_land():
    """Resolve the land's two kernels before dependency recording and before the window workers fork."""
    story_sweeps()
    mountain()


def land_runtime():
    """The selected backends and the functions the land's records can attribute to those binaries."""
    if env("MUME_BAKE_NATIVE", "on") == "off":
        return ()
    selected = []
    for name in _LAND:
        if name not in _LOADED:
            continue
        lib = _LOADED[name]
        if lib is None:
            selected.append((name, None, ()))
        elif isinstance(lib, ctypes.CDLL):
            symbols = tuple((id(value), ctypes.c_void_p.from_buffer(value).value)
                            for value in vars(lib).values() if isinstance(value, lib._FuncPtr))
            selected.append((name, os.path.realpath(lib._name), symbols))
    return tuple(selected)


def surface():
    """surface_kernels.cpp's functions (surface_unblade_round, surface_unblade_apply, surface_l1_clear) with their argument types, or None."""
    lib = library("surface_kernels", "c++")
    if lib is None:
        return None
    p, i64, f64 = ctypes.c_void_p, ctypes.c_int64, ctypes.c_double
    lib.surface_unblade_round.argtypes = [i64, i64, i64, p, p, p, i64, p, i64, p, p, p, i64]
    lib.surface_unblade_round.restype = None
    lib.surface_unblade_apply.argtypes = [i64, i64, i64, p, p, p, i64]
    lib.surface_unblade_apply.restype = i64
    lib.surface_l1_clear.argtypes = [i64, i64, p, p, i64, f64, f64]
    lib.surface_l1_clear.restype = None
    return lib


def threads():
    """How many threads a threaded kernel uses by default: BAKE_WORKERS of machine.conf, else the cores (bake/shared/ctx.py
    machine_workers()). The bytes never depend on it."""
    from bake.shared import ctx
    return ctx.machine_workers()


def ptr(array):
    return array.ctypes.data_as(ctypes.c_void_p)
