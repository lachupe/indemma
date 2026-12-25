from __future__ import annotations

import array

import numpy as np

from bake.shared import game_file

COLOUR_FIELDS = ("ground_color", "cell_grounds", "rect_grounds")
NOT_UNIFORMS = ("key", "hidden", "lift")


def held_of(row):
    return game_file.decode(bytes.fromhex(row["raw"]))


def linear(values):
    a = np.asarray(values, float).reshape(-1, 4).copy()
    c = a[:, :3]
    a[:, :3] = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return a.ravel().tolist()


def plain(value):
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)):
        return value
    if isinstance(value, (game_file.Fixed, game_file.Flat, array.array)):
        return [float(x) for x in value]
    if isinstance(value, (list, tuple)):
        return [float(x) for item in value for x in (plain(item) if isinstance(plain(item), list) else [plain(item)])]
    raise ValueError("a floor number of kind %s" % type(value).__name__)


def params_of(held):
    out = {}
    for name, value in held.items():
        if name in NOT_UNIFORMS or isinstance(value, str):
            continue
        out[name] = plain(value)
    for name in COLOUR_FIELDS:
        if name in out:
            out[name] = linear(out[name])
    return out
