from __future__ import annotations

import dataclasses
import hashlib
import json
import os
from typing import Any

import numpy as np

from bake import grid, land_lay, land_pieces, manifest, vocab
from bake.surface_pieces import Hasher

VERSION = "land-inputs-1"
STEP = "land"
PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARDA = "arda"
OF_ARDA = ("grid", "small")
ARRAYS = ("prior",)


@dataclasses.dataclass(frozen=True)
class LandBeside:
    arda: Any
    recipe: Any
    areas: Any
    height: Any
    area_reports: Any
    first: Any
    owner: Any
    flows: Any
    flagged: Any
    step: Any
    falls: Any
    hand_courses: Any
    hand_summits: Any
    hand_horns: Any


class NotArdas(ValueError):
    pass


def data_files():
    files = [grid.RECIPE] + [os.path.join(vocab.DIR, name) for name in os.listdir(vocab.DIR) if name.endswith(".json")]
    return {os.path.relpath(path, PROJECT).replace(os.sep, "/"): path for path in files}


def _sha(name, value, array=False):
    hasher = Hasher(VERSION, name)
    if array:
        hasher.array(np.asarray(value, np.float64))
    else:
        hasher.value(value)
    return hasher.hexdigest()


def _file_sha(name, path):
    hasher = Hasher(VERSION, name)
    with open(path, "rb") as handle:
        hasher.chunk(handle.read())
    return hasher.hexdigest()


def parts(inputs, beside, code=None, knobs=None, files=None, libraries=None):
    arda = beside.arda
    if inputs.grid is not arda["grid"] or getattr(inputs.small, "image", None) is not arda["small"]:
        raise NotArdas("the land's record holds a warp or a heightmap that is not this Arda's: Arda's key does not stand for them")
    out = {"code": _sha("code", manifest.step_code(STEP) if code is None else code),
           "knobs": _sha("knobs", manifest.knobs() if knobs is None else knobs),
           "libraries": _sha("libraries", land_pieces.libraries() if libraries is None else libraries)}
    for name, path in sorted((data_files() if files is None else files).items()):
        out["file " + name] = _file_sha("file " + name, path)
    for field in dataclasses.fields(land_lay.LandInputs):
        value = getattr(inputs, field.name)
        if field.name not in OF_ARDA:
            out["record " + field.name] = _sha("record " + field.name, value, field.name in ARRAYS)
    for field in dataclasses.fields(LandBeside):
        value = getattr(beside, field.name)
        out["stage " + field.name] = _sha("stage " + field.name, value["key"] if field.name == ARDA else value)
    return out


def key(parts_):
    return hashlib.sha256((VERSION + "\0" + json.dumps(parts_, sort_keys=True)).encode()).hexdigest()


def line(parts_):
    return " ".join("%s=%s" % (name.replace(" ", ":"), sha[:8]) for name, sha in sorted(parts_.items()))


def moved(before, parts_):
    return sorted(name for name in set(before) | set(parts_) if before.get(name) != parts_.get(name))
